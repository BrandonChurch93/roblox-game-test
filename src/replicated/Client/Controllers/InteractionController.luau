--!strict
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Formulas = require(Shared.Formulas)
local Net = require(Shared.Net)
local Balance = require(Shared.Config.Balance) :: any
local Text = require(Shared.Config.Text) :: any
local Vehicles = require(Shared.Config.Vehicles) :: any
local World = require(Shared.Config.World) :: any
local UI = script.Parent.Parent:WaitForChild("UI")
local Preview = require(UI.Preview)
local Theme = require(UI.Theme)
local CalloutFx = require(script.Parent.CalloutFx)
local ClientTestBus = require(script.Parent.ClientTestBus)
local HudController = require(script.Parent.HudController)
local InputController = require(script.Parent.InputController)
local JobController = require(script.Parent.JobController)
local NotificationController = require(script.Parent.NotificationController)
local ShowcaseController = require(script.Parent.ShowcaseController)
local ShowroomController = require(script.Parent.ShowroomController)
local StateController = require(script.Parent.StateController)
local UIController = require(script.Parent.UIController)
local VehicleController = require(script.Parent.VehicleController)

local InteractionController = {}

type Target =
	{ Kind: "nest", Key: string, Crate: boolean, Hold: number }
	| { Kind: "hatch", Index: number }
	| { Kind: "eggs" }
	| { Kind: "car" }
	| { Kind: "ride" }
	| { Kind: "rider" }
	| { Kind: "service", Service: string }
	| { Kind: "lift", Ride: string }
	| { Kind: "turntable", Car: string }
	| { Kind: "stand", Plot: number, Slot: number }
	| { Kind: "stray", Id: string }
	| { Kind: "hose", Mode: string }

local SCAN_SECONDS: number = Theme.Hud.PromptScanSeconds
local GRAB_RANGE: number = Balance.NestGrabRangeStuds
local HOLD_SECONDS: number = Balance.NestGrabHoldSeconds
local INCUBATOR_RANGE: number = Balance.IncubatorPromptStuds
local SERVICE_RANGE: number = Balance.ServicePromptStuds
local SERVICE_TAG = "ServicePoint"
local LIFT_CALL_TAGS = { SERVICE_TAG, "LiftCall" }
local HOME_SIGN = "home_sign"
local HOME_MAILBOX = "home_mailbox"
local SERVICE_SCREENS: { [string]: string } = { treadmill_shop = "Gym", upgrades_and_egg_sell = "EggLab", dealership = "Dealership", vehicle_customize = "Tune", jobs_and_roles = "Jobs", roles = "Roles", rescue_drop = "Jobs", patrol_beat = "Jobs", outfits = "Outfits", rank_and_index = "Rank", [HOME_SIGN] = "Home", [HOME_MAILBOX] = "Rewards" }
local HOME_POINTS: { [string]: string } = { HomeSign = HOME_SIGN, Mailbox = HOME_MAILBOX }
local TURNTABLE_SCREEN = "Dealership"
local NEST_REASONS: { [string]: string } = {
	too_far = Text.Eggs.TooFar,
	full = Text.Eggs.ArmsFull,
	empty = Text.Eggs.NestEmpty,
	not_allowed = Text.Eggs.OneHot,
}

local target: Target? = nil
local shownKey: string? = nil
local holding: { Key: string, StartedAt: number, Seconds: number }? = nil
local holdConnection: RBXScriptConnection? = nil
local snatch: { Held: boolean, Started: boolean, Seen: boolean, LocalStart: number, Seconds: number }? = nil
local snatchConnection: RBXScriptConnection? = nil
local busy = false
local running = false
local outline: Highlight? = nil
local connections: { any } = {}

local function rootPosition(): Vector3?
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.Position else nil
end

-- A bonked player lies stunned: a prompt then offered an action they could not take.
local function downed(): boolean
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and (humanoid.PlatformStand or humanoid:GetState() == Enum.HumanoidStateType.GettingUp)
end

local function nearestNest(position: Vector3): (string?, Model?)
	local runtime = workspace:FindFirstChild("Runtime")
	local folder = runtime and runtime:FindFirstChild("Eggs")
	local bestKey: string? = nil
	local bestModel: Model? = nil
	local bestDistance = GRAB_RANGE
	if not folder then
		return nil, nil
	end
	for _, model in folder:GetChildren() do
		local key = model:GetAttribute("Nest")
		if model:IsA("Model") and type(key) == "string" then
			local distance = (model:GetPivot().Position - position).Magnitude
			if distance <= bestDistance then
				bestKey, bestModel, bestDistance = key, model, distance
			end
		end
	end
	return bestKey, bestModel
end

local function handsFull(): boolean
	local carried = StateController.get({ "Session", "Carry" })
	local count = if type(carried) == "table" then #carried else 0
	return count >= Formulas.carryCapacity(StateController.get({ "Upgrades", "backpack" }) or 0)
end

local function ownHome(): Model?
	local plot = StateController.getPublic(StateController.localKey(), "Plot")
	local runtime = workspace:FindFirstChild("Runtime")
	local homes = runtime and runtime:FindFirstChild("Homes")
	local home = if type(plot) == "number" and homes then homes:FindFirstChild(string.format("Plot%02d", plot)) else nil
	return if home and home:IsA("Model") then home else nil
end

local function isReady(entry: any, now: number): boolean
	return type(entry) == "table" and now >= entry.StartedAt + entry.Duration
end

local function nearIncubator(position: Vector3): (number?, boolean)
	local home = ownHome()
	if not home then
		return nil, false
	end
	local list = StateController.get("Incubators") or {}
	local now = StateController.serverNow()
	local near = false
	for _, item in home:GetDescendants() do
		local slot = item:GetAttribute("Slot")
		if item.Name == "Incubator" and item:IsA("Model") and type(slot) == "number" then
			if (item:GetPivot().Position - position).Magnitude <= INCUBATOR_RANGE then
				near = true
				if isReady(list[slot], now) then
					return slot, true
				end
			end
		end
	end
	return nil, near
end

local function nearService(position: Vector3): string?
	local best: string? = nil
	local bestDistance = SERVICE_RANGE
	for _, point in CollectionService:GetTagged(SERVICE_TAG) do
		local service = point:GetAttribute("Service")
		if point:IsA("BasePart") and type(service) == "string" and SERVICE_SCREENS[service] and Text.Prompt.Services[service] then
			local distance = (point.Position - position).Magnitude
			if distance <= bestDistance then
				best, bestDistance = service, distance
			end
		end
	end
	local home = ownHome()
	if home then
		for name, service in HOME_POINTS do
			local point = home:FindFirstChild(name)
			if point and point:IsA("Model") then
				local distance = (point:GetPivot().Position - position).Magnitude
				if distance <= bestDistance then
					best, bestDistance = service, distance
				end
			end
		end
	end
	return best
end

local function nearLift(position: Vector3): string?
	local best: string? = nil
	local bestDistance = SERVICE_RANGE
	for _, tag in LIFT_CALL_TAGS do
		for _, point in CollectionService:GetTagged(tag) do
			local id = point:GetAttribute("Id")
			if point:IsA("BasePart") and type(id) == "string" then
				for rideId, ride in World.Lifts.Rides do
					local distance = (point.Position - position).Magnitude
					if ride.From == id and distance <= bestDistance then
						best, bestDistance = rideId, distance
					end
				end
			end
		end
	end
	return best
end

local function choose(): Target?
	local position = rootPosition()
	if not position or UIController.isBlocking() or VehicleController.isDriving() or downed() then
		return nil
	end
	if VehicleController.riding() then
		return { Kind = "rider" }
	end
	local hose = CalloutFx.hosePrompt(position)
	if hose then
		return { Kind = "hose", Mode = hose }
	end
	if not handsFull() then
		local key, model = nearestNest(position)
		if key and model then
			local crate = model:GetAttribute("Crate") == true
			local hold = model:GetAttribute("HoldSeconds")
			return { Kind = "nest", Key = key, Crate = crate, Hold = if crate and type(hold) == "number" then hold else HOLD_SECONDS }
		end
	end
	if not ShowcaseController.isCarrying() then
		local stand = ShowcaseController.nearestStand(position)
		if stand then
			return { Kind = "stand", Plot = stand.Plot, Slot = stand.Slot }
		end
	end
	local stray = JobController.nearestStray(position) or CalloutFx.lostPetPickup(position)
	if stray then
		return { Kind = "stray", Id = stray }
	end
	if VehicleController.nearCar(position) then
		return { Kind = "car" }
	end
	if VehicleController.nearRide(position) then
		return { Kind = "ride" }
	end
	local index, near = nearIncubator(position)
	if index and StateController.get({ "Settings", "AutoHatch" }) == false then
		return { Kind = "hatch", Index = index }
	elseif near then
		return { Kind = "eggs" }
	end
	-- The counter wins over a turntable behind it: at the desk the player asked for the whole showroom.
	local service = nearService(position)
	if service then
		return { Kind = "service", Service = service }
	end
	local ride = nearLift(position)
	if ride then
		return { Kind = "lift", Ride = ride }
	end
	local car = ShowroomController.nearest(position)
	if car then
		return { Kind = "turntable", Car = car }
	end
	return nil
end

local function targetKey(value: Target?): string?
	if not value then
		return nil
	elseif value.Kind == "nest" then
		return "nest:" .. (value :: any).Key
	elseif value.Kind == "hatch" then
		return "hatch:" .. tostring((value :: any).Index)
	elseif value.Kind == "service" then
		return "service:" .. (value :: any).Service
	elseif value.Kind == "lift" then
		return "lift:" .. (value :: any).Ride
	elseif value.Kind == "turntable" then
		return "turntable:" .. (value :: any).Car
	elseif value.Kind == "stand" then
		return `stand:{(value :: any).Plot}:{(value :: any).Slot}`
	elseif value.Kind == "stray" then
		return "stray:" .. (value :: any).Id
	elseif value.Kind == "hose" then
		return "hose:" .. (value :: any).Mode
	end
	return value.Kind
end

local function stopHold(showEmpty: boolean)
	holding = nil
	if holdConnection then
		holdConnection:Disconnect()
		holdConnection = nil
	end
	if showEmpty then
		HudController.setHold(0)
	end
end

local function stopSnatch(cancel: boolean)
	local current = snatch
	snatch = nil
	if snatchConnection then
		snatchConnection:Disconnect()
		snatchConnection = nil
	end
	if current then
		if cancel and current.Started then
			Net.send("SnatchCancel")
		end
		HudController.setHold(0)
	end
end

-- The prompt sits at the bottom of the screen; the outline puts the same cue on the egg, where the eye already is.
local function markNest(key: string?)
	local runtime = workspace:FindFirstChild("Runtime")
	local folder = runtime and runtime:FindFirstChild("Eggs")
	local model = if key and folder then folder:FindFirstChild(key) else nil
	if not model then
		if outline then
			outline.Adornee = nil
			outline.Enabled = false
		end
		return
	end
	if not outline then
		local look = Theme.Hud.TargetOutline
		local made = Instance.new("Highlight")
		made.Name = "TargetOutline"
		made.FillColor = Theme.color(look.Fill)
		made.FillTransparency = look.FillTransparency
		made.OutlineColor = Theme.color(look.Outline)
		made.OutlineTransparency = 0
		made.DepthMode = Enum.HighlightDepthMode.Occluded
		made.Parent = workspace
		outline = made
	end
	local shown = outline :: Highlight
	shown.Adornee = model
	shown.Enabled = true
end

local function refresh(force: boolean?)
	local wanted = choose()
	local key = targetKey(wanted)
	if key == shownKey and not force then
		target = wanted
		return
	end
	if holding then
		stopHold(true)
	end
	if snatch then
		stopSnatch(true)
	end
	target = wanted
	shownKey = key
	markNest(if wanted and wanted.Kind == "nest" then wanted.Key else nil)
	if not wanted then
		HudController.setPrompt(nil)
	elseif wanted.Kind == "nest" then
		HudController.setPrompt({ Text = if (wanted :: any).Crate then Text.Events.Prompt.OpenCrate else Text.Prompt.GrabEgg, Action = "Interact", Hold = true })
	elseif wanted.Kind == "hatch" then
		HudController.setPrompt({ Text = Text.Prompt.Hatch, Action = "Interact" })
	elseif wanted.Kind == "car" then
		HudController.setPrompt({ Text = Text.Prompt.Drive, Action = "EnterCar" })
	elseif wanted.Kind == "ride" then
		HudController.setPrompt({ Text = Text.Prompt.Ride, Action = "EnterCar" })
	elseif wanted.Kind == "rider" then
		HudController.setPrompt({ Text = Text.Prompt.GetOut, Action = "EnterCar" })
	elseif wanted.Kind == "service" then
		HudController.setPrompt({ Text = Text.Prompt.Services[(wanted :: any).Service], Action = "Interact" })
	elseif wanted.Kind == "lift" then
		HudController.setPrompt({ Text = Text.Prompt.Lift[World.Lifts.Rides[(wanted :: any).Ride].Direction], Action = "Interact" })
	elseif wanted.Kind == "turntable" then
		local row = Vehicles.ById[(wanted :: any).Car]
		HudController.setPrompt({ Text = Copy.named(Text.Prompt.Turntable, { car = row.Name }), Action = "Interact" })
	elseif wanted.Kind == "stand" then
		HudController.setPrompt({ Text = Text.Prompt.Snatch, Action = "Interact", Hold = true })
	elseif wanted.Kind == "stray" then
		HudController.setPrompt({ Text = Text.Jobs.Prompt.Stray, Action = "Interact" })
	elseif wanted.Kind == "hose" then
		local mode = (wanted :: any).Mode
		HudController.setPrompt({ Text = if mode == "stop" then Text.Calls.Prompt.Stop else Text.Calls.Prompt.Spray, Action = "Interact" })
	else
		HudController.setPrompt({ Text = Text.Prompt.Eggs, Action = "Interact" })
	end
end

local function fail(reason: any, lines: { [string]: string }?)
	local line = if lines and lines[reason] then lines[reason] else Preview.reason(reason)
	NotificationController.toast(line, "bad")
end

local function finishGrab(key: string)
	stopHold(false)
	busy = true
	local ok, reason = Net.request("NestGrab", key)
	busy = false
	HudController.setHold(0)
	if not ok then
		fail(reason, NEST_REASONS)
	end
	refresh(true)
end

local function beginHold(key: string, seconds: number)
	if holding or busy then
		return
	end
	Net.send("NestHold", key)
	holding = { Key = key, StartedAt = os.clock(), Seconds = seconds }
	holdConnection = RunService.RenderStepped:Connect(function()
		local hold = holding
		if not hold then
			return
		end
		local share = math.min(1, (os.clock() - hold.StartedAt) / hold.Seconds)
		HudController.setHold(share)
		if share >= 1 then
			task.spawn(finishGrab, hold.Key)
		end
	end)
end

-- The server runs the channel; the ring follows its clock once the state arrives and the local one until then.
local function beginSnatch(plot: number, slot: number)
	if snatch or busy then
		return
	end
	local current = { Held = true, Started = false, Seen = false, LocalStart = os.clock(), Seconds = 0 }
	snatch = current
	busy = true
	local ok, seconds = Net.request("SnatchStart", plot, slot)
	busy = false
	if snatch ~= current then
		if ok then
			Net.send("SnatchCancel")
		end
		return
	end
	if not ok or type(seconds) ~= "number" then
		stopSnatch(false)
		return
	end
	current.Started = true
	current.Seconds = seconds
	current.LocalStart = os.clock()
	if not current.Held then
		stopSnatch(true)
		return
	end
	snatchConnection = RunService.RenderStepped:Connect(function()
		local channel = StateController.get({ "Session", "Snatch" })
		local share: number
		if type(channel) == "table" then
			current.Seen = true
			share = (StateController.serverNow() - channel.StartedAt) / channel.Seconds
		elseif current.Seen or StateController.get({ "Session", "Carrying" }) ~= nil then
			stopSnatch(false)
			refresh(true)
			return
		else
			share = (os.clock() - current.LocalStart) / current.Seconds
		end
		HudController.setHold(math.clamp(share, 0, 1))
	end)
end

local function hatch(index: number)
	if busy then
		return
	end
	busy = true
	local ok, reason = Net.request("HatchEgg", index)
	busy = false
	if not ok and reason ~= Net.Reason.TooFar and reason ~= Net.Reason.Full then
		fail(reason)
	end
	refresh(true)
end

local function pickStray(id: string)
	if busy then
		return
	end
	busy = true
	Net.request("PickStray", id)
	busy = false
	refresh(true)
end

local function rideLift(rideId: string)
	if busy then
		return
	end
	busy = true
	local ok, reason = Net.request("RideLift", rideId)
	busy = false
	-- A refusal the server explains sends its own notice.
	if not ok and reason ~= Net.Reason.NotAllowed then
		fail(reason)
	end
	refresh(true)
end

local function pressed()
	local current = target
	if not current or UIController.isBlocking() then
		return
	end
	if current.Kind == "nest" then
		beginHold((current :: any).Key, (current :: any).Hold)
	elseif current.Kind == "stand" then
		task.spawn(beginSnatch, (current :: any).Plot, (current :: any).Slot)
	elseif current.Kind == "hatch" then
		task.spawn(hatch, (current :: any).Index)
	elseif current.Kind == "car" or current.Kind == "ride" or current.Kind == "rider" then
		InputController.trigger("EnterCar")
	elseif current.Kind == "service" then
		UIController.open(SERVICE_SCREENS[(current :: any).Service])
	elseif current.Kind == "lift" then
		task.spawn(rideLift, (current :: any).Ride)
	elseif current.Kind == "turntable" then
		UIController.open(TURNTABLE_SCREEN, { Car = (current :: any).Car })
	elseif current.Kind == "stray" then
		task.spawn(pickStray, (current :: any).Id)
	elseif current.Kind == "hose" then
		CalloutFx.toggleHose()
		task.delay(SCAN_SECONDS, refresh, true)
	else
		UIController.open("Eggs")
	end
end

local function released(name: string)
	if name ~= "Interact" then
		return
	end
	if holding then
		stopHold(true)
	end
	local current = snatch
	if current then
		current.Held = false
		if current.Started then
			stopSnatch(true)
		end
	end
end

function InteractionController.init()
	ClientTestBus.register("interaction", function()
		return { Target = targetKey(target), Holding = holding ~= nil, Busy = busy, Snatching = snatch ~= nil }
	end)
end

function InteractionController.start()
	table.insert(connections, InputController.on("Interact", pressed))
	table.insert(connections, InputController.Released:Connect(released))
	table.insert(connections, UIController.Changed:Connect(function()
		refresh(true)
	end))
	running = true
	task.spawn(function()
		while running do
			refresh()
			task.wait(SCAN_SECONDS)
		end
	end)
end

function InteractionController.stop()
	running = false
	stopHold(false)
	stopSnatch(true)
	markNest(nil)
	for _, connection in connections do
		if type(connection) == "function" then
			connection()
		else
			connection:Disconnect()
		end
	end
	table.clear(connections)
end

return InteractionController

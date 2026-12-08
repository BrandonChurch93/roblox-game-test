--!strict
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Formulas = require(Shared.Formulas)
local Net = require(Shared.Net)
local Sprint = require(Shared.Config.Sprint) :: any
local Text = require(Shared.Config.Text) :: any
local UI = script.Parent.Parent:WaitForChild("UI")
local Theme = require(UI.Theme)
local Ring = require(UI.Components.Ring)
local ClientTestBus = require(script.Parent.ClientTestBus)
local NotificationController = require(script.Parent.NotificationController)
local StateController = require(script.Parent.StateController)

local GymController = {}

type Badge = { Gui: BillboardGui, Ring: Ring.Ring }

local BAY_TAG = "TreadmillBay"
local CONSOLE = "Console"
local COMPONENT = Theme.Component
local CORRECT_PER_STUD: number = Sprint.RunCorrectPerStud

local connections: { RBXScriptConnection } = {}
local bayConnections: { [Instance]: RBXScriptConnection } = {}
local badges: { [string]: Badge } = {}
local training: { Bay: BasePart, Index: number, Facing: Vector3 }? = nil
local runLoop: RBXScriptConnection? = nil
local asking = false

local function character(): (BasePart?, Humanoid?)
	local model = Players.LocalPlayer.Character
	local root = model and model:FindFirstChild("HumanoidRootPart")
	local humanoid = model and model:FindFirstChildOfClass("Humanoid")
	if root and root:IsA("BasePart") and humanoid and humanoid.Health > 0 then
		return root, humanoid
	end
	return nil, nil
end

-- A runner faces the bay's console; the belt runs the other way at `Sprint.BeltStuds`.
local function facingOf(bay: BasePart): Vector3
	local best: BasePart? = nil
	local bestDistance = math.huge
	local parent = bay.Parent
	if parent then
		for _, item in parent:GetChildren() do
			if item.Name == CONSOLE and item:IsA("BasePart") then
				local distance = (item.Position - bay.Position).Magnitude
				if distance < bestDistance then
					best, bestDistance = item, distance
				end
			end
		end
	end
	local toward = if best then best.Position - bay.Position else bay.CFrame.LookVector
	local flat = Vector3.new(toward.X, 0, toward.Z)
	return if flat.Magnitude > 1e-3 then flat.Unit else Vector3.zAxis
end

local function standsOn(root: BasePart, bay: BasePart): boolean
	local offset = bay.CFrame:PointToObjectSpace(root.Position)
	local margin: number = Sprint.TrainMarginStuds
	return math.abs(offset.X) <= bay.Size.X / 2 + margin
		and math.abs(offset.Z) <= bay.Size.Z / 2 + margin
		and offset.Y >= 0
		and offset.Y <= bay.Size.Y / 2 + Sprint.TrainHeightStuds
end

local function stopRun(tellServer: boolean)
	if runLoop then
		runLoop:Disconnect()
		runLoop = nil
	end
	local _, humanoid = character()
	if humanoid and training then
		humanoid:Move(Vector3.zero)
	end
	training = nil
	if tellServer then
		task.spawn(Net.request, "Treadmill", nil)
	end
end

-- Walking forward at belt speed on a belt that runs back holds the runner in place and plays the run cycle.
local function runStep()
	local current = training
	local root, humanoid = character()
	if not current or not root or not humanoid or humanoid.SeatPart ~= nil or not standsOn(root, current.Bay) then
		stopRun(true)
		return
	end
	local speed = math.max(humanoid.WalkSpeed, 1e-3)
	local center = current.Bay.Position
	local drift = root.Position - center
	local along = drift:Dot(current.Facing)
	local side = drift - current.Facing * along
	local forward = math.clamp(Sprint.BeltStuds / speed - along * CORRECT_PER_STUD, 0, 1)
	local move = current.Facing * forward - Vector3.new(side.X, 0, side.Z) * CORRECT_PER_STUD
	humanoid:Move(if move.Magnitude > 1 then move.Unit else move, false)
end

local function beltName(): string
	local tier = StateController.get({ "Sprint", "Treadmill" }) or 1
	local row = Sprint.Treadmills[tier]
	return if row then row.Name else ""
end

local function start(bay: BasePart)
	local index = bay:GetAttribute("Index")
	if training or asking or type(index) ~= "number" then
		return
	end
	local root, humanoid = character()
	if not root or not humanoid or humanoid.SeatPart ~= nil or not standsOn(root, bay) then
		return
	end
	training = { Bay = bay, Index = index, Facing = facingOf(bay) }
	runLoop = RunService.RenderStepped:Connect(runStep)
	asking = true
	local ok, reason = Net.request("Treadmill", index)
	for _ = 1, Sprint.TrainRetries do
		if ok or reason ~= Net.Reason.TooFar then
			break
		end
		task.wait(Sprint.TrainRetrySeconds)
		local current = training
		if not current or current.Index ~= index then
			break
		end
		ok, reason = Net.request("Treadmill", index)
	end
	asking = false
	local current = training
	if ok and (not current or current.Index ~= index) then
		task.spawn(Net.request, "Treadmill", nil)
		return
	end
	if not ok then
		stopRun(false)
		if reason == Net.Reason.Busy then
			NotificationController.toast(Text.GymScreen.Taken, "bad")
		end
		return
	end
	NotificationController.toast(Copy.named(Text.GymScreen.Training, { belt = beltName() }), "good")
end

local function watchBay(bay: Instance)
	if not bay:IsA("BasePart") or bayConnections[bay] then
		return
	end
	-- The local character is simulated here, so the belt must move on this client for the runner to stay put.
	bay.AssemblyLinearVelocity = -facingOf(bay) * Sprint.BeltStuds
	bayConnections[bay] = bay.Touched:Connect(function(hit: BasePart)
		local model = Players.LocalPlayer.Character
		if model and hit:IsDescendantOf(model) then
			start(bay)
		end
	end)
end

local function unwatchBay(bay: Instance)
	local found = bayConnections[bay]
	if found then
		found:Disconnect()
		bayConnections[bay] = nil
	end
	if training and training.Bay == bay then
		stopRun(true)
	end
end

local function dropBadge(key: string)
	local badge = badges[key]
	if badge then
		badge.Ring:Destroy()
		badge.Gui:Destroy()
		badges[key] = nil
	end
end

local function showBadge(key: string, share: number, level: number)
	local player = Players:GetPlayerByUserId(tonumber(key) or 0)
	local model = player and player.Character
	local head = model and model:FindFirstChild("Head")
	if not head or not head:IsA("BasePart") then
		dropBadge(key)
		return
	end
	local badge = badges[key]
	if badge and badge.Gui.Adornee ~= head then
		dropBadge(key)
		badge = nil
	end
	if not badge then
		local size: number = COMPONENT.RingSize[COMPONENT.GymRingSize]
		local gui = Instance.new("BillboardGui")
		gui.Name = "SprintRing"
		gui.Size = UDim2.fromOffset(size, size)
		gui.StudsOffsetWorldSpace = Vector3.yAxis * COMPONENT.GymRingLiftStuds
		gui.MaxDistance = COMPONENT.GymRingMaxStuds
		gui.AlwaysOnTop = false
		gui.LightInfluence = 0
		gui.Adornee = head
		local ring = Ring.new({
			Size = size,
			Color = COMPONENT.GymRingColor,
			Track = COMPONENT.GymRingTrack,
			Fill = COMPONENT.GymRingFill,
			Value = share,
			Text = Copy.fillNumber(level),
			TextSize = COMPONENT.GymRingTextSize,
			Parent = gui,
		})
		gui.Parent = head
		badge = { Gui = gui, Ring = ring }
		badges[key] = badge
	end
	local shown = badge :: Badge
	shown.Ring:set(share)
	shown.Ring:setText(Copy.fillNumber(level))
end

local function refreshBadges()
	local seen: { [string]: boolean } = {}
	for key, entry in StateController.allPublic() do
		local state = entry.Training
		if type(state) == "table" and type(state.Share) == "number" and type(state.Level) == "number" then
			seen[key] = true
			showBadge(key, state.Share, state.Level)
		end
	end
	for key in badges do
		if not seen[key] then
			dropBadge(key)
		end
	end
end

function GymController.isTraining(): boolean
	return training ~= nil
end

function GymController.init()
	ClientTestBus.register("gym", function()
		local tier = StateController.get({ "Sprint", "Treadmill" }) or 1
		return {
			Training = if training then training.Index else nil,
			Rings = (function()
				local list = {}
				for key in badges do
					table.insert(list, key)
				end
				return list
			end)(),
			Rate = Formulas.treadmillXpPerSecond(tier),
			Level = StateController.get({ "Sprint", "Level" }),
			Xp = StateController.get({ "Sprint", "Xp" }),
		}
	end)
	ClientTestBus.register("gymStart", function(arguments: ClientTestBus.Arguments)
		for _, bay in CollectionService:GetTagged(BAY_TAG) do
			if bay:IsA("BasePart") and bay:GetAttribute("Index") == arguments.Index then
				local root = character()
				if root then
					root.CFrame = CFrame.lookAt(bay.Position + Vector3.yAxis * (bay.Size.Y / 2 + 3), bay.Position + Vector3.yAxis * (bay.Size.Y / 2 + 3) + facingOf(bay))
				end
				task.wait(0.3)
				start(bay)
				return training ~= nil
			end
		end
		return false
	end)
end

function GymController.start()
	for _, bay in CollectionService:GetTagged(BAY_TAG) do
		watchBay(bay)
	end
	table.insert(connections, CollectionService:GetInstanceAddedSignal(BAY_TAG):Connect(watchBay))
	table.insert(connections, CollectionService:GetInstanceRemovedSignal(BAY_TAG):Connect(unwatchBay))
	table.insert(connections, StateController.PublicChanged:Connect(function(_key: string, path: { string | number }?)
		if path == nil or #path == 0 or path[1] == "Training" then
			refreshBadges()
		end
	end))
	table.insert(connections, Players.LocalPlayer.CharacterAdded:Connect(function()
		stopRun(false)
	end))
	refreshBadges()
end

function GymController.stop()
	stopRun(false)
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	for bay in bayConnections do
		unwatchBay(bay)
	end
	for key in badges do
		dropBadge(key)
	end
end

return GymController

--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local UI = script.Parent.Parent:WaitForChild("UI")
local Glyph = require(UI.Glyph)
local Make = require(UI.Make)
local Theme = require(UI.Theme)
local ClientTestBus = require(script.Parent.ClientTestBus)
local HudController = require(script.Parent.HudController)
local MinimapController = require(script.Parent.MinimapController)
local StateController = require(script.Parent.StateController)
local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Config = Shared:WaitForChild("Config")
local JobRules = require(Config.JobRules) :: any
local Jobs = require(Config.Jobs) :: any
local Pets = require(Config.Pets) :: any
local Text = require(Config.Text) :: any
local ThemeConfig = require(Config.Theme) :: any

local JobController = {}

type StrayView = { Model: Model, Look: string, Rest: CFrame, Carrier: number?, Shown: boolean, Drop: number }

local LOOK = ThemeConfig.JobBeacon
local T = Text.Jobs.Tracker
local JOB_PATH = { "Session", "Job" }
local STRAYS_PATH = { "Strays" }
local MARKER_ID = "job"
local STRAY_MARKER = "stray:"
local RESCUER_ROLE = "rescuer"
local HIDDEN_ROLES: { [string]: boolean } = { Ring = true, Pillar = true }

local connections: { any } = {}
local folder: Folder? = nil
local beacon: Model? = nil
local beaconAt: Vector3? = nil
local strays: { [string]: StrayView } = {}
local strayMarkers: { [string]: boolean } = {}

local function job(): any?
	local value = StateController.get(JOB_PATH)
	return if type(value) == "table" then value else nil
end

local function vector(list: any): Vector3?
	return if type(list) == "table" then Vector3.new(list[1], list[2], list[3]) else nil
end

local function clearBeacon()
	if beacon then
		beacon:Destroy()
		beacon = nil
	end
	beaconAt = nil
end

local function showBeacon(at: Vector3, glyphName: string)
	if beacon and beaconAt == at then
		return
	end
	clearBeacon()
	local model = Instance.new("Model")
	model.Name = "JobBeacon"
	local column = Make.new("Part", {
		Name = "Column",
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CastShadow = false,
		Material = Enum.Material.Neon,
		Color = Theme.color(LOOK.Color),
		Transparency = LOOK.Transparency,
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(LOOK.HeightStuds, LOOK.WidthStuds, LOOK.WidthStuds),
		CFrame = CFrame.new(at + Vector3.new(0, LOOK.HeightStuds / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2),
	}, model)
	local board = Make.new("BillboardGui", {
		Name = "Mark",
		Adornee = column,
		Size = UDim2.fromOffset(LOOK.DiscPx, LOOK.DiscPx),
		StudsOffsetWorldSpace = Vector3.new(0, LOOK.LiftStuds - LOOK.HeightStuds / 2, 0),
		LightInfluence = 0,
	}, column)
	local disc = Make.fill(LOOK.Color, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -LOOK.RingPx * 2, 1, -LOOK.RingPx * 2),
	}, board)
	Make.corner(disc, "Pill")
	Make.stroke(disc, LOOK.RingPx, "Ink")
	local mark = Glyph.new(glyphName, LOOK.GlyphPx, Theme.text("Ink", LOOK.Color))
	mark.AnchorPoint = Vector2.new(0.5, 0.5)
	mark.Position = UDim2.fromScale(0.5, 0.5)
	mark.Parent = disc
	model.Parent = folder
	beacon = model
	beaconAt = at
end

local function looseCount(): number
	local count = 0
	for _, stray in StateController.getWorld(STRAYS_PATH) or {} do
		if not stray.Carrier and not stray.Away then
			count += 1
		end
	end
	return count
end

local function detail(current: any): string
	local phase = current.Phase
	if phase == "depot" then
		return T.Depot
	elseif phase == "deliver" then
		return T.Deliver
	elseif phase == "pickup" then
		return T.Pickup
	elseif phase == "ride" then
		return T.Ride
	elseif phase == "find" then
		return Copy.named(T.Find, { count = Copy.fillNumber(looseCount()) })
	elseif phase == "carry" then
		local stray = current.Stray and (StateController.getWorld(STRAYS_PATH) or {})[current.Stray]
		local pet = stray and Pets.ById[stray.Look]
		return Copy.named(T.Carry, { pet = if pet then pet.Name else "" })
	elseif phase == "patrol" then
		return Copy.named(T.Patrol, { index = Copy.fillNumber(current.Index), count = Copy.fillNumber(current.Count or 0) })
	end
	return ""
end

local function refreshJob()
	local current = job()
	if not current then
		HudController.setTrackerFor("job", nil)
		MinimapController.setMarker(MARKER_ID, nil)
		clearBeacon()
		return
	end
	local glyphName: string = JobRules.Glyphs[current.Id]
	local par: number = current.Par or 0
	local objective = detail(current)
	local line: string = Jobs[current.Id].Name
	if (current.Streak or 0) > 0 then
		line ..= " · " .. Copy.named(T.Streak, { count = Copy.fillNumber(current.Streak) })
	end
	-- The objective leads, as a call's phase line does: a phone shows only the first line.
	HudController.setTrackerFor("job", {
		Glyph = glyphName,
		Title = if objective ~= "" then objective else Jobs[current.Id].Name,
		Detail = line,
		Progress = if current.Phase == "patrol" and current.Count then (current.Index - 1) / current.Count else nil,
		EndsAt = if par > 0 then current.StartedAt + par else nil,
		Write = if par > 0
			then function(clock: string): string
				return Copy.named(T.Par, { time = clock })
			end
			else nil,
	})
	local target = vector(current.Target)
	if target then
		showBeacon(target, glyphName)
		MinimapController.setMarker(MARKER_ID, { Glyph = glyphName, Fill = LOOK.MapFill, At = Vector2.new(target.X, target.Z), Name = Jobs[current.Id].Name })
	else
		clearBeacon()
		MinimapController.setMarker(MARKER_ID, nil)
	end
end

local function strayModel(lookId: string): Model?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local library = assets and assets:FindFirstChild("Pets")
	local template = library and library:FindFirstChild(lookId)
	if not (template and template:IsA("Model")) then
		return nil
	end
	local model = template:Clone()
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			local role = item:GetAttribute("Role")
			if (type(role) == "string" and HIDDEN_ROLES[role]) or item.Name == "Ring" or item.Name == "RingFill" then
				item:Destroy()
			else
				item.Anchored = true
				item.CanCollide = false
				item.CanTouch = false
				item.CanQuery = false
			end
		elseif item:IsA("ParticleEmitter") or item:IsA("Beam") then
			item:Destroy()
		end
	end
	return model
end

local function characterHead(userId: number): BasePart?
	local player = Players:GetPlayerByUserId(userId)
	local character = player and player.Character
	local head = character and character:FindFirstChild("Head")
	return if head and head:IsA("BasePart") then head else nil
end

local function refreshStrays()
	local list = StateController.getWorld(STRAYS_PATH) or {}
	local rescuer = StateController.get("Role") == RESCUER_ROLE
	for id, view in strays do
		local row = list[id]
		if not row or row.Look ~= view.Look then
			view.Model:Destroy()
			strays[id] = nil
		end
	end
	for id in strayMarkers do
		local row = list[id]
		if not (rescuer and row and not row.Carrier and not row.Away) then
			MinimapController.setMarker(STRAY_MARKER .. id, nil)
			strayMarkers[id] = nil
		end
	end
	for id, row in list do
		local view = strays[id]
		if not view then
			local model = strayModel(row.Look)
			if model then
				local at = vector(row.At) :: Vector3
				local rest = CFrame.new(at) * CFrame.Angles(0, (#id % 8) * math.pi / 4, 0)
				model:PivotTo(rest)
				model.Name = id
				model:SetAttribute("Stray", id)
				model.Parent = folder
				local box, size = model:GetBoundingBox()
				view = { Model = model, Look = row.Look, Rest = rest, Carrier = nil, Shown = true, Drop = rest.Position.Y - (box.Position.Y - size.Y / 2) }
				strays[id] = view
			end
		end
		if view then
			view.Carrier = row.Carrier
			local scale = if row.Carrier then LOOK.CarryScale else 1
			if view.Model:GetScale() ~= scale then
				view.Model:ScaleTo(scale)
			end
			local shown = not row.Away
			if shown ~= view.Shown then
				view.Shown = shown
				view.Model.Parent = if shown then folder else nil
			end
			if not row.Carrier then
				view.Model:PivotTo(view.Rest)
			end
		end
		if rescuer and not row.Carrier and not row.Away then
			strayMarkers[id] = true
			MinimapController.setMarker(STRAY_MARKER .. id, { Glyph = LOOK.StrayGlyph, Fill = LOOK.StrayMapFill, At = Vector2.new(row.At[1], row.At[3]) })
		end
	end
	if job() then
		refreshJob()
	end
end

local function follow()
	for _, view in strays do
		local carrier = view.Carrier
		if carrier and view.Shown then
			local head = characterHead(carrier)
			if head then
				local lift = head.Size.Y / 2 + LOOK.CarryLiftStuds + view.Drop * LOOK.CarryScale
				view.Model:PivotTo(head.CFrame * CFrame.new(0, lift, 0))
			end
		end
	end
end

-- A pet from the library as a still prop: no rarity ring, nothing that collides. Calls use it for the lost pet.
function JobController.petModel(lookId: string): Model?
	return strayModel(lookId)
end

-- The stray this player can pick up now, for the prompt: only in Paws Rescue, only with empty hands.
function JobController.nearestStray(position: Vector3): string?
	local current = job()
	if not current or current.Id ~= "rescue" or current.Stray then
		return nil
	end
	local best: string? = nil
	local bestDistance = math.huge
	for id, row in StateController.getWorld(STRAYS_PATH) or {} do
		if not row.Carrier and not row.Away then
			local at = vector(row.At) :: Vector3
			local distance = if row.Challenge == "tree"
				then Vector2.new(at.X - position.X, at.Z - position.Z).Magnitude
				else (at - position).Magnitude
			local reach: number = if row.Challenge == "tree" then JobRules.TreeReachStuds else JobRules.PickupStuds
			if distance <= reach and distance < bestDistance then
				best, bestDistance = id, distance
			end
		end
	end
	return best
end

function JobController.init()
	ClientTestBus.register("jobView", function()
		local current = job()
		local shown = {}
		for id, view in strays do
			shown[id] = { Shown = view.Shown, Carrier = view.Carrier, At = tostring(view.Model:GetPivot().Position) }
		end
		return { Job = current, Beacon = beaconAt and tostring(beaconAt), Strays = shown, Markers = MinimapController.markers()[MARKER_ID] ~= nil }
	end)
end

function JobController.start()
	local made = Instance.new("Folder")
	made.Name = "JobView"
	made.Parent = workspace
	folder = made
	table.insert(connections, StateController.observe(JOB_PATH, refreshJob))
	table.insert(connections, StateController.observe("Role", refreshStrays))
	table.insert(connections, StateController.observeWorld(STRAYS_PATH, refreshStrays))
	table.insert(connections, RunService.RenderStepped:Connect(follow))
	refreshStrays()
	refreshJob()
end

function JobController.stop()
	for _, connection in connections do
		if typeof(connection) == "RBXScriptConnection" then
			connection:Disconnect()
		else
			connection()
		end
	end
	table.clear(connections)
	clearBeacon()
	for _, view in strays do
		view.Model:Destroy()
	end
	table.clear(strays)
	if folder then
		folder:Destroy()
		folder = nil
	end
end

return JobController

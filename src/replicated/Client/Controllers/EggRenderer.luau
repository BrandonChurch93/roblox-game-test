--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Format = require(Shared.Format)
local EggBuild = require(Shared.Config.EggBuild) :: any
local Text = require(Shared.Config.Text) :: any
local UI = script.Parent.Parent:WaitForChild("UI")
local Make = require(UI.Make)
local Ring = require(UI.Components.Ring)
local Vfx = require(UI.Vfx)
local ClientTestBus = require(script.Parent.ClientTestBus)
local StateController = require(script.Parent.StateController)

local EggRenderer = {}

type Carried = { Key: string, Look: string, Models: { Model }, Character: Model }
type Hatching = {
	Key: string,
	Look: string,
	Model: Model,
	Parts: { BasePart },
	Offsets: { CFrame },
	Frames: { CFrame },
	Base: CFrame,
	StartedAt: number,
	Duration: number,
	Ring: Ring.Ring,
	Gui: BillboardGui,
	Seed: number,
	Ready: boolean?,
}

local CARRY = EggBuild.Carry
local INCUBATOR = EggBuild.Incubator
local TAU = 2 * math.pi
local HOMES_FOLDER = "Homes"
local SHAFT_HUB = "ShaftHub"

local carried: { [string]: Carried } = {}
local hatching: { [string]: Hatching } = {}
local connections: { any } = {}
local homesFolder: Instance? = nil
local container: Folder? = nil
local dirty = true
local lastResync = 0
local rng = Random.new()

local function template(eggId: string): Model?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local folder = assets and assets:FindFirstChild(EggBuild.Folder)
	local found = folder and folder:FindFirstChild(eggId)
	return if found and found:IsA("Model") then found else nil
end

local function cloneEgg(eggId: string, scale: number): Model?
	local source = template(eggId)
	if not source then
		return nil
	end
	local model = source:Clone()
	model:ScaleTo(scale)
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			item.CanCollide = false
			item.CanQuery = false
			item.CanTouch = false
			item.CastShadow = false
		end
	end
	return model
end

local function spinShafts(root: Instance, now: number)
	for _, item in root:GetDescendants() do
		if item.Name == SHAFT_HUB and item:IsA("BasePart") then
			local seconds = item:GetAttribute("SpinSeconds")
			if type(seconds) == "number" and seconds > 0 then
				local base = item:GetAttribute("BaseCFrame")
				if typeof(base) ~= "CFrame" then
					base = item.CFrame
					item:SetAttribute("BaseCFrame", base)
				end
				item.CFrame = (base :: CFrame) * CFrame.Angles(0, (now / seconds % 1) * TAU, 0)
			end
		end
	end
end

-- Carried eggs ride on the torso through welds, so they follow the character's own animation with no per frame cost.
local function attach(model: Model, joint: BasePart, offset: CFrame)
	local root = model.PrimaryPart :: BasePart
	-- Outside the DataModel a WeldConstraint does not carry its parts along, so the whole model moves first.
	model:PivotTo(joint.CFrame * offset * root.CFrame:ToObjectSpace(model:GetPivot()))
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") and item.Name ~= SHAFT_HUB then
			item.Anchored = false
			item.Massless = true
			if item ~= root then
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = root
				weld.Part1 = item
				weld.Parent = item
			end
		end
	end
	local weld = Instance.new("Weld")
	weld.Part0 = joint
	weld.Part1 = root
	weld.C0 = offset
	weld.Parent = root
end

local POSE = CARRY.Pose
local ARM_JOINTS = {
	{ Part = "RightUpperArm", Joint = "RightShoulder", Pose = CFrame.Angles(math.rad(POSE.ShoulderDeg), 0, -math.rad(POSE.InwardDeg)) },
	{ Part = "LeftUpperArm", Joint = "LeftShoulder", Pose = CFrame.Angles(math.rad(POSE.ShoulderDeg), 0, math.rad(POSE.InwardDeg)) },
	{ Part = "RightLowerArm", Joint = "RightElbow", Pose = CFrame.Angles(math.rad(POSE.ElbowDeg), 0, 0) },
	{ Part = "LeftLowerArm", Joint = "LeftElbow", Pose = CFrame.Angles(math.rad(POSE.ElbowDeg), 0, 0) },
}

-- The Animator writes arm joints before PreSimulation, so the carry pose is written here to win over the walk cycle.
local function holdArms()
	for _, entry in carried do
		for _, arm in ARM_JOINTS do
			local part = entry.Character:FindFirstChild(arm.Part)
			local joint = part and part:FindFirstChild(arm.Joint)
			if joint and (joint:IsA("Motor6D") or joint:IsA("AnimationConstraint")) then
				(joint :: any).Transform = arm.Pose
			end
		end
	end
end

local function dropCarried(key: string)
	local entry = carried[key]
	if entry then
		for _, model in entry.Models do
			model:Destroy()
		end
		carried[key] = nil
	end
end

local function syncCarried()
	local seen: { [string]: boolean } = {}
	for _, player in Players:GetPlayers() do
		local key = tostring(player.UserId)
		local list = StateController.getPublic(key, "Carry")
		local character = player.Character
		local joint = character and character:FindFirstChild(CARRY.Joint)
		if type(list) == "table" and #list > 0 and character and joint and joint:IsA("BasePart") then
			seen[key] = true
			local look = table.concat(list, ",")
			local entry = carried[key]
			local before = if entry and entry.Character == character then #entry.Models else 0
			if entry and (entry.Look ~= look or entry.Character ~= character) then
				dropCarried(key)
				entry = nil
			end
			if not entry then
				local models = {}
				for index, eggId in list do
					local model = cloneEgg(eggId, CARRY.Scale)
					if model then
						local offset = CFrame.new(0, CARRY.UpStuds + (index - 1) * CARRY.StackStuds, -CARRY.ForwardStuds)
							* CFrame.Angles(math.rad(CARRY.LeanDeg), 0, 0)
						model.Name = `Carry_{key}_{index}`
						attach(model, joint, offset)
						model.Parent = character
						table.insert(models, model)
					end
				end
				carried[key] = { Key = key, Look = look, Models = models, Character = character }
				local newest = models[#models]
				if #models > before and newest then
					Vfx.grabSparkle(newest:GetPivot().Position)
				end
			end
		end
	end
	for key in carried do
		if not seen[key] then
			dropCarried(key)
		end
	end
end

local function homeOf(plot: number): Model?
	local folder = homesFolder
	if not folder then
		return nil
	end
	local found = folder:FindFirstChild(string.format("Plot%02d", plot))
	return if found and found:IsA("Model") then found else nil
end

local function eggPoints(home: Model): { [number]: Attachment }
	local points: { [number]: Attachment } = {}
	for _, item in home:GetDescendants() do
		if item.Name == "Incubator" and item:IsA("Model") then
			local slot = item:GetAttribute("Slot")
			local point = item:FindFirstChild("EggPoint", true)
			if type(slot) == "number" and point and point:IsA("Attachment") then
				points[slot] = point
			end
		end
	end
	return points
end

local function dropHatching(key: string)
	local entry = hatching[key]
	if entry then
		entry.Model:Destroy()
		entry.Gui:Destroy()
		hatching[key] = nil
	end
end

local function buildHatching(key: string, look: string, point: Attachment, entry: any): Hatching?
	local model = cloneEgg(entry.EggId, INCUBATOR.Scale)
	if not model then
		return nil
	end
	local hub = model:FindFirstChild(SHAFT_HUB, true)
	if hub then
		hub:Destroy()
	end
	local base = CFrame.new(point.WorldPosition - Vector3.new(0, INCUBATOR.DropStuds, 0))
	local pivot = model:GetPivot()
	local parts: { BasePart } = {}
	local offsets: { CFrame } = {}
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			item.Anchored = true
			table.insert(parts, item)
			table.insert(offsets, pivot:ToObjectSpace(item.CFrame))
		end
	end
	model:PivotTo(base)
	model.Name = key
	model.Parent = container

	local config = INCUBATOR.Ring
	local gui = Make.new("BillboardGui", {
		Name = `Ring_{key}`,
		Size = UDim2.fromOffset(config.SizePx + config.PadPx * 2, config.SizePx + config.PadPx * 2),
		StudsOffsetWorldSpace = Vector3.new(0, config.LiftStuds, 0),
		MaxDistance = config.MaxDistanceStuds,
		AlwaysOnTop = false,
		LightInfluence = 0,
		ResetOnSpawn = false,
	}) :: BillboardGui
	gui.Adornee = point
	local ring = Ring.new({
		Size = config.SizePx,
		Color = config.Color,
		Track = config.Track,
		Fill = config.Fill,
		Text = "",
		Parent = gui,
	})
	ring.Instance.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Instance.Position = UDim2.fromScale(0.5, 0.5)
	gui.Parent = model.PrimaryPart
	return {
		Key = key,
		Look = look,
		Model = model,
		Parts = parts,
		Offsets = offsets,
		Frames = table.create(#parts),
		Base = base,
		StartedAt = entry.StartedAt,
		Duration = entry.Duration,
		Ring = ring,
		Gui = gui,
		Seed = rng:NextNumber(0, 100),
	}
end

local function syncHatching()
	local keep: { [string]: boolean } = {}
	for owner, entry in StateController.allPublic() do
		local plot = entry.Plot
		local list = entry.Incubators
		local home = type(plot) == "number" and homeOf(plot)
		if home and type(list) == "table" then
			local points = eggPoints(home)
			for slot, item in list do
				local point = points[slot]
				if type(item) == "table" and point then
					local key = `{owner}_{slot}`
					local look = `{item.EggId}|{item.StartedAt}|{item.Duration}`
					local current = hatching[key]
					if current and (current.Look ~= look or not current.Model.Parent) then
						dropHatching(key)
						current = nil
					end
					if not current then
						local built = buildHatching(key, look, point, item)
						if built then
							hatching[key] = built
							-- Only a fresh start: a stream in or a rejoin rebuilds the egg without a new arrival.
							if StateController.serverNow() - built.StartedAt < INCUBATOR.ArriveFreshSeconds then
								Vfx.grabSparkle(point.WorldPosition)
							end
						end
					end
					keep[key] = true
				end
			end
		end
	end
	for key in hatching do
		if not keep[key] then
			dropHatching(key)
		end
	end
end

local function resync()
	dirty = false
	lastResync = os.clock()
	syncCarried()
	syncHatching()
end

local function animateHatching(entry: Hatching, now: number, serverNow: number)
	local share = if entry.Duration > 0 then math.clamp((serverNow - entry.StartedAt) / entry.Duration, 0, 1) else 1
	local ready = share >= 1
	local root: CFrame
	if ready then
		local hop = math.abs(math.sin((now + entry.Seed) * TAU * INCUBATOR.ReadyHopHz)) * INCUBATOR.ReadyHopStuds
		root = entry.Base * CFrame.new(0, hop, 0)
	else
		local degrees = INCUBATOR.WobbleDeg[1] + (INCUBATOR.WobbleDeg[2] - INCUBATOR.WobbleDeg[1]) * share * share
		local hz = INCUBATOR.WobbleHz[1] + (INCUBATOR.WobbleHz[2] - INCUBATOR.WobbleHz[1]) * share
		local angle = math.rad(degrees) * math.sin((now + entry.Seed) * TAU * hz)
		root = entry.Base * CFrame.Angles(0, (now + entry.Seed) * 0.3, 0) * CFrame.Angles(angle, 0, angle * 0.5)
	end
	for index, offset in entry.Offsets do
		entry.Frames[index] = root * offset
	end
	workspace:BulkMoveTo(entry.Parts, entry.Frames, Enum.BulkMoveMode.FireCFrameChanged)

	entry.Ring:set(share)
	if ready ~= entry.Ready then
		entry.Ready = ready
		entry.Ring:setColor(if ready then INCUBATOR.Ring.ReadyColor else INCUBATOR.Ring.Color)
	end
	entry.Ring:setText(if ready then Text.Hatch.Ready else Format.clock(math.ceil(entry.Duration * (1 - share))))
end

local function render()
	if dirty or os.clock() - lastResync >= 1 then
		resync()
	end
	local now = os.clock()
	local serverNow = StateController.serverNow()
	for _, entry in hatching do
		animateHatching(entry, now, serverNow)
	end
	local runtime = workspace:FindFirstChild("Runtime")
	local nestEggs = runtime and runtime:FindFirstChild("Eggs")
	if nestEggs then
		spinShafts(nestEggs, now)
	end
	if container then
		spinShafts(container, now)
	end
	for _, entry in carried do
		for _, model in entry.Models do
			local hub = model:FindFirstChild(SHAFT_HUB, true)
			local root = model.PrimaryPart
			if hub and hub:IsA("BasePart") and root then
				local seconds = hub:GetAttribute("SpinSeconds")
				local turn = if type(seconds) == "number" and seconds > 0 then (now / seconds % 1) * TAU else 0
				hub.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, turn, 0)
			end
		end
	end
end

function EggRenderer.init()
	ClientTestBus.register("eggRigs", function()
		local carry = {}
		for key, entry in carried do
			carry[key] = { Look = entry.Look, Models = #entry.Models }
		end
		local incubating = {}
		for key, entry in hatching do
			incubating[key] = { Look = entry.Look, Parts = #entry.Parts, Ready = entry.Ready == true, Ring = entry.Ring:get() }
		end
		return { Carry = carry, Incubating = incubating }
	end)
end

function EggRenderer.start()
	local folder = Instance.new("Folder")
	folder.Name = "Hatching"
	folder.Parent = workspace
	container = folder
	local runtime = workspace:WaitForChild("Runtime")
	homesFolder = runtime:WaitForChild(HOMES_FOLDER)
	local homes = homesFolder :: Instance
	local function markDirty()
		dirty = true
	end
	table.insert(connections, homes.ChildAdded:Connect(markDirty))
	table.insert(connections, homes.ChildRemoved:Connect(markDirty))
	table.insert(connections, StateController.PublicChanged:Connect(function(_key: string, path: { string | number }?)
		if path == nil or #path == 0 or path[1] == "Carry" or path[1] == "Incubators" or path[1] == "Plot" then
			dirty = true
		end
	end))
	for _, player in Players:GetPlayers() do
		table.insert(connections, player.CharacterAdded:Connect(markDirty))
	end
	table.insert(connections, Players.PlayerAdded:Connect(function(player: Player)
		table.insert(connections, player.CharacterAdded:Connect(markDirty))
	end))
	table.insert(connections, RunService.RenderStepped:Connect(render))
	table.insert(connections, RunService.PreSimulation:Connect(holdArms))
end

function EggRenderer.stop()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	for key in carried do
		dropCarried(key)
	end
	for key in hatching do
		dropHatching(key)
	end
	if container then
		container:Destroy()
		container = nil
	end
end

return EggRenderer

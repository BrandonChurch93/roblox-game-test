--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local PetLook = require(Shared.PetLook)
local Budgets = require(Shared.Config.Budgets) :: any
local PetBuild = require(Shared.Config.PetBuild) :: any
local Pets = require(Shared.Config.Pets) :: any
local ClientTestBus = require(script.Parent.ClientTestBus)
local StateController = require(script.Parent.StateController)
local WorldFx = require(script.Parent.WorldFx)

local PetRenderer = {}

type Rig = {
	Key: string,
	Uid: string,
	Owner: string,
	Look: string,
	Model: Model,
	Parts: { BasePart },
	Offsets: { CFrame },
	Head: { number },
	HeadPivot: CFrame,
	Eyes: { { Part: BasePart, Size: Vector3 } },
	Shines: { BasePart },
	Point: Attachment,
	Base: CFrame,
	Seed: number,
	Hover: boolean,
	Rainbow: boolean,
	DayPet: boolean,
	Yaw: number,
	Pitch: number,
	HopStart: number?,
	HopReadyAt: number,
	WasNear: boolean,
	BlinkAt: number,
	BlinkUntil: number,
	NextTint: number,
	Frames: { CFrame },
}
type Want = { Key: string, Owner: string, Entry: any, Point: Attachment, Distance: number }

local MOTION = PetBuild.Motion
local TAU = 2 * math.pi
local HOMES_FOLDER = "Homes"
local SLOT_MODELS = { Pad = "interior", Stand = "showcase" }
local SLOT_KINDS = { interior = true, showcase = true }

local rigs: { [string]: Rig } = {}
local connections: { any } = {}
local homesFolder: Instance? = nil
local container: Folder? = nil
local dirty = true
local lastResync = 0
local rng = Random.new()

local function template(petId: string): Model?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local folder = assets and assets:FindFirstChild(PetBuild.Folder)
	local found = folder and folder:FindFirstChild(petId)
	return if found and found:IsA("Model") then found else nil
end

local function homeOf(plot: number): Model?
	local folder = homesFolder
	if not folder then
		return nil
	end
	local found = folder:FindFirstChild(string.format("Plot%02d", plot))
	return if found and found:IsA("Model") then found else nil
end

local function petPoints(home: Model): { [string]: Attachment }
	local points: { [string]: Attachment } = {}
	for _, item in home:GetDescendants() do
		local kind = SLOT_MODELS[item.Name]
		if kind and item:IsA("Model") then
			local slot = item:GetAttribute("Slot")
			local point = item:FindFirstChild("PetPoint", true)
			if type(slot) == "number" and point and point:IsA("Attachment") then
				points[`{kind}_{slot}`] = point
			end
		end
	end
	return points
end

local function streetFacing(home: Model, point: Attachment): CFrame
	local look = -home:GetPivot().LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 1e-3 then
		flat = Vector3.zAxis
	end
	local at = point.WorldPosition
	return CFrame.lookAt(at, at + flat.Unit)
end

local function headGroup(model: Model, parts: { BasePart }): ({ number }, CFrame)
	local rig = PetBuild.Rigs[model:GetAttribute("Rig") :: string]
	local headName = rig and rig.Head
	local head = headName and headName ~= "Body" and model:FindFirstChild(headName)
	if not head or not head:IsA("BasePart") then
		return {}, CFrame.identity
	end
	local pivot = model:GetPivot()
	local center = pivot:PointToObjectSpace(head.Position)
	local radius = math.max(head.Size.X, head.Size.Y, head.Size.Z) / 2
	local reach = radius * MOTION.HeadReachShare + MOTION.HeadReachPadStuds
	local floor = center.Y - head.Size.Y / 2 * MOTION.HeadBelowShare
	local list = {}
	for index, part in parts do
		local at = pivot:PointToObjectSpace(part.Position)
		if part == head or ((at - center).Magnitude <= reach and at.Y >= floor) then
			table.insert(list, index)
		end
	end
	return list, CFrame.new(center - Vector3.new(0, head.Size.Y / 2, 0))
end

local function destroy(key: string)
	local rig = rigs[key]
	if rig then
		rig.Model:Destroy()
		rigs[key] = nil
	end
end

local function build(want: Want): Rig?
	local entry = want.Entry
	local source = template(entry.Id)
	if not source then
		return nil
	end
	local model = source:Clone()
	PetLook.apply(model, entry.Finish, entry.Size)
	local home = want.Point:FindFirstAncestorWhichIsA("Model")
	while home and home.Parent ~= homesFolder do
		home = home:FindFirstAncestorWhichIsA("Model")
	end
	local base = if home then streetFacing(home, want.Point) else want.Point.WorldCFrame
	local pivot = model:GetPivot()
	local parts: { BasePart } = {}
	local offsets: { CFrame } = {}
	local eyes = {}
	local shines = {}
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			item.Anchored = true
			item.CanCollide = false
			item.CanQuery = false
			item.CanTouch = false
			table.insert(parts, item)
			table.insert(offsets, pivot:ToObjectSpace(item.CFrame))
			if item:GetAttribute("Role") == "Eye" and string.sub(item.Name, 1, 3) == "Eye" then
				table.insert(eyes, { Part = item, Size = item.Size })
			elseif item:GetAttribute("Role") == "Shine" then
				table.insert(shines, item)
			end
		end
	end
	local head, headPivot = headGroup(model, parts)
	model:PivotTo(base)
	model.Name = want.Key
	model:SetAttribute("Uid", entry.Uid)
	model:SetAttribute("Owner", want.Owner)
	model.Parent = container
	local now = os.clock()
	local row = Pets.ById[entry.Id]
	return {
		Key = want.Key,
		Uid = entry.Uid,
		Owner = want.Owner,
		Look = `{entry.Uid}|{entry.Id}|{entry.Finish}|{entry.Size}`,
		Model = model,
		Parts = parts,
		Offsets = offsets,
		Head = head,
		HeadPivot = headPivot,
		Eyes = eyes,
		Shines = shines,
		Point = want.Point,
		Base = base,
		Seed = rng:NextNumber(0, 100),
		Hover = model:GetAttribute("Hover") == true,
		Rainbow = entry.Finish == "Rainbow",
		DayPet = row ~= nil and row.Time == "day",
		Yaw = 0,
		Pitch = 0,
		HopStart = nil,
		HopReadyAt = 0,
		WasNear = false,
		BlinkAt = now + rng:NextNumber(MOTION.BlinkEverySeconds[1], MOTION.BlinkEverySeconds[2]),
		BlinkUntil = 0,
		NextTint = 0,
		Frames = table.create(#parts),
	}
end

local function cameraPosition(): Vector3
	local camera = workspace.CurrentCamera
	return if camera then camera.CFrame.Position else Vector3.zero
end

local function resync()
	dirty = false
	lastResync = os.clock()
	local from = cameraPosition()
	local wants: { Want } = {}
	for owner, entry in StateController.allPublic() do
		local plot = entry.Plot
		local slots = entry.Slots
		local home = type(plot) == "number" and homeOf(plot)
		if home and type(slots) == "table" then
			local points = petPoints(home)
			for slotKey, pet in slots do
				local kind = string.match(slotKey, "^(%a+)_")
				local point = points[slotKey]
				if kind and SLOT_KINDS[kind] and point and type(pet) == "table" and Pets.ById[pet.Id] then
					table.insert(wants, {
						Key = `{owner}_{slotKey}`,
						Owner = owner,
						Entry = pet,
						Point = point,
						Distance = (point.WorldPosition - from).Magnitude,
					})
				end
			end
		end
	end
	table.sort(wants, function(a, b)
		return a.Distance < b.Distance
	end)
	local keep: { [string]: boolean } = {}
	for index = 1, math.min(#wants, Budgets.PetsRenderedMax) do
		local want = wants[index]
		local entry = want.Entry
		local look = `{entry.Uid}|{entry.Id}|{entry.Finish}|{entry.Size}`
		local rig = rigs[want.Key]
		if rig and (rig.Look ~= look or rig.Point ~= want.Point or not rig.Point.Parent) then
			destroy(want.Key)
			rig = nil
		end
		if not rig then
			local built = build(want)
			if built then
				rigs[want.Key] = built
			end
		end
		keep[want.Key] = true
	end
	for key in rigs do
		if not keep[key] then
			destroy(key)
		end
	end
end

local function playerPoints(): { Vector3 }
	local list = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			table.insert(list, root.Position)
		end
	end
	return list
end

local function localRoot(): Vector3?
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.Position else nil
end

local function animate(rig: Rig, now: number, dt: number, points: { Vector3 }, mine: Vector3?, night: boolean)
	local asleep = night and rig.DayPet
	local phase = (now + rig.Seed) * TAU
	local lift = math.sin(phase * MOTION.BobHz) * MOTION.BobStuds * (if asleep then MOTION.SleepBobShare else 1)
	if rig.Hover then
		lift += MOTION.HoverLiftStuds + math.sin(phase * MOTION.HoverHz) * MOTION.HoverStuds
	end

	local base = rig.Base
	local position = base.Position
	if mine and rig.Owner == StateController.localKey() then
		local near = (mine - position).Magnitude <= MOTION.HopNearStuds
		if near and not rig.WasNear and now >= rig.HopReadyAt and not asleep then
			rig.HopStart = now
			rig.HopReadyAt = now + MOTION.HopCooldownSeconds
		end
		rig.WasNear = near
	end
	if rig.HopStart then
		local share = (now - rig.HopStart) / MOTION.HopSeconds
		if share >= 1 then
			rig.HopStart = nil
		else
			lift += 4 * MOTION.HopStuds * share * (1 - share)
		end
	end

	local wantYaw, wantPitch = 0, 0
	if asleep then
		wantPitch = -math.rad(MOTION.SleepDroopDeg)
	else
		local best: Vector3? = nil
		local bestDistance = MOTION.LookStuds
		for _, point in points do
			local distance = (point - position).Magnitude
			if distance < bestDistance then
				best, bestDistance = point, distance
			end
		end
		if best then
			local localTarget = base:PointToObjectSpace(best)
			local maxYaw = math.rad(MOTION.LookMaxDeg)
			wantYaw = math.clamp(math.atan2(-localTarget.X, -localTarget.Z), -maxYaw, maxYaw)
			local maxPitch = math.rad(MOTION.LookPitchMaxDeg)
			wantPitch = math.clamp(math.atan2(localTarget.Y, math.sqrt(localTarget.X ^ 2 + localTarget.Z ^ 2)), -maxPitch, maxPitch)
		end
	end
	local blend = 1 - math.exp(-MOTION.LookSharpness * dt)
	rig.Yaw += (wantYaw - rig.Yaw) * blend
	rig.Pitch += (wantPitch - rig.Pitch) * blend

	local root = base * CFrame.new(0, lift, 0)
	local frames = rig.Frames
	for index, offset in rig.Offsets do
		frames[index] = root * offset
	end
	if #rig.Head > 0 then
		local turn = rig.HeadPivot * CFrame.Angles(0, rig.Yaw, 0) * CFrame.Angles(rig.Pitch, 0, 0) * rig.HeadPivot:Inverse()
		for _, index in rig.Head do
			frames[index] = root * turn * rig.Offsets[index]
		end
	end
	workspace:BulkMoveTo(rig.Parts, frames, Enum.BulkMoveMode.FireCFrameChanged)

	local closed = asleep or now < rig.BlinkUntil
	if not asleep and now >= rig.BlinkAt then
		rig.BlinkUntil = now + MOTION.BlinkSeconds
		rig.BlinkAt = now + rng:NextNumber(MOTION.BlinkEverySeconds[1], MOTION.BlinkEverySeconds[2])
		closed = true
	end
	for _, eye in rig.Eyes do
		local size = if closed then Vector3.new(eye.Size.X, eye.Size.Y * MOTION.BlinkSquash, eye.Size.Z) else eye.Size
		if eye.Part.Size ~= size then
			eye.Part.Size = size
		end
	end
	for _, shine in rig.Shines do
		local transparency = if closed then 1 else 0
		if shine.Transparency ~= transparency then
			shine.Transparency = transparency
		end
	end

	if rig.Rainbow and now >= rig.NextTint then
		rig.NextTint = now + 1 / MOTION.RainbowStepHz
		PetLook.tint(rig.Model, now)
	end
end

local function render(dt: number)
	if dirty or os.clock() - lastResync >= MOTION.ResyncSeconds then
		resync()
	end
	local now = os.clock()
	local from = cameraPosition()
	local points = playerPoints()
	local mine = localRoot()
	local night = WorldFx.isNight()
	for _, rig in rigs do
		if (rig.Base.Position - from).Magnitude <= MOTION.AnimateStuds then
			animate(rig, now, dt, points, mine, night)
		end
	end
end

function PetRenderer.rigs(): { [string]: Rig }
	return rigs
end

function PetRenderer.init()
	ClientTestBus.register("petRigs", function()
		local list = {}
		for key, rig in rigs do
			local position = rig.Model:GetPivot().Position
			table.insert(list, {
				Key = key,
				Uid = rig.Uid,
				Look = rig.Look,
				Parts = #rig.Parts,
				Head = #rig.Head,
				Eyes = #rig.Eyes,
				At = { position.X, position.Y, position.Z },
			})
		end
		return list
	end)
end

function PetRenderer.start()
	local folder = Instance.new("Folder")
	folder.Name = "Pets"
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
		if path == nil or #path == 0 or path[1] == "Slots" or path[1] == "Plot" then
			dirty = true
		end
	end))
	table.insert(connections, RunService.RenderStepped:Connect(render))
end

function PetRenderer.stop()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	for key in rigs do
		destroy(key)
	end
	if container then
		container:Destroy()
		container = nil
	end
end

return PetRenderer

--!strict
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Net = require(Shared.Net)
local PlotFrame = require(Shared.PlotFrame)
local PersonBuild = require(Shared.Config.PersonBuild) :: any
local Showcase = require(Shared.Config.Showcase) :: any
local Text = require(Shared.Config.Text) :: any
local World = require(Shared.Config.World) :: any
local UI = script.Parent.Parent:WaitForChild("UI")
local Glyph = require(UI.Glyph)
local Make = require(UI.Make)
local Motion = require(UI.Motion)
local Theme = require(UI.Theme)
local ClientTestBus = require(script.Parent.ClientTestBus)
local StateController = require(script.Parent.StateController)

local ResidentRenderer = {}

type Joint = { Name: string, Rest: CFrame, Parent: string?, Pose: CFrame, World: CFrame }
type Sample = { Time: number, Position: Vector3, Yaw: number }
type Rig = {
	Plot: number,
	Name: string,
	Root: BasePart,
	Model: Model,
	Joints: { [string]: Joint },
	Order: { string },
	Parts: { BasePart },
	Offsets: { CFrame },
	PartJoints: { string },
	Props: { [string]: { { Part: BasePart, Alpha: number } } },
	ChairParts: { BasePart },
	ChairOffsets: { CFrame },
	ChairFrame: CFrame?,
	Samples: { Sample },
	Position: Vector3,
	Yaw: number,
	Speed: number,
	Phase: number,
	State: string,
	StateSince: number,
	Plate: BillboardGui,
	Connections: { RBXScriptConnection },
}
type Van = { Model: Model, Parts: { BasePart }, Offsets: { CFrame }, Start: number, Kind: string, Park: CFrame, Along: Vector3 }

local ROOT_TAG = "Resident"
local JOINT_PREFIX = "Joint_"
local SAMPLE_KEEP = 20
local TAU = 2 * math.pi
local MOTION = PersonBuild.Motion
local LIFE = Showcase.Life
local VAN = PersonBuild.Van
local CHAIR = "chair"
local CAN = "can"

local rigs: { [BasePart]: Rig } = {}
local byPlot: { [number]: Rig } = {}
local vans: { Van } = {}
local connections: { RBXScriptConnection } = {}
local container: Folder? = nil

local function rx(deg: number): CFrame
	return CFrame.Angles(math.rad(deg), 0, 0)
end

local function rz(deg: number): CFrame
	return CFrame.Angles(0, 0, math.rad(deg))
end

local function angleLerp(a: number, b: number, alpha: number): number
	local delta = (b - a + math.pi) % TAU - math.pi
	return a + delta * alpha
end

local function nameplate(adornee: BasePart, lift: number, name: string): BillboardGui
	local look = PersonBuild.Nameplate
	local height = look.NamePx + look.TagPx + look.GapPx + 2 * look.PadPx
	local board = Make.new("BillboardGui", {
		Name = "Nameplate",
		Adornee = adornee,
		Size = UDim2.fromOffset(look.WidthPx, height),
		SizeOffset = Vector2.new(0, 0.5),
		StudsOffsetWorldSpace = Vector3.new(0, lift, 0),
		MaxDistance = look.MaxDistanceStuds,
		LightInfluence = 0,
		ResetOnSpawn = false,
	}, adornee) :: BillboardGui
	local strip = Make.fill(look.Fill, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0, 1),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = look.FillTransparency,
	}, board)
	Make.corner(strip, "Full")
	Make.padding(strip, look.PadPx * 2, look.PadPx, look.PadPx * 2, look.PadPx)
	Make.list(strip, "V", look.GapPx, { HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center })
	Make.label(name, { Font = "Heading", Text = look.Name, On = look.Fill }, { TextSize = look.NamePx, LayoutOrder = 1 }, strip)
	local tag = Make.frame({ AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = 2 }, strip)
	Make.list(tag, "H", look.GapPx * 2, { HorizontalAlignment = Enum.HorizontalAlignment.Center })
	local glyph = Glyph.new(look.Glyph, look.GlyphPx, Theme.text(look.Tag, look.Fill))
	glyph.LayoutOrder = 1
	glyph.Parent = tag
	Make.label(Text.Showcase.Resident, { Font = "Body", Text = look.Tag, On = look.Fill }, { TextSize = look.TagPx, LayoutOrder = 2 }, tag)
	return board
end

local function showProp(rig: Rig, name: string, shown: boolean)
	for _, entry in rig.Props[name] or {} do
		entry.Part.Transparency = if shown then entry.Alpha else 1
	end
end

local function buildRig(root: BasePart): Rig?
	local name = root:GetAttribute("Name")
	local plot = root:GetAttribute("Plot")
	local lookId = type(name) == "string" and PersonBuild.ResidentLooks[name]
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local library = assets and assets:FindFirstChild(PersonBuild.Folder)
	local template = library and lookId and library:FindFirstChild(lookId)
	if not (template and template:IsA("Model") and type(plot) == "number") then
		return nil
	end
	local model = template:Clone()
	local templateRoot = model.PrimaryPart :: BasePart
	local joints: { [string]: Joint } = {}
	for _, item in templateRoot:GetChildren() do
		if item:IsA("Attachment") and string.sub(item.Name, 1, #JOINT_PREFIX) == JOINT_PREFIX then
			local jointName = string.sub(item.Name, #JOINT_PREFIX + 1)
			local parent = item:GetAttribute("Parent")
			joints[jointName] = {
				Name = jointName,
				Rest = CFrame.new(item.Position),
				Parent = if type(parent) == "string" then parent else nil,
				Pose = CFrame.identity,
				World = CFrame.identity,
			}
		end
	end
	local order: { string } = {}
	local placed: { [string]: boolean } = {}
	local function visit(jointName: string)
		if placed[jointName] then
			return
		end
		local joint = joints[jointName]
		if joint.Parent and joints[joint.Parent] then
			visit(joint.Parent)
		end
		placed[jointName] = true
		table.insert(order, jointName)
	end
	for jointName in joints do
		visit(jointName)
	end

	local parts: { BasePart } = {}
	local offsets: { CFrame } = {}
	local partJoints: { string } = {}
	local props: { [string]: { { Part: BasePart, Alpha: number } } } = {}
	local chairParts: { BasePart } = {}
	local chairOffsets: { CFrame } = {}
	local head: BasePart? = nil
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") and item ~= templateRoot then
			local jointName = item:GetAttribute("Joint")
			local joint = type(jointName) == "string" and joints[jointName]
			local prop = item:GetAttribute("Prop")
			if type(prop) == "string" then
				local list = props[prop] or {}
				table.insert(list, { Part = item, Alpha = item.Transparency })
				props[prop] = list
			end
			if prop == CHAIR then
				table.insert(chairParts, item)
				table.insert(chairOffsets, item.CFrame)
			elseif joint then
				table.insert(parts, item)
				table.insert(offsets, joint.Rest:Inverse() * item.CFrame)
				table.insert(partJoints, jointName :: string)
				if jointName == "Head" and (not head or item.Size.Magnitude > (head :: BasePart).Size.Magnitude) then
					head = item
				end
			end
		end
	end
	templateRoot:Destroy()
	model.Name = root.Name
	model.Parent = container

	local height = model:GetAttribute("Height")
	local headPart = head or (parts[1] :: BasePart)
	local lift = (if type(height) == "number" then height else 0) - headPart.Position.Y + PersonBuild.Nameplate.LiftStuds
	local rig: Rig = {
		Plot = plot,
		Name = name :: string,
		Root = root,
		Model = model,
		Joints = joints,
		Order = order,
		Parts = parts,
		Offsets = offsets,
		PartJoints = partJoints,
		Props = props,
		ChairParts = chairParts,
		ChairOffsets = chairOffsets,
		ChairFrame = nil,
		Samples = {},
		Position = root.Position,
		Yaw = select(2, root.CFrame:ToEulerAnglesYXZ()),
		Speed = 0,
		Phase = 0,
		State = tostring(root:GetAttribute("State") or "porch"),
		StateSince = os.clock(),
		Plate = nameplate(headPart, lift, name :: string),
		Connections = {},
	}
	showProp(rig, CHAIR, false)
	showProp(rig, CAN, rig.State == "water")
	table.insert(rig.Connections, root:GetAttributeChangedSignal("State"):Connect(function()
		local state = tostring(root:GetAttribute("State"))
		if state ~= rig.State then
			rig.State = state
			rig.StateSince = os.clock()
			showProp(rig, CAN, state == "water")
		end
	end))
	return rig
end

local function sampleAt(rig: Rig, time: number): (Vector3?, number?)
	local samples = rig.Samples
	local count = #samples
	if count == 0 then
		return nil
	end
	if time <= samples[1].Time then
		return samples[1].Position, samples[1].Yaw
	end
	for index = 2, count do
		local after = samples[index]
		if after.Time >= time then
			local before = samples[index - 1]
			local span = after.Time - before.Time
			local alpha = if span > 0 then (time - before.Time) / span else 1
			return before.Position:Lerp(after.Position, alpha), angleLerp(before.Yaw, after.Yaw, alpha)
		end
	end
	local last = samples[count]
	return last.Position, last.Yaw
end

local function walkPose(rig: Rig, out: { [string]: CFrame }, dt: number, running: boolean)
	local gait = if running then MOTION.Run else MOTION.Walk
	local share = math.clamp(rig.Speed / gait.PerSpeed, 0.4, 1.4)
	rig.Phase = (rig.Phase + dt * TAU * gait.StepHz * share) % TAU
	local swing = math.sin(rig.Phase)
	out.Hips = CFrame.new(0, math.abs(swing) * gait.BobStuds, 0)
	out.Torso = if running then rx(-MOTION.Run.LeanDeg) else CFrame.identity
	out.LegL = rx(swing * gait.LegSwingDeg)
	out.LegR = rx(-swing * gait.LegSwingDeg)
	out.ArmL = rx(-swing * gait.ArmSwingDeg)
	out.ArmR = rx(swing * gait.ArmSwingDeg)
end

local function poses(rig: Rig, now: number, dt: number): { [string]: CFrame }
	local out: { [string]: CFrame } = {}
	local state = rig.State
	local since = now - rig.StateSince
	local moving = rig.Speed > 0.5
	local reduced = Motion.isReduced()
	if state == "chase" then
		walkPose(rig, out, dt, true)
		local reach = MOTION.Chase.ReachDeg
		local swing = math.sin(rig.Phase) * MOTION.Run.ArmSwingDeg * 0.3
		out.ArmL = rx(reach + swing)
		out.ArmR = rx(reach - swing)
		return out
	end
	if moving then
		walkPose(rig, out, dt, rig.Speed >= MOTION.RunFromSpeed)
		return out
	end
	local idle = MOTION.Idle
	out.Hips = CFrame.new(0, (math.sin(now * TAU * idle.BreatheHz) * 0.5 + 0.5) * idle.BreatheStuds, 0)
	out.Head = CFrame.Angles(0, math.rad(math.sin(now * TAU * idle.HeadSwayHz) * idle.HeadSwayDeg), 0)
	out.ArmL = rz(-idle.ArmOutDeg)
	out.ArmR = rz(idle.ArmOutDeg)
	if state == "porch" and rig.ChairFrame then
		local sit = MOTION.Sit
		local rock = if reduced then 0 else math.sin(now * TAU * sit.RockHz) * sit.RockDeg
		out.Hips = CFrame.new(0, -sit.DropStuds, sit.BackStuds) * rx(rock)
		out.LegL = rx(sit.LegDeg)
		out.LegR = rx(sit.LegDeg)
		out.ArmL = rx(sit.ArmDeg)
		out.ArmR = rx(sit.ArmDeg)
	elseif state == "wave" then
		local wave = MOTION.Wave
		local beat = if reduced then 0 else math.sin(since * TAU * wave.WaveHz) * wave.WaveDeg
		out.ArmR = rz(wave.ArmUpDeg + beat)
		out.Head = rz(-wave.HeadTiltDeg)
	elseif state == "water" then
		local water = MOTION.Water
		local pour = (math.sin(since * TAU * water.PourHz) * 0.5 + 0.5) * water.PourDeg
		out.Torso = rx(-water.LeanDeg)
		out.ArmR = rx(water.ArmForwardDeg + pour)
		out.Head = rx(-water.HeadDownDeg)
	elseif state == "honk" then
		local honk = MOTION.Honk
		local share = math.clamp(since / LIFE.HonkSeconds, 0, 1)
		local fade = 1 - share
		local hop = math.sin(math.clamp(since / (LIFE.HonkSeconds * 0.25), 0, 1) * math.pi) * honk.HopStuds
		local shake = if reduced then 0 else math.sin(since * TAU * honk.ShakeHz) * honk.ShakeDeg * fade
		out.Hips = CFrame.new(0, hop, 0)
		out.ArmL = rz(-honk.ArmsUpDeg * fade)
		out.ArmR = rz(honk.ArmsUpDeg * fade)
		out.Head = rx(honk.HeadBackDeg * fade) * CFrame.Angles(0, math.rad(shake), 0)
	elseif state == "catch" then
		local catch = MOTION.Catch
		local hop = if reduced then 0 else math.abs(math.sin(since * math.pi * catch.HopHz)) * catch.HopStuds
		out.Hips = CFrame.new(0, hop, 0)
		out.ArmL = rz(-catch.ArmsUpDeg)
		out.ArmR = rz(catch.ArmsUpDeg)
	end
	return out
end

local function render(rig: Rig, dt: number)
	local now = os.clock()
	local position, yaw = sampleAt(rig, StateController.serverNow() - PersonBuild.InterpSeconds)
	if not position then
		position = rig.Root.Position
		local _, rootYaw = rig.Root.CFrame:ToEulerAnglesYXZ()
		yaw = rootYaw
	end
	local target = position :: Vector3
	local moved = Vector3.new(target.X - rig.Position.X, 0, target.Z - rig.Position.Z).Magnitude
	local instant = if dt > 0 then moved / dt else 0
	rig.Speed += (instant - rig.Speed) * (1 - math.exp(-dt * PersonBuild.SpeedSharpness))
	rig.Position = target
	rig.Yaw = yaw :: number
	local base = CFrame.new(rig.Position) * CFrame.Angles(0, rig.Yaw, 0)

	-- The chair stays where they last sat: it is their porch furniture, not something they carry.
	if rig.State == "porch" and rig.Speed < 0.5 and not rig.ChairFrame then
		rig.ChairFrame = base
		local frames = table.create(#rig.ChairParts)
		for index in rig.ChairParts do
			frames[index] = base * rig.ChairOffsets[index]
		end
		workspace:BulkMoveTo(rig.ChairParts, frames, Enum.BulkMoveMode.FireCFrameChanged)
		showProp(rig, CHAIR, true)
	end

	local alpha = 1 - math.exp(-dt * PersonBuild.PoseSharpness)
	local wanted = poses(rig, now, dt)
	for _, name in rig.Order do
		local joint = rig.Joints[name]
		joint.Pose = joint.Pose:Lerp(wanted[name] or CFrame.identity, alpha)
		local parent = joint.Parent and rig.Joints[joint.Parent]
		if parent then
			joint.World = parent.World * parent.Rest:Inverse() * joint.Rest * joint.Pose
		else
			joint.World = base * joint.Rest * joint.Pose
		end
	end
	local frames = table.create(#rig.Parts)
	for index in rig.Parts do
		frames[index] = rig.Joints[rig.PartJoints[index]].World * rig.Offsets[index]
	end
	workspace:BulkMoveTo(rig.Parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

local function add(root: Instance)
	if not root:IsA("BasePart") or rigs[root] then
		return
	end
	local rig = buildRig(root)
	if rig then
		rigs[root] = rig
		byPlot[rig.Plot] = rig
	end
end

local function remove(root: Instance)
	local rig = rigs[root :: BasePart]
	if not rig then
		return
	end
	for _, connection in rig.Connections do
		connection:Disconnect()
	end
	rig.Model:Destroy()
	rig.Plate:Destroy()
	rigs[root :: BasePart] = nil
	if byPlot[rig.Plot] == rig then
		byPlot[rig.Plot] = nil
	end
end

local function onSync(serverTime: number, rows: { { any } })
	for _, row in rows do
		local rig = byPlot[row[1]]
		if rig then
			local samples = rig.Samples
			table.insert(samples, { Time = serverTime, Position = Vector3.new(row[2], row[3], row[4]), Yaw = row[5] })
			while #samples > SAMPLE_KEEP do
				table.remove(samples, 1)
			end
		end
	end
end

local function vanPart(model: Model, size: { number }, at: Vector3, color: string, shape: Enum.PartType?): BasePart
	local part = Instance.new("Part")
	part.Size = Vector3.new(size[1], size[2], size[3])
	part.CFrame = CFrame.new(at)
	part.Color = Color3.fromHex(color)
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	if shape then
		part.Shape = shape
	end
	part.Parent = model
	return part
end

local function groundY(x: number, z: number): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { container :: Instance }
	local hit = workspace:Raycast(Vector3.new(x, World.GroundY + LIFE.ProbeStuds, z), Vector3.new(0, -2 * LIFE.ProbeStuds, 0), params)
	return if hit then hit.Position.Y else World.GroundY
end

local function movingVan(plot: number, kind: string)
	local row = World.Plots[plot]
	if not row or not container then
		return
	end
	local frame = PlotFrame.cframe(row, World.GroundY)
	local along = frame.RightVector
	local spot = frame.Position - frame.LookVector * VAN.RoadOffsetStuds
	local at = Vector3.new(spot.X, groundY(spot.X, spot.Z), spot.Z)
	local park = CFrame.lookAt(at, at + Vector3.new(along.X, 0, along.Z))
	local model = Instance.new("Model")
	model.Name = `MovingVan{plot}`
	local ride = VAN.RideStuds
	local body = VAN.Body.Size
	local cab = VAN.Cab.Size
	local bodyZ = cab[3] / 2
	local cabZ = bodyZ - body[3] / 2 - cab[3] / 2
	local parts: { BasePart } = {}
	local function add(part: BasePart)
		table.insert(parts, part)
	end
	add(vanPart(model, body, Vector3.new(0, ride + body[2] / 2, bodyZ), VAN.Body.Color))
	add(vanPart(model, VAN.Stripe.Size, Vector3.new(0, ride + body[2] * 0.35, bodyZ), VAN.Stripe.Color))
	add(vanPart(model, cab, Vector3.new(0, ride + cab[2] / 2, cabZ), VAN.Cab.Color))
	add(vanPart(model, VAN.Window.Size, Vector3.new(0, ride + cab[2] * 0.7, cabZ - cab[3] / 2 - VAN.Window.Size[3] / 2), VAN.Window.Color))
	local wheel = VAN.Wheel
	local frontZ = cabZ - cab[3] / 2 + wheel.InsetStuds + wheel.DiameterStuds / 2
	local backZ = bodyZ + body[3] / 2 - wheel.InsetStuds - wheel.DiameterStuds / 2
	local wheelX = body[1] / 2 - wheel.WidthStuds / 2 + 0.1
	for _, z in { frontZ, backZ } do
		for _, side in { -1, 1 } do
			add(vanPart(model, { wheel.WidthStuds, wheel.DiameterStuds, wheel.DiameterStuds }, Vector3.new(side * wheelX, wheel.DiameterStuds / 2, z), wheel.Color, Enum.PartType.Cylinder))
		end
	end
	local offsets: { CFrame } = {}
	for index, part in parts do
		offsets[index] = part.CFrame
	end
	model.Parent = container
	table.insert(vans, { Model = model, Parts = parts, Offsets = offsets, Start = os.clock(), Kind = kind, Park = park, Along = along })
end

local function stepVans()
	local now = os.clock()
	for index = #vans, 1, -1 do
		local van = vans[index]
		local share = (now - van.Start) / LIFE.VanSeconds
		if share >= 1 then
			van.Model:Destroy()
			table.remove(vans, index)
		else
			local drive = 0
			if van.Kind == "out" and share > VAN.ParkShare then
				local t = (share - VAN.ParkShare) / (1 - VAN.ParkShare)
				drive = t * t * VAN.DriveStuds
			elseif van.Kind == "in" and share < 1 - VAN.ParkShare then
				local t = 1 - share / (1 - VAN.ParkShare)
				drive = -t * t * VAN.DriveStuds
			end
			local frame = van.Park + van.Along * drive
			local frames = table.create(#van.Parts)
			for at in van.Parts do
				frames[at] = frame * van.Offsets[at]
			end
			workspace:BulkMoveTo(van.Parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end
end

function ResidentRenderer.rig(plot: number): Model?
	local rig = byPlot[plot]
	return if rig then rig.Model else nil
end

function ResidentRenderer.init()
	ClientTestBus.register("residentRigs", function()
		local list = {}
		for _, rig in rigs do
			table.insert(list, {
				Plot = rig.Plot,
				Name = rig.Name,
				State = rig.State,
				Parts = #rig.Parts,
				Joints = #rig.Order,
				Samples = #rig.Samples,
				Speed = rig.Speed,
				Chair = rig.ChairFrame ~= nil,
				Plate = rig.Plate.Enabled,
			})
		end
		table.sort(list, function(a, b)
			return a.Plot < b.Plot
		end)
		return list
	end)
	ClientTestBus.register("residentPose", function(arguments: ClientTestBus.Arguments)
		local rig = byPlot[arguments.Plot]
		if not rig then
			error("no resident rig on plot " .. tostring(arguments.Plot), 0)
		end
		rig.State = arguments.State or rig.State
		rig.StateSince = os.clock()
		showProp(rig, CAN, rig.State == "water")
		return rig.State
	end)
	ClientTestBus.register("movingVan", function(arguments: ClientTestBus.Arguments)
		movingVan(arguments.Plot, arguments.Kind or "out")
		return #vans
	end)
end

function ResidentRenderer.start()
	local folder = Instance.new("Folder")
	folder.Name = "ResidentFigures"
	folder.Parent = workspace
	container = folder
	table.insert(connections, CollectionService:GetInstanceAddedSignal(ROOT_TAG):Connect(add))
	table.insert(connections, CollectionService:GetInstanceRemovedSignal(ROOT_TAG):Connect(remove))
	for _, root in CollectionService:GetTagged(ROOT_TAG) do
		add(root)
	end
	table.insert(connections, Net.listen("ResidentSync", onSync))
	table.insert(connections, Net.listen("MovingVan", function(plot: number, kind: string)
		movingVan(plot, kind)
	end))
	table.insert(connections, RunService.RenderStepped:Connect(function(dt: number)
		for _, rig in rigs do
			render(rig, dt)
		end
		if #vans > 0 then
			stepVans()
		end
	end))
end

function ResidentRenderer.stop()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	for root in rigs do
		remove(root)
	end
end

return ResidentRenderer

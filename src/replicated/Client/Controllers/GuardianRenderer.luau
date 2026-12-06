--!strict
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Net = require(Shared.Net)
local Audio = require(Shared.Config.Audio) :: any
local Districts = require(Shared.Config.Districts) :: any
local GuardianBuild = require(Shared.Config.GuardianBuild) :: any
local UI = script.Parent.Parent:WaitForChild("UI")
local Glyph = require(UI.Glyph)
local Make = require(UI.Make)
local Theme = require(UI.Theme)
local ClientTestBus = require(script.Parent.ClientTestBus)
local StateController = require(script.Parent.StateController)

local GuardianRenderer = {}

type Joint = { Name: string, Rest: CFrame, Parent: string?, Pose: CFrame, World: CFrame }
type Sample = { Time: number, Position: Vector3, Yaw: number }
type Rig = {
	Id: string,
	Root: BasePart,
	Model: Model,
	Spec: any,
	RunSpeed: number,
	Joints: { [string]: Joint },
	Order: { string },
	Parts: { BasePart },
	Offsets: { CFrame },
	PartJoints: { string },
	Samples: { Sample },
	Position: Vector3,
	Yaw: number,
	Speed: number,
	Phase: number,
	State: string,
	StateSince: number,
	HonkUntil: number,
	Height: number,
	Mark: BillboardGui,
	MarkGlyph: Frame,
	MarkRole: string,
	Flash: BasePart,
	Call: Sound?,
	Connections: { RBXScriptConnection },
}

local ROOT_TAG = "Guardian"
local JOINT_PREFIX = "Joint_"
local SAMPLE_KEEP = 20
local TAU = 2 * math.pi

local rigs: { [BasePart]: Rig } = {}
local byId: { [string]: Rig } = {}
local connections: { RBXScriptConnection } = {}

local function rx(deg: number): CFrame
	return CFrame.Angles(math.rad(deg), 0, 0)
end

local function ry(deg: number): CFrame
	return CFrame.Angles(0, math.rad(deg), 0)
end

local function rz(deg: number): CFrame
	return CFrame.Angles(0, 0, math.rad(deg))
end

local function effectsVolume(): number
	local setting = StateController.get({ "Settings", "Effects" })
	return Audio.Volume.Effects * (if type(setting) == "number" then setting else 1)
end

local function sound(key: string, parent: Instance, maxDistance: number?): Sound?
	local track = Audio.Tracks[key]
	if not track then
		return nil
	end
	local made = Instance.new("Sound")
	made.Name = key
	made.SoundId = "rbxassetid://" .. track.AssetId
	made.Volume = (track.Volume or 1) * effectsVolume()
	made.PlaybackSpeed = track.Speed or 1
	if maxDistance then
		made.RollOffMaxDistance = maxDistance
	end
	made.Parent = parent
	return made
end

local function angleLerp(a: number, b: number, alpha: number): number
	local delta = (b - a + math.pi) % TAU - math.pi
	return a + delta * alpha
end

local function buildRig(root: BasePart): Rig?
	local kind = root:GetAttribute("Kind")
	local district = root:GetAttribute("District")
	local spec = type(kind) == "string" and GuardianBuild.Guardians[kind]
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local library = assets and assets:FindFirstChild(GuardianBuild.Folder)
	local template = library and type(kind) == "string" and library:FindFirstChild(kind)
	if not (spec and template and template:IsA("Model")) then
		return nil
	end
	local model = template:Clone()
	local templateRoot = model.PrimaryPart :: BasePart
	local joints: { [string]: Joint } = {}
	for _, item in templateRoot:GetChildren() do
		if item:IsA("Attachment") and string.sub(item.Name, 1, #JOINT_PREFIX) == JOINT_PREFIX then
			local name = string.sub(item.Name, #JOINT_PREFIX + 1)
			local parent = item:GetAttribute("Parent")
			joints[name] = {
				Name = name,
				Rest = CFrame.new(item.Position),
				Parent = if type(parent) == "string" then parent else nil,
				Pose = CFrame.identity,
				World = CFrame.identity,
			}
		end
	end
	local order: { string } = {}
	local placed: { [string]: boolean } = {}
	local function visit(name: string)
		if placed[name] then
			return
		end
		local joint = joints[name]
		if joint.Parent and joints[joint.Parent] then
			visit(joint.Parent)
		end
		placed[name] = true
		table.insert(order, name)
	end
	for name in joints do
		visit(name)
	end

	local parts: { BasePart } = {}
	local offsets: { CFrame } = {}
	local partJoints: { string } = {}
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") and item ~= templateRoot then
			local name = item:GetAttribute("Joint")
			local joint = type(name) == "string" and joints[name]
			if joint then
				table.insert(parts, item)
				table.insert(offsets, joint.Rest:Inverse() * item.CFrame)
				table.insert(partJoints, name :: string)
			end
		end
	end
	templateRoot:Destroy()
	model.Parent = root

	local height = model:GetAttribute("Height")
	local mark = Make.new("BillboardGui", {
		Name = "AlertMark",
		Size = UDim2.fromOffset(GuardianBuild.Mark.SizePx + 2 * GuardianBuild.Mark.PadPx, GuardianBuild.Mark.SizePx + 2 * GuardianBuild.Mark.PadPx),
		StudsOffsetWorldSpace = Vector3.new(0, (if type(height) == "number" then height else 0) + GuardianBuild.Mark.LiftStuds, 0),
		MaxDistance = GuardianBuild.Mark.MaxDistanceStuds,
		LightInfluence = 0,
		Enabled = false,
		ResetOnSpawn = false,
	}, root) :: BillboardGui
	local backing = Make.fill(GuardianBuild.Mark.Backing, { Size = UDim2.fromScale(1, 1) }, mark)
	Make.corner(backing, "Full")
	local glyph = Glyph.new(GuardianBuild.Mark.Glyph, GuardianBuild.Mark.SizePx, Theme.color(GuardianBuild.Mark.AlertColor))
	glyph.AnchorPoint = Vector2.new(0.5, 0.5)
	glyph.Position = UDim2.fromScale(0.5, 0.5)
	glyph.Parent = backing

	local flashConfig = GuardianBuild.Flash
	local flash = Instance.new("Part")
	flash.Name = "LungeFlash"
	flash.Shape = Enum.PartType.Cylinder
	flash.Size = Vector3.new(0.1, flashConfig.DiameterStuds, flashConfig.DiameterStuds)
	flash.Color = Color3.fromHex(flashConfig.ColorHex)
	flash.Material = Enum.Material.Neon
	flash.Anchored = true
	flash.CanCollide = false
	flash.CanQuery = false
	flash.CanTouch = false
	flash.CastShadow = false
	flash.Transparency = 1
	flash.Parent = model

	local rig: Rig = {
		Id = root.Name,
		Root = root,
		Model = model,
		Spec = spec,
		RunSpeed = if type(district) == "string" and Districts.ById[district] then Districts.ById[district].GuardianSpeed else 1,
		Joints = joints,
		Order = order,
		Parts = parts,
		Offsets = offsets,
		PartJoints = partJoints,
		Samples = {},
		Position = root.Position,
		Yaw = select(2, root.CFrame:ToEulerAnglesYXZ()),
		Speed = 0,
		Phase = 0,
		State = tostring(root:GetAttribute("State") or "idle"),
		StateSince = os.clock(),
		HonkUntil = 0,
		Height = if type(height) == "number" then height else 0,
		Mark = mark,
		MarkGlyph = glyph,
		MarkRole = GuardianBuild.Mark.AlertColor,
		Flash = flash,
		Call = sound(spec.Call, root, GuardianBuild.CallMaxDistanceStuds),
		Connections = {},
	}
	table.insert(rig.Connections, root:GetAttributeChangedSignal("State"):Connect(function()
		local state = tostring(root:GetAttribute("State"))
		if state == rig.State then
			return
		end
		rig.State = state
		rig.StateSince = os.clock()
		if state == "chase" or state == "celebrate" then
			rig.HonkUntil = os.clock() + spec.Motion.HonkSeconds
			local call = rig.Call
			if call then
				call.Volume = (Audio.Tracks[spec.Call].Volume or 1) * effectsVolume()
				call:Play()
			end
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

local function poses(rig: Rig, now: number, dt: number): { [string]: CFrame }
	local motion = rig.Spec.Motion
	local state = rig.State
	local share = math.clamp(rig.Speed / rig.RunSpeed, 0, 1)
	local running = state == "chase" or state == "lunge" or share >= motion.RunSpeedShare
	local gait = if running then motion.Run else motion.Walk
	local hz = if share < 0.05 then motion.Idle.StepHz else gait.StepHz * math.max(share, 0.4)
	rig.Phase = (rig.Phase + dt * TAU * hz) % TAU
	local swing = math.sin(rig.Phase)
	local moving = share >= 0.05
	local out: { [string]: CFrame } = {}

	local bob = if moving then math.abs(swing) * gait.BobStuds else (math.sin(now * TAU * motion.Idle.StepHz) * 0.5 + 0.5) * motion.Idle.BobStuds
	local roll = if moving then swing * gait.WaddleDeg else 0
	local lean = if running then motion.Run.LeanDeg else 0
	local legSwing = if moving then swing * gait.LegSwingDeg else 0
	local neck = rx(0)
	local head = rx(0)
	local wingOut = 0
	local flap = 0
	local lift = 0

	if state == "idle" or state == "return" then
		neck = ry(math.sin(now * 0.7) * motion.Idle.NeckSwayDeg)
		head = rz(math.sin(now * 0.9 + 1) * motion.Idle.HeadTiltDeg)
	elseif state == "alert" then
		neck = rx(motion.Alert.NeckUpDeg)
		head = rx(motion.Alert.HeadUpDeg)
		wingOut = motion.Alert.WingOutDeg
	elseif state == "chase" or state == "lunge" then
		neck = rx(motion.Run.NeckForwardDeg)
		head = rx(motion.Run.HeadUpDeg)
		wingOut = motion.Run.WingOutDeg
		flap = math.sin(rig.Phase * 2) * motion.Run.WingFlapDeg
	elseif state == "windup" then
		lift = -motion.Windup.CrouchStuds
		neck = rx(motion.Windup.NeckBackDeg)
		wingOut = motion.Windup.WingOutDeg
	elseif state == "celebrate" then
		local c = motion.Celebrate
		lift = math.abs(math.sin((now - rig.StateSince) * math.pi * c.HopHz)) * c.HopStuds
		wingOut = c.WingOutDeg
		flap = math.sin(now * TAU * c.FlapHz) * c.WingFlapDeg
		neck = rx(motion.Alert.NeckUpDeg)
		head = rx(-motion.Alert.HeadUpDeg * 2)
	end

	out.Body = CFrame.new(0, bob + lift, 0) * rx(lean) * rz(roll)
	out.Neck = neck
	out.Head = head
	out.WingL = rz(-(wingOut + flap))
	out.WingR = rz(wingOut + flap)
	out.LegL = CFrame.new(0, lift, 0) * rx(legSwing)
	out.LegR = CFrame.new(0, lift, 0) * rx(-legSwing)
	out.Tail = ry(swing * 6)
	local honk = now < rig.HonkUntil
	out.Jaw = rx(if honk then -motion.JawOpenDeg * math.abs(math.sin((rig.HonkUntil - now) * TAU * 2)) else 0)
	return out
end

local function render(rig: Rig, dt: number)
	local now = os.clock()
	local position, yaw = sampleAt(rig, StateController.serverNow() - GuardianBuild.InterpSeconds)
	if not position then
		position = rig.Root.Position
		local _, rootYaw = rig.Root.CFrame:ToEulerAnglesYXZ()
		yaw = rootYaw
	end
	local target = position :: Vector3
	local moved = Vector3.new(target.X - rig.Position.X, 0, target.Z - rig.Position.Z).Magnitude
	local instant = if dt > 0 then moved / dt else 0
	rig.Speed += (instant - rig.Speed) * (1 - math.exp(-dt * GuardianBuild.SpeedSharpness))
	rig.Position = target
	rig.Yaw = yaw :: number

	local base = CFrame.new(rig.Position) * CFrame.Angles(0, rig.Yaw, 0)
	local wanted = poses(rig, now, dt)
	local alpha = 1 - math.exp(-dt * GuardianBuild.PoseSharpness)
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
	for index, part in rig.Parts do
		frames[index] = rig.Joints[rig.PartJoints[index]].World * rig.Offsets[index]
	end
	workspace:BulkMoveTo(rig.Parts, frames, Enum.BulkMoveMode.FireCFrameChanged)

	local state = rig.State
	local marked = state == "alert" or state == "chase" or state == "windup" or state == "lunge"
	rig.Mark.Enabled = marked
	if marked then
		local role = if state == "alert" then GuardianBuild.Mark.AlertColor else GuardianBuild.Mark.ChaseColor
		if role ~= rig.MarkRole then
			rig.MarkRole = role
			Glyph.recolor(rig.MarkGlyph, Theme.color(role))
		end
	end
	local flashConfig = GuardianBuild.Flash
	if state == "windup" then
		local pulse = math.sin((now - rig.StateSince) * TAU * flashConfig.PulseHz) * 0.5 + 0.5
		rig.Flash.Transparency = flashConfig.Transparency[1] + (flashConfig.Transparency[2] - flashConfig.Transparency[1]) * pulse
		rig.Flash.CFrame = base * CFrame.new(0, 0.05, -flashConfig.AheadStuds) * CFrame.Angles(0, 0, math.pi / 2)
	else
		rig.Flash.Transparency = 1
	end
end

local function add(root: Instance)
	if not root:IsA("BasePart") or rigs[root] then
		return
	end
	local rig = buildRig(root)
	if rig then
		rigs[root] = rig
		byId[rig.Id] = rig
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
	rig.Mark:Destroy()
	if rig.Call then
		rig.Call:Destroy()
	end
	rigs[root :: BasePart] = nil
	byId[rig.Id] = nil
end

local function onSync(serverTime: number, rows: { { any } })
	for _, row in rows do
		local rig = byId[row[1]]
		if rig then
			local samples = rig.Samples
			table.insert(samples, { Time = serverTime, Position = Vector3.new(row[2], row[3], row[4]), Yaw = row[5] })
			while #samples > SAMPLE_KEEP do
				table.remove(samples, 1)
			end
		end
	end
end

local function flop(from: Vector3, seconds: number)
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local config = GuardianBuild.Flop
	local bonk = sound("bonk", SoundService)
	if bonk then
		bonk.Ended:Once(function()
			bonk:Destroy()
		end)
		bonk:Play()
	end
	if not (humanoid and root) then
		return
	end
	local away = Vector3.new(root.Position.X - from.X, 0, root.Position.Z - from.Z)
	away = if away.Magnitude > 1e-3 then away.Unit else -root.CFrame.LookVector
	humanoid.PlatformStand = true
	root.AssemblyLinearVelocity = away * config.AwaySpeed + Vector3.new(0, config.UpSpeed, 0)
	root.AssemblyAngularVelocity = away:Cross(Vector3.yAxis) * -config.SpinSpeed
	task.delay(seconds, function()
		if humanoid.Parent then
			humanoid.PlatformStand = false
			humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
		end
	end)
end

function GuardianRenderer.init()
	ClientTestBus.register("guardianRigs", function()
		local list = {}
		for _, rig in rigs do
			table.insert(list, { Id = rig.Id, State = rig.State, Parts = #rig.Parts, Joints = #rig.Order, Samples = #rig.Samples, Speed = rig.Speed, Mark = rig.Mark.Enabled })
		end
		return list
	end)
	ClientTestBus.register("guardianPose", function(arguments: ClientTestBus.Arguments)
		local rig = byId[arguments.Id]
		if not rig then
			error("no guardian rig " .. tostring(arguments.Id), 0)
		end
		rig.State = arguments.State or rig.State
		rig.StateSince = os.clock()
		if arguments.Honk then
			rig.HonkUntil = os.clock() + rig.Spec.Motion.HonkSeconds
		end
		return rig.State
	end)
end

function GuardianRenderer.start()
	table.insert(connections, CollectionService:GetInstanceAddedSignal(ROOT_TAG):Connect(add))
	table.insert(connections, CollectionService:GetInstanceRemovedSignal(ROOT_TAG):Connect(remove))
	for _, root in CollectionService:GetTagged(ROOT_TAG) do
		add(root)
	end
	table.insert(connections, Net.listen("GuardianSync", onSync))
	table.insert(connections, Net.listen("Bonked", flop))
	table.insert(connections, RunService.RenderStepped:Connect(function(dt: number)
		for _, rig in rigs do
			render(rig, dt)
		end
	end))
end

return GuardianRenderer

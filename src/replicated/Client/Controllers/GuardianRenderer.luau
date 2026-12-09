--!strict
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Net = require(Shared.Net)
local Audio = require(Shared.Config.Audio) :: any
local Districts = require(Shared.Config.Districts) :: any
local GuardianBuild = require(Shared.Config.GuardianBuild) :: any
local GuardianSpecs = require(Shared.GuardianSpecs)
local UI = script.Parent.Parent:WaitForChild("UI")
local Glyph = require(UI.Glyph)
local Make = require(UI.Make)
local Motion = require(UI.Motion)
local Theme = require(UI.Theme)
local Sfx = require(UI.Sfx)
local Vfx = require(UI.Vfx)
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
	Facing: number,
	Speed: number,
	Phase: number,
	State: string,
	StateSince: number,
	HonkUntil: number,
	Height: number,
	Mark: BillboardGui,
	MarkBacking: Frame,
	MarkScale: UIScale,
	MarkRole: string,
	Flash: BasePart,
	Outline: Highlight,
	Dust: ParticleEmitter?,
	Call: Sound?,
	Lunge: Sound?,
	ChasedMe: boolean,
	Connections: { RBXScriptConnection },
}

local ROOT_TAG = "Guardian"
local JOINT_PREFIX = "Joint_"
local SAMPLE_KEEP = 20
local TAU = 2 * math.pi

local CHASE_KEY = "GuardianChase"

local rigs: { [BasePart]: Rig } = {}
local byId: { [string]: Rig } = {}
local connections: { RBXScriptConnection } = {}
local chaseTune: Sound? = nil

local function rx(deg: number): CFrame
	return CFrame.Angles(math.rad(deg), 0, 0)
end

local function ry(deg: number): CFrame
	return CFrame.Angles(0, math.rad(deg), 0)
end

local function rz(deg: number): CFrame
	return CFrame.Angles(0, 0, math.rad(deg))
end

local function sound(key: string, parent: Instance, maxDistance: number?): Sound?
	local made = Sfx.make(key, "Effects", parent)
	if made and maxDistance then
		made.RollOffMaxDistance = maxDistance
	end
	return made
end

local function refreshChase()
	local chased = false
	for _, rig in rigs do
		chased = chased or rig.ChasedMe
	end
	local tune = chaseTune
	if chased and not tune then
		local made = Sfx.make(Audio.Chase.Track, "Effects")
		if made then
			made.Looped = true
			made:Play()
		end
		chaseTune = made
		Sfx.duck(CHASE_KEY, true, Audio.Chase.DuckShare)
	elseif not chased and tune then
		chaseTune = nil
		Sfx.duck(CHASE_KEY, false)
		local fade = TweenService:Create(tune, TweenInfo.new(Audio.Chase.FadeSeconds), { Volume = 0 })
		fade.Completed:Once(function()
			tune:Destroy()
		end)
		fade:Play()
	end
end

local function angleLerp(a: number, b: number, alpha: number): number
	local delta = (b - a + math.pi) % TAU - math.pi
	return a + delta * alpha
end

local function buildRig(root: BasePart): Rig?
	local kind = root:GetAttribute("Kind")
	local district = root:GetAttribute("District")
	local spec = type(kind) == "string" and GuardianSpecs.resolve(GuardianBuild, kind)
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local library = assets and assets:FindFirstChild(GuardianBuild.Folder)
	local template = library and type(kind) == "string" and library:FindFirstChild(kind)
	if not (spec and template and template:IsA("Model")) then
		return nil
	end
	local model = template:Clone()
	local scaleValue = root:GetAttribute("Scale")
	local scale = if type(scaleValue) == "number" and scaleValue > 0 then scaleValue else 1
	if scale ~= 1 then
		model:ScaleTo(model:GetScale() * scale)
	end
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
	local headPart: BasePart? = nil
	local footPart: BasePart? = nil
	for index, part in parts do
		if partJoints[index] == "Head" and (not headPart or part.Size.Magnitude > (headPart :: BasePart).Size.Magnitude) then
			headPart = part
		end
		if not footPart or part.Position.Y < (footPart :: BasePart).Position.Y then
			footPart = part
		end
	end
	templateRoot:Destroy()
	model.Parent = root

	local height = model:GetAttribute("Height")
	local markConfig = GuardianBuild.Mark
	local markSize = markConfig.SizePx + 2 * markConfig.PadPx
	local markRoom = math.ceil(markSize * markConfig.ChaseScale * (1 + markConfig.PulseShare))
	local mark = Make.new("BillboardGui", {
		Name = "AlertMark",
		Adornee = headPart or root,
		Size = UDim2.fromOffset(markRoom, markRoom),
		-- Grows up from the lift point: a pixel sized mark centred on it covered her whole body at range (G6.1 five minutes round 6).
		SizeOffset = Vector2.new(0, 0.5),
		StudsOffsetWorldSpace = Vector3.new(0, spec.MarkLiftStuds or GuardianBuild.Mark.HeadLiftStuds, 0),
		MaxDistance = GuardianBuild.Mark.MaxDistanceStuds,
		LightInfluence = 0,
		Enabled = false,
		ResetOnSpawn = false,
	}, root) :: BillboardGui
	local backing = Make.fill(markConfig.AlertColor, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(markSize, markSize),
	}, mark)
	local markScale = Instance.new("UIScale")
	markScale.Parent = backing
	Make.corner(backing, "Full")
	Make.stroke(backing, "Regular", GuardianBuild.Mark.GlyphColor)
	local glyph = Glyph.new(GuardianBuild.Mark.Glyph, GuardianBuild.Mark.SizePx, Theme.color(GuardianBuild.Mark.GlyphColor))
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

	local outlineConfig = GuardianBuild.ChaseOutline
	local outline = Instance.new("Highlight")
	outline.Name = "ChaseOutline"
	outline.FillTransparency = 1
	outline.OutlineColor = Theme.color(outlineConfig.Color)
	outline.OutlineTransparency = outlineConfig.Transparency
	outline.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	outline.Enabled = false
	outline.Adornee = model
	outline.Parent = model

	local rig: Rig = {
		Id = root.Name,
		Root = root,
		Model = model,
		Spec = spec,
		RunSpeed = (if type(district) == "string" and Districts.ById[district] then Districts.ById[district].GuardianSpeed else 1) * scale,
		Joints = joints,
		Order = order,
		Parts = parts,
		Offsets = offsets,
		PartJoints = partJoints,
		Samples = {},
		Position = root.Position,
		Yaw = select(2, root.CFrame:ToEulerAnglesYXZ()),
		Facing = 0,
		Speed = 0,
		Phase = 0,
		State = tostring(root:GetAttribute("State") or "idle"),
		StateSince = os.clock(),
		HonkUntil = 0,
		Height = if type(height) == "number" then height * scale else 0,
		Mark = mark,
		MarkBacking = backing,
		MarkScale = markScale,
		MarkRole = GuardianBuild.Mark.AlertColor,
		Flash = flash,
		Outline = outline,
		Dust = if footPart then Vfx.dust(footPart) else nil,
		Call = sound(spec.Call, root, GuardianBuild.CallMaxDistanceStuds),
		Lunge = if spec.Lunge then sound(spec.Lunge, root, GuardianBuild.CallMaxDistanceStuds) else nil,
		ChasedMe = false,
		Connections = {},
	}
	table.insert(rig.Connections, root:GetAttributeChangedSignal("State"):Connect(function()
		local state = tostring(root:GetAttribute("State"))
		if state == rig.State then
			return
		end
		rig.State = state
		rig.StateSince = os.clock()
		rig.Outline.Enabled = state == "chase" or state == "windup" or state == "lunge"
		if state == "chase" or state == "celebrate" then
			rig.HonkUntil = os.clock() + spec.Motion.HonkSeconds
			local call = rig.Call
			if call then
				call:Play()
			end
		elseif state == "lunge" and rig.Lunge then
			rig.Lunge:Play()
		end
		-- The server clears Target before it sets "return", so who she chased is kept from the chase itself.
		if state == "chase" or state == "windup" or state == "lunge" then
			rig.ChasedMe = rig.ChasedMe or root:GetAttribute("Target") == Players.LocalPlayer.UserId
		elseif state == "return" and rig.ChasedMe then
			rig.ChasedMe = false
			Sfx.play(GuardianBuild.EscapeSound)
		else
			rig.ChasedMe = false
		end
		refreshChase()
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
	local crouch = 0
	local hips = 0
	local swat = 0
	local swatJoint = "LegR"
	local wave = 0
	local jawRest = 0
	local since = now - rig.StateSince

	local function waveOf(row: any)
		if row.WaveDeg then
			wave = math.sin(now * TAU * row.WaveHz) * row.WaveDeg
		end
	end

	local guarding = state == "idle" or state == "return"
	if guarding then
		local idle = motion.Idle
		local nod = if idle.NodDeg then math.sin(now * TAU * idle.NodHz) * idle.NodDeg else 0
		neck = rx(idle.NeckForwardDeg) * ry(math.sin(now * 0.7) * idle.NeckSwayDeg)
		head = rx(idle.HeadUpDeg + nod) * rz(math.sin(now * 0.9 + 1) * idle.HeadTiltDeg)
		wingOut = idle.WingOutDeg
		if idle.WingFlapDeg then
			flap = math.sin(now * TAU * idle.FlapHz) * idle.WingFlapDeg
		end
		waveOf(idle)
		jawRest = idle.JawOpenDeg
		if not moving then
			legSwing = idle.StanceDeg
		end
	elseif state == "alert" then
		local alert = motion.Alert
		neck = rx(alert.NeckUpDeg)
		head = rx(alert.HeadUpDeg)
		wingOut = alert.WingOutDeg
		if alert.WingFlapDeg then
			flap = math.sin(since * TAU * alert.FlapHz) * alert.WingFlapDeg
		end
		waveOf(alert)
		-- A rear up rises, holds and settles once per alert: held for the whole alert it read as a statue.
		if alert.RearSeconds then
			local rear = math.clamp(since / alert.RiseSeconds, 0, 1) * math.clamp((alert.RearSeconds - since) / alert.RiseSeconds, 0, 1)
			lean = (alert.LeanDeg or 0) * rear
			jawRest = (alert.JawOpenDeg or 0) * rear
		end
	elseif state == "chase" or state == "lunge" then
		neck = rx(motion.Run.NeckForwardDeg)
		head = rx(motion.Run.HeadUpDeg)
		wingOut = motion.Run.WingOutDeg
		flap = math.sin(rig.Phase * 2) * motion.Run.WingFlapDeg
		crouch = motion.Run.CrouchStuds or 0
		lift = motion.Run.LiftStuds or 0
		local pounce = motion.Pounce
		if state == "lunge" and pounce then
			local share = math.clamp((now - rig.StateSince) / pounce.Seconds, 0, 1)
			lift = math.sin(share * math.pi) * pounce.LiftStuds
			lean = pounce.LeanDeg
			crouch = 0
		end
	elseif state == "windup" then
		local windup = motion.Windup
		crouch = windup.CrouchStuds
		neck = rx(windup.NeckBackDeg)
		wingOut = windup.WingOutDeg
		if windup.WiggleDeg then
			hips = math.sin((now - rig.StateSince) * TAU * windup.WiggleHz) * windup.WiggleDeg
		end
	elseif state == "celebrate" and now - rig.StateSince < motion.Peck.Seconds then
		local peck = motion.Peck
		lean = peck.LeanDeg
		neck = rx(peck.NeckDownDeg)
		head = rx(peck.HeadDownDeg)
		wingOut = peck.WingOutDeg
		swat = peck.SwatDeg or 0
		swatJoint = peck.SwatJoint or swatJoint
	elseif state == "celebrate" then
		local c = motion.Celebrate
		lift = math.abs(math.sin((now - rig.StateSince) * math.pi * c.HopHz)) * c.HopStuds
		wingOut = c.WingOutDeg
		flap = math.sin(now * TAU * c.FlapHz) * c.WingFlapDeg
		neck = rx(c.NeckUpDeg)
		head = rx(c.HeadUpDeg)
		waveOf(c)
	end

	local swingLeg = if motion.LegAxis == "z" then rz else rx
	-- A leg that rides on the body already moves with its lift.
	local legLift = if rig.Joints.LegL and rig.Joints.LegL.Parent then 0 else lift
	local hindLift = if rig.Joints.HindL and rig.Joints.HindL.Parent then 0 else lift
	out.Body = CFrame.new(0, bob + lift - crouch, 0) * ry(hips) * rx(lean) * rz(roll)
	out.Neck = neck
	out.Head = head
	out.WingL = rz(-(wingOut + flap))
	out.WingR = rz(wingOut + flap) * rx(wave)
	out.LegL = CFrame.new(0, legLift, 0) * swingLeg(legSwing)
	out.LegR = CFrame.new(0, legLift, 0) * swingLeg(-legSwing)
	out.HindL = CFrame.new(0, hindLift, 0) * swingLeg(-legSwing)
	out.HindR = CFrame.new(0, hindLift, 0) * swingLeg(legSwing)
	if swat ~= 0 then
		out[swatJoint] = out[swatJoint] * rx(swat)
	end
	local tailSwing = if motion.TailAxis == "x" then rx else ry
	out.Tail = tailSwing(swing * (motion.TailSwayDeg or 6))
	local honk = now < rig.HonkUntil
	local rest = jawRest
	out.Jaw = rx(-(if honk then math.max(rest, motion.JawOpenDeg * math.abs(math.sin((rig.HonkUntil - now) * TAU * 2))) else rest))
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

	local alpha = 1 - math.exp(-dt * GuardianBuild.PoseSharpness)
	local sideStep = rig.Spec.Motion.SideStepDeg
	local stepping = sideStep ~= nil
		and rig.Speed > rig.RunSpeed * 0.05
		and (rig.State == "idle" or rig.State == "return" or rig.State == "chase")
	rig.Facing = angleLerp(rig.Facing, if stepping then math.rad(sideStep) else 0, alpha)
	local base = CFrame.new(rig.Position) * CFrame.Angles(0, rig.Yaw + rig.Facing, 0)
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
	for index, part in rig.Parts do
		frames[index] = rig.Joints[rig.PartJoints[index]].World * rig.Offsets[index]
	end
	workspace:BulkMoveTo(rig.Parts, frames, Enum.BulkMoveMode.FireCFrameChanged)

	local state = rig.State
	if rig.Dust then
		Vfx.setDust(rig.Dust, (state == "chase" or state == "lunge") and rig.Speed > 1)
	end
	local marked = state == "alert" or state == "chase" or state == "windup" or state == "lunge"
	rig.Mark.Enabled = marked
	if marked then
		local role = if state == "alert" then GuardianBuild.Mark.AlertColor else GuardianBuild.Mark.ChaseColor
		if role ~= rig.MarkRole then
			rig.MarkRole = role
			rig.MarkBacking.BackgroundColor3 = Theme.color(role)
		end
		local markConfig = GuardianBuild.Mark
		local chasing = role == markConfig.ChaseColor
		local beat = if chasing and not Motion.isReduced() then math.sin((now - rig.StateSince) * TAU * markConfig.PulseHz) * 0.5 + 0.5 else 0
		rig.MarkScale.Scale = if chasing then markConfig.ChaseScale * (1 + markConfig.PulseShare * beat) else 1
	end
	local flashConfig = GuardianBuild.Flash
	if state == "windup" then
		local pulse = if Motion.isReduced() then 0 else math.sin((now - rig.StateSince) * TAU * flashConfig.PulseHz) * 0.5 + 0.5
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
	if rig.Lunge then
		rig.Lunge:Destroy()
	end
	rigs[root :: BasePart] = nil
	byId[rig.Id] = nil
	refreshChase()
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
	Vfx.bonkHit(root.Position, from, nil, root)
	if StateController.get({ "Settings", "CameraShake" }) ~= false and not Motion.isReduced() then
		humanoid.CameraOffset = Vector3.new(0, -config.KickStuds, 0)
		Motion.tween(humanoid, config.KickSeconds, { CameraOffset = Vector3.zero }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	end
	local away = Vector3.new(root.Position.X - from.X, 0, root.Position.Z - from.Z)
	away = if away.Magnitude > 1e-3 then away.Unit else -root.CFrame.LookVector
	humanoid.PlatformStand = true
	Vfx.stars(character :: Model, seconds)
	root.AssemblyLinearVelocity = away * config.AwaySpeed + Vector3.new(0, config.UpSpeed, 0)
	-- Tipped over backwards whichever way the player faced: landing face down read as harsh, face up reads as dazed.
	local facing = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	local back = if facing.Magnitude > 1e-3 then -facing.Unit else away
	root.AssemblyAngularVelocity = Vector3.yAxis:Cross(back) * config.SpinSpeed
	local old = root:FindFirstChild("FlopHold")
	if old then
		old:Destroy()
	end
	local anchor = Instance.new("Attachment")
	anchor.Name = "FlopHold"
	local hold = Instance.new("AlignOrientation")
	hold.Mode = Enum.OrientationAlignmentMode.OneAttachment
	hold.Attachment0 = anchor
	hold.MaxTorque = config.HoldTorque
	hold.Responsiveness = config.HoldResponsiveness
	hold.CFrame = CFrame.fromMatrix(Vector3.zero, Vector3.yAxis:Cross(back), back)
	hold.Parent = anchor
	anchor.Parent = root
	task.delay(seconds, function()
		anchor:Destroy()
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

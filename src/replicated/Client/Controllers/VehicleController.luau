--!strict
local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Formulas = require(Shared.Formulas)
local Net = require(Shared.Net)
local Spring = require(Shared.Spring)
local VehicleSim = require(Shared.VehicleSim)
local Audio = require(Shared.Config.Audio) :: any
local Balance = require(Shared.Config.Balance) :: any
local Events = require(Shared.Config.Events) :: any
local Looks = require(Shared.Config.VehicleLooks) :: any
local Physics = require(Shared.Config.VehiclePhysics) :: any
local Vehicles = require(Shared.Config.Vehicles) :: any
local World = require(Shared.Config.World) :: any
local UI = script.Parent.Parent:WaitForChild("UI")
local Motion = require(UI.Motion)
local Preview = require(UI.Preview)
local Sfx = require(UI.Sfx)
local CarFx = require(script.Parent.CarFx)
local ClientTestBus = require(script.Parent.ClientTestBus)
local HudController = require(script.Parent.HudController)
local InputController = require(script.Parent.InputController)
local NotificationController = require(script.Parent.NotificationController)
local StateController = require(script.Parent.StateController)
local UIController = require(script.Parent.UIController)

local VehicleController = {}

type WheelVisual = { Key: string, Weld: Weld, Base: CFrame, Front: boolean, Spin: number }
type Drive = {
	Model: Model,
	Chassis: BasePart,
	Sim: VehicleSim.Sim,
	BodyWeld: Weld?,
	BodyBase: CFrame,
	Wheels: { WheelVisual },
	Roll: Spring.Spring,
	Pitch: Spring.Spring,
	Squash: Spring.Spring,
	LastForward: number,
	LastBump: number,
	LastVertical: number,
	WasAir: boolean,
	Smoke: { ParticleEmitter },
	Skids: { Trail },
	Kick: number,
	Punch: number,
	Lift: number,
	FollowY: number,
	WasResting: boolean,
	Rings: { ParticleEmitter },
	Nitro: CarFx.Flames?,
	Lamps: { [BasePart]: Color3 },
	BrakeGlow: PointLight?,
	Braking: boolean,
	Engine: Sound?,
	Skid: Sound?,
	WasBoosting: boolean,
	Shown: number,
	CameraAt: Vector3?,
	Flat: Vector3,
	Fov: number,
	Tilt: number,
	Params: RaycastParams,
	Skip: { Instance },
	Connections: { RBXScriptConnection },
}

local CAMERA = Physics.Camera
local VISUAL = Physics.Visual
local SOUND = Physics.Sound
local STEER = Physics.Steer
local SUSPENSION = Physics.Suspension
local RENDER_STEP = "HatchBayCar"
local WEATHER_PATH = { "Weather" }
local RAIN = "rain"
local DRIVER_SEAT: string = Looks.Parts.DriverSeat
local TINY = 1e-3
local CORNERS = {
	Vector3.new(-0.5, 0.5, -0.5),
	Vector3.new(0.5, 0.5, -0.5),
	Vector3.new(-0.5, 0.5, 0.5),
	Vector3.new(0.5, 0.5, 0.5),
}

local player = Players.LocalPlayer
local current: Drive? = nil
local scripted: VehicleSim.Input? = nil
local speedFactor = 1
local lookBack = false
local busy = false
local connections: { any } = {}
local characterHooks: { RBXScriptConnection } = {}
local faded: { [BasePart]: boolean } = {}
local groups: { [Model]: { BasePart } } = setmetatable({}, { __mode = "k" }) :: any
local nearby = OverlapParams.new()

local function blend(rate: number, dt: number): number
	return 1 - math.exp(-rate * dt)
end

local function playOnce(key: string, parent: Instance)
	Sfx.play(key, parent)
end

-- share scales the track's own Volume from Config/Audio; a loop that fades in starts at 0.
local function loop(key: string, parent: Instance, share: number): Sound?
	local sound = Sfx.make(key, "Effects", parent)
	if sound then
		sound.Looped = true
		sound.Volume *= share
		sound:Play()
	end
	return sound
end

local function controls(): any
	local scripts = player:FindFirstChild("PlayerScripts")
	local module = scripts and scripts:FindFirstChild("PlayerModule")
	if not module then
		return nil
	end
	local ok, result = pcall(function()
		return (require(module :: any) :: any):GetControls()
	end)
	return if ok then result else nil
end

local function humanoid(): Humanoid?
	local character = player.Character
	return character and character:FindFirstChildOfClass("Humanoid")
end

function VehicleController.ownCar(): Model?
	local name = StateController.getPublic(StateController.localKey(), "Car")
	local root = workspace:FindFirstChild(World.Runtime.Root)
	local folder = root and root:FindFirstChild(Physics.Folders.Runtime)
	local found = if type(name) == "string" and folder then folder:FindFirstChild(name) else nil
	return if found and found:IsA("Model") and found.PrimaryPart then found else nil
end

VehicleController.hornKey = CarFx.hornKey

function VehicleController.isDriving(): boolean
	return current ~= nil
end

function VehicleController.nearCar(position: Vector3): boolean
	if current then
		return false
	end
	local model = VehicleController.ownCar()
	local chassis = model and model.PrimaryPart
	return chassis ~= nil and (chassis.Position - position).Magnitude <= Physics.Server.EnterRangeStuds
end

local friends: { [number]: boolean } = {}

local function learnFriend(other: Player)
	if other == player or friends[other.UserId] ~= nil then
		return
	end
	local ok, result = pcall(function()
		return player:IsFriendsWithAsync(other.UserId)
	end)
	friends[other.UserId] = ok and result == true
end

local function freeSeat(model: Model): boolean
	for _, item in model:GetChildren() do
		if item:IsA("Seat") and item.Name ~= DRIVER_SEAT and not item.Occupant then
			return true
		end
	end
	return false
end

-- The owner's id of the nearest other player's car this player may ride in, with a seat free.
function VehicleController.nearRide(position: Vector3): number?
	if current or VehicleController.riding() then
		return nil
	end
	local best: number? = nil
	local bestDistance = Physics.Server.EnterRangeStuds
	for _, item in CollectionService:GetTagged(Looks.CarSignals.Tag) do
		local owner = item:GetAttribute("OwnerId")
		local chassis = if item:IsA("Model") then item.PrimaryPart else nil
		if type(owner) ~= "number" or owner == player.UserId or not chassis then
			continue
		end
		if Balance.RideFriendsOnly and not friends[owner] then
			continue
		end
		local distance = (chassis.Position - position).Magnitude
		if distance <= bestDistance and freeSeat(item :: Model) then
			best, bestDistance = owner, distance
		end
	end
	return best
end

function VehicleController.riding(): boolean
	local body = humanoid()
	local seat = body and body.SeatPart
	local model = seat and seat.Parent
	return seat ~= nil and seat.Name ~= DRIVER_SEAT and model ~= nil and CollectionService:HasTag(model, Looks.CarSignals.Tag)
end

local function readInput(): VehicleSim.Input
	if scripted then
		return scripted
	end
	if UIController.isBlocking() then
		return VehicleSim.Idle
	end
	local pads = HudController.drive():pads()
	local throttle = InputController.value("Throttle")
	local steer = InputController.value("Steer")
	return {
		Throttle = math.clamp((if type(throttle) == "number" then throttle else 0) + pads.Throttle, -1, 1),
		Steer = math.clamp((if typeof(steer) == "Vector2" then steer.X else 0) + pads.Steer, -1, 1),
		Handbrake = InputController.value("Handbrake") == true or pads.Handbrake,
		Nitro = InputController.value("Nitro") == true or pads.Nitro,
	}
end

local function emitter(parent: Attachment, texture: string, color: ColorSequence, size: NumberSequence, life: NumberRange, speed: NumberRange): ParticleEmitter
	local made = Instance.new("ParticleEmitter")
	made.Texture = texture
	made.Color = color
	made.Size = size
	made.Lifetime = life
	made.Speed = speed
	made.Rate = 0
	made.Enabled = true
	made.LightInfluence = 1
	made.Transparency = NumberSequence.new(VISUAL.SmokeTransparency, 1)
	made.SpreadAngle = Vector2.new(VISUAL.SmokeSpreadDeg, VISUAL.SmokeSpreadDeg)
	made.Parent = parent
	return made
end

-- Two attachments across the tire at road height: a trail between them lies flat on the asphalt.
local function skidTrail(point: Attachment, radius: number): Trail
	local parent = point.Parent
	local half = VISUAL.SkidWidthStuds / 2
	local base = point.Position - Vector3.yAxis * (radius - VISUAL.SkidLiftStuds)
	local left = Instance.new("Attachment")
	left.Name = "SkidLeft"
	left.Position = base - Vector3.xAxis * half
	left.Parent = parent
	local right = Instance.new("Attachment")
	right.Name = "SkidRight"
	right.Position = base + Vector3.xAxis * half
	right.Parent = parent
	local trail = Instance.new("Trail")
	trail.Attachment0 = left
	trail.Attachment1 = right
	trail.FaceCamera = false
	trail.Color = ColorSequence.new(Color3.fromHex(VISUAL.SkidColor))
	trail.Transparency = NumberSequence.new(VISUAL.SkidTransparency, 1)
	trail.Lifetime = VISUAL.SkidLifeSeconds
	trail.MinLength = VISUAL.SkidMinLengthStuds
	trail.Enabled = false
	trail.Parent = parent
	return trail
end

local function buildVisual(model: Model, sim: VehicleSim.Sim): Drive
	local chassis = sim.Chassis
	local body = model:FindFirstChild(Looks.Parts.Body)
	local bodyWeld = body and body:FindFirstChild("BodyWeld")
	local wheels: { WheelVisual } = {}
	for _, key in Looks.WheelKeys do
		local wheel = model:FindFirstChild(string.format(Looks.Parts.Wheel, key))
		local tire = wheel and wheel:FindFirstChild(Looks.Parts.Tire)
		local weld = tire and tire:FindFirstChild("WheelWeld")
		if weld and weld:IsA("Weld") then
			table.insert(wheels, { Key = key, Weld = weld, Base = weld.C0, Front = string.sub(key, 1, 1) == "F", Spin = 0 })
		end
	end
	local smoke: { ParticleEmitter } = {}
	local skids: { Trail } = {}
	for _, wheel in sim.Wheels do
		if not wheel.Front then
			table.insert(skids, skidTrail(wheel.Point, sim.Radius))
			local puff = emitter(
				wheel.Point,
				VISUAL.SmokeTexture,
				ColorSequence.new(Color3.fromHex(VISUAL.SmokeColor)),
				NumberSequence.new(VISUAL.SmokeSizeStuds[1], VISUAL.SmokeSizeStuds[2]),
				NumberRange.new(VISUAL.SmokeLifeSeconds[1], VISUAL.SmokeLifeSeconds[2]),
				NumberRange.new(VISUAL.SmokeSpeed[1], VISUAL.SmokeSpeed[2])
			)
			-- Partly self lit: fully lit by the scene, smoke in a shadow turned muddy brown.
			puff.LightInfluence = VISUAL.SmokeLightInfluence
			table.insert(smoke, puff)
		end
	end
	-- Emit uses the attachment's last drawn facing, so turning one attachment between emits sent the whole ring one way.
	-- Fixed points on the outline, each aimed outward: from the middle the dust never left the car's footprint.
	local rings: { ParticleEmitter } = {}
	local first = sim.Wheels[1]
	if first then
		local y = first.Point.Position.Y - sim.Radius + VISUAL.LandRingLiftStuds
		local fade: { NumberSequenceKeypoint } = {}
		for _, key in VISUAL.LandRingFade do
			table.insert(fade, NumberSequenceKeypoint.new(key[1], key[2]))
		end
		for index = 1, VISUAL.LandRingPoints do
			local angle = 2 * math.pi * index / VISUAL.LandRingPoints
			local out = Vector3.new(math.sin(angle) * chassis.Size.X / 2, 0, math.cos(angle) * chassis.Size.Z / 2)
			local point = Instance.new("Attachment")
			point.Name = "LandRing"
			point.CFrame = CFrame.lookAt(Vector3.new(out.X, y, out.Z), Vector3.new(out.X * 2, y, out.Z * 2))
			point.Parent = chassis
			local made = emitter(
				point,
				VISUAL.SmokeTexture,
				ColorSequence.new(Color3.fromHex(VISUAL.LandRingColor)),
				NumberSequence.new(VISUAL.LandRingSizeStuds[1], VISUAL.LandRingSizeStuds[2]),
				NumberRange.new(VISUAL.LandRingLifeSeconds[1], VISUAL.LandRingLifeSeconds[2]),
				NumberRange.new(VISUAL.LandRingSpeed[1], VISUAL.LandRingSpeed[2])
			)
			made.EmissionDirection = Enum.NormalId.Front
			made.SpreadAngle = Vector2.new(VISUAL.LandRingSpreadDeg, 0)
			made.Transparency = NumberSequence.new(fade)
			made.Drag = VISUAL.LandRingDrag
			made.LightInfluence = VISUAL.SmokeLightInfluence
			table.insert(rings, made)
		end
	end
	local nitro = if body and sim.Stats.NitroSeconds > 0 then CarFx.flames(model) else nil
	local lamps: { [BasePart]: Color3 } = {}
	local tails = model:FindFirstChild(Looks.Parts.Taillights)
	if tails then
		for _, part in tails:GetDescendants() do
			if part:IsA("BasePart") and part.Material == Enum.Material.Neon then
				lamps[part] = part.Color
			end
		end
	end
	local rear = Instance.new("Attachment")
	rear.Name = "BrakeGlow"
	rear.Position = Vector3.new(0, 0, chassis.Size.Z / 2)
	rear.Parent = chassis
	local brakeGlow = Instance.new("PointLight")
	brakeGlow.Color = Color3.fromHex(VISUAL.BrakeLightColor)
	brakeGlow.Brightness = VISUAL.BrakeLightBrightness
	brakeGlow.Range = VISUAL.BrakeLightRangeStuds
	brakeGlow.Shadows = false
	brakeGlow.Enabled = false
	brakeGlow.Parent = rear
	local engine = loop(SOUND.EngineLoop, chassis, 1)
	if engine then
		engine.PlaybackSpeed = SOUND.IdleSpeed
	end
	local skidSound = loop(SOUND.Skid, chassis, 0)
	local params = RaycastParams.new()
	params.CollisionGroup = Physics.CollisionGroups.Vehicles
	params.IgnoreWater = true
	local skip: { Instance } = { model }
	if player.Character then
		table.insert(skip, player.Character)
	end
	local look = chassis.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	return {
		Model = model,
		Chassis = chassis,
		Sim = sim,
		BodyWeld = if bodyWeld and bodyWeld:IsA("Weld") then bodyWeld else nil,
		BodyBase = if bodyWeld and bodyWeld:IsA("Weld") then bodyWeld.C0 else CFrame.identity,
		Wheels = wheels,
		Roll = Spring.new(0, VISUAL.SpringHz, VISUAL.SpringDamping),
		Pitch = Spring.new(0, VISUAL.SpringHz, VISUAL.SpringDamping),
		Squash = Spring.new(0, VISUAL.SpringHz, VISUAL.SpringDamping),
		LastForward = 0,
		LastBump = 0,
		LastVertical = 0,
		WasAir = false,
		Smoke = smoke,
		Skids = skids,
		Kick = 0,
		Punch = 0,
		Lift = 0,
		FollowY = chassis.Position.Y,
		WasResting = true,
		Rings = rings,
		Nitro = nitro,
		Lamps = lamps,
		BrakeGlow = brakeGlow,
		Braking = false,
		Engine = engine,
		Skid = skidSound,
		WasBoosting = false,
		Shown = 0,
		CameraAt = nil,
		Flat = if flat.Magnitude > TINY then flat.Unit else -Vector3.zAxis,
		Fov = CAMERA.FovBase,
		Tilt = 0,
		Params = params,
		Skip = skip,
		Connections = {},
	}
end

local function animate(drive: Drive, dt: number)
	local sim = drive.Sim
	local chassis = drive.Chassis
	local cframe = chassis.CFrame
	local velocity = chassis.AssemblyLinearVelocity
	local forward = velocity:Dot(cframe.LookVector)
	local yaw = chassis.AssemblyAngularVelocity:Dot(cframe.UpVector)
	local g: number = VISUAL.GStuds
	local along = (forward - drive.LastForward) / math.max(dt, TINY)
	local was = math.abs(drive.LastForward)
	if was > SOUND.BumpMinSpeed and was - math.abs(forward) > SOUND.BumpDropSpeed and os.clock() - drive.LastBump > SOUND.BumpGapSeconds then
		drive.LastBump = os.clock()
		playOnce(SOUND.Bump, chassis)
	end
	drive.LastForward = forward
	local air = sim.Grounded < Physics.Drive.MinGroundedWheels
	drive.Roll.Target = if air then 0 else math.clamp(-forward * yaw / g * VISUAL.RollDegPerG, -VISUAL.RollMaxDeg, VISUAL.RollMaxDeg)
	drive.Pitch.Target = if air then VISUAL.AirPitchDeg else math.clamp(along / g * VISUAL.PitchDegPerG, -VISUAL.PitchMaxDeg, VISUAL.PitchMaxDeg)
	if drive.WasAir and not air then
		drive.Squash:impulse(math.min(drive.LastVertical, 0) * VISUAL.SquashPerSpeed * VISUAL.SpringHz)
		if -drive.LastVertical > VISUAL.LandDustSpeed then
			playOnce(SOUND.Land, chassis)
			for _, smoke in drive.Smoke do
				smoke:Emit(VISUAL.LandDustCount)
			end
			for _, ring in drive.Rings do
				ring:Emit(VISUAL.LandRingPerPoint)
			end
			if StateController.get({ "Settings", "CameraShake" }) ~= false and not Motion.isReduced() then
				drive.Kick = math.min(-drive.LastVertical * CAMERA.LandKickPerSpeed, CAMERA.LandKickMaxStuds)
			end
		end
	end
	drive.WasAir = air
	drive.LastVertical = velocity.Y
	local resting = sim.Rest > 0
	if drive.WasResting and not resting and not air and readInput().Throttle > 0 then
		for _, smoke in drive.Smoke do
			smoke:Emit(VISUAL.LaunchPuffCount)
		end
	end
	drive.WasResting = resting
	local roll = drive.Roll:step(dt)
	local pitch = drive.Pitch:step(dt)
	local squash = math.clamp(drive.Squash:step(dt), -VISUAL.SquashMaxStuds, VISUAL.SquashMaxStuds)
	if drive.BodyWeld then
		drive.BodyWeld.C0 = drive.BodyBase * CFrame.new(0, squash, 0) * CFrame.Angles(math.rad(pitch), 0, math.rad(roll))
	end

	local radius = sim.Radius
	local share = math.clamp(math.abs(forward) / sim.Stats.TopSpeed, 0, 1)
	local most = STEER.MinDeg + (STEER.MaxDeg - STEER.MinDeg) * (1 - share ^ STEER.FalloffPower)
	local steerAngle = math.rad(-sim.Steer * most)
	for index, wheel in drive.Wheels do
		wheel.Spin = (wheel.Spin - forward / radius * dt * VISUAL.WheelSpinFactor) % (2 * math.pi)
		local state = sim.Wheels[index]
		local lift = if state and state.Grounded then math.clamp(radius - state.Distance, -SUSPENSION.DroopStuds, radius * VISUAL.WheelLiftShare) else -SUSPENSION.DroopStuds
		wheel.Weld.C0 = wheel.Base * CFrame.new(0, lift, 0) * CFrame.Angles(0, if wheel.Front then steerAngle else 0, 0) * CFrame.Angles(wheel.Spin, 0, 0)
	end

	local lateral = math.abs(velocity:Dot(cframe.RightVector))
	local skidding = not air and (lateral > VISUAL.SmokeSlipSpeed or (sim.Rest == 0 and math.abs(forward) > VISUAL.SmokeSlipSpeed and readInput().Handbrake))
	for _, smoke in drive.Smoke do
		smoke.Rate = if skidding then VISUAL.SmokeRate else 0
	end
	for _, skid in drive.Skids do
		skid.Enabled = skidding
	end
	if drive.Nitro then
		CarFx.setFlames(drive.Nitro, sim.Boosting)
	end
	local input = readInput()
	local braking = input.Handbrake or (input.Throttle < 0 and forward > Physics.Drive.ReverseStartSpeed)
	if braking ~= drive.Braking then
		drive.Braking = braking
		local brake = Color3.fromHex(VISUAL.BrakeColor)
		for lamp, base in drive.Lamps do
			lamp.Color = if braking then brake else base
		end
		if drive.BrakeGlow then
			drive.BrakeGlow.Enabled = braking
		end
	end
	if sim.Boosting and not drive.WasBoosting then
		playOnce(SOUND.Nitro, chassis)
		drive.Pitch:impulse(VISUAL.NitroSquatDeg * 2 * math.pi * VISUAL.SpringHz)
		if StateController.get({ "Settings", "CameraShake" }) ~= false and not Motion.isReduced() then
			drive.Punch = CAMERA.NitroPunchStuds
		end
	end
	if sim.Boosting ~= drive.WasBoosting and drive.Nitro then
		Net.send("CarBoost", sim.Boosting)
	end
	drive.WasBoosting = sim.Boosting
	local engine = drive.Engine
	if engine then
		local pitchTarget = SOUND.IdleSpeed + (SOUND.TopPitch - SOUND.IdleSpeed) * share
		engine.PlaybackSpeed += (pitchTarget - engine.PlaybackSpeed) * blend(SOUND.ResponseRate, dt)
	end
	local skidSound = drive.Skid
	if skidSound then
		local track = Audio.Tracks[SOUND.Skid]
		local skidTarget = if skidding then track.Volume or 1 else 0
		skidSound.Volume += (skidTarget - skidSound.Volume) * blend(SOUND.SkidFadeRate, dt)
	end
end

local function middleSide(size: Vector3): number
	return math.max(math.min(size.X, size.Y), math.min(math.max(size.X, size.Y), size.Z))
end

local function unfade(keep: { [BasePart]: boolean })
	for part in faded do
		if not keep[part] then
			part.LocalTransparencyModifier = 0
		end
	end
	for part in keep do
		part.LocalTransparencyModifier = CAMERA.FadeShare
	end
	faded = keep
end

-- A small model (a lamp, a palm) fades whole: fading only the post left its head floating over a ghost pole.
-- Returns what the probe should skip next: the model, or the part alone inside a large model.
local function partsOf(model: Model): { BasePart }
	local list = groups[model]
	if list == nil then
		local size = model:GetExtentsSize()
		local found: { BasePart } = {}
		if math.max(size.X, size.Z) <= CAMERA.FadeModelStuds then
			for _, item in model:GetDescendants() do
				if item:IsA("BasePart") then
					table.insert(found, item)
				end
			end
		end
		groups[model] = found
		return found
	end
	return list
end

local function fadeGroup(part: BasePart, keep: { [BasePart]: boolean }): Instance
	local model = part:FindFirstAncestorOfClass("Model")
	local list = if model then partsOf(model) else {}
	if not model or #list == 0 then
		keep[part] = true
		return part
	end
	for _, item in list do
		if item.Transparency < CAMERA.SeeThroughShare then
			keep[item] = true
		end
	end
	return model
end

local function crosses(center: Vector3, radius: number, from: Vector3, to: Vector3): boolean
	local line = to - from
	local t = math.clamp((center - from):Dot(line) / math.max(line:Dot(line), TINY), 0, 1)
	return (from + line * t - center).Magnitude <= radius
end

local function hidesCar(model: Model, lens: Vector3, aims: { Vector3 }): boolean
	for _, item in partsOf(model) do
		if not item.CanQuery and item.Transparency < CAMERA.SeeThroughShare then
			local radius = item.Size.Magnitude / 2
			if (item.Position - lens).Magnitude <= CAMERA.NearFadeStuds + radius then
				return true
			end
			for _, aim in aims do
				if crosses(item.Position, radius, lens, aim) then
					return true
				end
			end
		end
	end
	return false
end

-- A sphere, not a ray: a lamp post just beside the line of sight filled the screen without ever crossing the ray.
-- Thin parts fade instead of pulling the camera in, so a row of posts never makes it jump.
local function clearView(drive: Drive, focus: Vector3, at: Vector3): Vector3
	local reach = at - focus
	local distance = reach.Magnitude
	if distance <= TINY then
		unfade({})
		return at
	end
	local params = drive.Params
	local skip = table.clone(drive.Skip)
	local keep: { [BasePart]: boolean } = {}
	for _ = 1, CAMERA.ProbeCasts do
		params.ExcludeInstances = skip
		local hit = workspace:Spherecast(focus, CAMERA.ProbeRadiusStuds, reach, params)
		if not hit then
			break
		end
		local part = hit.Instance
		if part:IsA("BasePart") and part.Transparency >= CAMERA.SeeThroughShare then
			table.insert(skip, part)
		elseif part:IsA("BasePart") and middleSide(part.Size) <= CAMERA.FadeThickStuds then
			table.insert(skip, fadeGroup(part, keep))
		else
			distance = math.max(hit.Distance - CAMERA.CollisionPadStuds, CAMERA.MinDistanceStuds)
			break
		end
	end
	local position = focus + reach.Unit * distance
	-- Fronds and posts beside the lens never cross the line to the car, yet fill a third of the screen.
	nearby.ExcludeInstances = drive.Skip
	for _, part in workspace:GetPartBoundsInRadius(position, CAMERA.NearFadeStuds, nearby) do
		if part.Transparency < CAMERA.SeeThroughShare and middleSide(part.Size) <= CAMERA.FadeThickStuds then
			fadeGroup(part, keep)
		end
	end
	-- A post across the car's edge misses the line to its middle, so check the line to each top corner too.
	local chassis = drive.Chassis
	local aims = { focus }
	for _, corner in CORNERS do
		local aim = chassis.CFrame:PointToWorldSpace(chassis.Size * corner)
		table.insert(aims, aim)
		params.ExcludeInstances = skip
		local hit = workspace:Raycast(position, aim - position, params)
		local part = hit and hit.Instance
		if part and part:IsA("BasePart") and part.Transparency < CAMERA.SeeThroughShare and middleSide(part.Size) <= CAMERA.FadeThickStuds then
			table.insert(skip, fadeGroup(part, keep))
		end
	end
	-- Fronds take no queries, so no probe meets them: find each small model by its trunk and test its fronds directly.
	local checked: { [Model]: boolean } = {}
	for _, part in workspace:GetPartBoundsInRadius(position, CAMERA.CanopyReachStuds, nearby) do
		local model = part:FindFirstAncestorOfClass("Model")
		if model and not checked[model] then
			checked[model] = true
			if hidesCar(model, position, aims) then
				fadeGroup(part, keep)
			end
		end
	end
	unfade(keep)
	return position
end

local function follow(drive: Drive, dt: number)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local chassis = drive.Chassis
	local look = chassis.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude > CAMERA.FlatMinShare then
		drive.Flat = flat.Unit
	end
	local heading = if lookBack then -drive.Flat else drive.Flat
	local velocity = chassis.AssemblyLinearVelocity
	local moving = Vector3.new(velocity.X, 0, velocity.Z)
	-- Lean the view toward where the car is going, so after a slide it shows the road, not the grass the nose points at.
	if not lookBack and moving.Magnitude > CAMERA.VelocityMinSpeed and moving.Unit:Dot(heading) > 0 then
		heading = heading:Lerp(moving.Unit, CAMERA.VelocityShare).Unit
	end
	local speed = math.abs(drive.Sim.Forward)
	local back = CAMERA.BackStuds + CAMERA.BackPerSpeed * speed
	-- Rising in the air keeps the ramp out of the low frame and shows the gap between the car and its shadow.
	local air = drive.Sim.Grounded < Physics.Drive.MinGroundedWheels
	drive.Lift += ((if air then CAMERA.AirLiftStuds else 0) - drive.Lift) * blend(CAMERA.AirLiftResponse, dt)
	-- The view climbs slowly in the air, so the car rises in the frame and its shadow parts from it.
	local rise = if air then CAMERA.AirFollowResponse else CAMERA.GroundFollowResponse
	drive.FollowY += (chassis.Position.Y - drive.FollowY) * blend(rise, dt)
	local anchor = Vector3.new(chassis.Position.X, drive.FollowY, chassis.Position.Z)
	local target = anchor - heading * back + Vector3.yAxis * (CAMERA.UpStuds + drive.Lift)
	local at = drive.CameraAt
	at = if at then at:Lerp(target, blend(CAMERA.Stiffness, dt)) else target
	drive.CameraAt = at
	local focus = anchor + heading * CAMERA.LookAheadStuds + Vector3.yAxis * CAMERA.LookUpStuds
	-- The punch moves the target behind the car before the probe, so it can never push the lens into a wall.
	local position = clearView(drive, focus, (at :: Vector3) - heading * drive.Punch) - Vector3.yAxis * drive.Kick
	drive.Kick *= math.exp(-CAMERA.LandKickDecay * dt)
	drive.Punch *= math.exp(-CAMERA.NitroPunchDecay * dt)
	local share = math.clamp(speed / drive.Sim.Stats.TopSpeed, 0, 1)
	local fov = CAMERA.FovBase + (CAMERA.FovMax - CAMERA.FovBase) * share + (if drive.Sim.Boosting then CAMERA.FovNitroKick else 0)
	drive.Fov += (fov - drive.Fov) * blend(CAMERA.FovResponse, dt)
	-- Tilt only as far as needed to lift the car's rear edge above the HUD: a fixed tilt on a phone hides the sky.
	local base = CFrame.lookAt(position, focus)
	local half = math.tan(math.rad(drive.Fov) / 2)
	local rear = base:PointToObjectSpace(chassis.CFrame:PointToWorldSpace(chassis.Size * Vector3.new(0, -0.5, 0.5)))
	local need = 0
	if rear.Z < -TINY then
		local limit = 2 * (HudController.coveredShare() + CAMERA.FrameMarginShare) - 1
		need = math.max(0, math.atan(limit * half) - math.atan(rear.Y / -rear.Z))
	end
	drive.Tilt += (need - drive.Tilt) * blend(CAMERA.TiltResponse, dt)
	camera.CFrame = base * CFrame.Angles(-drive.Tilt, 0, 0)
	camera.FieldOfView = drive.Fov
end

local function render(dt: number)
	local drive = current
	if not drive or not drive.Chassis.Parent then
		return
	end
	animate(drive, dt)
	follow(drive, dt)
	local velocity = drive.Chassis.AssemblyLinearVelocity
	local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
	drive.Shown += (speed - drive.Shown) * blend(VISUAL.ReadoutResponse, dt)
	local hud = HudController.drive()
	hud:setSpeed(drive.Shown)
	local seconds: number = drive.Sim.Stats.NitroSeconds
	if seconds > 0 then
		hud:setNitro(drive.Sim.Nitro / seconds, drive.Sim.Boosting)
	end
	local fast = math.clamp((speed / drive.Sim.Stats.TopSpeed - VISUAL.StreakFromShare) / (1 - VISUAL.StreakFromShare), 0, 1)
	hud:setStreaks(if drive.Sim.Boosting then 1 else fast, dt)
end

local function step(dt: number)
	local drive = current
	if drive and drive.Chassis.Parent then
		drive.Sim.SpeedFactor = speedFactor
		drive.Sim.RechargeSeconds = Formulas.nitroRechargeSeconds(StateController.get("Role"))
		drive.Sim.GripFactor = if StateController.getWorld(WEATHER_PATH) == RAIN then Events.RainGripFactor else 1
		VehicleSim.step(drive.Sim, readInput(), dt)
	end
end

local function stop()
	local drive = current
	if not drive then
		return
	end
	current = nil
	RunService:UnbindFromRenderStep(RENDER_STEP)
	for _, connection in drive.Connections do
		connection:Disconnect()
	end
	VehicleSim.release(drive.Sim)
	if drive.BodyWeld then
		drive.BodyWeld.C0 = drive.BodyBase
	end
	for _, wheel in drive.Wheels do
		wheel.Weld.C0 = wheel.Base
	end
	for _, smoke in drive.Smoke do
		smoke:Destroy()
	end
	for _, skid in drive.Skids do
		local left, right = skid.Attachment0, skid.Attachment1
		skid:Destroy()
		if left then
			left:Destroy()
		end
		if right then
			right:Destroy()
		end
	end
	if drive.Nitro then
		CarFx.clearFlames(drive.Nitro)
	end
	for lamp, base in drive.Lamps do
		lamp.Color = base
	end
	local brakeGlow = drive.BrakeGlow
	if brakeGlow then
		local rear = brakeGlow.Parent
		brakeGlow:Destroy()
		if rear then
			rear:Destroy()
		end
	end
	for _, ring in drive.Rings do
		local point = ring.Parent
		ring:Destroy()
		if point then
			point:Destroy()
		end
	end
	if drive.Engine then
		drive.Engine:Destroy()
	end
	if drive.Skid then
		drive.Skid:Destroy()
	end
	Sfx.duck(RENDER_STEP, false)
	lookBack = false
	unfade({})
	GuiService.TouchControlsEnabled = true
	InputController.setMode("OnFoot")
	local found = controls()
	if found then
		found:Enable()
	end
	local body = humanoid()
	if body then
		body:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
	end
	local camera = workspace.CurrentCamera
	if camera then
		camera.CameraType = Enum.CameraType.Custom
		camera.CameraSubject = body
		camera.FieldOfView = CAMERA.FovBase
	end
	HudController.setDriving(nil)
end

local function begin(model: Model)
	stop()
	local sim = VehicleSim.new(model)
	local drive = buildVisual(model, sim)
	current = drive
	Sfx.duck(RENDER_STEP, true, Audio.DriveDuckShare)
	-- Disabling the controls alone leaves the dynamic thumbstick's ring on screen under the steer pads.
	GuiService.TouchControlsEnabled = false
	InputController.setMode("Driving")
	local found = controls()
	if found then
		found:Disable()
	end
	local body = humanoid()
	if body then
		body:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
	end
	local camera = workspace.CurrentCamera
	if camera then
		camera.CameraType = Enum.CameraType.Scriptable
	end
	local stats = Vehicles.ById[sim.Id]
	HudController.setDriving({ Id = sim.Id, TopSpeed = stats.TopSpeed, Class = stats.Class, NitroSeconds = stats.NitroSeconds })
	table.insert(drive.Connections, RunService.PreSimulation:Connect(step))
	table.insert(drive.Connections, model.AncestryChanged:Connect(function()
		if not model:IsDescendantOf(workspace) then
			stop()
		end
	end))
	RunService:BindToRenderStep(RENDER_STEP, Enum.RenderPriority.Camera.Value + 1, render)
	playOnce(SOUND.Door, drive.Chassis)
end

local function onSeated(active: boolean, seat: BasePart?)
	if active and seat and seat.Name == DRIVER_SEAT then
		local model = seat.Parent
		if model and model:IsA("Model") and model:GetAttribute("OwnerId") == player.UserId then
			begin(model)
			return
		end
	end
	if not active then
		stop()
	end
end

local function hookCharacter(character: Model)
	for _, hook in characterHooks do
		hook:Disconnect()
	end
	table.clear(characterHooks)
	stop()
	local body = character:WaitForChild("Humanoid", World.Runtime.CharacterWaitSeconds)
	if body and body:IsA("Humanoid") then
		-- SeatPart, not Seated: Seated fires once with a nil seat when the weld arrives before the car has streamed in.
		table.insert(characterHooks, body:GetPropertyChangedSignal("SeatPart"):Connect(function()
			onSeated(body.SeatPart ~= nil, body.SeatPart)
		end))
		table.insert(characterHooks, body.Died:Connect(stop))
		if body.SeatPart then
			onSeated(true, body.SeatPart)
		end
	end
end

-- Hair and hats poked through the Bean's low roof; every client hides them on anyone seated in a car.
local function setHats(character: Model, hidden: boolean)
	for _, item in character:GetChildren() do
		local handle = if item:IsA("Accessory") then item:FindFirstChild("Handle") else nil
		if handle and handle:IsA("BasePart") then
			handle.LocalTransparencyModifier = if hidden then 1 else 0
		end
	end
end

local function watchRider(character: Model)
	local body = character:WaitForChild("Humanoid", World.Runtime.CharacterWaitSeconds)
	if not body or not body:IsA("Humanoid") then
		return
	end
	local function refresh()
		local seat = body.SeatPart
		local car = seat and seat.Parent
		setHats(character, car ~= nil and car:GetAttribute("VehicleId") ~= nil)
	end
	body:GetPropertyChangedSignal("SeatPart"):Connect(refresh)
	refresh()
end

local function watchPlayer(other: Player)
	table.insert(connections, other.CharacterAdded:Connect(watchRider))
	if other.Character then
		task.spawn(watchRider, other.Character)
	end
end

local function request(name: string, ...: any): (boolean, any)
	if busy then
		return false, Net.Reason.Busy
	end
	busy = true
	local ok, result = Net.request(name, ...)
	busy = false
	if not ok and result ~= Net.Reason.Busy then
		NotificationController.toast(Preview.reason(result), "bad")
	end
	return ok, result
end

local function enter()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if current or not root or not root:IsA("BasePart") then
		return
	end
	if VehicleController.riding() then
		task.spawn(request, "ExitCar")
	elseif VehicleController.nearCar(root.Position) then
		task.spawn(request, "EnterCar")
	else
		local owner = VehicleController.nearRide(root.Position)
		if owner then
			task.spawn(request, "RideCar", owner)
		end
	end
end

local function exit()
	if current then
		task.spawn(request, "ExitCar")
	end
end

local function horn()
	local drive = current
	if drive then
		playOnce(VehicleController.hornKey(drive.Model), drive.Chassis)
		CarFx.flash(drive.Model)
		Net.send("CarHorn")
	end
end

local function valet()
	if current then
		return
	end
	task.spawn(function()
		local ok, endsAt = request("Valet")
		if ok and type(endsAt) == "number" then
			HudController.setCooldown("Valet", endsAt, Balance.ValetCooldownSeconds)
		end
	end)
end

local function describe(): { [string]: any }?
	local drive = current
	if not drive then
		return nil
	end
	local chassis = drive.Chassis
	local velocity = chassis.AssemblyLinearVelocity
	local position = chassis.Position
	return {
		Id = drive.Sim.Id,
		Speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude,
		Forward = drive.Sim.Forward,
		Grounded = drive.Sim.Grounded,
		Nitro = drive.Sim.Nitro,
		Boosting = drive.Sim.Boosting,
		Steer = drive.Sim.Steer,
		Up = chassis.CFrame.UpVector.Y,
		Flips = drive.Sim.Flips,
		Position = { position.X, position.Y, position.Z },
		Owner = chassis.ReceiveAge == 0,
		Shown = drive.Shown,
		GripFactor = drive.Sim.GripFactor,
	}
end

local function registerCommands()
	ClientTestBus.register("carState", function()
		return { Driving = current ~= nil, Car = describe(), Scripted = scripted ~= nil, SpeedFactor = speedFactor }
	end)
	ClientTestBus.register("carDrive", function(arguments: ClientTestBus.Arguments)
		if arguments.Clear then
			scripted = nil
			return true
		end
		scripted = {
			Throttle = arguments.Throttle or 0,
			Steer = arguments.Steer or 0,
			Handbrake = arguments.Handbrake == true,
			Nitro = arguments.Nitro == true,
		}
		return true
	end)
	ClientTestBus.register("carCheat", function(arguments: ClientTestBus.Arguments)
		speedFactor = arguments.Factor or 1
		return speedFactor
	end)
	ClientTestBus.register("carEnter", function()
		enter()
		return true
	end)
	ClientTestBus.register("carExit", function()
		exit()
		return true
	end)
	ClientTestBus.register("rideFriendsOnly", function(arguments: ClientTestBus.Arguments)
		Balance.RideFriendsOnly = arguments.On ~= false
		return Balance.RideFriendsOnly
	end)
	ClientTestBus.register("carLookBack", function(arguments: ClientTestBus.Arguments)
		lookBack = arguments.On == true
		return lookBack
	end)
end

-- Rainbow underglow cycles here, on one beat that runs only while a tagged light or strip exists.
local rainbow: { [Instance]: boolean } = {}
local rainbowBeat: RBXScriptConnection? = nil

local function rainbowStep()
	local glow = Looks.Underglow
	local color = Color3.fromHSV((os.clock() / glow.RainbowSeconds) % 1, glow.RainbowSaturation, 1)
	for item in rainbow do
		(item :: any).Color = color
	end
end

local function watchRainbow(item: Instance, on: boolean)
	rainbow[item] = if on and (item:IsA("BasePart") or item:IsA("Light")) then true else nil
	if next(rainbow) and not rainbowBeat then
		rainbowBeat = RunService.Heartbeat:Connect(rainbowStep)
	elseif not next(rainbow) and rainbowBeat then
		rainbowBeat:Disconnect()
		rainbowBeat = nil
	end
end

function VehicleController.init()
	registerCommands()
end

function VehicleController.start()
	table.insert(connections, InputController.on("EnterCar", enter))
	for _, other in Players:GetPlayers() do
		task.spawn(learnFriend, other)
	end
	table.insert(connections, Players.PlayerAdded:Connect(learnFriend))
	table.insert(connections, Players.PlayerRemoving:Connect(function(other: Player)
		friends[other.UserId] = nil
	end))
	table.insert(connections, InputController.on("ExitCar", exit))
	table.insert(connections, InputController.on("Horn", horn))
	table.insert(connections, InputController.on("Valet", valet))
	table.insert(connections, InputController.on("LookBack", function()
		lookBack = true
	end))
	table.insert(connections, InputController.Released:Connect(function(name: string)
		if name == "LookBack" then
			lookBack = false
		end
	end))
	local function refreshValet()
		local endsAt = StateController.get({ "Session", "ValetAt" })
		if type(endsAt) == "number" and endsAt > StateController.serverNow() then
			HudController.setCooldown("Valet", endsAt, Balance.ValetCooldownSeconds)
		end
	end
	refreshValet()
	StateController.observe({ "Session", "ValetAt" }, refreshValet)
	table.insert(connections, player.CharacterAdded:Connect(hookCharacter))
	if player.Character then
		task.spawn(hookCharacter, player.Character)
	end
	table.insert(connections, Players.PlayerAdded:Connect(watchPlayer))
	for _, other in Players:GetPlayers() do
		watchPlayer(other)
	end
	local tag = Looks.Underglow.RainbowTag
	table.insert(connections, CollectionService:GetInstanceAddedSignal(tag):Connect(function(item: Instance)
		watchRainbow(item, true)
	end))
	table.insert(connections, CollectionService:GetInstanceRemovedSignal(tag):Connect(function(item: Instance)
		watchRainbow(item, false)
	end))
	for _, item in CollectionService:GetTagged(tag) do
		watchRainbow(item, true)
	end
end

function VehicleController.stop()
	stop()
	for _, connection in connections do
		if type(connection) == "function" then
			connection()
		else
			connection:Disconnect()
		end
	end
	table.clear(connections)
	for _, hook in characterHooks do
		hook:Disconnect()
	end
	table.clear(characterHooks)
	if rainbowBeat then
		rainbowBeat:Disconnect()
		rainbowBeat = nil
	end
	table.clear(rainbow)
end

return VehicleController

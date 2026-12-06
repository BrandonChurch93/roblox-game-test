--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Net = require(Shared.Net)
local Spring = require(Shared.Spring)
local VehicleSim = require(Shared.VehicleSim)
local Audio = require(Shared.Config.Audio) :: any
local Balance = require(Shared.Config.Balance) :: any
local Looks = require(Shared.Config.VehicleLooks) :: any
local Physics = require(Shared.Config.VehiclePhysics) :: any
local Vehicles = require(Shared.Config.Vehicles) :: any
local World = require(Shared.Config.World) :: any
local UI = script.Parent.Parent:WaitForChild("UI")
local Preview = require(UI.Preview)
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
	LastVertical: number,
	WasAir: boolean,
	Smoke: { ParticleEmitter },
	Flame: ParticleEmitter?,
	Engine: Sound?,
	Shown: number,
	CameraAt: Vector3?,
	Flat: Vector3,
	Fov: number,
	Params: RaycastParams,
	Connections: { RBXScriptConnection },
}

local CAMERA = Physics.Camera
local VISUAL = Physics.Visual
local SOUND = Physics.Sound
local STEER = Physics.Steer
local SUSPENSION = Physics.Suspension
local RENDER_STEP = "HatchBayCar"
local DRIVER_SEAT: string = Looks.Parts.DriverSeat
local TINY = 1e-3

local player = Players.LocalPlayer
local current: Drive? = nil
local scripted: VehicleSim.Input? = nil
local speedFactor = 1
local lookBack = false
local busy = false
local connections: { any } = {}
local characterHooks: { RBXScriptConnection } = {}

local function blend(rate: number, dt: number): number
	return 1 - math.exp(-rate * dt)
end

local function soundId(key: string): string?
	local track = Audio.Tracks[key]
	return if track then "rbxassetid://" .. tostring(track.AssetId) else nil
end

local function playOnce(key: string, parent: Instance)
	local id = soundId(key)
	if not id then
		return
	end
	local sound = Instance.new("Sound")
	sound.SoundId = id
	sound.Volume = Audio.Volume.Effects * (Audio.Tracks[key].Volume or 1)
	sound.Parent = parent
	sound:Play()
	sound.Ended:Once(function()
		sound:Destroy()
	end)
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
	for _, wheel in sim.Wheels do
		if not wheel.Front then
			table.insert(smoke, emitter(
				wheel.Point,
				VISUAL.SmokeTexture,
				ColorSequence.new(Color3.fromHex(VISUAL.SmokeColor)),
				NumberSequence.new(VISUAL.SmokeSizeStuds[1], VISUAL.SmokeSizeStuds[2]),
				NumberRange.new(VISUAL.SmokeLifeSeconds[1], VISUAL.SmokeLifeSeconds[2]),
				NumberRange.new(VISUAL.SmokeSpeed[1], VISUAL.SmokeSpeed[2])
			))
		end
	end
	local exhaust = body and body:FindFirstChild(Looks.Parts.Exhaust)
	local flame: ParticleEmitter? = nil
	if exhaust and exhaust:IsA("Attachment") and sim.Stats.NitroSeconds > 0 then
		flame = emitter(
			exhaust,
			VISUAL.FlameTexture,
			ColorSequence.new(Color3.fromHex(VISUAL.FlameColors[1]), Color3.fromHex(VISUAL.FlameColors[2])),
			NumberSequence.new(VISUAL.FlameSizeStuds[1], VISUAL.FlameSizeStuds[2]),
			NumberRange.new(VISUAL.FlameLifeSeconds[1], VISUAL.FlameLifeSeconds[2]),
			NumberRange.new(VISUAL.FlameSpeed[1], VISUAL.FlameSpeed[2])
		)
		flame.EmissionDirection = Enum.NormalId.Back
		flame.LightEmission = 1
	end
	local engine: Sound? = nil
	local engineId = soundId(SOUND.EngineLoop)
	if engineId then
		local sound = Instance.new("Sound")
		sound.Name = "Engine"
		sound.SoundId = engineId
		sound.Looped = true
		sound.Volume = SOUND.Volume
		sound.PlaybackSpeed = SOUND.IdleSpeed
		sound.Parent = chassis
		sound:Play()
		engine = sound
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { model, player.Character :: Instance }
	params.CollisionGroup = Physics.CollisionGroups.Vehicles
	params.IgnoreWater = true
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
		LastVertical = 0,
		WasAir = false,
		Smoke = smoke,
		Flame = flame,
		Engine = engine,
		Shown = 0,
		CameraAt = nil,
		Flat = if flat.Magnitude > TINY then flat.Unit else -Vector3.zAxis,
		Fov = CAMERA.FovBase,
		Params = params,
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
	drive.LastForward = forward
	local air = sim.Grounded < Physics.Drive.MinGroundedWheels
	drive.Roll.Target = if air then 0 else math.clamp(-forward * yaw / g * VISUAL.RollDegPerG, -VISUAL.RollMaxDeg, VISUAL.RollMaxDeg)
	drive.Pitch.Target = if air then 0 else math.clamp(along / g * VISUAL.PitchDegPerG, -VISUAL.PitchMaxDeg, VISUAL.PitchMaxDeg)
	if drive.WasAir and not air then
		drive.Squash:impulse(math.min(drive.LastVertical, 0) * VISUAL.SquashPerSpeed * VISUAL.SpringHz)
	end
	drive.WasAir = air
	drive.LastVertical = velocity.Y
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
	if drive.Flame then
		drive.Flame.Rate = if sim.Boosting then VISUAL.FlameRate else 0
	end
	local engine = drive.Engine
	if engine then
		local pitchTarget = SOUND.IdleSpeed + (SOUND.TopPitch - SOUND.IdleSpeed) * share
		engine.PlaybackSpeed += (pitchTarget - engine.PlaybackSpeed) * blend(SOUND.ResponseRate, dt)
	end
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
	local speed = math.abs(drive.Sim.Forward)
	local back = CAMERA.BackStuds + CAMERA.BackPerSpeed * speed
	local target = chassis.Position - heading * back + Vector3.yAxis * CAMERA.UpStuds
	local at = drive.CameraAt
	at = if at then at:Lerp(target, blend(CAMERA.Stiffness, dt)) else target
	drive.CameraAt = at
	local focus = chassis.Position + heading * CAMERA.LookAheadStuds + Vector3.yAxis * CAMERA.LookUpStuds
	local reach = (at :: Vector3) - focus
	local position = at :: Vector3
	if reach.Magnitude > TINY then
		local hit = workspace:Raycast(focus, reach, drive.Params)
		if hit then
			local pulled = math.max(hit.Distance - CAMERA.CollisionPadStuds, CAMERA.MinDistanceStuds)
			position = focus + reach.Unit * pulled
		end
	end
	camera.CFrame = CFrame.lookAt(position, focus)
	local share = math.clamp(speed / drive.Sim.Stats.TopSpeed, 0, 1)
	local fov = CAMERA.FovBase + (CAMERA.FovMax - CAMERA.FovBase) * share + (if drive.Sim.Boosting then CAMERA.FovNitroKick else 0)
	drive.Fov += (fov - drive.Fov) * blend(CAMERA.FovResponse, dt)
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
end

local function step(dt: number)
	local drive = current
	if drive and drive.Chassis.Parent then
		drive.Sim.SpeedFactor = speedFactor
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
	if drive.Flame then
		drive.Flame:Destroy()
	end
	if drive.Engine then
		drive.Engine:Destroy()
	end
	lookBack = false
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
	HudController.setDriving({ TopSpeed = stats.TopSpeed, Class = stats.Class, NitroSeconds = stats.NitroSeconds })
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
		table.insert(characterHooks, body.Seated:Connect(onSeated))
		table.insert(characterHooks, body.Died:Connect(stop))
		if body.SeatPart then
			onSeated(true, body.SeatPart)
		end
	end
end

local function request(name: string): (boolean, any)
	if busy then
		return false, Net.Reason.Busy
	end
	busy = true
	local ok, result = Net.request(name)
	busy = false
	if not ok and result ~= Net.Reason.Busy then
		NotificationController.toast(Preview.reason(result), "bad")
	end
	return ok, result
end

local function enter()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if current or not root or not root:IsA("BasePart") or not VehicleController.nearCar(root.Position) then
		return
	end
	task.spawn(request, "EnterCar")
end

local function exit()
	if current then
		task.spawn(request, "ExitCar")
	end
end

local function horn()
	local drive = current
	if drive then
		playOnce(SOUND.Horn, drive.Chassis)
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
	ClientTestBus.register("carLookBack", function(arguments: ClientTestBus.Arguments)
		lookBack = arguments.On == true
		return lookBack
	end)
end

function VehicleController.init()
	registerCommands()
end

function VehicleController.start()
	table.insert(connections, InputController.on("EnterCar", enter))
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
end

return VehicleController

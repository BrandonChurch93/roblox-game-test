--!strict
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local SoundMix = require(Shared.SoundMix)
local Audio = require(Shared.Config.Audio) :: any
local VfxConfig = require(Shared.Config.Vfx) :: any
local UI = script.Parent.Parent:WaitForChild("UI")
local Motion = require(UI.Motion)
local Sfx = require(UI.Sfx)
local ClientTestBus = require(script.Parent.ClientTestBus)
local StateController = require(script.Parent.StateController)
local WorldFx = require(script.Parent.WorldFx)

local WeatherFx = {}

type Sheet = { Part: Part, Emitter: ParticleEmitter, Rate: number }
type Ribbon = { Beam: Beam, From: Attachment, To: Attachment, Width: number, Phase: number }

local CONFIG = VfxConfig.Weather
local RAIN = CONFIG.Rain
local SPLASH = CONFIG.Splash
local SHIMMER = CONFIG.Shimmer
local FOG = CONFIG.FogBank
local BOLT = CONFIG.Lightning
local AURORA = CONFIG.Aurora
local SOUND = Audio.Weather
local STEP_SECONDS: number = 1 / CONFIG.UpdateHz
local ZONE_PATH = { "Session", "Zone" }
local TAU = 2 * math.pi
local FULL = 1

local player = Players.LocalPlayer
local rng = Random.new()
local folder: Folder? = nil
local sheets: { [string]: Sheet } = {}
local ribbons: { Ribbon } = {}
local auroraHost: Part? = nil
local beds: { [string]: Sound } = {}
local connection: RBXScriptConnection? = nil
local elapsed = 0
local probeElapsed = 0
local groundY: number? = nil
local nextStrike: number? = nil
local nextCall: { [string]: number } = {}
local strikes = 0
local lastStrike: { [string]: any }? = nil
local flashUntil = 0

local function range(pair: { number }): NumberRange
	return NumberRange.new(pair[1], pair[2] or pair[1])
end

local function sequence(values: { number }): NumberSequence
	if #values == 1 then
		return NumberSequence.new(values[1])
	end
	local points = {}
	for index, value in values do
		table.insert(points, NumberSequenceKeypoint.new((index - 1) / (#values - 1), value))
	end
	return NumberSequence.new(points)
end

local function holder(name: string, size: Vector3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = size
	part.Parent = folder
	return part
end

local function sheet(name: string, area: number, build: (ParticleEmitter) -> ()): Sheet
	local part = holder(name, Vector3.new(area, 0.2, area))
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = CONFIG.Texture
	emitter.Rate = 0
	emitter.LightInfluence = 1
	emitter.Rotation = NumberRange.new(0, 360)
	build(emitter)
	emitter.Parent = part
	local made = { Part = part, Emitter = emitter, Rate = 0 }
	sheets[name] = made
	return made
end

local function buildSheets()
	sheet("Rain", RAIN.AreaStuds, function(emitter)
		emitter.EmissionDirection = Enum.NormalId.Bottom
		emitter.Orientation = Enum.ParticleOrientation.VelocityParallel
		emitter.Rotation = NumberRange.new(0)
		emitter.Color = ColorSequence.new(Color3.fromHex(RAIN.Color))
		emitter.Size = NumberSequence.new(RAIN.SizeStuds)
		emitter.Squash = NumberSequence.new(RAIN.StretchSquash)
		emitter.Transparency = NumberSequence.new(RAIN.Transparency)
		emitter.Speed = range(RAIN.Speed)
		emitter.Lifetime = NumberRange.new(RAIN.LifeSeconds)
		emitter.Acceleration = Vector3.new(RAIN.DriftStuds[1], RAIN.DriftStuds[2], RAIN.DriftStuds[3])
	end)
	sheet("Splash", SPLASH.AreaStuds, function(emitter)
		emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
		emitter.EmissionDirection = Enum.NormalId.Top
		emitter.Color = ColorSequence.new(Color3.fromHex(SPLASH.Color))
		emitter.Size = sequence(SPLASH.SizeStuds)
		emitter.Transparency = sequence(SPLASH.Transparency)
		emitter.Speed = NumberRange.new(0)
		emitter.Lifetime = NumberRange.new(SPLASH.LifeSeconds)
	end)
	sheet("Shimmer", SHIMMER.AreaStuds, function(emitter)
		emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
		emitter.EmissionDirection = Enum.NormalId.Top
		emitter.Color = ColorSequence.new(Color3.fromHex(SHIMMER.Color))
		emitter.Size = sequence(SHIMMER.SizeStuds)
		emitter.Transparency = sequence(SHIMMER.Transparency)
		emitter.Speed = range(SHIMMER.RiseStuds)
		emitter.Lifetime = range(SHIMMER.LifeSeconds)
		emitter.LightInfluence = 0
	end)
	sheet("FogBank", FOG.AreaStuds, function(emitter)
		emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
		emitter.EmissionDirection = Enum.NormalId.Top
		emitter.SpreadAngle = Vector2.new(90, 90)
		emitter.Color = ColorSequence.new(Color3.fromHex(FOG.Color))
		emitter.Size = sequence(FOG.SizeStuds)
		emitter.Transparency = sequence(FOG.Transparency)
		emitter.Speed = range(FOG.DriftStuds)
		emitter.Lifetime = range(FOG.LifeSeconds)
	end)
end

local function setRate(name: string, rate: number)
	local found = sheets[name]
	if found and found.Rate ~= rate then
		found.Rate = rate
		found.Emitter.Rate = rate
	end
end

local function rootPosition(): Vector3?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.Position else nil
end

local function isDry(): boolean
	local zone = StateController.get(ZONE_PATH)
	if zone and table.find(CONFIG.DryZones, zone) then
		return true
	end
	local at = rootPosition()
	return at ~= nil and SoundMix.inHouse(at.X, at.Z)
end

local function probeGround(eye: Vector3)
	local world = workspace:FindFirstChild("World")
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = if world then { world, workspace.Terrain } else { workspace.Terrain }
	local hit = workspace:Raycast(eye, Vector3.yAxis * -CONFIG.GroundProbeStuds, params)
	groundY = if hit then hit.Position.Y else nil
end

local function placeSheets(eye: Vector3)
	local floor = groundY or (eye.Y - RAIN.HeightStuds)
	local rain = sheets.Rain
	if rain then
		rain.Part.CFrame = CFrame.new(eye.X, math.max(eye.Y, floor) + RAIN.HeightStuds, eye.Z)
	end
	for name, lift in { Splash = SPLASH.LiftStuds, Shimmer = 0, FogBank = FOG.LiftStuds } do
		local found = sheets[name]
		if found then
			found.Part.CFrame = CFrame.new(eye.X, floor + lift, eye.Z)
		end
	end
end

local function colorAt(t: number): Color3
	local colors = AURORA.Colors
	local scaled = (t % 1) * #colors
	local index = math.floor(scaled)
	local a = Color3.fromHex(colors[index % #colors + 1])
	local b = Color3.fromHex(colors[(index + 1) % #colors + 1])
	return a:Lerp(b, scaled - index)
end

local function buildAurora()
	local host = holder("AuroraHost", Vector3.one)
	auroraHost = host
	for index = 1, AURORA.Ribbons do
		local from = Instance.new("Attachment")
		from.Parent = host
		local to = Instance.new("Attachment")
		to.Parent = host
		local beam = Instance.new("Beam")
		beam.Attachment0 = from
		beam.Attachment1 = to
		beam.FaceCamera = true
		beam.Texture = CONFIG.Texture
		beam.TextureMode = Enum.TextureMode.Stretch
		beam.TextureLength = 1
		beam.LightEmission = AURORA.LightEmission
		beam.LightInfluence = 0
		beam.Segments = AURORA.Segments
		local width = AURORA.WidthStuds[1] + (AURORA.WidthStuds[2] - AURORA.WidthStuds[1]) * (index - 1) / math.max(AURORA.Ribbons - 1, 1)
		beam.Width0 = width
		beam.Width1 = width
		beam.Parent = host
		table.insert(ribbons, { Beam = beam, From = from, To = to, Width = width, Phase = rng:NextNumber() })
	end
end

local function dropAurora()
	if auroraHost then
		auroraHost:Destroy()
		auroraHost = nil
	end
	table.clear(ribbons)
end

local function poseAurora(eye: Vector3, share: number, now: number)
	if share <= 0 then
		dropAurora()
		return
	end
	if not auroraHost then
		buildAurora()
	end
	local host = auroraHost :: Part
	host.CFrame = CFrame.new(eye.X, eye.Y + AURORA.HeightStuds, eye.Z - AURORA.DistanceStuds)
	local sway = if Motion.isReduced() then CONFIG.ReducedShare else FULL
	local fade = {}
	for _, value in AURORA.Transparency do
		table.insert(fade, 1 - (1 - value) * share)
	end
	local transparency = sequence(fade)
	local count = #ribbons
	for index, ribbon in ribbons do
		local depth = (index - (count + 1) / 2) / count
		local half = AURORA.SpanStuds / 2
		local wave = math.sin(TAU * (now / AURORA.SwaySeconds + ribbon.Phase))
		local row = depth * AURORA.RowStuds
		ribbon.From.Position = Vector3.new(-half, depth * AURORA.CurveStuds, row)
		ribbon.To.Position = Vector3.new(half, -depth * AURORA.CurveStuds, row)
		ribbon.Beam.CurveSize0 = AURORA.CurveStuds * wave * sway
		ribbon.Beam.CurveSize1 = -AURORA.CurveStuds * wave * sway
		local t = now / AURORA.DriftSeconds + ribbon.Phase
		ribbon.Beam.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, colorAt(t)),
			ColorSequenceKeypoint.new(0.5, colorAt(t + 1 / 3)),
			ColorSequenceKeypoint.new(1, colorAt(t + 2 / 3)),
		})
		ribbon.Beam.Transparency = transparency
	end
end

local function flash(on: boolean)
	local correction = Lighting:FindFirstChild("ColorCorrection")
	if correction and correction:IsA("ColorCorrectionEffect") then
		correction.Brightness = if on then BOLT.FlashBrightness else 0
	end
end

local function boltModel(top: Vector3, foot: Vector3): Model
	local model = Instance.new("Model")
	model.Name = "Bolt"
	local points = {}
	for index = 0, BOLT.Segments do
		local point = top:Lerp(foot, index / BOLT.Segments)
		if index > 0 and index < BOLT.Segments then
			point += Vector3.new(rng:NextNumber(-BOLT.JagStuds, BOLT.JagStuds), 0, rng:NextNumber(-BOLT.JagStuds, BOLT.JagStuds))
		end
		table.insert(points, point)
	end
	for index = 1, #points - 1 do
		local a, b = points[index], points[index + 1]
		local part = Instance.new("Part")
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Material = Enum.Material.Neon
		part.Color = Color3.fromHex(BOLT.Color)
		part.Size = Vector3.new(BOLT.WidthStuds, BOLT.WidthStuds, (b - a).Magnitude)
		part.CFrame = CFrame.lookAt((a + b) / 2, b)
		part.Parent = model
	end
	return model
end

function WeatherFx.strike(): { [string]: any }
	local camera = workspace.CurrentCamera
	local eye = if camera then camera.CFrame.Position else Vector3.zero
	local angle = rng:NextNumber(0, TAU)
	local distance = rng:NextNumber(BOLT.DistanceStuds[1], BOLT.DistanceStuds[2])
	local floor = groundY or eye.Y
	local foot = Vector3.new(eye.X + math.cos(angle) * distance, floor, eye.Z + math.sin(angle) * distance)
	local model = boltModel(foot + Vector3.yAxis * BOLT.TopStuds, foot)
	local reduced = Motion.isReduced()
	model.Parent = folder
	task.spawn(function()
		local flickers = if reduced then 1 else BOLT.Flickers
		for index = 1, flickers do
			for _, part in model:GetChildren() do
				(part :: BasePart).Transparency = 0
			end
			if not reduced then
				flash(true)
			end
			task.wait(BOLT.FlashSeconds)
			for _, part in model:GetChildren() do
				(part :: BasePart).Transparency = 1
			end
			flash(false)
			if index < flickers then
				task.wait(BOLT.FlashSeconds)
			end
		end
		model:Destroy()
	end)
	local delay = math.min(distance / BOLT.SoundStudsPerSecond, BOLT.RumbleMaxDelaySeconds)
	task.delay(delay, function()
		Sfx.play(SOUND.Thunder, nil, "Ambient")
	end)
	strikes += 1
	flashUntil = os.clock() + BOLT.FlashSeconds * BOLT.Flickers * 2
	lastStrike = { Distance = distance, RumbleDelay = delay, Reduced = reduced }
	return lastStrike :: { [string]: any }
end

local function refreshBeds(shares: { [string]: number }, dry: boolean)
	local wanted: { [string]: number } = {}
	for id, share in shares do
		local key = SOUND.Beds[id]
		if key then
			wanted[key] = math.max(wanted[key] or 0, share)
		end
	end
	for key, share in wanted do
		local sound = beds[key]
		if not sound then
			local made = Sfx.make(key, "Ambient")
			if not made then
				continue
			end
			made:SetAttribute("Full", made.Volume)
			made.Looped = true
			made.Volume = 0
			made:Play()
			beds[key] = made
			sound = made
		end
		local live = sound :: Sound
		local full = live:GetAttribute("Full")
		live.Volume = (if type(full) == "number" then full else FULL) * share * (if dry then SOUND.IndoorShare else FULL)
	end
	for key, sound in beds do
		if not wanted[key] then
			sound:Destroy()
			beds[key] = nil
		end
	end
end

local function refreshCalls(shares: { [string]: number }, now: number)
	for id, call in SOUND.Calls do
		if (shares[id] or 0) < FULL then
			nextCall[id] = nil
		else
			local due = nextCall[id]
			if not due or now >= due then
				if due then
					Sfx.play(call.Track, nil, "Ambient")
				end
				nextCall[id] = now + (if due then rng:NextNumber(call.MinSeconds, call.MaxSeconds) else 0)
			end
		end
	end
end

local function refreshStrikes(shares: { [string]: number }, now: number)
	if (shares.thunderstorm or 0) < FULL then
		nextStrike = nil
		return
	end
	local due = nextStrike
	if due and now >= due then
		WeatherFx.strike()
	end
	if not due or now >= due then
		nextStrike = now + rng:NextNumber(BOLT.EverySeconds[1], BOLT.EverySeconds[2])
	end
end

local function update()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local eye = camera.CFrame.Position
	local now = os.clock()
	local shares = WorldFx.weatherShares()
	local dry = isDry()
	local soften = if Motion.isReduced() then CONFIG.ReducedShare else FULL
	local wet = if dry then 0 else soften
	local rain, splash = 0, 0
	for id, share in shares do
		rain += (RAIN.Rate[id] or 0) * share
		splash += (SPLASH.Rate[id] or 0) * share
	end
	setRate("Rain", rain * wet)
	setRate("Splash", splash * wet)
	setRate("Shimmer", SHIMMER.Rate * (shares.heatwave or 0) * wet)
	setRate("FogBank", FOG.Rate * (shares.fog or 0) * wet)
	placeSheets(eye)
	poseAurora(eye, shares.aurora or 0, now)
	refreshBeds(shares, dry)
	refreshCalls(shares, now)
	refreshStrikes(shares, now)
end

function WeatherFx.state(): { [string]: any }
	local rates = {}
	for name, found in sheets do
		rates[name] = found.Rate
	end
	local volumes = {}
	for key, sound in beds do
		volumes[key] = { Volume = sound.Volume, Playing = sound.IsPlaying, Loaded = sound.IsLoaded }
	end
	return {
		Shares = WorldFx.weatherShares(),
		Rates = rates,
		Ribbons = #ribbons,
		Beds = volumes,
		Strikes = strikes,
		LastStrike = lastStrike,
		Flashing = os.clock() < flashUntil,
		GroundY = groundY,
		Dry = isDry(),
		Lamps = WorldFx.lampsOn(),
	}
end

function WeatherFx.init()
	ClientTestBus.register("weatherFx", function(arguments: ClientTestBus.Arguments)
		if arguments.Strike then
			WeatherFx.strike()
		end
		update()
		return WeatherFx.state()
	end)
end

function WeatherFx.start()
	local made = Instance.new("Folder")
	made.Name = "WeatherFx"
	made.Parent = workspace
	folder = made
	buildSheets()
	connection = RunService.Heartbeat:Connect(function(dt: number)
		elapsed += dt
		probeElapsed += dt
		local camera = workspace.CurrentCamera
		if camera and probeElapsed >= CONFIG.ProbeSeconds then
			probeElapsed = 0
			probeGround(camera.CFrame.Position)
		end
		if elapsed >= STEP_SECONDS then
			elapsed = 0
			update()
		elseif camera then
			placeSheets(camera.CFrame.Position)
		end
	end)
end

function WeatherFx.stop()
	if connection then
		connection:Disconnect()
		connection = nil
	end
	flash(false)
	dropAurora()
	for _, sound in beds do
		sound:Destroy()
	end
	table.clear(beds)
	table.clear(sheets)
	if folder then
		folder:Destroy()
		folder = nil
	end
end

return WeatherFx

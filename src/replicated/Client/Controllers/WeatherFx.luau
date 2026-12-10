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

type Sheet = { Part: Part, Emitters: { ParticleEmitter }, Rate: number }
type Ribbon = { Beam: Beam, From: Attachment, To: Attachment, Curtain: number, Stripe: number }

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
local WET = CONFIG.Wet
local WET_MATERIAL = (Enum.Material :: any)[WET.Material]
local wetLevel = 0
local wetBusy = false
local wetScanAt = 0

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

local function topRate(rate: any): number
	if type(rate) == "number" then
		return rate
	end
	local top = 0
	for _, value in rate do
		top = math.max(top, value)
	end
	return top
end

local function sheet(name: string, area: number, rate: any, build: (ParticleEmitter) -> ())
	local part = holder(name, Vector3.new(area, 0.2, area))
	local emitters = {}
	for _ = 1, math.max(1, math.ceil(topRate(rate) / CONFIG.RateCapPerEmitter)) do
		local emitter = Instance.new("ParticleEmitter")
		emitter.Texture = CONFIG.Texture
		emitter.Rate = 0
		emitter.LightInfluence = 1
		emitter.Rotation = NumberRange.new(0, 360)
		build(emitter)
		emitter.Parent = part
		table.insert(emitters, emitter)
	end
	sheets[name] = { Part = part, Emitters = emitters, Rate = 0 }
end

local function buildSheets()
	sheet("Rain", RAIN.AreaStuds, RAIN.Rate, function(emitter)
		emitter.EmissionDirection = Enum.NormalId.Bottom
		emitter.Orientation = Enum.ParticleOrientation.VelocityParallel
		emitter.Rotation = NumberRange.new(0)
		emitter.Color = ColorSequence.new(Color3.fromHex(RAIN.Color))
		emitter.Size = NumberSequence.new(RAIN.SizeStuds)
		emitter.Squash = NumberSequence.new(RAIN.StretchSquash)
		emitter.Transparency = NumberSequence.new(RAIN.Transparency)
		emitter.LightInfluence = RAIN.LightInfluence
		emitter.Speed = range(RAIN.Speed)
		emitter.Lifetime = NumberRange.new(RAIN.LifeSeconds)
		emitter.Acceleration = Vector3.new(RAIN.DriftStuds[1], RAIN.DriftStuds[2], RAIN.DriftStuds[3])
	end)
	sheet("Splash", SPLASH.AreaStuds, SPLASH.Rate, function(emitter)
		emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
		emitter.EmissionDirection = Enum.NormalId.Top
		emitter.Color = ColorSequence.new(Color3.fromHex(SPLASH.Color))
		emitter.Size = sequence(SPLASH.SizeStuds)
		emitter.Transparency = sequence(SPLASH.Transparency)
		emitter.Speed = NumberRange.new(0)
		emitter.Lifetime = NumberRange.new(SPLASH.LifeSeconds)
	end)
	sheet("Shimmer", SHIMMER.AreaStuds, SHIMMER.Rate, function(emitter)
		emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
		emitter.EmissionDirection = Enum.NormalId.Top
		emitter.Color = ColorSequence.new(Color3.fromHex(SHIMMER.Color))
		emitter.Size = sequence(SHIMMER.SizeStuds)
		emitter.Transparency = sequence(SHIMMER.Transparency)
		emitter.Speed = range(SHIMMER.RiseStuds)
		emitter.Lifetime = range(SHIMMER.LifeSeconds)
		emitter.LightInfluence = 0
		emitter.LightEmission = SHIMMER.LightEmission
	end)
	sheet("FogBank", FOG.AreaStuds, FOG.Rate, function(emitter)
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
		for _, emitter in found.Emitters do
			emitter.Rate = rate / #found.Emitters
		end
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

local AURORA_COLORS = { Color3.fromHex(AURORA.Colors[1]), Color3.fromHex(AURORA.Colors[2]), Color3.fromHex(AURORA.Colors[3]) }

local function buildAurora()
	local host = holder("AuroraHost", Vector3.one)
	auroraHost = host
	for curtain = 1, AURORA.Curtains do
		for stripe = 1, AURORA.Stripes do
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
			beam.Width0 = AURORA.WidthStuds[1]
			beam.Width1 = AURORA.WidthStuds[2]
			beam.Parent = host
			table.insert(ribbons, { Beam = beam, From = from, To = to, Curtain = curtain, Stripe = stripe })
		end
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
	host.CFrame = CFrame.new(eye.X, eye.Y + AURORA.BaseStuds, eye.Z - AURORA.DistanceStuds)
	local sway = if Motion.isReduced() then CONFIG.ReducedShare else FULL
	local points = {}
	for _, pair in AURORA.Transparency do
		table.insert(points, NumberSequenceKeypoint.new(pair[1], 1 - (1 - pair[2]) * share))
	end
	local transparency = NumberSequence.new(points)
	local middle = (AURORA.Curtains + 1) / 2
	local center = (AURORA.Stripes + 1) / 2
	local phase = TAU * now / AURORA.SwaySeconds * sway
	for _, ribbon in ribbons do
		local row = ribbon.Curtain - middle
		local x = (ribbon.Stripe - center) * AURORA.GapStuds
		local z = row * AURORA.RowStuds + math.sin(ribbon.Stripe * AURORA.WaveStep + ribbon.Curtain + phase) * AURORA.WaveStuds
		local foot = row * AURORA.RowLiftStuds
		local tall = AURORA.TallStuds + math.sin(ribbon.Stripe * AURORA.TallStep + ribbon.Curtain + phase) * AURORA.TallSwayStuds
		ribbon.From.Position = Vector3.new(x, foot, z)
		ribbon.To.Position = Vector3.new(x, foot + tall, z)
		local drift = (0.5 + 0.5 * math.sin(TAU * now / AURORA.DriftSeconds + ribbon.Stripe + ribbon.Curtain)) * AURORA.DriftShare
		ribbon.Beam.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, AURORA_COLORS[1]:Lerp(AURORA_COLORS[2], drift)),
			ColorSequenceKeypoint.new(0.5, AURORA_COLORS[2]:Lerp(AURORA_COLORS[3], drift)),
			ColorSequenceKeypoint.new(1, AURORA_COLORS[3]:Lerp(AURORA_COLORS[2], drift)),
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

-- ahead and hold are for captures: a strike in front of the camera, held on screen.
function WeatherFx.strike(ahead: boolean?, hold: number?): { [string]: any }
	local camera = workspace.CurrentCamera
	local eye = if camera then camera.CFrame.Position else Vector3.zero
	local look = if camera then camera.CFrame.LookVector else Vector3.zAxis
	local angle = if ahead then math.atan2(look.Z, look.X) else rng:NextNumber(0, TAU)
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
			task.wait(hold or BOLT.FlashSeconds)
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

local function roadParts(): { BasePart }
	local list = {}
	local world = workspace:FindFirstChild("World")
	if not world then
		return list
	end
	for _, zone in world:GetChildren() do
		local roads = zone:FindFirstChild(WET.Folder)
		if roads then
			for _, item in roads:GetDescendants() do
				if item:IsA("BasePart") and item.Material == WET_MATERIAL then
					table.insert(list, item)
				end
			end
		end
	end
	return list
end

-- Thousands of road parts: the writes are spread over frames so a change of wetness never hitches.
local function applyWet(level: number)
	if wetBusy then
		return
	end
	wetBusy = true
	wetLevel = level
	task.spawn(function()
		for index, part in roadParts() do
			-- The dry value lives on the part: a weak table keyed by parts lost its entries when Luau collected the wrappers,
			-- so the wet value was read back as dry and every rescan stacked another level (roads at 1.875 after a storm, loop pass 1).
			local dry = part:GetAttribute(WET.DryAttribute)
			if type(dry) ~= "number" then
				dry = part.Reflectance
				part:SetAttribute(WET.DryAttribute, dry)
			end
			part.Reflectance = dry + level
			if index % WET.ChunkParts == 0 then
				task.wait()
			end
		end
		wetBusy = false
	end)
end

local function refreshWet(shares: { [string]: number }, now: number)
	local top, target = 0, 0
	for id, value in WET.Reflectance do
		top = math.max(top, value)
		target = math.max(target, value * (shares[id] or 0))
	end
	local step = top / WET.Steps
	local level = math.round(target / step) * step
	if level ~= wetLevel or (level > 0 and now >= wetScanAt) then
		wetScanAt = now + WET.RescanSeconds
		applyWet(level)
	end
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
	refreshWet(shares, now)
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
		Wet = wetLevel,
		Dry = isDry(),
		Lamps = WorldFx.lampsOn(),
	}
end

function WeatherFx.init()
	ClientTestBus.register("weatherFx", function(arguments: ClientTestBus.Arguments)
		if arguments.Strike then
			WeatherFx.strike(arguments.Ahead == true, if type(arguments.Hold) == "number" then arguments.Hold else nil)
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
	for _, part in roadParts() do
		local dry = part:GetAttribute(WET.DryAttribute)
		if type(dry) == "number" then
			part.Reflectance = dry
		end
	end
	wetLevel = 0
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

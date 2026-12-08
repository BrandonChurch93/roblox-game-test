--!strict
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Audio = require(Shared.Config.Audio) :: any
local Looks = require(Shared.Config.VehicleLooks) :: any
local Physics = require(Shared.Config.VehiclePhysics) :: any
local Sfx = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Sfx"))

local CarFx = {}

export type Flames = {
	Outer: { ParticleEmitter },
	Inner: { ParticleEmitter },
	Bits: { ParticleEmitter },
	Glows: { PointLight },
	Spots: { Attachment },
	BitRate: number,
}

type Watch = { Flames: Flames?, Connections: { RBXScriptConnection } }

local VISUAL = Physics.Visual
local SOUND = Physics.Sound
local SIGNALS = Looks.CarSignals
local GLOW = Looks.Underglow

local FLASH = Looks.SirenFlash
local OFF_MATERIAL: Enum.Material = (Enum.Material :: any)[FLASH.OffMaterial]

local player = Players.LocalPlayer
local watched: { [Model]: Watch } = {}
local connections: { RBXScriptConnection } = {}
local flashing: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any

-- A siren car honks its siren; otherwise the tuned horn names its Audio track, and a car with none honks the classic one.
function CarFx.hornKey(model: Model?): string
	local siren = model and model:GetAttribute(Looks.SirenAttribute)
	if type(siren) == "string" and Audio.Tracks[siren] then
		return siren
	end
	local horn = model and model:GetAttribute(Looks.TuneAttributes.Horn)
	local key = if type(horn) == "string" then SOUND.HornPrefix .. horn else SOUND.Horn
	return if Audio.Tracks[key] then key else SOUND.Horn
end

-- The light bar flashes its two lens phases in turn while the horn sounds, then rests unlit. A new honk restarts it.
function CarFx.flash(model: Model)
	local lenses: { BasePart } = {}
	for _, part in model:GetDescendants() do
		if part.Name == Looks.Parts.Siren and part:IsA("BasePart") then
			table.insert(lenses, part)
		end
	end
	if #lenses == 0 then
		return
	end
	local token = (flashing[model] or 0) + 1
	flashing[model] = token
	task.spawn(function()
		local beats = math.ceil(FLASH.Seconds / FLASH.BeatSeconds)
		for beat = 1, beats do
			if flashing[model] ~= token or not model.Parent then
				return
			end
			local lit = (beat - 1) % 2 + 1
			for _, lens in lenses do
				lens.Material = if lens:GetAttribute(Looks.SirenPhaseAttribute) == lit then Enum.Material.Neon else OFF_MATERIAL
			end
			task.wait(FLASH.BeatSeconds)
		end
		if flashing[model] == token then
			flashing[model] = nil
			for _, lens in lenses do
				lens.Material = OFF_MATERIAL
			end
		end
	end)
end

local function sequence(list: { string }): ColorSequence
	local points = {}
	for index, hex in list do
		table.insert(points, ColorSequenceKeypoint.new((index - 1) / math.max(1, #list - 1), Color3.fromHex(hex)))
	end
	if #list == 1 then
		table.insert(points, ColorSequenceKeypoint.new(1, Color3.fromHex(list[1])))
	end
	return ColorSequence.new(points)
end

local function rainbow(): ColorSequence
	local steps: number = SIGNALS.RainbowSteps
	local points = {}
	for step = 0, steps do
		table.insert(points, ColorSequenceKeypoint.new(step / steps, Color3.fromHSV(step / steps, GLOW.RainbowSaturation, 1)))
	end
	return ColorSequence.new(points)
end

local function emitter(parent: Attachment, texture: string, color: ColorSequence, size: { number }, life: { number }, speed: { number }, spread: number): ParticleEmitter
	local made = Instance.new("ParticleEmitter")
	made.Texture = texture
	made.Color = color
	made.Size = NumberSequence.new(size[1], size[2])
	made.Lifetime = NumberRange.new(life[1], life[2])
	made.Speed = NumberRange.new(speed[1], speed[2])
	made.Rate = 0
	made.Transparency = NumberSequence.new(VISUAL.SmokeTransparency, 1)
	made.SpreadAngle = Vector2.new(spread, spread)
	made.EmissionDirection = Enum.NormalId.Back
	made.LightEmission = VISUAL.FlameEmission
	made.LightInfluence = 0
	made.LockedToPart = true
	made.Brightness = VISUAL.FlameBrightness
	made.Parent = parent
	return made
end

-- Builds the nitro trail the car's Trail attribute names behind every exhaust; nil for a car with no exhaust.
function CarFx.flames(model: Model): Flames?
	local body = model:FindFirstChild(Looks.Parts.Body)
	if not body then
		return nil
	end
	local id = model:GetAttribute(Looks.TuneAttributes.Trail)
	local style = (type(id) == "string" and Looks.Trails[id]) or Looks.Trails.flame
	local recolor = style.Texture == nil or Looks.TrailTextures[style.Texture] == VISUAL.FlameTexture
	local flameColors: { string } = if recolor and style.Colors then style.Colors else VISUAL.FlameColors
	local flameColor = if style.Rainbow then rainbow() else sequence(flameColors)
	local core = ColorSequence.new(Color3.fromHex(style.CoreColor or VISUAL.FlameCoreColor), Color3.fromHex(flameColors[1]))
	local flames: Flames = { Outer = {}, Inner = {}, Bits = {}, Glows = {}, Spots = {}, BitRate = style.Rate or 0 }
	for _, pipe in body:GetChildren() do
		if pipe.Name ~= Looks.Parts.Exhaust or not pipe:IsA("Attachment") then
			continue
		end
		-- From the pipe mouth the bumper hid half the flame from the chase camera, so it starts behind the car.
		local spot = Instance.new("Attachment")
		spot.Name = "FlameSpot"
		spot.CFrame = pipe.CFrame * CFrame.new(0, 0, VISUAL.FlameBackStuds)
		spot.Parent = body
		table.insert(flames.Spots, spot)
		local outer = emitter(spot, VISUAL.FlameTexture, flameColor, VISUAL.FlameSizeStuds, VISUAL.FlameLifeSeconds, VISUAL.FlameSpeed, VISUAL.FlameSpreadDeg)
		outer.ZOffset = VISUAL.FlameZOffset
		table.insert(flames.Outer, outer)
		local inner = emitter(spot, VISUAL.FlameTexture, core, VISUAL.FlameCoreSizeStuds, VISUAL.FlameCoreLifeSeconds, VISUAL.FlameCoreSpeed, VISUAL.FlameSpreadDeg)
		inner.ZOffset = VISUAL.FlameZOffset + 1
		table.insert(flames.Inner, inner)
		if not recolor then
			local bits = emitter(spot, Looks.TrailTextures[style.Texture], sequence(style.Colors), style.SizeStuds, style.LifeSeconds, style.Speed, style.SpreadDeg)
			bits.LightEmission = style.Emission or VISUAL.FlameEmission
			bits.ZOffset = VISUAL.FlameZOffset + 2
			if style.Transparency then
				bits.Transparency = NumberSequence.new(style.Transparency[1], style.Transparency[2])
			end
			if style.Rotation then
				bits.Rotation = NumberRange.new(0, 360)
				bits.RotSpeed = NumberRange.new(-style.Rotation, style.Rotation)
			end
			table.insert(flames.Bits, bits)
		end
		local light = Instance.new("PointLight")
		light.Color = Color3.fromHex(if recolor and style.Colors then flameColors[1] else VISUAL.FlameLightColor)
		light.Brightness = VISUAL.FlameLightBrightness
		light.Range = VISUAL.FlameLightRangeStuds
		light.Shadows = false
		light.Enabled = false
		light.Parent = spot
		table.insert(flames.Glows, light)
	end
	return flames
end

function CarFx.setFlames(flames: Flames, on: boolean)
	for _, outer in flames.Outer do
		outer.Rate = if on then VISUAL.FlameRate else 0
	end
	for _, inner in flames.Inner do
		inner.Rate = if on then VISUAL.FlameCoreRate else 0
	end
	for _, bits in flames.Bits do
		bits.Rate = if on then flames.BitRate else 0
	end
	for _, glow in flames.Glows do
		glow.Enabled = on
	end
end

function CarFx.clearFlames(flames: Flames)
	for _, spot in flames.Spots do
		spot:Destroy()
	end
end

local function unwatch(item: Instance)
	local model = item :: Model
	local entry = watched[model]
	if not entry then
		return
	end
	watched[model] = nil
	for _, connection in entry.Connections do
		connection:Disconnect()
	end
	if entry.Flames then
		CarFx.clearFlames(entry.Flames)
	end
end

-- Another player's car: its nitro and horn come from the attributes the server sets for its driver.
local function watch(item: Instance)
	if not item:IsA("Model") or watched[item] or item:GetAttribute("OwnerId") == player.UserId then
		return
	end
	local model = item
	local entry: Watch = { Flames = nil, Connections = {} }
	watched[model] = entry
	local function boost()
		local on = model:GetAttribute(SIGNALS.Boosting) == true
		if on and not entry.Flames then
			entry.Flames = CarFx.flames(model)
		end
		if entry.Flames then
			CarFx.setFlames(entry.Flames, on)
		end
	end
	table.insert(entry.Connections, model:GetAttributeChangedSignal(SIGNALS.Boosting):Connect(boost))
	table.insert(entry.Connections, model:GetAttributeChangedSignal(Looks.TuneAttributes.Trail):Connect(function()
		if entry.Flames then
			CarFx.clearFlames(entry.Flames)
			entry.Flames = nil
		end
		boost()
	end))
	table.insert(entry.Connections, model:GetAttributeChangedSignal(SIGNALS.HornAt):Connect(function()
		local chassis = model.PrimaryPart
		if chassis then
			Sfx.play(CarFx.hornKey(model), chassis)
		end
		CarFx.flash(model)
	end))
	boost()
end

function CarFx.watching(): number
	local count = 0
	for _ in watched do
		count += 1
	end
	return count
end

function CarFx.init() end

function CarFx.start()
	table.insert(connections, CollectionService:GetInstanceAddedSignal(SIGNALS.Tag):Connect(watch))
	table.insert(connections, CollectionService:GetInstanceRemovedSignal(SIGNALS.Tag):Connect(unwatch))
	for _, item in CollectionService:GetTagged(SIGNALS.Tag) do
		watch(item)
	end
end

function CarFx.stop()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	for model in watched do
		unwatch(model)
	end
end

return CarFx

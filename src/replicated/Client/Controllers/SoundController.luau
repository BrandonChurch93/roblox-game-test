--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Net = require(Shared.Net)
local SoundMix = require(Shared.SoundMix)
local Audio = require(Shared.Config.Audio) :: any
local World = require(Shared.Config.World) :: any
local UI = script.Parent.Parent:WaitForChild("UI")
local Sfx = require(UI.Sfx)
local ClientTestBus = require(script.Parent.ClientTestBus)
local StateController = require(script.Parent.StateController)
local UIController = require(script.Parent.UIController)
local WorldFx = require(script.Parent.WorldFx)

local SoundController = {}

type Bed = { Key: string, Sound: Sound }

local BEDS = Audio.Beds
local ZONE_PATH = { "Session", "Zone" }
local LEVEL_KEYS = { "Master", "Music", "Effects" }

local player = Players.LocalPlayer
local connections: { any } = {}
local stopObservers: { () -> () } = {}
local running = false
local mood: string? = nil
local music: Sound? = nil
local musicKey: string? = nil
local forced: { [string]: boolean } = {}
local beds: { [string]: Bed } = {}
local emitters: { Instance } = {}
local carried = 0
local trunk = 0

local function fade(sound: Sound, volume: number, seconds: number): Tween
	local tween = TweenService:Create(sound, TweenInfo.new(seconds), { Volume = volume })
	tween:Play()
	return tween
end

local function rootPosition(): Vector3?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.Position else nil
end

local function eventRunning(): boolean
	local row = StateController.getWorld({ "CityEvent" })
	return type(row) == "table" and row.Phase == "running"
end

local function place(): SoundMix.Place
	local at = rootPosition()
	local screen = UIController.current()
	return {
		Night = WorldFx.isNight(),
		InHome = forced.InHome or (at ~= nil and SoundMix.inHouse(at.X, at.Z)),
		Shop = forced.Shop or (screen ~= nil and table.find(Audio.ShopScreens, screen) ~= nil),
		Event = forced.Event == true or eventRunning(),
	}
end

local function startTrack(key: string)
	local old = music
	if old then
		fade(old, 0, Audio.MusicFadeSeconds).Completed:Once(function()
			old:Destroy()
		end)
	end
	local sound = Sfx.make(key, "Music")
	music = sound
	musicKey = key
	if not sound then
		return
	end
	local volume = sound.Volume
	sound.Volume = 0
	sound:Play()
	fade(sound, volume, Audio.MusicFadeSeconds)
	sound.Ended:Once(function()
		if music == sound and mood then
			startTrack(SoundMix.nextTrack(mood, key))
		end
	end)
end

local function refreshMood()
	local wanted = SoundMix.mood(place())
	if wanted == mood then
		return
	end
	mood = wanted
	startTrack(SoundMix.nextTrack(wanted, nil))
end

local function bedFor(slot: string, key: string): Sound?
	local current = beds[slot]
	if current and current.Key == key then
		return current.Sound
	end
	if current then
		local old = current.Sound
		fade(old, 0, BEDS.FadeSeconds).Completed:Once(function()
			old:Destroy()
		end)
		beds[slot] = nil
	end
	local sound = Sfx.make(key, "Ambient")
	if not sound then
		return nil
	end
	sound:SetAttribute("Full", sound.Volume)
	sound.Looped = true
	sound.Volume = 0
	sound:Play()
	beds[slot] = { Key = key, Sound = sound }
	return sound
end

local function refreshBeds()
	local at = rootPosition()
	if not at then
		return
	end
	local mix = SoundMix.beds(at.X, at.Z, WorldFx.isNight())
	local zone = StateController.get(ZONE_PATH)
	local zoneKey: string? = if type(zone) == "string" then BEDS.Zones[zone] else nil
	local streetShare = if zoneKey then BEDS.StreetUnderZone else 1
	for slot, pair in { Park = { mix.ParkKey, mix.Park }, Street = { mix.StreetKey, mix.Street * streetShare } } do
		local sound = bedFor(slot, pair[1])
		if sound then
			local full = sound:GetAttribute("Full")
			fade(sound, (if type(full) == "number" then full else 1) * pair[2], BEDS.RefreshSeconds)
		end
	end
	if zoneKey then
		local sound = bedFor("Zone", zoneKey)
		if sound then
			local full = sound:GetAttribute("Full")
			fade(sound, if type(full) == "number" then full else 1, BEDS.RefreshSeconds)
		end
	elseif beds.Zone then
		local old = beds.Zone.Sound
		beds.Zone = nil
		fade(old, 0, BEDS.FadeSeconds).Completed:Once(function()
			old:Destroy()
		end)
	end
end

local function emitterPoint(row: any): Vector3?
	if row.Landmark then
		for _, landmark in World.Landmarks do
			if landmark.Id == row.Landmark then
				return Vector3.new(landmark.Position[1], (landmark.Y or World.GroundY) + row.HeightStuds, landmark.Position[2])
			end
		end
	elseif row.Habitat then
		for _, habitat in World.Habitats do
			if habitat.District == row.Habitat then
				return Vector3.new(habitat.Center[1], (habitat.Y or World.GroundY) + row.HeightStuds, habitat.Center[2])
			end
		end
	end
	return nil
end

local function buildEmitters()
	for _, row in Audio.Emitters do
		local point = emitterPoint(row)
		if point then
			local anchor = Instance.new("Attachment")
			anchor.Name = row.Track
			anchor.WorldPosition = point
			anchor.Parent = workspace.Terrain
			local sound = Sfx.make(row.Track, "Ambient", anchor)
			if sound then
				sound.Looped = true
				sound.RollOffMinDistance = row.MinStuds
				sound.RollOffMaxDistance = row.MaxStuds
				sound:Play()
			end
			table.insert(emitters, anchor)
		end
	end
end

local function count(list: any): number
	local total = 0
	if type(list) == "table" then
		for _, value in list do
			total += if type(value) == "number" then value else 1
		end
	end
	return total
end

local function applyLevels()
	local values = {}
	for _, key in LEVEL_KEYS do
		values[key] = StateController.get({ "Settings", key })
	end
	Sfx.setLevels(values)
end

local function loopEvery(seconds: number, body: () -> ())
	task.spawn(function()
		while running do
			body()
			task.wait(seconds)
		end
	end)
end

function SoundController.init()
	ClientTestBus.register("sound", function(arguments: ClientTestBus.Arguments)
		for _, key in { "InHome", "Shop", "Event" } do
			if arguments[key] ~= nil then
				forced[key] = if arguments[key] then true else nil
			end
		end
		refreshMood()
		refreshBeds()
		local bedLevels = {}
		for slot, bed in beds do
			bedLevels[slot] = { Key = bed.Key, Volume = bed.Sound.Volume, Loaded = bed.Sound.IsLoaded }
		end
		return {
			Mood = mood,
			Track = musicKey,
			MusicLoaded = music ~= nil and music.IsLoaded,
			MusicPlaying = music ~= nil and music.IsPlaying,
			MusicVolume = if music then music.Volume else nil,
			Ducked = Sfx.isDucked(),
			Beds = bedLevels,
			Emitters = #emitters,
			Groups = Sfx.volumes(),
			Played = Sfx.counts(),
		}
	end)
end

function SoundController.start()
	running = true
	applyLevels()
	for _, key in LEVEL_KEYS do
		table.insert(stopObservers, StateController.observe({ "Settings", key }, applyLevels))
	end
	carried = count(StateController.get({ "Session", "Carry" }))
	trunk = count(StateController.get("Trunk"))
	table.insert(stopObservers, StateController.observe({ "Session", "Carry" }, function(value: any)
		local now = count(value)
		if now > carried then
			Sfx.play(Audio.Events.grab)
		end
		carried = now
	end))
	table.insert(stopObservers, StateController.observe("Trunk", function(value: any)
		local now = count(value)
		if now > trunk then
			Sfx.play(Audio.Events.stash)
		end
		trunk = now
	end))
	table.insert(connections, Net.listen("Notice", function(key: any)
		local sound = if type(key) == "string" then Audio.Notices[key] else nil
		if sound then
			Sfx.play(sound, nil, "Ui")
		end
	end))
	table.insert(connections, WorldFx.NightChanged:Connect(function()
		refreshMood()
		refreshBeds()
	end))
	buildEmitters()
	refreshMood()
	loopEvery(BEDS.RefreshSeconds, function()
		refreshMood()
		refreshBeds()
	end)
end

function SoundController.stop()
	running = false
	for _, stop in stopObservers do
		stop()
	end
	table.clear(stopObservers)
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	for _, anchor in emitters do
		anchor:Destroy()
	end
	table.clear(emitters)
	for _, bed in beds do
		bed.Sound:Destroy()
	end
	table.clear(beds)
	if music then
		music:Destroy()
		music = nil
	end
	mood = nil
end

return SoundController

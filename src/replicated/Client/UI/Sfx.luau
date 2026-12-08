--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Log = require(Shared.Log)
local Audio = require(Shared.Config.Audio) :: any

local Sfx = {}

export type Group = "Music" | "Effects" | "Ui" | "Ambient"
export type Levels = { Master: number, Music: number, Effects: number }

local TAG = "Sfx"
local ASSET_PREFIX = "rbxassetid://"
-- Which player slider scales each group; the master slider scales all of them.
local SLIDER: { [Group]: string } = { Music = "Music", Effects = "Effects", Ui = "Effects", Ambient = "Effects" }

local groups: { [string]: SoundGroup } = {}
local levels: Levels = { Master = 1, Music = 1, Effects = 1 }
local ducks: { [string]: number } = {}
local warned: { [string]: boolean } = {}
local played: { [string]: number } = {}
local cache: { [string]: Sound } = {}

local function ducked(): boolean
	return next(ducks) ~= nil
end

local function duckShare(): number
	local deepest = 0
	for _, share in ducks do
		deepest = math.max(deepest, share)
	end
	return deepest
end

local function target(name: Group): number
	local level = Audio.Volume[name] * (levels :: any)[SLIDER[name]] * levels.Master
	if name == "Music" then
		level *= 1 - duckShare()
	end
	return level
end

function Sfx.group(name: Group): SoundGroup
	local found = groups[name]
	if not found then
		local made = Instance.new("SoundGroup")
		made.Name = name
		made.Volume = target(name)
		made.Parent = SoundService
		groups[name] = made
		found = made
	end
	return found
end

local function refresh(name: Group, seconds: number?)
	local group = Sfx.group(name)
	local volume = target(name)
	if seconds and seconds > 0 then
		TweenService:Create(group, TweenInfo.new(seconds), { Volume = volume }):Play()
	else
		group.Volume = volume
	end
end

function Sfx.track(key: string): any
	local track = Audio.Tracks[key]
	if not track or track.AssetId == 0 then
		if not warned[key] then
			warned[key] = true
			Log.warn(TAG, "No sound for %s", key)
		end
		return nil
	end
	return track
end

-- A new Sound for the track, in the group, not playing. Its Volume and speed come from the track row.
function Sfx.make(key: string, name: Group, parent: Instance?): Sound?
	local track = Sfx.track(key)
	if not track then
		return nil
	end
	local sound = Instance.new("Sound")
	sound.Name = key
	sound.SoundId = ASSET_PREFIX .. tostring(track.AssetId)
	sound.Volume = track.Volume or 1
	sound.PlaybackSpeed = track.Speed or 1
	if track.Loop then
		sound.PlaybackRegionsEnabled = true
		sound.PlaybackRegion = NumberRange.new(track.Loop[1], track.Loop[2])
		sound.LoopRegion = sound.PlaybackRegion
	elseif track.Region then
		sound.PlaybackRegionsEnabled = true
		sound.PlaybackRegion = NumberRange.new(track.Region[1], track.Region[2])
	end
	sound.SoundGroup = Sfx.group(name)
	sound.RollOffMinDistance = Audio.World.MinStuds
	sound.RollOffMaxDistance = Audio.World.MaxStuds
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.Parent = parent or Sfx.group(name)
	return sound
end

-- Plays a one shot. With `at` it is heard from that part or attachment; without it, flat.
function Sfx.play(key: string, at: Instance?, name: Group?)
	played[key] = (played[key] or 0) + 1
	local group: Group = name or "Effects"
	if at then
		local sound = Sfx.make(key, group, at)
		if sound then
			sound:Play()
			sound.Ended:Once(function()
				sound:Destroy()
			end)
		end
		return
	end
	local sound = cache[key]
	if not sound then
		sound = Sfx.make(key, group)
		if not sound then
			return
		end
		cache[key] = sound
	end
	SoundService:PlayLocalSound(sound)
end

function Sfx.setLevels(values: { [string]: any })
	for key in levels do
		local value = values[key]
		if type(value) == "number" then
			(levels :: any)[key] = value
		end
	end
	for name in SLIDER do
		refresh(name)
	end
end

-- Lowers the music while any key holds it, by the deepest share held; each reveal or stinger takes its own key.
function Sfx.duck(key: string, on: boolean, share: number?)
	local was = duckShare()
	ducks[key] = if on then share or Audio.DuckShare else nil
	if duckShare() ~= was then
		refresh("Music", Audio.DuckFadeSeconds)
	end
end

function Sfx.isDucked(): boolean
	return ducked()
end

function Sfx.counts(): { [string]: number }
	return table.clone(played)
end

function Sfx.volumes(): { [string]: number }
	local out = {}
	for name, group in groups do
		out[name] = group.Volume
	end
	return out
end

return Sfx

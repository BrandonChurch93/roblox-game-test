--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Log = require(Shared.Log)
local Audio = require(Shared.Config.Audio) :: any

local UiSound = {}

export type Name = "click" | "open" | "close" | "tab" | "error" | "success"

local TAG = "UiSound"
local ASSET_PREFIX = "rbxassetid://"

local group: SoundGroup? = nil
local sounds: { [string]: Sound } = {}
local warned: { [string]: boolean } = {}
local played: { [string]: number } = {}

local function soundGroup(): SoundGroup
	local found = group
	if not found then
		found = Instance.new("SoundGroup")
		found.Name = "Ui"
		found.Volume = Audio.Volume.Ui
		found.Parent = SoundService
		group = found
	end
	return found
end

local function soundFor(name: string): Sound?
	local existing = sounds[name]
	if existing then
		return existing
	end
	local key = Audio.Ui[name]
	local track = key and Audio.Tracks[key]
	if not track or track.AssetId == 0 then
		if not warned[name] then
			warned[name] = true
			Log.warn(TAG, "No sound for %s", name)
		end
		return nil
	end
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = ASSET_PREFIX .. track.AssetId
	sound.Volume = track.Volume or 1
	sound.PlaybackSpeed = track.Speed or 1
	sound.SoundGroup = soundGroup()
	sound.Parent = soundGroup()
	sounds[name] = sound
	return sound
end

function UiSound.play(name: Name)
	played[name] = (played[name] or 0) + 1
	local sound = soundFor(name)
	if sound then
		SoundService:PlayLocalSound(sound)
	end
end

function UiSound.setVolume(volume: number)
	soundGroup().Volume = volume * Audio.Volume.Ui
end

function UiSound.counts(): { [string]: number }
	return table.clone(played)
end

function UiSound.preload(): { [string]: boolean }
	local loaded = {}
	for name in Audio.Ui do
		local sound = soundFor(name)
		loaded[name] = sound ~= nil
	end
	return loaded
end

return UiSound

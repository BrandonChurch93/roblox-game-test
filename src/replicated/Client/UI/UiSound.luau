--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Audio = require(Shared.Config.Audio) :: any
local Sfx = require(script.Parent.Sfx)

local UiSound = {}

export type Name = "click" | "open" | "close" | "tab" | "error" | "success"

local played: { [string]: number } = {}

function UiSound.play(name: Name)
	played[name] = (played[name] or 0) + 1
	local key = Audio.Ui[name]
	if key then
		Sfx.play(key, nil, "Ui")
	end
end

function UiSound.counts(): { [string]: number }
	return table.clone(played)
end

function UiSound.preload(): { [string]: boolean }
	local loaded = {}
	for name, key in Audio.Ui do
		loaded[name] = Sfx.track(key) ~= nil
	end
	return loaded
end

return UiSound

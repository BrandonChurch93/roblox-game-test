--!strict
-- Pure rules for the music mood and the ambient beds (`05-ART-DIRECTION.md` section 13).
local Shared = script.Parent
local PlotFrame = require(Shared.PlotFrame)
local Audio = require(Shared.Config.Audio) :: any
local World = require(Shared.Config.World) :: any

local SoundMix = {}

export type Place = { Night: boolean, InHome: boolean, Shop: boolean, Event: boolean }
export type Beds = { Park: number, Street: number, ParkKey: string, StreetKey: string }

function SoundMix.mood(place: Place): string
	if place.Event then
		return "event"
	elseif place.Shop then
		return "shop"
	elseif place.InHome then
		return "calm"
	elseif place.Night then
		return "night"
	end
	return "day"
end

-- The track that follows `current` in the mood, or the mood's first track when `current` is not in it.
function SoundMix.nextTrack(mood: string, current: string?): string
	local list = Audio.Moods[mood]
	local index = if current then table.find(list, current) else nil
	return list[if index then index % #list + 1 else 1]
end

function SoundMix.parkShare(distance: number): number
	local beds = Audio.Beds
	if distance <= beds.ParkFullStuds then
		return 1
	elseif distance >= beds.ParkNoneStuds then
		return 0
	end
	return 1 - (distance - beds.ParkFullStuds) / (beds.ParkNoneStuds - beds.ParkFullStuds)
end

function SoundMix.beds(x: number, z: number, night: boolean): Beds
	local beds = Audio.Beds
	local center = World.LoopCenter
	local park = SoundMix.parkShare(math.sqrt((x - center[1]) ^ 2 + (z - center[2]) ^ 2))
	local parkKey = if night then beds.Park.Night else beds.Park.Day
	local streetKey = if night then beds.Street.Night else beds.Street.Day
	local parkLevel = park * (if night then beds.Park.NightShare else 1)
	local street = 1 - park * (1 - beds.StreetInParkShare)
	if parkKey == streetKey then
		return { Park = 0, Street = math.max(parkLevel, street), ParkKey = parkKey, StreetKey = streetKey }
	end
	return { Park = parkLevel, Street = street, ParkKey = parkKey, StreetKey = streetKey }
end

function SoundMix.inHouse(x: number, z: number): boolean
	local rect = World.PlotLayout.House
	for _, plot in World.Plots do
		local localX, localZ = PlotFrame.toLocal(plot, x, z)
		if localX >= rect[1] and localX <= rect[3] and localZ >= rect[2] and localZ <= rect[4] then
			return true
		end
	end
	return false
end

return SoundMix

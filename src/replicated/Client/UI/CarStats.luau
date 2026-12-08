--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Districts = require(Shared.Config.Districts) :: any
local Text = require(Shared.Config.Text) :: any
local Vehicles = require(Shared.Config.Vehicles) :: any

local CarStats = {}

export type Stat = { Key: string, Lower: boolean? }

local T = Text.CarStats

-- Acceleration is seconds to top speed, so a shorter time is the better car and fills more of its bar.
CarStats.All = {
	{ Key = "TopSpeed" },
	{ Key = "AccelSeconds", Lower = true },
	{ Key = "Handling" },
	{ Key = "NitroSeconds" },
	{ Key = "Trunk" },
	{ Key = "Seats" },
} :: { Stat }

-- The bars share one scale across every car in the catalog, so a class D bar reads short next to a class X one.
local RANGES: { [string]: { Low: number, High: number } } = {}
for _, stat in CarStats.All do
	local low, high = math.huge, -math.huge
	for _, row in Vehicles.ById do
		local value: number = row[stat.Key]
		low = math.min(low, value)
		high = math.max(high, value)
	end
	RANGES[stat.Key] = { Low = low, High = high }
end

function CarStats.share(stat: Stat, value: number): number
	local range = RANGES[stat.Key]
	if stat.Lower then
		return if value > 0 then range.Low / value else 0
	end
	return if range.High > 0 then value / range.High else 0
end

function CarStats.label(key: string): string
	return T.Stats[key]
end

function CarStats.mph(speed: number): string
	return Copy.named(T.Mph, { speed = Copy.fillNumber(speed) })
end

function CarStats.value(key: string, value: number): string
	if key == "TopSpeed" then
		return CarStats.mph(value)
	elseif key == "AccelSeconds" then
		return Copy.named(T.Seconds, { seconds = Copy.fillNumber(value) })
	elseif key == "NitroSeconds" then
		return if value > 0 then Copy.named(T.Seconds, { seconds = Copy.fillNumber(value) }) else T.None
	elseif key == "Trunk" then
		return Copy.named(if value == 1 then T.Egg else T.Eggs, { count = Copy.fillNumber(value) })
	end
	return Copy.fillNumber(value)
end

function CarStats.classText(id: string): string
	local row = Vehicles.ById[id]
	if row.Source == "premium" then
		return T.PremiumClass
	elseif row.Source == "role" then
		return T.RoleClass
	end
	return Copy.named(T.Class, { class = row.Class })
end

function CarStats.seats(count: number): string
	return Copy.named(if count == 1 then T.Seat else T.Seats, { count = Copy.fillNumber(count) })
end

-- The best car is the fastest one owned: speed is what opens the Speed Gates.
function CarStats.best(owned: { [string]: any }): string?
	local best: string? = nil
	local top = -math.huge
	for id in owned do
		local row = Vehicles.ById[id]
		if row and row.TopSpeed > top then
			best, top = id, row.TopSpeed
		end
	end
	return best
end

-- The Speed Gate with the lowest need that the player does not pass yet, by car speed or by Rank.
function CarStats.nextGate(bestSpeed: number, rank: number): any?
	local found: any = nil
	for _, id in Districts.Order do
		local district = Districts.ById[id]
		local need: number = district.MinCarSpeed or 0
		if need > 0 and (need > bestSpeed or (district.MinRank or 0) > rank) then
			if not found or need < found.MinCarSpeed then
				found = district
			end
		end
	end
	return found
end

return CarStats

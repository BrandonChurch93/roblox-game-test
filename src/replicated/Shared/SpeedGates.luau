--!strict
-- The Speed Gate rule (`03-GAME-DESIGN.md` section 13): a far district opens for good the first time the player owns
-- a car whose TopSpeed meets the district's MinCarSpeed while their Rank meets its MinRank.
local Config = script.Parent.Config
local Districts = require(Config.Districts) :: any
local Vehicles = require(Config.Vehicles) :: any
local World = require(Config.World) :: any

local SpeedGates = {}

function SpeedGates.gated(district: string): boolean
	local row = Districts.ById[district]
	return row ~= nil and (row.MinCarSpeed > 0 or row.MinRank > 0)
end

function SpeedGates.bestSpeed(owned: { [string]: any }): number
	local best = 0
	for id in owned do
		local row = Vehicles.ById[id]
		if row then
			best = math.max(best, row.TopSpeed)
		end
	end
	return best
end

function SpeedGates.passes(district: string, bestSpeed: number, rank: number): boolean
	local row = Districts.ById[district]
	return row ~= nil and bestSpeed >= row.MinCarSpeed and rank >= row.MinRank
end

-- The gated districts still shut that this player now passes, in map order.
function SpeedGates.opens(owned: { [string]: any }, rank: number, unlocked: { [string]: boolean }): { string }
	local best = SpeedGates.bestSpeed(owned)
	local list = {}
	for _, district in Districts.Order do
		if SpeedGates.gated(district) and not unlocked[district] and SpeedGates.passes(district, best, rank) then
			table.insert(list, district)
		end
	end
	return list
end

function SpeedGates.gateOf(district: string): any?
	for _, row in World.Gates do
		if row.District == district then
			return row
		end
	end
	return nil
end

return SpeedGates

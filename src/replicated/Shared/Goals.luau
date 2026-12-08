--!strict
-- The Next goal chip names the cheapest meaningful cash step: the next treadmill, the car the next Speed Gate needs, the next home (`03-GAME-DESIGN.md` section 23).
local Config = script.Parent.Config
local Districts = require(Config.Districts) :: any
local Homes = require(Config.Homes) :: any
local Sprint = require(Config.Sprint) :: any
local Vehicles = require(Config.Vehicles) :: any

local Goals = {}

export type Owned = {
	HomeTier: number,
	Treadmill: number,
	Vehicles: { [string]: any },
	Unlocked: { [string]: boolean },
	Rank: number?,
}
export type Goal = { Kind: string, Id: string, Name: string, Price: number, Glyph: string, Landmark: string? }

local function fastest(owned: { [string]: any }): number
	local best = 0
	for id in owned do
		local row = Vehicles.ById[id]
		if row then
			best = math.max(best, row.TopSpeed)
		end
	end
	return best
end

-- The speed the first gate still out of reach asks for, or nil when every gate is open to a car the player owns.
function Goals.gateSpeed(owned: Owned): number?
	local best = fastest(owned.Vehicles)
	for _, id in Districts.Order do
		local row = Districts.ById[id]
		if not owned.Unlocked[id] and row.MinCarSpeed > best then
			return row.MinCarSpeed
		end
	end
	return nil
end

function Goals.candidates(owned: Owned): { Goal }
	local list: { Goal } = {}
	local tier = Homes.Tiers[owned.HomeTier + 1]
	-- A home the player's Rank cannot buy yet is not a step they can take.
	if tier and (owned.Rank or 0) >= tier.MinRank then
		table.insert(list, { Kind = "home", Id = tostring(owned.HomeTier + 1), Name = tier.Name, Price = tier.Price, Glyph = "home" })
	end
	local belt = Sprint.Treadmills[owned.Treadmill + 1]
	if belt then
		table.insert(list, { Kind = "treadmill", Id = tostring(belt.Tier), Name = belt.Name, Price = belt.Price, Glyph = "shoe", Landmark = "gym" })
	end
	local speed = Goals.gateSpeed(owned)
	if speed then
		local car: Goal? = nil
		for _, id in Vehicles.CashOrder do
			local row = Vehicles.ById[id]
			if row and row.Source == "cash" and not owned.Vehicles[id] and row.TopSpeed >= speed and (car == nil or row.Price < car.Price) then
				car = { Kind = "car", Id = id, Name = row.Name, Price = row.Price, Glyph = "car", Landmark = "dealership" }
			end
		end
		if car then
			table.insert(list, car)
		end
	end
	return list
end

function Goals.pick(owned: Owned): Goal?
	local best: Goal? = nil
	for _, goal in Goals.candidates(owned) do
		if best == nil or goal.Price < best.Price then
			best = goal
		end
	end
	return best
end

function Goals.progress(cash: number, price: number): number
	if price <= 0 then
		return 1
	end
	return math.clamp(cash / price, 0, 1)
end

return Goals

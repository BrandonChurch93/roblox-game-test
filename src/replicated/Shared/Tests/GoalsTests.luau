--!strict
local Shared = script.Parent.Parent
local Goals = require(Shared.Goals)
local Runner = require(script.Parent.Runner)
local Districts = require(Shared.Config.Districts) :: any
local Homes = require(Shared.Config.Homes) :: any
local Sprint = require(Shared.Config.Sprint) :: any
local Theme = require(Shared.Config.Theme) :: any
local Vehicles = require(Shared.Config.Vehicles) :: any

local function fresh(): Goals.Owned
	return {
		HomeTier = 1,
		Treadmill = 1,
		Vehicles = { [Vehicles.StarterVehicle] = true },
		Unlocked = { [Districts.Order[1]] = true },
	}
end

local function find(list: { Goals.Goal }, kind: string): Goals.Goal?
	for _, goal in list do
		if goal.Kind == kind then
			return goal
		end
	end
	return nil
end

local function fastestCash(): string
	local best, bestId = -1, ""
	for _, id in Vehicles.CashOrder do
		local row = Vehicles.ById[id]
		if row.TopSpeed > best then
			best, bestId = row.TopSpeed, id
		end
	end
	return bestId
end

return function(t: Runner.Context)
	t.describe("Next goal", function()
		t.test("a new player is offered the next home, the next treadmill and a car for the next gate", function()
			local list = Goals.candidates(fresh())
			local home = find(list, "home")
			local belt = find(list, "treadmill")
			local car = find(list, "car")
			t.expect(home and home.Price).equal(Homes.Tiers[2].Price)
			t.expect(belt and belt.Price).equal(Sprint.Treadmills[2].Price)
			t.expect(car ~= nil).truthy()
		end)

		t.test("the pick is the cheapest candidate", function()
			local owned = fresh()
			local cheapest = math.huge
			for _, goal in Goals.candidates(owned) do
				cheapest = math.min(cheapest, goal.Price)
			end
			local pick = Goals.pick(owned)
			t.expect(pick and pick.Price).equal(cheapest)
		end)

		t.test("the gate speed is the first locked gate above the fastest owned car", function()
			local owned = fresh()
			local best = Vehicles.ById[Vehicles.StarterVehicle].TopSpeed
			local expected: number? = nil
			for _, id in Districts.Order do
				local row = Districts.ById[id]
				if not owned.Unlocked[id] and row.MinCarSpeed > best then
					expected = row.MinCarSpeed
					break
				end
			end
			t.expect(Goals.gateSpeed(owned)).equal(expected)
		end)

		t.test("the car goal is the cheapest unowned cash car fast enough for that gate", function()
			local owned = fresh()
			local speed = Goals.gateSpeed(owned) :: number
			local car = find(Goals.candidates(owned), "car") :: Goals.Goal
			t.expect(Vehicles.ById[car.Id].TopSpeed >= speed).truthy()
			for _, id in Vehicles.CashOrder do
				local row = Vehicles.ById[id]
				if row.Source == "cash" and not owned.Vehicles[id] and row.TopSpeed >= speed then
					t.expect(row.Price >= car.Price).truthy()
				end
			end
		end)

		t.test("no car goal once an owned car clears every gate", function()
			local owned = fresh()
			owned.Vehicles[fastestCash()] = true
			t.expect(Goals.gateSpeed(owned)).equal(nil)
			t.expect(find(Goals.candidates(owned), "car")).equal(nil)
		end)

		t.test("no home or treadmill goal past the last tier", function()
			local owned = fresh()
			owned.HomeTier = #Homes.Tiers
			owned.Treadmill = #Sprint.Treadmills
			local list = Goals.candidates(owned)
			t.expect(find(list, "home")).equal(nil)
			t.expect(find(list, "treadmill")).equal(nil)
		end)

		t.test("no home goal while the next home needs a higher Rank", function()
			local owned = fresh()
			local gated: number? = nil
			for index, row in Homes.Tiers do
				if index > 1 and row.MinRank > 0 then
					gated = index
					break
				end
			end
			t.expect(gated ~= nil).truthy()
			owned.HomeTier = (gated :: number) - 1
			owned.Rank = Homes.Tiers[gated :: number].MinRank - 1
			t.expect(find(Goals.candidates(owned), "home")).equal(nil)
			owned.Rank = Homes.Tiers[gated :: number].MinRank
			local home = find(Goals.candidates(owned), "home")
			t.expect(home and home.Id).equal(tostring(gated))
		end)

		t.test("every goal glyph is in the glyph set", function()
			local names: { [string]: boolean } = {}
			for _, name in Theme.Glyphs do
				names[name] = true
			end
			for _, goal in Goals.candidates(fresh()) do
				t.expect(names[goal.Glyph]).equal(true)
			end
		end)

		t.test("progress is the share of the price in hand, capped at one", function()
			local price = Homes.Tiers[2].Price
			t.expect(Goals.progress(0, price)).equal(0)
			t.expect(Goals.progress(price / 2, price)).near(0.5)
			t.expect(Goals.progress(price * 3, price)).equal(1)
			t.expect(Goals.progress(0, 0)).equal(1)
		end)
	end)
end

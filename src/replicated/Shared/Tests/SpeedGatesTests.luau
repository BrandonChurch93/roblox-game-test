--!strict
local Shared = script.Parent.Parent
local SpeedGates = require(Shared.SpeedGates)
local Runner = require(script.Parent.Runner)
local Districts = require(Shared.Config.Districts) :: any
local Vehicles = require(Shared.Config.Vehicles) :: any

local function gated(): { string }
	local list = {}
	for _, id in Districts.Order do
		if SpeedGates.gated(id) then
			table.insert(list, id)
		end
	end
	return list
end

-- The slowest car that meets the speed, and the fastest one that does not.
local function around(speed: number): (string?, string?)
	local over: string?, under: string? = nil, nil
	for id, row in Vehicles.ById do
		if row.TopSpeed >= speed and (not over or row.TopSpeed < Vehicles.ById[over].TopSpeed) then
			over = id
		elseif row.TopSpeed < speed and (not under or row.TopSpeed > Vehicles.ById[under].TopSpeed) then
			under = id
		end
	end
	return over, under
end

return function(t: Runner.Context)
	t.describe("Speed Gates", function()
		t.test("five districts have a gate, and every gate has a place in World.Gates", function()
			local list = gated()
			t.expect(#list).equal(5)
			for _, id in list do
				t.expect(SpeedGates.gateOf(id) ~= nil).equal(true)
			end
		end)

		t.test("each gate opens at its car speed and not one step under", function()
			for _, id in gated() do
				local row = Districts.ById[id]
				local over, under = around(row.MinCarSpeed)
				assert(over and under, `{id}: cars on both sides of {row.MinCarSpeed} are needed`)
				local fast = SpeedGates.bestSpeed({ [over] = true })
				local slow = SpeedGates.bestSpeed({ [under] = true })
				t.expect(SpeedGates.passes(id, fast, row.MinRank)).equal(true)
				t.expect(SpeedGates.passes(id, slow, row.MinRank)).equal(false)
			end
		end)

		t.test("a gate with a Rank stays shut below it however fast the car", function()
			local ranked = 0
			for _, id in gated() do
				local row = Districts.ById[id]
				if row.MinRank > 0 then
					ranked += 1
					t.expect(SpeedGates.passes(id, math.huge, row.MinRank - 1)).equal(false)
					t.expect(SpeedGates.passes(id, row.MinCarSpeed, row.MinRank)).equal(true)
				end
			end
			t.expect(ranked > 0).equal(true)
		end)

		t.test("the best car is the fastest owned, so a slower active car changes nothing", function()
			local over = around(Districts.ById[gated()[1]].MinCarSpeed)
			assert(over, "a car is needed")
			local owned = { [Vehicles.StarterVehicle] = true, [over] = true }
			t.expect(SpeedGates.bestSpeed(owned)).equal(Vehicles.ById[over].TopSpeed)
			t.expect(SpeedGates.bestSpeed({})).equal(0)
		end)

		t.test("opens lists only the shut gates the player now passes, in map order", function()
			local list = gated()
			local first = Districts.ById[list[1]]
			local over = around(first.MinCarSpeed)
			assert(over, "a car is needed")
			local opened = SpeedGates.opens({ [over] = true }, first.MinRank, {})
			t.expect(opened[1]).equal(list[1])
			t.expect(#SpeedGates.opens({ [over] = true }, first.MinRank, { [list[1]] = true }) < #opened).equal(true)
			t.expect(#SpeedGates.opens({ [Vehicles.StarterVehicle] = true }, 0, {})).equal(0)
			local everything = {}
			for id in Vehicles.ById do
				everything[id] = true
			end
			t.expect(#SpeedGates.opens(everything, math.huge, {})).equal(#list)
		end)
	end)
end

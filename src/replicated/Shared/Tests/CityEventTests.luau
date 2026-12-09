--!strict
local Shared = script.Parent.Parent
local CityEventRules = require(Shared.CityEventRules)
local Runner = require(script.Parent.Runner)
local Events = require(Shared.Config.Events) :: any
local Races = require(Shared.Config.Races) :: any

local SECONDS_PER_MINUTE = 60

return function(t: Runner.Context)
	local rewards = Events.Rewards
	local play = Events.Play

	t.describe("City event schedule", function()
		t.test("the first event starts after the quiet minutes and a full warning", function()
			local first = CityEventRules.firstStart(100)
			t.expect(first).near(100 + Events.FirstEventDelayMinutes * SECONDS_PER_MINUTE + Events.CityEventWarningSeconds)
			t.expect(first - Events.CityEventWarningSeconds >= 100 + Events.FirstEventDelayMinutes * SECONDS_PER_MINUTE).truthy()
			t.expect(CityEventRules.nextStart(100, nil)).near(first)
		end)

		t.test("events follow each other at the set spacing and never before the first", function()
			local first = CityEventRules.firstStart(0)
			local after = CityEventRules.nextStart(0, first)
			t.expect(after).near(first + Events.CityEventEveryMinutes * SECONDS_PER_MINUTE)
			t.expect(CityEventRules.nextStart(0, -1e6)).near(first)
		end)

		t.test("the weighted pick covers every allowed event and only those", function()
			local allowed: { [string]: boolean } = {}
			local total = 0
			for _, row in Events.CityEvents do
				allowed[row.Id] = true
				total += row.Weight
			end
			local seen: { [string]: number } = {}
			local steps = 1000
			for index = 0, steps - 1 do
				local id = CityEventRules.choose(allowed, (index + 0.5) / steps) :: string
				seen[id] = (seen[id] or 0) + 1
			end
			for _, row in Events.CityEvents do
				t.expect((seen[row.Id] or 0) / steps).near(row.Weight / total, 0.01)
			end
			local only = { [Events.CityEvents[1].Id] = true }
			t.expect(CityEventRules.choose(only, 0.99)).equal(Events.CityEvents[1].Id)
			t.expect(CityEventRules.choose({}, 0.5)).equal(nil)
		end)

		t.test("every event row has a module name and a running time", function()
			for _, row in Events.CityEvents do
				t.expect(CityEventRules.rowOf(row.Id)).equal(row)
				t.expect(row.Minutes > 0).truthy()
				t.expect(row.Weight > 0).truthy()
			end
		end)
	end)

	t.describe("City event rules", function()
		t.test("half the server rounds up and is never zero", function()
			t.expect(CityEventRules.half(0)).equal(1)
			t.expect(CityEventRules.half(1)).equal(1)
			t.expect(CityEventRules.half(5)).equal(3)
			t.expect(CityEventRules.half(12)).equal(6)
		end)

		t.test("the furthest district half the server has, else the furthest anyone has", function()
			local order = { "a", "b", "c" }
			t.expect(CityEventRules.furthest(order, { a = 4, b = 2, c = 1 }, 4)).equal("b")
			t.expect(CityEventRules.furthest(order, { a = 4, b = 1, c = 1 }, 4)).equal("a")
			t.expect(CityEventRules.furthest(order, { c = 1 }, 4)).equal("c")
			t.expect(CityEventRules.furthest(order, {}, 4)).equal(nil)
		end)

		t.test("the rampage district is the furthest half the server has reached", function()
			local order = { "a", "b", "c" }
			t.expect(CityEventRules.reached(order, { 3, 3, 1, 1 })).equal("c")
			t.expect(CityEventRules.reached(order, { 3, 2, 1, 1, 1 })).equal("a")
			t.expect(CityEventRules.reached(order, { 2, 2, 3 })).equal("b")
			t.expect(CityEventRules.reached(order, {})).equal("a")
		end)

		t.test("Grand Prix places go by time, ties by user id, and gems by place", function()
			local placed = CityEventRules.places({ { UserId = 5, Seconds = 70 }, { UserId = 2, Seconds = 60 }, { UserId = 1, Seconds = 70 } })
			t.expect(placed[1].UserId).equal(2)
			t.expect(placed[2].UserId).equal(1)
			t.expect(placed[3].UserId).equal(5)
			t.expect(placed[3].Place).equal(3)
			local gems = Races.Rewards.GrandPrixGems
			t.expect(CityEventRules.placeGems(1, gems)).equal(gems[1])
			t.expect(CityEventRules.placeGems(#gems + 1, gems)).equal(0)
		end)

		t.test("the rampage needs its bonks per player present", function()
			t.expect(CityEventRules.bonksNeeded(0)).equal(rewards.RampageBonksNeededPerPlayer)
			t.expect(CityEventRules.bonksNeeded(4)).equal(rewards.RampageBonksNeededPerPlayer * 4)
		end)

		t.test("every bonker earns Boss Tokens and the first to the top count earns the bonus", function()
			local tokens, top = CityEventRules.rampageTokens({ [1] = { Count = 5, At = 20 }, [2] = { Count = 5, At = 10 }, [3] = { Count = 1, At = 5 }, [4] = { Count = 0, At = 0 } })
			t.expect(top).equal(2)
			t.expect(tokens[2]).equal(rewards.RampageBossTokens + rewards.RampageTopBonkerBonusTokens)
			t.expect(tokens[1]).equal(rewards.RampageBossTokens)
			t.expect(tokens[3]).equal(rewards.RampageBossTokens)
			t.expect(tokens[4]).equal(nil)
			local none, nobody = CityEventRules.rampageTokens({})
			t.expect(next(none)).equal(nil)
			t.expect(nobody).equal(nil)
		end)

		t.test("one raccoon per home up to the cap", function()
			t.expect(CityEventRules.raccoonCount(2)).equal(2)
			t.expect(CityEventRules.raccoonCount(40)).equal(rewards.RaccoonMax)
			t.expect(CityEventRules.raccoonCount(0)).equal(0)
		end)

		t.test("the stork crosses its target and drops each crate as it passes over", function()
			local center = Vector3.new(100, 10, -50)
			local heading = Vector3.new(1, 0, 0)
			local rush = play.EggRush
			local start = CityEventRules.storkAt(center, heading, 0, 0)
			t.expect(start.X).near(center.X - rush.StorkRunInStuds)
			t.expect(start.Y).near(center.Y + rush.StorkHeightStuds)
			local middle = CityEventRules.storkAt(center, heading, 0, CityEventRules.storkSeconds() / 2)
			t.expect(middle.X).near(center.X)
			local point = Vector3.new(130, 10, -20)
			local dropAt = CityEventRules.dropAt(center, heading, 0, point)
			t.expect(CityEventRules.storkAt(center, heading, 0, dropAt).X).near(point.X)
		end)

		t.test("grid slots sit behind the line in columns and rows", function()
			local grid = play.GrandPrix
			local ground = Vector3.new(0, 5, 0)
			local facing = Vector3.new(0, 0, -1)
			local first = CityEventRules.gridSlot(ground, facing, 1)
			local second = CityEventRules.gridSlot(ground, facing, 2)
			local third = CityEventRules.gridSlot(ground, facing, 1 + grid.GridColumns)
			t.expect(first.Z).near(grid.GridBackStuds)
			t.expect(math.abs(second.X - first.X)).near(grid.GridAcrossStuds)
			t.expect(third.Z - first.Z).near(grid.GridRowStuds)
			t.expect(first.Y).near(ground.Y)
		end)
	end)
end

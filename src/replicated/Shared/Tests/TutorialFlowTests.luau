--!strict
local Shared = script.Parent.Parent
local TutorialFlow = require(Shared.TutorialFlow)
local Runner = require(script.Parent.Runner)
local Balance = require(Shared.Config.Balance) :: any
local Districts = require(Shared.Config.Districts) :: any
local Text = require(Shared.Config.Text) :: any
local Tutorial = require(Shared.Config.Tutorial) :: any

local EVENTS = { grab = true, deliver = true, hatch = true, seat = true, ["deliver:boardwalk"] = true }
local TARGETS = { Nest = true, Gate = true, Incubator = true, Car = true, Gym = true, HomeSign = true }
local FACTS = { Hatched = true, Driving = true, SprintReady = true, HomeUpgraded = true }
local ALL_FACTS = { Hatched = true, Driving = true, SprintReady = true, HomeUpgraded = true }

local function indexOf(id: string): number
	for index, row in Tutorial.Steps do
		if row.Id == id then
			return index
		end
	end
	error("no step named " .. id, 0)
end

local function at(id: string, count: number?): TutorialFlow.State
	return { Step = indexOf(id) - 1, Done = false, Count = count or 0 }
end

return function(t: Runner.Context)
	local steps = Tutorial.Steps
	local extra: number = Balance.TutorialExtraEggs

	t.describe("Tutorial steps in Config", function()
		t.test("steps 1 to 8 in the order of the design", function()
			local ids = {}
			for index, row in steps do
				ids[index] = row.Id
			end
			t.expect(table.concat(ids, ",")).equal("grab_egg,run_home,hatch,more_eggs,first_car,sprint,tide_egg,home_upgrade")
		end)

		t.test("every step names a known event, target and fact, and has its copy", function()
			local seen: { [string]: boolean } = {}
			for index, row in steps do
				if seen[row.Id] then
					error("step id " .. row.Id .. " is used twice", 0)
				end
				seen[row.Id] = true
				t.expect(row.Event ~= nil or row.Fact ~= nil).truthy()
				if row.Event then
					t.expect(EVENTS[row.Event]).truthy()
				end
				t.expect(TARGETS[row.Target]).truthy()
				if row.District then
					t.expect(Districts.ById[row.District] ~= nil).truthy()
				end
				if row.Skip then
					t.expect(type(Balance[row.Skip]) == "number" and Balance[row.Skip] >= 1).truthy()
				end
				if row.CarryTarget then
					t.expect(TARGETS[row.CarryTarget]).truthy()
				end
				if row.Fact then
					t.expect(FACTS[row.Fact]).truthy()
				end
				if row.Count then
					t.expect(type(Balance[row.Count]) == "number" and Balance[row.Count] >= 1).truthy()
				end
				if row.Fallback then
					t.expect(row.Fallback >= 1 and row.Fallback < index).truthy()
				end
				local copy = Text.Tutorial.Steps[row.Id]
				if not copy or type(copy.Line) ~= "string" or type(copy.Item) ~= "string" then
					error("Text.Tutorial.Steps." .. row.Id .. " needs a Line and an Item", 0)
				end
			end
		end)
	end)

	t.describe("TutorialFlow", function()
		t.test("a missing or damaged save starts at the first step", function()
			local fresh = TutorialFlow.normalize(nil)
			t.expect(fresh.Step).equal(0)
			t.expect(fresh.Done).equal(false)
			t.expect(fresh.Count).equal(0)
			t.expect(TutorialFlow.current(fresh)).equal(1)
			local wild = TutorialFlow.normalize({ Step = 99, Count = -3 })
			t.expect(wild.Step).equal(#steps)
			t.expect(wild.Done).equal(true)
			t.expect(wild.Count).equal(0)
			t.expect(TutorialFlow.current(wild)).equal(nil)
		end)

		t.test("grabbing an egg finishes step 1 and nothing else", function()
			local after, completed = TutorialFlow.advance(TutorialFlow.normalize(nil), "grab", 1, {})
			t.expect(after.Step).equal(1)
			t.expect(#completed).equal(1)
			t.expect(completed[1]).equal(1)
		end)

		t.test("an event for another step changes nothing", function()
			local start = at("grab_egg")
			local after, completed = TutorialFlow.advance(start, "deliver", 2, {})
			t.expect(after.Step).equal(start.Step)
			t.expect(after.Count).equal(0)
			t.expect(#completed).equal(0)
		end)

		t.test("the instant first hatch lands before the delivery and still finishes step 3", function()
			local start = at("run_home")
			local early, none = TutorialFlow.advance(start, "hatch", 1, { Hatched = true })
			t.expect(early.Step).equal(start.Step)
			t.expect(#none).equal(0)
			local after, completed = TutorialFlow.advance(early, "deliver", 1, { Hatched = true })
			t.expect(after.Step).equal(indexOf("hatch"))
			t.expect(#completed).equal(2)
			t.expect(completed[1]).equal(indexOf("run_home"))
			t.expect(completed[2]).equal(indexOf("hatch"))
		end)

		t.test("step 4 counts delivered eggs until the Balance number", function()
			local state = at("more_eggs")
			t.expect(TutorialFlow.remaining(state)).equal(extra)
			local partial = TutorialFlow.advance(state, "deliver", extra - 1, {})
			t.expect(partial.Step).equal(state.Step)
			t.expect(TutorialFlow.remaining(partial)).equal(1)
			local after, completed = TutorialFlow.advance(partial, "deliver", 2, {})
			t.expect(after.Step).equal(indexOf("more_eggs"))
			t.expect(after.Count).equal(0)
			t.expect(completed[1]).equal(indexOf("more_eggs"))
		end)

		t.test("already driving finishes the car step as it comes up, and Sprint comes next", function()
			local after, completed = TutorialFlow.advance(at("more_eggs", extra - 1), "deliver", 1, { Driving = true })
			t.expect(after.Done).equal(false)
			t.expect(TutorialFlow.current(after)).equal(indexOf("sprint"))
			t.expect(#completed).equal(2)
			t.expect(completed[2]).equal(indexOf("first_car"))
		end)

		t.test("the Sprint step waits for the level, not for any level up", function()
			local state = at("sprint")
			local early, none = TutorialFlow.advance(state, nil, nil, { SprintReady = false })
			t.expect(early.Step).equal(state.Step)
			t.expect(#none).equal(0)
			local after, completed = TutorialFlow.advance(state, nil, nil, { SprintReady = true })
			t.expect(completed[1]).equal(indexOf("sprint"))
			t.expect(TutorialFlow.current(after)).equal(indexOf("tide_egg"))
		end)

		t.test("only a beach egg finishes the Tide Pools step", function()
			local state = at("tide_egg")
			local pond = TutorialFlow.advance(state, "deliver", 3, {})
			t.expect(pond.Step).equal(state.Step)
			local after, completed = TutorialFlow.advance(state, "deliver:boardwalk", 1, {})
			t.expect(completed[1]).equal(indexOf("tide_egg"))
			t.expect(TutorialFlow.current(after)).equal(indexOf("home_upgrade"))
			local _, free = TutorialFlow.presented(state, false)
			t.expect(free).equal("Nest")
			local _, loaded = TutorialFlow.presented(state, true)
			t.expect(loaded).equal("Gate")
		end)

		t.test("the home step ends the guide when the home is upgraded or when its wait runs out", function()
			local state = at("home_upgrade")
			t.expect(TutorialFlow.skipSeconds(state)).equal(Balance.TutorialHomeStepSkipSeconds)
			local bought, first = TutorialFlow.advance(state, nil, nil, { HomeUpgraded = true })
			t.expect(bought.Done).equal(true)
			t.expect(first[1]).equal(indexOf("home_upgrade"))
			local skipped, second = TutorialFlow.advance(state, Tutorial.SkipEvent, 1, {})
			t.expect(skipped.Done).equal(true)
			t.expect(second[1]).equal(indexOf("home_upgrade"))
			t.expect(TutorialFlow.skipSeconds(skipped)).equal(nil)
		end)

		t.test("the skip event moves no step that has no wait", function()
			for index, row in steps do
				if not row.Skip then
					local state = { Step = index - 1, Done = false, Count = 0 }
					t.expect(TutorialFlow.skipSeconds(state)).equal(nil)
					local after = TutorialFlow.advance(state, Tutorial.SkipEvent, 1, {})
					t.expect(after.Step).equal(state.Step)
				end
			end
		end)

		t.test("a finished guide ignores every event", function()
			local finished = TutorialFlow.normalize({ Step = #steps, Done = true })
			for event in EVENTS do
				local after, completed = TutorialFlow.advance(finished, event, 1, ALL_FACTS)
				t.expect(after.Step).equal(#steps)
				t.expect(#completed).equal(0)
			end
		end)

		t.test("each step finishes once across a whole run", function()
			local state = TutorialFlow.normalize(nil)
			local seen: { [number]: number } = {}
			local run = {
				{ "grab", 1, {} },
				{ "grab", 1, {} },
				{ "hatch", 1, { Hatched = true } },
				{ "deliver", 1, { Hatched = true } },
				{ "deliver", extra, { Hatched = true } },
				{ "seat", 1, { Hatched = true, Driving = true } },
				{ "seat", 1, { Hatched = true, Driving = true } },
				{ "sprint", 1, { Hatched = true, Driving = true, SprintReady = true } },
				{ "deliver", 1, { Hatched = true, Driving = true, SprintReady = true } },
				{ "deliver:boardwalk", 1, { Hatched = true, Driving = true, SprintReady = true } },
				{ "deliver:boardwalk", 1, { Hatched = true, Driving = true, SprintReady = true } },
				{ Tutorial.SkipEvent, 1, ALL_FACTS },
				{ Tutorial.SkipEvent, 1, ALL_FACTS },
			}
			for _, row in run do
				local completed
				state, completed = TutorialFlow.advance(state, row[1] :: string, row[2] :: number, row[3] :: any)
				for _, number in completed do
					seen[number] = (seen[number] or 0) + 1
				end
			end
			t.expect(state.Done).equal(true)
			for number = 1, #steps do
				t.expect(seen[number]).equal(1)
			end
		end)

		t.test("empty hands on Run home show the grab step and the nest", function()
			local number, target = TutorialFlow.presented(at("run_home"), false)
			t.expect(number).equal(indexOf("grab_egg"))
			t.expect(target).equal("Nest")
			local carrying, home = TutorialFlow.presented(at("run_home"), true)
			t.expect(carrying).equal(indexOf("run_home"))
			t.expect(home).equal("Gate")
		end)

		t.test("Grab more eggs points home while eggs are carried", function()
			local _, free = TutorialFlow.presented(at("more_eggs"), false)
			t.expect(free).equal("Nest")
			local _, loaded = TutorialFlow.presented(at("more_eggs"), true)
			t.expect(loaded).equal("Gate")
		end)

		t.test("the checklist shows the group of steps that holds the current one", function()
			local size: number = Tutorial.ChecklistSize
			local first, last = TutorialFlow.window(1)
			t.expect(first).equal(1)
			t.expect(last).equal(math.min(size, #steps))
			local firstB, lastB = TutorialFlow.window(size)
			t.expect(firstB).equal(1)
			t.expect(lastB).equal(math.min(size, #steps))
			local firstC, lastC = TutorialFlow.window(size + 1)
			t.expect(firstC).equal(size + 1)
			t.expect(lastC).equal(math.min(2 * size, #steps))
		end)
	end)
end

--!strict
local Shared = script.Parent.Parent
local TutorialFlow = require(Shared.TutorialFlow)
local Runner = require(script.Parent.Runner)
local Balance = require(Shared.Config.Balance) :: any
local Text = require(Shared.Config.Text) :: any
local Tutorial = require(Shared.Config.Tutorial) :: any

local EVENTS = { grab = true, deliver = true, hatch = true, seat = true }
local TARGETS = { Nest = true, Gate = true, Incubator = true, Car = true }
local FACTS = { Hatched = true, Driving = true }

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
		t.test("steps 1 to 5 in the order of the design", function()
			local ids = {}
			for index, row in steps do
				ids[index] = row.Id
			end
			t.expect(table.concat(ids, ",")).equal("grab_egg,run_home,hatch,more_eggs,first_car")
		end)

		t.test("every step names a known event, target and fact, and has its copy", function()
			local seen: { [string]: boolean } = {}
			for index, row in steps do
				if seen[row.Id] then
					error("step id " .. row.Id .. " is used twice", 0)
				end
				seen[row.Id] = true
				t.expect(EVENTS[row.Event]).truthy()
				t.expect(TARGETS[row.Target]).truthy()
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

		t.test("already driving finishes the car step as it comes up, and the guide ends", function()
			local after, completed = TutorialFlow.advance(at("more_eggs", extra - 1), "deliver", 1, { Driving = true })
			t.expect(after.Done).equal(true)
			t.expect(TutorialFlow.current(after)).equal(nil)
			t.expect(#completed).equal(2)
			t.expect(completed[2]).equal(indexOf("first_car"))
		end)

		t.test("a finished guide ignores every event", function()
			local finished = TutorialFlow.normalize({ Step = #steps, Done = true })
			for event in EVENTS do
				local after, completed = TutorialFlow.advance(finished, event, 1, { Hatched = true, Driving = true })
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

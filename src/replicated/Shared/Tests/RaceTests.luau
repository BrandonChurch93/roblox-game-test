--!strict
local Shared = script.Parent.Parent
local Format = require(Shared.Format)
local Formulas = require(Shared.Formulas)
local RaceCourse = require(Shared.RaceCourse)
local Runner = require(script.Parent.Runner)
local RaceLines = require(Shared.Config.RaceLines) :: any
local Races = require(Shared.Config.Races) :: any
local Text = require(Shared.Config.Text) :: any
local Vehicles = require(Shared.Config.Vehicles) :: any
local World = require(Shared.Config.World) :: any

local SIZE = Vector3.new(20, 16, 12)
local SOUTH = -Vector3.zAxis

local function gate(index: number, at: Vector3, finish: boolean?): RaceCourse.Gate
	return { Index = index, Finish = finish == true, Frame = CFrame.lookAt(at, at + SOUTH), Size = SIZE, Travel = SOUTH }
end

local function run(count: number, laps: number?, closed: boolean?): RaceCourse.Run
	return { Expected = 1, Lap = 1, Laps = laps or 1, Count = count, Closed = closed == true }
end

local function kinds(events: { RaceCourse.Event }): string
	local list: { string } = {}
	for _, event in events do
		table.insert(list, `{event.Kind}{event.Index}`)
	end
	return table.concat(list, ",")
end

local function at(z: number, x: number?): Vector3
	return Vector3.new(x or 0, 2, z)
end

local MEDALS = { Gold = 10, Silver = 12, Bronze = 15 }

return function(t: Runner.Context)
	t.describe("Race checkpoints", function()
		t.test("a step into a box gives the share of the way it enters", function()
			local share = RaceCourse.entry(CFrame.new(0, 2, -100), SIZE, at(0), at(-200))
			t.expect(share).near(94 / 200)
		end)
		t.test("a step that starts inside a box or misses it gives nothing", function()
			t.expect(RaceCourse.entry(CFrame.new(0, 2, -100), SIZE, at(-100), at(-200))).equal(nil)
			t.expect(RaceCourse.entry(CFrame.new(0, 2, -100), SIZE, at(0, 50), at(-200, 50))).equal(nil)
		end)
		t.test("a box counts for a car along its road either way, not one across it", function()
			t.expect(RaceCourse.along(SOUTH, at(0), at(-10))).equal(true)
			t.expect(RaceCourse.along(SOUTH, at(-10), at(0))).equal(true)
			t.expect(RaceCourse.along(SOUTH, at(-100, -30), at(-100, 30))).equal(false)
			t.expect(RaceCourse.along(SOUTH, at(0), at(0))).equal(false)
		end)
		t.test("checkpoints in order, then the finish", function()
			local gates = { gate(1, at(-100)), gate(2, at(-200)), gate(3, at(-300), true) }
			local r = run(3)
			t.expect(kinds(RaceCourse.step(r, gates, at(0), at(-150)))).equal("checkpoint1")
			t.expect(r.Expected).equal(2)
			t.expect(kinds(RaceCourse.step(r, gates, at(-150), at(-350)))).equal("checkpoint2,finish3")
		end)
		t.test("passing a later checkpoint first misses the run", function()
			local gates = { gate(1, at(-100)), gate(2, at(-200, 100)), gate(3, at(-300), true) }
			local r = run(3)
			RaceCourse.step(r, gates, at(0), at(-150))
			t.expect(kinds(RaceCourse.step(r, gates, at(-150), at(-350)))).equal("missed3")
		end)
		t.test("a car crossing a checkpoint on another road is not counted", function()
			local gates = { gate(1, at(-100)), gate(2, at(-200), true) }
			local r = run(2)
			t.expect(kinds(RaceCourse.step(r, gates, at(-100, -40), at(-100, 40)))).equal("")
			t.expect(r.Expected).equal(1)
		end)
		t.test("on a closed route the start line is not a finish at the start of a lap", function()
			local gates = { gate(1, at(-100)), gate(2, at(-200)), gate(3, at(-10), true) }
			local closed = run(3, 2, true)
			t.expect(kinds(RaceCourse.step(closed, gates, at(0), at(-50)))).equal("")
			t.expect(kinds(RaceCourse.step(closed, gates, at(-50), at(-150)))).equal("checkpoint1")
			local open = run(3, 1, false)
			t.expect(kinds(RaceCourse.step(open, gates, at(0), at(-50)))).equal("missed3")
		end)
		t.test("the finish of a lap before the last starts the next lap", function()
			local gates = { gate(1, at(-100)), gate(2, at(-200), true) }
			local r = run(2, 2, true)
			RaceCourse.step(r, gates, at(0), at(-150))
			t.expect(kinds(RaceCourse.step(r, gates, at(-150), at(-250)))).equal("lap2")
			t.expect(r.Lap).equal(2)
			t.expect(r.Expected).equal(1)
		end)
	end)

	t.describe("Race medals", function()
		t.test("medals from the best down", function()
			t.expect(RaceCourse.medalOrder()).deepEqual({ "Gold", "Silver", "Bronze" })
		end)
		t.test("a time earns the best medal whose time it beats or meets", function()
			t.expect(RaceCourse.medal(9, MEDALS)).equal("Gold")
			t.expect(RaceCourse.medal(10, MEDALS)).equal("Gold")
			t.expect(RaceCourse.medal(11, MEDALS)).equal("Silver")
			t.expect(RaceCourse.medal(15, MEDALS)).equal("Bronze")
			t.expect(RaceCourse.medal(15.01, MEDALS)).equal(nil)
		end)
		t.test("medal times follow the pace rule for the car", function()
			local route = Races.Routes[1]
			local carId = Vehicles.StarterVehicle
			local car = Vehicles.ById[carId]
			local seconds = Formulas.raceParSeconds(route.Id, carId)
			for medal, pace in Races.MedalPace do
				t.expect(seconds[medal]).near(route.LengthStuds / (pace * car.TopSpeed))
			end
			t.expect(seconds.Gold < seconds.Silver and seconds.Silver < seconds.Bronze).equal(true)
		end)
		-- The prize rule: each medal at or below the one earned and better than the one held pays once.
		local function paid(medal: string?, had: string?): { string }
			local list: { string } = {}
			for _, earned in RaceCourse.medalsEarned(medal) do
				if RaceCourse.isBetter(earned, had) then
					table.insert(list, earned)
				end
			end
			return list
		end
		t.test("a first medal pays it and every medal below it", function()
			t.expect(paid("Silver", nil)).deepEqual({ "Silver", "Bronze" })
			t.expect(paid("Gold", nil)).deepEqual({ "Gold", "Silver", "Bronze" })
		end)
		t.test("a medal already held never pays again", function()
			t.expect(paid("Gold", "Silver")).deepEqual({ "Gold" })
			t.expect(paid("Silver", "Silver")).deepEqual({})
			t.expect(paid("Bronze", "Gold")).deepEqual({})
			t.expect(paid(nil, nil)).deepEqual({})
		end)
		t.test("the time limit is slower than every medal", function()
			for _, pace in Races.MedalPace do
				t.expect(Races.TimeLimitPace < pace).equal(true)
			end
		end)
		t.test("race times show to the hundredth, cut down", function()
			t.expect(Format.raceTime(0)).equal("0:00.00")
			t.expect(Format.raceTime(-3)).equal("0:00.00")
			t.expect(Format.raceTime(61.239)).equal("1:01.23")
			t.expect(Format.raceTime(59.999)).equal("0:59.99")
			t.expect(Format.raceTime(600.5)).equal("10:00.50")
		end)
	end)

	t.describe("Race lines and rivals", function()
		local line = RaceCourse.line({ { 0, 0, 0 }, { 0, 0, -10 }, { 10, 0, -10 } })
		t.test("a line measures its length", function()
			t.expect(line.Total).near(20)
		end)
		t.test("a place on the line is worked out evenly and held to its ends", function()
			local p, way = RaceCourse.at(line, 15)
			t.expect((p - Vector3.new(5, 0, -10)).Magnitude < 1e-6).equal(true)
			t.expect((way - Vector3.xAxis).Magnitude < 1e-6).equal(true)
			local first = RaceCourse.at(line, -5)
			local last = RaceCourse.at(line, 99)
			t.expect(first.Magnitude < 1e-6).equal(true)
			t.expect((last - Vector3.new(10, 0, -10)).Magnitude < 1e-6).equal(true)
		end)
		t.test("a point is found along the line", function()
			t.expect(RaceCourse.project(line, Vector3.new(2, 5, -4), 0, 100)).near(4)
			t.expect(RaceCourse.project(line, Vector3.new(7, 0, -12), 0, 100)).near(17)
		end)
		t.test("a rival starts where it stands and finishes at its medal time", function()
			local d0, lap0, done0 = RaceCourse.rivalDistance(line, 2, 4, 0, 30)
			t.expect(d0).near(4)
			t.expect(lap0).equal(1)
			t.expect(done0).equal(false)
			local half, lapHalf = RaceCourse.rivalDistance(line, 2, 4, 15, 30)
			t.expect((lapHalf - 1) * line.Total + half).near(4 + (40 - 4) / 2)
			t.expect(lapHalf).equal(2)
			local _, _, before = RaceCourse.rivalDistance(line, 2, 4, 29.99, 30)
			local dEnd, lapEnd, after = RaceCourse.rivalDistance(line, 2, 4, 30, 30)
			t.expect(before).equal(false)
			t.expect(after).equal(true)
			t.expect(dEnd).near(line.Total)
			t.expect(lapEnd).equal(2)
		end)
		t.test("rivals stand in one file, the fastest in front", function()
			local list = Races.Rivals.List
			t.expect(#list).equal(3)
			for index = 2, #list do
				t.expect(list[index].GridAheadStuds > list[index - 1].GridAheadStuds).equal(true)
				t.expect(Races.MedalPace[list[index].Medal] > Races.MedalPace[list[index - 1].Medal]).equal(true)
			end
		end)
		t.test("every route whose roads are built has a recorded line, neighbours close together", function()
			for routeId in World.RaceBuild.Routes do
				local samples = RaceLines[routeId]
				t.expect(type(samples) == "table" and #samples >= 2).equal(true)
				local longest = 0
				for index = 2, #samples do
					local a, b = samples[index - 1], samples[index]
					longest = math.max(longest, Vector3.new(b[1] - a[1], b[2] - a[2], b[3] - a[3]).Magnitude)
				end
				t.expect(longest <= Races.Rivals.SampleStuds + 1e-3).equal(true)
			end
		end)
		t.test("a ring's line closes on itself", function()
			for _, route in Races.Routes do
				local samples = RaceLines[route.Id]
				if route.Ring and samples then
					local first, last = samples[1], samples[#samples]
					t.expect(Vector3.new(first[1] - last[1], 0, first[3] - last[3]).Magnitude < 0.5).equal(true)
				end
			end
		end)
		t.test("the rival lines fill their placeholders", function()
			t.expect(string.find(Text.Rivals.Place, "{place}", 1, true) ~= nil).equal(true)
			t.expect(string.find(Text.Rivals.Beat, "{rival}", 1, true) ~= nil).equal(true)
			t.expect(string.find(Text.Rivals.None, "{rival}", 1, true) ~= nil).equal(true)
		end)
	end)
end

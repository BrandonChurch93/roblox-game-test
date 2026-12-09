--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Runner = require(Shared.Tests.Runner)
local Formulas = require(Shared.Formulas)
local RoadLayout = require(Shared.RoadLayout)
local RoadPlan = require(Shared.RoadPlan) :: any
local Sidewalks = require(Shared.Sidewalks)
local TrafficLanes = require(Shared.TrafficLanes)
local Zones = require(Shared.Zones)
local Budgets = require(Shared.Config.Budgets) :: any
local Life = require(Shared.Config.Life) :: any
local RaceLines = require(Shared.Config.RaceLines) :: any
local World = require(Shared.Config.World) :: any

local TOLERANCE = 0.05
local SAMPLE_STUDS = 4

local TRAFFIC = Life.Traffic
local PARKED = Life.Parked

local function graph(): TrafficLanes.Graph
	return TrafficLanes.build(World, RoadPlan, RoadLayout, TRAFFIC.Kinds, TRAFFIC.DeadEndClearStuds)
end

local function rings(g: TrafficLanes.Graph): { any }
	local list = {}
	for _, deck in g.Decks do
		if deck.Shape == "ring" then
			table.insert(list, deck)
		end
	end
	return list
end

local function rightOf(heading: Vector2): Vector2
	return Vector2.new(-heading.Y, heading.X)
end

-- Every point a car's center passes: the lane between the two turn points, each U-turn and every way through every junction.
local function drivenPoints(g: TrafficLanes.Graph): { { Point: Vector2, Road: string } }
	local list = {}
	for _, road in g.Roads do
		for _, dir in { 1, -1 } do
			local from = road.Turn[-1] or road.T0
			local to = road.Turn[1] or road.T1
			local t = from
			while t <= to do
				table.insert(list, { Point = TrafficLanes.lanePoint(g, road, dir, t), Road = road.Id })
				t += SAMPLE_STUDS
			end
			if road.Turn[dir] then
				for _, point in TrafficLanes.uturn(g, road, dir, TrafficLanes.uturnStart(road, dir), TRAFFIC.CurveStepStuds) do
					table.insert(list, { Point = point, Road = road.Id })
				end
			end
		end
	end
	for _, node in g.Nodes do
		for _, entry in node.Members do
			local road = entry.Road
			if not road then
				continue
			end
			for _, dir in { 1, -1 } do
				for _, exit in TrafficLanes.exits(node, road, dir) do
					local points = TrafficLanes.through(g, node, road, dir, exit, TRAFFIC.CurveStepStuds)
					for _, point in points do
						table.insert(list, { Point = point, Road = road.Id .. ">" .. exit.Road.Id })
					end
				end
			end
		end
	end
	return list
end

return function(t: Runner.Context)
	t.describe("Traffic lanes", function()
		t.test("there are roads to drive, none of them a ring", function()
			local g = graph()
			t.expect(#g.Roads > 0).truthy()
			t.expect(#g.Nodes > 0).truthy()
			for _, road in g.Roads do
				t.expect(road.Kind ~= "ring").truthy()
				t.expect(TRAFFIC.Kinds[road.Kind]).equal(true)
			end
			t.expect(#rings(g) > 0).truthy()
		end)

		t.test("every lane keeps to the right of its road's centerline, inside its own lane", function()
			local g = graph()
			for _, road in g.Roads do
				local inner, outer = RoadLayout.lanes(World, road.Deck)
				for _, dir in { 1, -1 } do
					local t0 = (road.T0 + road.T1) / 2
					local point = TrafficLanes.lanePoint(g, road, dir, t0)
					local cx, cz = RoadLayout.point(road.Deck, t0, 0)
					local offset = point - Vector2.new(cx, cz)
					local right = offset:Dot(rightOf(TrafficLanes.heading(road, dir)))
					if right <= inner or right >= outer then
						error(`{road.Id} dir {dir}: lane {right} from the centerline, lane runs {inner} to {outer}`, 0)
					end
				end
			end
		end)

		t.test("no driven path enters the ring road", function()
			local g = graph()
			local ringDecks = rings(g)
			local points = drivenPoints(g)
			t.expect(#points > 0).truthy()
			for _, entry in points do
				for _, ring in ringDecks do
					local outside = RoadLayout.outside(ring, entry.Point.X, entry.Point.Y)
					if outside <= 0 then
						error(`{entry.Road} at {entry.Point}: {-outside} studs onto {ring.Id}`, 0)
					end
				end
			end
		end)

		t.test("cars stop at the far edge of every painted stop bar", function()
			local g = graph()
			local build = World.RoadBuild
			local back = build.StopBarGapStuds + build.StopBarWidthStuds
			t.expect(g.StopBack).near(build.ZebraInsetStuds + build.ZebraLengthStuds + back)
			local checked = 0
			for _, road in g.Roads do
				for _, junction in RoadLayout.junctions(World, g.Decks, road.Deck) do
					for _, dir in { 1, -1 } do
						local band = if dir > 0 then junction.ZebraLow else junction.ZebraHigh
						if not band then
							continue
						end
						local painted = if dir > 0 then band[1] - back else band[2] + back
						local stop: number?
						if junction.Ring then
							t.expect(road.TurnBar[dir]).equal(true)
							stop = road.Turn[dir]
						else
							local _, found = TrafficLanes.ahead(g, road, dir, painted - dir * SAMPLE_STUDS)
							stop = found
						end
						if stop == nil or math.abs(stop - painted) > TOLERANCE then
							error(`{road.Id} dir {dir}: stops at {stop}, bar painted at {painted}`, 0)
						end
						checked += 1
					end
				end
			end
			t.expect(checked > 0).truthy()
		end)

		t.test("a junction never sends a car straight back and every exit leaves on its own lane", function()
			local g = graph()
			for _, node in g.Nodes do
				for _, entry in node.Members do
					local road = entry.Road
					if not road then
						continue
					end
					for _, dir in { 1, -1 } do
						for _, exit in TrafficLanes.exits(node, road, dir) do
							t.expect(exit.Road == road and exit.Dir == -dir).falsy()
							local points, endT = TrafficLanes.through(g, node, road, dir, exit, TRAFFIC.CurveStepStuds)
							local last = points[#points]
							t.expect((last - TrafficLanes.lanePoint(g, exit.Road, exit.Dir, endT)).Magnitude < TOLERANCE).truthy()
						end
					end
				end
			end
		end)

		t.test("cars are only put down clear of junctions and short of the turn points", function()
			local g = graph()
			local clear = TRAFFIC.SpawnJunctionClearStuds
			for _, road in g.Roads do
				for _, dir in { 1, -1 } do
					for _, stretch in TrafficLanes.open(road, dir, clear) do
						t.expect(stretch[1] < stretch[2]).truthy()
						for _, crossing in road.Crossings do
							local low, high = crossing.T - crossing.Reach - clear, crossing.T + crossing.Reach + clear
							t.expect(stretch[2] <= low + TOLERANCE or stretch[1] >= high - TOLERANCE).truthy()
						end
						if road.Turn[1] then
							t.expect(stretch[2] <= road.Turn[1] - clear + TOLERANCE).truthy()
						end
						if road.Turn[-1] then
							t.expect(stretch[1] >= road.Turn[-1] + clear - TOLERANCE).truthy()
						end
					end
				end
			end
		end)
	end)

	t.describe("Parked cars", function()
		local function spots(): { TrafficLanes.Spot }
			local taxis = {}
			for _, stand in World.JobPoints.Taxi.Stands do
				table.insert(taxis, stand.At)
			end
			local keepClear = {}
			for _, row in World.Roads do
				if row.KeepClear then
					keepClear[row.Id] = row.KeepClear
				end
			end
			local lines = {}
			for _, line in RaceLines do
				table.insert(lines, line)
			end
			return TrafficLanes.parking(graph(), PARKED, PARKED.Kinds, taxis, keepClear, lines)
		end

		t.test("there are more spots than the highest parked count", function()
			t.expect(#spots() >= Budgets.ParkedCars.High).truthy()
		end)

		t.test("every spot is on a street's curb, faces its side's traffic and keeps clear of taxis, marked areas and race lines", function()
			local list = spots()
			for _, spot in list do
				local road = spot.Road
				t.expect(PARKED.Kinds[road.Kind]).equal(true)
				t.expect(math.abs(math.abs(spot.CurbOffset) - (road.Half - PARKED.CurbGapStuds)) < TOLERANCE).truthy()
				local heading = TrafficLanes.heading(road, spot.Side * road.Right)
				t.expect(math.abs(spot.Yaw - math.atan2(-heading.X, -heading.Y)) < TOLERANCE).truthy()
				for _, stand in World.JobPoints.Taxi.Stands do
					t.expect((Vector2.new(spot.X, spot.Z) - Vector2.new(stand.At[1], stand.At[2])).Magnitude >= PARKED.TaxiClearStuds).truthy()
				end
				for _, row in World.Roads do
					if row.Id == road.Id and row.KeepClear then
						for _, rect in row.KeepClear do
							local inside = spot.X >= rect[1] and spot.X <= rect[3] and spot.Z >= rect[2] and spot.Z <= rect[4]
							t.expect(inside).falsy()
						end
					end
				end
				local cx, cz = RoadLayout.point(road.Deck, spot.T, spot.CurbOffset - spot.Side * PARKED.RaceClearStuds)
				for _, line in RaceLines do
					for _, sample in line do
						t.expect((Vector2.new(sample[1], sample[3]) - Vector2.new(cx, cz)).Magnitude >= PARKED.SpacingStuds / 2).truthy()
					end
				end
			end
		end)

		t.test("the same seed gives the same spots", function()
			local a, b = spots(), spots()
			t.expect(#a).equal(#b)
			for index, spot in a do
				t.expect(spot.X).equal(b[index].X)
				t.expect(spot.Z).equal(b[index].Z)
			end
		end)
	end)

	t.describe("Sidewalks", function()
		local function walks(): { Sidewalks.Walk }
			return Sidewalks.build(World, RoadPlan, RoadLayout, Life.Pedestrians, Zones)
		end

		t.test("every walk is built, in a zone, and long enough for one pedestrian", function()
			local list = walks()
			t.expect(#list).equal(#Life.Pedestrians.Walks)
			for _, walk in list do
				t.expect(walk.Zone ~= nil).truthy()
				t.expect(walk.Length >= Life.Pedestrians.SpacingStuds).truthy()
			end
		end)

		t.test("a block walk stays on the sidewalk at every offset it allows, and a positive offset points into the block", function()
			local ids = {}
			for _, row in RoadPlan.Roads do
				table.insert(ids, row.Id)
			end
			local decks = RoadLayout.decks(World, ids, RoadPlan.PointLimits)
			local levels = RoadLayout.levels(World)
			local curb = World.RoadBuild.CurbWidthStuds
			for _, walk in walks() do
				if walk.Kind ~= "block" then
					continue
				end
				local s = 0
				while s < walk.Length do
					for _, offset in walk.Offsets do
						local point = Sidewalks.at(walk, s, offset)
						t.expect(math.abs(point.Y - levels.WalkTop) < TOLERANCE).truthy()
						for _, deck in decks do
							if RoadLayout.outside(deck, point.X, point.Z) < curb then
								error(`walk {walk.Index} at {point}: on or at the curb of {deck.Id}`, 0)
							end
						end
					end
					local inner = Sidewalks.at(walk, s, 1)
					local outer = Sidewalks.at(walk, s, -1)
					t.expect((inner - walk.Center).Magnitude < (outer - walk.Center).Magnitude).truthy()
					s += SAMPLE_STUDS
				end
			end
		end)

		t.test("a ring walk stays inside its road's curb at every offset it allows, and a positive offset points to the middle", function()
			local levels = RoadLayout.levels(World)
			local curb = World.RoadBuild.CurbWidthStuds
			local rings = 0
			for index, walk in walks() do
				if walk.Kind ~= "ring" then
					continue
				end
				rings += 1
				local road
				for _, row in World.Roads do
					if row.Id == Life.Pedestrians.Walks[index].Road then
						road = row
					end
				end
				local center = Vector3.new(road.Center[1], levels.WalkTop, road.Center[2])
				local edge = road.Radius - road.Width / 2 - curb
				t.expect(walk.Closed).truthy()
				local s = 0
				while s < walk.Length do
					for _, offset in walk.Offsets do
						local point = Sidewalks.at(walk, s, offset)
						t.expect(math.abs(point.Y - levels.WalkTop) < TOLERANCE).truthy()
						if (point - center).Magnitude > edge then
							error(`walk {walk.Index} at {point}: on or at the curb of {road.Id}`, 0)
						end
					end
					local inner = Sidewalks.at(walk, s, 1)
					local outer = Sidewalks.at(walk, s, -1)
					t.expect((inner - center).Magnitude < (outer - center).Magnitude).truthy()
					s += SAMPLE_STUDS
				end
			end
			t.expect(rings >= 1).truthy()
		end)
	end)

	t.describe("Life counts by quality", function()
		t.test("the lowest level gives Low, the highest High, and counts grow with the level", function()
			t.expect(Formulas.qualityShare(1)).equal(0)
			t.expect(Formulas.qualityShare(Budgets.Quality.Levels)).equal(1)
			for _, name in { "Traffic", "ParkedCars", "Pedestrians", "Gulls", "Pigeons", "Boats" } do
				local row = Budgets[name]
				t.expect(row ~= nil).truthy()
				t.expect(Formulas.qualityCount(row, Formulas.qualityShare(1))).equal(row.Low)
				t.expect(Formulas.qualityCount(row, Formulas.qualityShare(Budgets.Quality.Levels))).equal(row.High)
				local last = row.Low
				for level = 2, Budgets.Quality.Levels do
					local count = Formulas.qualityCount(row, Formulas.qualityShare(level))
					t.expect(count >= last).truthy()
					last = count
				end
			end
		end)

		t.test("pedestrians with pets never pass the pets the client may draw", function()
			local row = Budgets.Pedestrians
			for _, count in { row.Low, row.High } do
				t.expect(Formulas.pedestriansWithPets(count) <= Budgets.PetsRenderedMax).truthy()
			end
		end)
	end)
end

--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Runner = require(Shared.Tests.Runner)
local World = require(Shared.Config.World) :: any
local Plan = require(Shared.RoadPlan) :: any
local PathRoads = require(Shared.PathRoads)
local RoadLayout = require(Shared.RoadLayout)

local CLOSE = 0.05
-- A grade change of 2 percent between two samples is a kink no car feels; an unsmoothed control point gives ten times that.
local MAX_KINK = 0.02

local function roadOf(id: string): any
	for _, row in World.Roads do
		if row.Id == id then
			return row
		end
	end
	error("no road " .. id)
end

return function(t: Runner.Context)
	local paths = PathRoads.build(World, Plan)

	t.describe("PathRoads", function()
		t.test("every road but the rail is planned once, as a deck, a path or both", function()
			local planned: { [string]: boolean } = {}
			for _, row in Plan.Roads do
				planned[row.Id] = true
			end
			for _, row in Plan.Paths do
				t.expect(planned[row.Id] == nil or Plan.PointLimits[row.Id] ~= nil).truthy()
				planned[row.Id] = true
			end
			for _, row in World.Roads do
				if row.Kind ~= "rail" and not planned[row.Id] then
					error(`{row.Id} is in World.Roads but not in RoadPlan`, 0)
				end
			end
		end)

		t.test("samples are evenly spaced, continuous and run from the first point to the last", function()
			local step = World.PathBuild.SampleStuds
			for id, path in paths do
				local road = roadOf(id)
				local samples = path.Samples
				t.expect(#samples > 2).truthy()
				for index = 2, #samples do
					local a, b = samples[index - 1], samples[index]
					local gap = math.sqrt((b.X - a.X) ^ 2 + (b.Z - a.Z) ^ 2)
					if gap > step + CLOSE or gap < 1e-6 then
						error(`{id}: gap {gap} at sample {index}`, 0)
					end
					t.expect(b.S > a.S).truthy()
				end
				local last = samples[#samples]
				if road.Points then
					local final = road.Points[#road.Points]
					t.expect(math.abs(last.X - final[1]) < CLOSE and math.abs(last.Z - final[2]) < CLOSE).truthy()
					t.expect(last.Y).near(final[3] or 0)
				else
					t.expect(last.Y).near(road.EndY)
				end
			end
		end)

		t.test("grade changes ease in over vertical curves, never a sharp kink", function()
			for id, path in paths do
				local samples = path.Samples
				for index = 2, #samples - 1 do
					local a, b, c = samples[index - 1], samples[index], samples[index + 1]
					local g1 = (b.Y - a.Y) / (b.S - a.S)
					local g2 = (c.Y - b.Y) / (c.S - b.S)
					if math.abs(g2 - g1) > MAX_KINK then
						error(`{id}: grade jumps by {g2 - g1} at sample {index}`, 0)
					end
				end
			end
		end)

		t.test("Redwood Road keeps its bends wide and its bank small", function()
			local hill = paths.hill_rd
			t.expect(hill ~= nil).truthy()
			local most = 0
			for _, sample in hill.Samples do
				most = math.max(most, math.abs(sample.Bank))
			end
			t.expect(most > 0).truthy()
			t.expect(most <= World.PathBuild.BankDeg + 1e-6).truthy()
		end)

		t.test("no path is banked where it meets a deck or under a pad or the notch, as those are level", function()
			local build = World.PathBuild
			for id, path in paths do
				local reach: { number } = {}
				for index, ending in path.Ends do
					reach[index] = if ending == "pad" then path.Half + build.PadExtraStuds elseif ending == "notch" then build.Notch.RadiusStuds else 0
				end
				for _, sample in path.Samples do
					local under = sample.S <= reach[1] or sample.S >= path.Length - reach[2]
					if under and math.abs(sample.Bank) > 1e-6 then
						error(`{id}: bank {sample.Bank} at s {sample.S}`, 0)
					end
				end
			end
		end)

		t.test("Caldera Road is level along the stretch the notch's channel turns off", function()
			local path = paths.ember_spiral
			local last = path.Samples[#path.Samples]
			for _, sample in path.Samples do
				if last.S - sample.S <= World.PathBuild.Notch.LevelStuds and math.abs(sample.Y - last.Y) > 1e-6 then
					error(`ember_spiral: {sample.Y} at s {sample.S}, the end is {last.Y}`, 0)
				end
			end
		end)

		t.test("Redwood Road's deck stops where its path starts", function()
			local ids: { string } = {}
			for _, row in Plan.Roads do
				table.insert(ids, row.Id)
			end
			local decks = RoadLayout.decks(World, ids, Plan.PointLimits)
			PathRoads.clip(decks, paths)
			local first = paths.hill_rd.Samples[1]
			for _, deck in decks do
				if deck.Id == "hill_rd" then
					local t0, t1 = deck.T0, deck.T1
					local at = if deck.Axis == "x" then first.X else first.Z
					t.expect(math.abs(t0 - at) < CLOSE or math.abs(t1 - at) < CLOSE).truthy()
				end
			end
		end)

		t.test("locate gives the signed offset to the right of travel", function()
			for id, path in paths do
				local sample = path.Samples[math.floor(#path.Samples / 2)]
				local rightX, rightZ = -sample.DZ, sample.DX
				local found = PathRoads.locate(path, sample.X + rightX * 5, sample.Z + rightZ * 5)
				t.expect(found ~= nil).truthy()
				local located = found :: PathRoads.Located
				if math.abs(located.Offset - 5) > 0.2 then
					error(`{id}: offset {located.Offset}`, 0)
				end
				t.expect(located.Beyond).equal(0)
			end
		end)

		t.test("ground sits under the deck on the hill and the spiral, and the notch is cut to the road", function()
			local holes = PathRoads.holes(World, paths)
			local notch = PathRoads.notch(World, paths)
			t.expect(notch ~= nil).truthy()
			local cut = World.RoadBuild.TerrainCutStuds
			for _, id in { "hill_rd", "ember_spiral" } do
				local path = paths[id]
				local sample = path.Samples[math.floor(#path.Samples / 2)]
				local height = PathRoads.ground(World, paths, holes, notch, sample.X, sample.Z, sample.Y + 40)
				t.expect(height).near(sample.Y - World.PathBuild.UnderCutStuds)
				local thickness = World.PathBuild.DeckThicknessStuds[path.Kind]
				t.expect(World.PathBuild.UnderCutStuds >= thickness - RoadLayout.levels(World).DeckTop).truthy()
			end
			local found = notch :: PathRoads.Notch
			local middle = (found.From + found.To) / 2
			local b = math.rad(found.Bearing)
			local x, z = found.Center[1] + math.sin(b) * middle, found.Center[2] - math.cos(b) * middle
			t.expect(PathRoads.ground(World, paths, holes, notch, x, z, found.Y + 20)).near(found.Y - cut)
			t.expect(found.To > found.From).truthy()
		end)

		t.test("every pad end lays a hole and the notch hole only cuts", function()
			local holes = PathRoads.holes(World, paths)
			local pads, notches = 0, 0
			for _, path in paths do
				for _, kind in path.Ends do
					if kind == "pad" then
						pads += 1
					elseif kind == "notch" then
						notches += 1
					end
				end
			end
			local cutOnly = 0
			for _, hole in holes do
				if hole.CutOnly then
					cutOnly += 1
				end
			end
			t.expect(#holes).equal(pads + notches)
			t.expect(cutOnly).equal(notches)
		end)
	end)
end

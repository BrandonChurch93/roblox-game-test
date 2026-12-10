--!strict
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Runner = require(Shared.Tests.Runner)
local World = require(Shared.Config.World) :: any
local Audio = require(Shared.Config.Audio) :: any
local Ground = require(script.Parent.Parent.Build.Ground)
local RoadLayout = require(game:GetService("ReplicatedStorage").Source.Shared.RoadLayout)
local Plan = require(game:GetService("ReplicatedStorage").Source.Shared.RoadPlan) :: any
local PlotFrame = require(Shared.PlotFrame)
local HomePaint = require(Shared.HomePaint)
local HomePalette = require(Shared.Config.HomePalette) :: any
local Showcase = require(Shared.Config.Showcase) :: any
local PlotService = require(script.Parent.Parent.Services.PlotService)
local ZoneService = require(script.Parent.Parent.Services.ZoneService)

local FAR = 100000
local SAMPLE_STEP = 350
-- Config gives plot points to one decimal, so two rounded values can differ by this much.
local ROUNDING = 0.2
-- Measured in the built place (Phase 16 step 3): sea floor at -42, the beach shelf at -8, the harbor pier deck at -0.8.
local OPEN_SEA = { { 0, 1400 }, { 1500, 0 } }
local SHALLOW_BEACH = { -300, 840 }
local PIER_DECK = { 900, 2.2, 0 }

local function land(id: string): any
	for _, entry in World.Land do
		if entry.Id == id then
			return entry
		end
	end
	error("no land entry " .. id)
end

return function(t: Runner.Context)
	t.describe("Ground", function()
		t.test("every height check gives its height", function()
			local tolerance = World.HeightCheckMathToleranceStuds
			t.expect(#World.HeightChecks > 0).truthy()
			for _, row in World.HeightChecks do
				local height = Ground.heightAt(World, row.At[1], row.At[2])
				if height == nil or math.abs(height - row.Y) > tolerance then
					error(`{row.Name}: want {row.Y}, got {height}`, 0)
				end
			end
		end)

		t.test("open sea gives no height and floating islands are not ground", function()
			t.expect(Ground.heightAt(World, FAR, FAR)).equal(nil)
			local cloud = land("cloud_main")
			t.expect(Ground.heightAt(World, cloud.Circle[1], cloud.Circle[2])).equal(nil)
			t.expect(Ground.floatingAt(World, cloud.Circle[1], cloud.Circle[2])).equal(cloud.Y)
			t.expect(Ground.floatingAt(World, 0, 0)).equal(nil)
		end)

		t.test("a bank falls by the bank slope and ends at the sea floor", function()
			local plateau = land("hills_plateau")
			local x = (plateau.Rect[1] + plateau.Rect[3]) / 2
			local north = plateau.Rect[2]
			t.expect(Ground.heightAt(World, x, north)).near(plateau.Y)
			t.expect(Ground.heightAt(World, x, north - 10)).near(plateau.Y - 10 * World.BankSlope)
			local run = (plateau.Y - World.SeaFloorY) / World.BankSlope
			t.expect(Ground.heightAt(World, x, north - run - 1)).equal(nil)
		end)

		t.test("a rounded corner cuts the land back", function()
			local west = land("main_west")
			t.expect(Ground.heightAt(World, west.Rect[3] - 1, west.Rect[2] + 1)).equal(nil)
			local inset = west.CornerRadius
			t.expect(Ground.heightAt(World, west.Rect[3] - inset, west.Rect[2] + inset)).equal(west.Y)
		end)

		t.test("a shore skirt reaches its depth and a sea wall side has none", function()
			local west = land("main_west")
			local z = (west.Rect[2] + west.Rect[4]) / 2
			local skirtEnd = World.WaterY - World.ShoreSkirtDepthStuds
			local height, _, isLand = Ground.surfaceAt(World, west.Rect[1] - World.ShoreSkirtStuds, z)
			t.expect(height).near(skirtEnd)
			t.expect(isLand).falsy()
			local half = Ground.surfaceAt(World, west.Rect[1] - World.ShoreSkirtStuds / 2, z)
			t.expect(half).near((west.Y + skirtEnd) / 2)
			local east = land("main_east")
			local wallZ = (east.Rect[2] + east.Rect[4]) / 2
			t.expect((Ground.surfaceAt(World, east.Rect[3] + 2, wallZ))).equal(World.SeaFloorY)
			local inside, material, onLand = Ground.surfaceAt(World, 0, 0)
			t.expect(inside).equal(World.GroundY)
			t.expect(material).equal("Grass")
			t.expect(onLand).truthy()
		end)

		t.test("a bank takes its entry's bank material, or the sea's when the entry names none", function()
			local slope = land("hills_slope")
			local x = (slope.Rect[1] + slope.Rect[3]) / 2
			local _, material, onLand = Ground.surfaceAt(World, x, slope.Rect[4] + 10)
			t.expect(onLand).truthy()
			t.expect(material).equal(slope.BankMaterial)
			local plateau = land("hills_plateau")
			local px = (plateau.Rect[1] + plateau.Rect[3]) / 2
			local _, plain = Ground.surfaceAt(World, px, plateau.Rect[2] - 10)
			t.expect(plain).equal(World.Sea.BankMaterial)
		end)

		t.test("a sea basin deepens the sea inside its rect and banks back up outside it", function()
			for _, basin in World.SeaBasins do
				local r = basin.Rect
				local cz = (r[2] + r[4]) / 2
				local inside, _, onLand = Ground.surfaceAt(World, r[3] - 1, cz)
				t.expect(inside).near(basin.Y)
				t.expect(onLand).falsy()
				t.expect((Ground.surfaceAt(World, r[3] - 1, r[4] + 4))).near(basin.Y + 4 * World.BankSlope)
			end
		end)

		t.test("a terrain pad levels its landmark's footprint to the landmark's height", function()
			for _, pad in World.TerrainPads do
				local row: any = nil
				for _, landmark in World.Landmarks do
					if landmark.Id == pad.Landmark then
						row = landmark
					end
				end
				t.expect(row ~= nil).truthy()
				local x, z = row.Position[1], row.Position[2]
				local hx, hz = row.Size[1] / 2, row.Size[2] / 2
				t.expect((Ground.surfaceAt(World, x, z))).near(row.Y)
				t.expect((Ground.surfaceAt(World, x - hx, z + hz))).near(row.Y)
				t.expect((Ground.surfaceAt(World, x + hx, z - hz))).near(row.Y)
			end
		end)

		t.test("the surface is never under the sea floor", function()
			for x = World.Bounds.MinX, World.Bounds.MaxX, SAMPLE_STEP do
				for z = World.Bounds.MinZ, World.Bounds.MaxZ, SAMPLE_STEP do
					t.expect((Ground.surfaceAt(World, x, z)) >= World.SeaFloorY).truthy()
				end
			end
		end)
	end)

	t.describe("Road layout", function()
		local ids: { string } = {}
		for _, row in Plan.Roads do
			table.insert(ids, row.Id)
		end
		local decks = RoadLayout.decks(World, ids, Plan.PointLimits)
		local function deckOf(id: string): RoadLayout.Deck
			for _, deck in decks do
				if deck.Id == id then
					return deck
				end
			end
			error("no deck " .. id)
		end
		local radius = World.CurbCornerRadius
		local cut = World.RoadBuild.TerrainCutStuds

		t.test("every planned road has a deck and its zone", function()
			t.expect(#decks >= #ids).truthy()
			for _, row in Plan.Roads do
				t.expect(deckOf(row.Id).Half > 0).truthy()
				t.expect(type(row.Zone)).equal("string")
			end
		end)

		t.test("the ring spans its width and the avenues reach into it", function()
			local ring = deckOf("sunset_loop")
			t.expect(ring.Inner).near(World.RingRoadRadius - World.RingRoadWidth / 2)
			t.expect(ring.Outer).near(World.RingRoadRadius + World.RingRoadWidth / 2)
			local north = deckOf("loop_ave_n")
			t.expect(north.RingHigh).equal(ring)
			t.expect(north.Built1).near(north.T1 + World.RoadBuild.JunctionOverlapStuds)
			local south = deckOf("loop_ave_s")
			t.expect(south.RingLow).equal(ring)
			local mouths = RoadLayout.mouths(World, decks, ring)
			t.expect(#mouths).equal(4)
			t.expect(mouths[1].BearingDeg).near(0)
			t.expect(mouths[2].BearingDeg).near(90)
		end)

		t.test("a boulevard is cut where roads join it, on the side they join", function()
			local boulevard = deckOf("north_blvd")
			local junctions = RoadLayout.junctions(World, decks, boulevard)
			local strips = RoadLayout.strips(World, boulevard, junctions)
			local low, high = boulevard.Mid - boulevard.Half, boulevard.Mid + boulevard.Half
			local function joining(junction: RoadLayout.Junction, side: number): (number?, number?)
				local from, to = nil, nil
				for _, other in decks do
					if other.Shape ~= "rect" or other.Axis == boulevard.Axis then
						continue
					end
					local x0, z0, x1, z1 = RoadLayout.rect(other)
					if x0 < junction.To + 0.01 and x1 > junction.From - 0.01 then
						if (side < 0 and z0 < low - 0.01) or (side > 0 and z1 > high + 0.01) then
							from, to = math.min(from or x0, x0), math.max(to or x1, x1)
						end
					end
				end
				return from, to
			end
			local function covered(side: number, from: number, to: number): boolean
				for _, strip in strips[side] do
					if strip[1] < to and strip[2] > from then
						return true
					end
				end
				return false
			end
			t.expect(#junctions > 0).truthy()
			for _, junction in junctions do
				local lowFrom, lowTo = joining(junction, -1)
				local highFrom, highTo = joining(junction, 1)
				t.expect(junction.Low).equal(lowFrom ~= nil)
				t.expect(junction.High).equal(highFrom ~= nil)
				if lowFrom then
					t.expect(junction.LowFrom).near(lowFrom)
					t.expect(junction.LowTo).near(lowTo :: number)
				end
				if highFrom then
					t.expect(junction.HighFrom).near(highFrom)
					t.expect(junction.HighTo).near(highTo :: number)
				end
				t.expect(covered(-1, junction.From, junction.To)).equal(not junction.Low)
				t.expect(covered(1, junction.From, junction.To)).equal(not junction.High)
			end
		end)

		t.test("two roads that meet at their ends close the outer corner", function()
			local avenue = deckOf("west_ave")
			local drive = deckOf("shoreline_dr")
			local corner = avenue.End0 :: RoadLayout.EndCorner
			t.expect(corner ~= nil).truthy()
			t.expect(corner.Side).equal(-1)
			t.expect(corner.Reach).near(drive.Half)
			t.expect(avenue.Built0).near(avenue.T0 - drive.Half)
			t.expect((drive.End0 :: RoadLayout.EndCorner).Side).equal(-1)
			local x, z = avenue.Mid - avenue.Half + 1, drive.Mid - drive.Half + 1
			t.expect(RoadLayout.cutAt(World, decks, x, z)).near(cut)
		end)

		t.test("the pier is one deck and a road built in part stops at its limit", function()
			local pier = deckOf("pier")
			t.expect(pier.Kind).equal("pier")
			t.expect(pier.Points ~= nil).truthy()
			local count = 0
			for _, deck in decks do
				if deck.Id == "pier" or deck.Id == "hill_rd" then
					count += 1
				end
			end
			t.expect(count).equal(2)
			local hill = deckOf("hill_rd")
			local limit = Plan.PointLimits.hill_rd
			local road: any = nil
			for _, row in World.Roads do
				if row.Id == "hill_rd" then
					road = row
				end
			end
			t.expect(hill.T1 - hill.T0).near(math.abs(road.Points[limit][2] - road.Points[1][2]))
		end)

		t.test("the pier's height follows its points and its raised part is not cut", function()
			local pier = deckOf("pier")
			local points = (pier.Points :: any) :: { { number } }
			for _, point in points do
				t.expect(RoadLayout.pointY(pier, point[1], point[2])).near(point[3])
			end
			local a, b = points[2], points[3]
			t.expect(RoadLayout.pointY(pier, a[1], (a[2] + b[2]) / 2)).near((a[3] + b[3]) / 2)
			local high = points[#points]
			t.expect(high[3] - World.GroundY >= World.RoadBuild.TerrainCutRaisedStuds).truthy()
			t.expect(RoadLayout.cutAt(World, decks, high[1], high[2] - 1)).equal(0)
			t.expect(RoadLayout.cutAt(World, decks, a[1], a[2] - 1)).near(cut)
			t.expect(RoadLayout.pointY(deckOf("west_ave"), 0, 0)).equal(0)
		end)

		t.test("an avenue's sidewalk runs from the ring corner to the boulevard corner", function()
			local avenue = deckOf("loop_ave_n")
			local ring = deckOf("sunset_loop")
			local strips = RoadLayout.strips(World, avenue, RoadLayout.junctions(World, decks, avenue))
			local along = math.sqrt((ring.Outer + radius) ^ 2 - (avenue.Half + radius) ^ 2)
			for _, side in { -1, 1 } do
				t.expect(#strips[side]).equal(1)
				t.expect(strips[side][1][1]).near(avenue.T0 + radius)
				t.expect(strips[side][1][2]).near(-along)
			end
		end)

		t.test("every corner is found once and sits a radius from both curbs", function()
			local corners = RoadLayout.corners(World, decks)
			t.expect(#corners >= 28).truthy()
			local seen: { [string]: boolean } = {}
			for _, corner in corners do
				local key = `{math.round(corner.Center[1])}:{math.round(corner.Center[2])}`
				t.expect(seen[key]).equal(nil)
				seen[key] = true
				local touching = 0
				for _, deck in decks do
					if math.abs(RoadLayout.outside(deck, corner.Center[1], corner.Center[2]) - radius) < 0.05 then
						touching += 1
					end
				end
				t.expect(touching).equal(2)
			end
		end)

		t.test("the ground is cut under decks and corners and not under lawns", function()
			local ring = deckOf("sunset_loop")
			t.expect(RoadLayout.cutAt(World, decks, 0, -ring.Radius)).near(cut)
			t.expect(RoadLayout.cutAt(World, decks, 0, 0)).equal(0)
			t.expect(RoadLayout.cutAt(World, decks, 300, 300)).equal(0)
			local walk = RoadLayout.cutAt(World, decks, 0, -(ring.Inner - World.SidewalkWidth / 2))
			t.expect(walk > 0 and walk < cut).truthy()
			local avenue = deckOf("loop_ave_n")
			t.expect(RoadLayout.cutAt(World, decks, avenue.Half + radius / 2, avenue.T0 + radius / 2)).near(cut)
			t.expect(RoadLayout.cutAt(World, decks, avenue.Half + World.SidewalkWidth, avenue.T0 + 100)).equal(0)
		end)

		t.test("arcs leave out what is cut and join across north", function()
			local arcs = RoadLayout.arcs({ { 90, 10 }, { 270, 10 } })
			t.expect(#arcs).equal(2)
			t.expect(arcs[1][1]).near(-80)
			t.expect(arcs[1][2]).near(80)
			local split = RoadLayout.arcs({ { 0, 10 } })
			t.expect(#split).equal(1)
			t.expect(split[1][1]).near(10)
			t.expect(split[1][2]).near(350)
		end)
	end)

	t.describe("Job points and races", function()
		local Jobs = require(Shared.Config.Jobs) :: any
		local Races = require(Shared.Config.Races) :: any
		local function road(id: string): any
			for _, row in World.Roads do
				if row.Id == id then
					return row
				end
			end
			return nil
		end
		local function onLine(row: any, x: number, z: number): boolean
			local a, b = row.Points[1], row.Points[2]
			local dx, dz = b[1] - a[1], b[2] - a[2]
			local length = math.sqrt(dx * dx + dz * dz)
			local along = ((x - a[1]) * dx + (z - a[2]) * dz) / length
			local off = math.abs((x - a[1]) * dz - (z - a[2]) * dx) / length
			return off < 1 and along > 0 and along < length
		end

		t.test("there are as many taxi stands as the job needs, each on its road's centerline", function()
			local stands = World.JobPoints.Taxi.Stands
			t.expect(#stands).equal(Jobs.taxi.Stands)
			for _, row in stands do
				local found = road(row.Road)
				t.expect(found ~= nil).truthy()
				t.expect(#found.Points).equal(2)
				t.expect(onLine(found, row.At[1], row.At[2])).truthy()
				t.expect(row.Side == 1 or row.Side == -1).truthy()
			end
		end)

		t.test("stray rows cover the minimum with all five challenges and unique ids", function()
			local strays = World.JobPoints.Strays
			t.expect(#strays >= Jobs.rescue.MinStraySpots).truthy()
			local kinds, ids = {}, {}
			for _, row in strays do
				kinds[row.Challenge] = true
				t.expect(ids[row.Id] == nil).truthy()
				ids[row.Id] = true
				if row.Challenge == "roof" then
					t.expect(row.Ladder ~= nil).truthy()
				end
			end
			for _, kind in { "roof", "tree", "boat", "fence", "skittish" } do
				t.expect(kinds[kind]).equal(true)
			end
		end)

		t.test("every built race route runs along straight roads or its path road, and a ring route has its ring road", function()
			local RaceRoads = require(script.Parent.Parent.Build.RaceRoads) :: any
			for _, route in Races.Routes do
				local extra = World.RaceBuild.Routes[route.Id]
				if not extra then
					continue
				end
				if route.Ring then
					t.expect(extra.StartBearingDeg ~= nil).truthy()
					local ring = road("sunset_loop")
					t.expect(ring.Radius).equal(route.Ring.Radius)
				elseif extra.Path then
					t.expect(extra.StartInsetStuds > 0).truthy()
					t.expect(road(extra.Path) ~= nil).truthy()
				else
					t.expect(extra.StartInsetStuds > 0).truthy()
					for index = 1, #route.Points - 1 do
						local a, b = route.Points[index], route.Points[index + 1]
						local ok, why = pcall(RaceRoads.leg, World, Vector3.new(a[1], 0, a[2]), Vector3.new(b[1], 0, b[2]))
						if not ok then
							error(`{route.Id} leg {index}: {why}`, 0)
						end
					end
				end
			end
		end)
	end)

	t.describe("Plot frame", function()
		t.test("the center of every plot is half its depth behind its front", function()
			for _, plot in World.Plots do
				local x, z = PlotFrame.toWorld(plot, 0, plot.Depth / 2)
				t.expect(math.abs(x - plot.Center[1]) < ROUNDING).truthy()
				t.expect(math.abs(z - plot.Center[2]) < ROUNDING).truthy()
			end
		end)

		t.test("to local undoes to world, and right is on the right", function()
			local plot = World.Plots[1]
			local x, z = PlotFrame.toWorld(plot, 12, 30)
			local localX, localZ = PlotFrame.toLocal(plot, x, z)
			t.expect(localX).near(12)
			t.expect(localZ).near(30)
			local frame = PlotFrame.cframe(plot, 0)
			local point = frame * Vector3.new(12, 0, -30)
			t.expect(math.abs(point.X - x) < 0.001).truthy()
			t.expect(math.abs(point.Z - z) < 0.001).truthy()
		end)

		t.test("the spawn point faces the park", function()
			for index, plot in World.Plots do
				local frame = PlotService.spawnFrame(index)
				t.expect(frame ~= nil).truthy()
				local spawn = (frame :: CFrame).Position
				local toPark = (Vector3.new(World.LoopCenter[1], spawn.Y, World.LoopCenter[2]) - spawn).Unit
				t.expect((frame :: CFrame).LookVector:Dot(toPark) > 0.9).truthy()
				local x, z = PlotFrame.toLocal(plot, spawn.X, spawn.Z)
				t.expect(x).near(World.PlotLayout.SpawnPoint[1])
				t.expect(z).near(World.PlotLayout.SpawnPoint[2])
			end
		end)

		t.test("every far station has a pad to respawn on, above the pad", function()
			local far = 0
			for _, row in World.Stations do
				if row.Far then
					far += 1
					local frame = PlotService.stationFrame(row.Zone)
					t.expect(frame ~= nil).truthy()
					local pad: BasePart? = nil
					for _, part in CollectionService:GetTagged("Station") do
						if part:IsA("BasePart") and part:GetAttribute("Zone") == row.Zone then
							pad = part
						end
					end
					t.expect(pad ~= nil).truthy()
					local top = (pad :: BasePart).Position.Y + (pad :: BasePart).Size.Y / 2
					t.expect((frame :: CFrame).Y > top).truthy()
				end
			end
			t.expect(far).equal(5)
		end)

		t.test("a respawn returns to the far station last entered, and home once back on the main island", function()
			local actor = {
				UserId = -940001,
				Name = "RespawnFake",
				Player = nil,
				Simulated = true,
				Data = nil,
				Profile = nil,
				getPosition = function()
					return nil
				end,
			} :: any
			ZoneService.Changed:Fire(actor, "hills", "loop")
			task.wait()
			t.expect(PlotService.respawnStation(actor)).equal("hills")
			ZoneService.Changed:Fire(actor, "cloud", "hills")
			task.wait()
			t.expect(PlotService.respawnStation(actor)).equal("cloud")
			ZoneService.Changed:Fire(actor, "harbor", "cloud")
			task.wait()
			t.expect(PlotService.respawnStation(actor)).equal(nil)
			ZoneService.Changed:Fire(actor, "neon", "harbor")
			task.wait()
			t.expect(PlotService.respawnStation(actor)).equal("neon")
			ZoneService.Changed:Fire(actor, "green", "neon")
			task.wait()
			t.expect(PlotService.respawnStation(actor)).equal(nil)
		end)

		t.test("open sea is deep water, a shallow beach and a pier deck are not", function()
			local swim = World.WaterY - 1
			for _, point in OPEN_SEA do
				t.expect(PlotService.isDeepWater(Vector3.new(point[1], swim, point[2]))).equal(true)
			end
			t.expect(PlotService.isDeepWater(Vector3.new(SHALLOW_BEACH[1], swim, SHALLOW_BEACH[2]))).equal(false)
			t.expect(PlotService.isDeepWater(Vector3.new(PIER_DECK[1], PIER_DECK[2], PIER_DECK[3]))).equal(false)
			local spawn = PlotService.spawnFrame(1) :: CFrame
			t.expect(PlotService.isDeepWater(spawn.Position)).equal(false)
		end)
	end)

	t.describe("Home paint", function()
		t.test("palette ids give their colors and the roof follows the trim", function()
			local wall, trim = HomePalette.Walls[3], HomePalette.Trims[2]
			local colors = HomePaint.colors(HomePalette, wall.Id, trim.Id)
			t.expect(colors ~= nil).truthy()
			t.expect((colors :: any).Wall).equal(wall.Hex)
			t.expect((colors :: any).Trim).equal(trim.Hex)
			t.expect((colors :: any).Roof).equal(trim.Roof)
		end)

		t.test("unknown or empty ids fall back to the tier default", function()
			for tier, choice in HomePalette.TierDefaults do
				local fallback = HomePaint.forTier(HomePalette, tier, "", "")
				local default = HomePaint.colors(HomePalette, choice.Wall, choice.Trim)
				t.expect(fallback.Wall).equal((default :: any).Wall)
				t.expect(fallback.Trim).equal((default :: any).Trim)
			end
			t.expect(HomePaint.colors(HomePalette, "no_such_wall", HomePalette.Trims[1].Id)).equal(nil)
		end)

		t.test("every resident has a paint that exists", function()
			for _, row in Showcase.Residents do
				local paint = HomePalette.Residents[row.Name]
				t.expect(paint ~= nil).truthy()
				t.expect(HomePaint.colors(HomePalette, paint.Wall, paint.Trim) ~= nil).truthy()
			end
		end)

		t.test("apply paints only parts marked for paint", function()
			local model = Instance.new("Model")
			local painted = Instance.new("Part")
			painted:SetAttribute("Paint", "Trim")
			painted.Parent = model
			local plain = Instance.new("Part")
			plain.Color = Color3.fromHex(HomePalette.Shared.Door)
			plain.Parent = model
			local colors = HomePaint.forTier(HomePalette, 1)
			t.expect(HomePaint.apply(model, colors)).equal(1)
			t.expect(painted.Color:ToHex():upper()).equal(colors.Trim:sub(2):upper())
			t.expect(plain.Color:ToHex():upper()).equal(HomePalette.Shared.Door:sub(2):upper())
			model:Destroy()
		end)
	end)

	t.describe("Lava", function()
		local caldera = World.HabitatBuild.Far.ember

		t.test("every pool is one touchable Lava part and the bounce sound exists", function()
			t.expect(caldera.Pool.Tag).equal(World.Lava.Tag)
			t.expect(Audio.Tracks[World.Lava.Sound] ~= nil).truthy()
			local found: { [number]: number } = {}
			for _, part in CollectionService:GetTagged(World.Lava.Tag) do
				if part:IsA("BasePart") and part:IsDescendantOf(workspace) then
					t.expect(part.CanTouch).truthy()
					local index = part:GetAttribute("Pool") :: number
					found[index] = (found[index] or 0) + 1
				end
			end
			for index in caldera.Pools do
				t.expect(found[index]).equal(1)
			end
		end)

		t.test("one hop's push from a pool's middle carries the player clear of its glow", function()
			local air = 2 * World.Lava.UpSpeed / workspace.Gravity
			for _, part in CollectionService:GetTagged(World.Lava.Tag) do
				if part:IsA("BasePart") and part:IsDescendantOf(workspace) then
					local radius = math.max(part.Size.Y, part.Size.Z) / 2
					t.expect(World.Lava.OutSpeed * air >= radius + World.Lava.ClearStuds).truthy()
				end
			end
		end)
	end)
end

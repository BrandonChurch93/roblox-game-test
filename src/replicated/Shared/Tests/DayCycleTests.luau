--!strict
local Shared = script.Parent.Parent
local DayCycle = require(Shared.DayCycle)
local NightPick = require(Shared.NightPick)
local Runner = require(script.Parent.Runner)
local Events = require(Shared.Config.Events) :: any
local HomePalette = require(Shared.Config.HomePalette) :: any
local Homes = require(Shared.Config.Homes) :: any
local Lighting = require(Shared.Config.Lighting) :: any
local Showcase = require(Shared.Config.Showcase) :: any
local WorldPalette = require(Shared.Config.WorldPalette) :: any

local SECONDS_PER_MINUTE = 60
local WALL_COUNT = 12
local TRIM_COUNT = 6
local PURE = { ["#000000"] = true, ["#FFFFFF"] = true }

local function hexes(value: any, found: { string })
	if type(value) == "string" then
		if string.sub(value, 1, 1) == "#" then
			table.insert(found, value)
		end
	elseif type(value) == "table" then
		for _, inner in value do
			hexes(inner, found)
		end
	end
end

return function(t: Runner.Context)
	local day = Events.DayLengthMinutes * SECONDS_PER_MINUTE
	local night = Events.NightLengthMinutes * SECONDS_PER_MINUTE
	local dayStart, nightStart = Events.DayStartClock, Events.NightStartClock

	t.describe("Day cycle", function()
		t.test("the clock starts the day, reaches dusk and wraps past midnight", function()
			t.expect(DayCycle.clockTime(0, day, night, dayStart, nightStart)).near(dayStart)
			t.expect(DayCycle.clockTime(day / 2, day, night, dayStart, nightStart)).near((dayStart + nightStart) / 2)
			t.expect(DayCycle.clockTime(day, day, night, dayStart, nightStart)).near(nightStart)
			t.expect(DayCycle.clockTime(day + night / 2, day, night, dayStart, nightStart)).near(0, 1e-9)
			t.expect(DayCycle.clockTime(day + night + 1, day, night, dayStart, nightStart) > dayStart).truthy()
		end)

		t.test("the position of a clock time gives that clock time back, by day and by night", function()
			for _, hour in { dayStart, 9, 12, 15, nightStart, 21, 0, 3, 23.5 } do
				local at = DayCycle.positionOf(hour, day, night, dayStart, nightStart)
				t.expect(at >= 0 and at < day + night).truthy()
				t.expect(DayCycle.clockTime(at, day, night, dayStart, nightStart) % 24).near(hour % 24, 1e-6)
			end
		end)

		t.test("night is outside the day hours", function()
			t.expect(DayCycle.isNight(dayStart, dayStart, nightStart)).falsy()
			t.expect(DayCycle.isNight(nightStart, dayStart, nightStart)).truthy()
			t.expect(DayCycle.isNight(0, dayStart, nightStart)).truthy()
			t.expect(DayCycle.isNight(12, dayStart, nightStart)).falsy()
		end)

		t.test("one night keeps its number from dusk to dawn and the next night counts up", function()
			local cycle = day + night
			t.expect(DayCycle.nightNumber(day, day, night)).equal(0)
			t.expect(DayCycle.nightNumber(day + night - 1, day, night)).equal(0)
			t.expect(DayCycle.nightNumber(cycle + day, day, night)).equal(1)
			t.expect(DayCycle.nightNumber(cycle * 5 + day + night / 2, day, night)).equal(5)
		end)

		t.test("lit windows are stable for a night and their share stays in range", function()
			local share = Lighting.LitWindowShare
			local lit, total = 0, 0
			for building = 1, 20 do
				local key = "Plot" .. building
				local s = NightPick.share(key, 3, share.Min, share.Max)
				t.expect(s >= share.Min and s <= share.Max).truthy()
				t.expect(NightPick.share(key, 3, share.Min, share.Max)).equal(s)
				for window = 1, 50 do
					local windowKey = NightPick.positionKey(Vector3.new(window * 3.7, building, -window))
					local on = NightPick.isLit(key, windowKey, 3, s)
					t.expect(NightPick.isLit(key, windowKey, 3, s)).equal(on)
					total += 1
					if on then
						lit += 1
					end
				end
			end
			local fraction = lit / total
			t.expect(fraction > share.Min - 0.08 and fraction < share.Max + 0.08).truthy()
		end)

		t.test("a new night picks a new set of windows", function()
			local changed = 0
			for window = 1, 100 do
				local windowKey = NightPick.positionKey(Vector3.new(window, 0, 0))
				if NightPick.isLit("Plot1", windowKey, 1, 0.5) ~= NightPick.isLit("Plot1", windowKey, 2, 0.5) then
					changed += 1
				end
			end
			t.expect(changed > 20).truthy()
		end)

		t.test("every frame names a look and every look has the same keys", function()
			local first = Lighting.Looks[Lighting.Frames[1].Look]
			for _, frame in Lighting.Frames do
				local look = Lighting.Looks[frame.Look]
				t.expect(look ~= nil).truthy()
				for key in first do
					t.expect(look[key] ~= nil).truthy()
				end
			end
			t.expect(Lighting.Looks[Lighting.EditLook] ~= nil).truthy()
		end)

		t.test("a look's own clock time gives that look", function()
			local prepared = DayCycle.prepare(Lighting)
			for _, frame in Lighting.Frames do
				local look = Lighting.Looks[frame.Look]
				local values = DayCycle.blend(prepared, frame.Clock)
				t.expect(values.Brightness).near(look.Brightness)
				t.expect(values.Haze).near(look.Haze)
				t.expect((values.Tint :: Color3):ToHex():upper()).equal(string.sub(look.Tint, 2))
			end
		end)

		t.test("between two frames the values lie between them", function()
			local prepared = DayCycle.prepare(Lighting)
			local morning, golden = Lighting.Looks.Morning, Lighting.Looks.Golden
			local middle = DayCycle.blend(prepared, (morning.ClockTime + golden.ClockTime) / 2)
			t.expect(middle.Brightness).near((morning.Brightness + golden.Brightness) / 2)
			local late = DayCycle.blend(prepared, 23)
			t.expect(late.Brightness).near(Lighting.Looks.Night.Brightness)
			local early = DayCycle.blend(prepared, 3)
			t.expect(early.Brightness).near(Lighting.Looks.Night.Brightness)
		end)

		t.test("a zone grade adds to numbers and pulls colors", function()
			local prepared = DayCycle.prepare(Lighting)
			local base = DayCycle.blend(prepared, 12)
			local graded = DayCycle.grade(base, Lighting.ZoneGrades.neon, 1)
			t.expect(graded.Saturation).near(base.Saturation + Lighting.ZoneGrades.neon.Saturation)
			local to = Color3.fromHex(Lighting.ZoneGrades.neon.Tint)
			t.expect(graded.Tint.B).near(to.B)
			t.expect(DayCycle.grade(base, Lighting.ZoneGrades.neon, 0.5).Tint.B).near((base.Tint.B + to.B) / 2)
			t.expect(DayCycle.grade(base, nil, 1)).equal(base)
			t.expect(DayCycle.grade(base, Lighting.ZoneGrades.neon, 0)).equal(base)
		end)
	end)

	t.describe("World colors", function()
		t.test("no pure black and no pure white in the world, home and lighting colors", function()
			local found: { string } = {}
			hexes(WorldPalette, found)
			hexes(HomePalette, found)
			hexes(Lighting, found)
			t.expect(#found > 0).truthy()
			for _, hex in found do
				t.expect(#hex).equal(7)
				t.expect(PURE[string.upper(hex)]).falsy()
				t.expect(pcall(Color3.fromHex, hex)).truthy()
			end
		end)

		t.test("the home palette has its walls and trims, and every default names one", function()
			t.expect(#HomePalette.Walls).equal(WALL_COUNT)
			t.expect(#HomePalette.Trims).equal(TRIM_COUNT)
			local walls, trims = {}, {}
			for _, wall in HomePalette.Walls do
				t.expect(walls[wall.Id]).equal(nil)
				walls[wall.Id] = true
			end
			for _, trim in HomePalette.Trims do
				t.expect(trims[trim.Id]).equal(nil)
				trims[trim.Id] = true
			end
			t.expect(#HomePalette.TierDefaults).equal(#Homes.Tiers)
			for _, pair in HomePalette.TierDefaults do
				t.expect(walls[pair.Wall]).truthy()
				t.expect(trims[pair.Trim]).truthy()
			end
			for _, resident in Showcase.Residents do
				local pair = HomePalette.Residents[resident.Name]
				t.expect(pair ~= nil).truthy()
				t.expect(walls[pair.Wall]).truthy()
				t.expect(trims[pair.Trim]).truthy()
			end
		end)
	end)
end

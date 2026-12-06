--!strict
local Shared = script.Parent.Parent
local Zones = require(Shared.Zones)
local Runner = require(script.Parent.Runner)
local World = require(Shared.Config.World) :: any

local FAR = 1000000
local GROUND_Y = 10

return function(t: Runner.Context)
	local zones = World.Zones

	t.describe("Zones", function()
		for _, zone in zones do
			t.test("a point inside and outside " .. zone.Id, function()
				local x, z = Zones.center(zone)
				local y = (zone.MinY + zone.MaxY) / 2
				t.expect(Zones.contains(zone, x, y, z)).truthy()
				t.expect(Zones.at(zones, x, y, z) ~= nil).truthy()
				t.expect(Zones.contains(zone, x + FAR, y, z)).falsy()
				t.expect(Zones.contains(zone, x, zone.MaxY + 1, z)).falsy()
				t.expect(Zones.contains(zone, x, zone.MinY - 1, z)).falsy()
				t.expect(Zones.find(zones, zone.Id)).equal(zone)
			end)
		end

		t.test("the edge of a zone is inside it", function()
			local loop = Zones.find(zones, "loop") :: any
			t.expect(Zones.contains(loop, loop.Rect[3], GROUND_Y, 0)).truthy()
			t.expect(Zones.contains(loop, loop.Rect[3] + 0.01, GROUND_Y, 0)).falsy()
			local green = Zones.find(zones, "green") :: any
			t.expect(Zones.contains(green, green.Circle[1] + green.Circle[3], GROUND_Y, green.Circle[2])).truthy()
			t.expect(Zones.contains(green, green.Circle[1] + green.Circle[3] + 0.01, GROUND_Y, green.Circle[2])).falsy()
		end)

		t.test("green wins over loop", function()
			t.expect(Zones.at(zones, 0, GROUND_Y, 0)).equal("green")
			t.expect(Zones.at(zones, 100, GROUND_Y, 100)).equal("green")
			t.expect(Zones.at(zones, 300, GROUND_Y, 0)).equal("loop")
		end)

		t.test("hills wins over downtown at the foot of the slope", function()
			local hills = Zones.find(zones, "hills") :: any
			local downtown = Zones.find(zones, "downtown") :: any
			local x = (downtown.Rect[1] + hills.Rect[3]) / 2
			local z = -900
			t.expect(Zones.contains(hills, x, GROUND_Y, z)).truthy()
			t.expect(Zones.contains(downtown, x, GROUND_Y, z)).truthy()
			t.expect(Zones.at(zones, x, GROUND_Y, z)).equal("hills")
			t.expect(Zones.at(zones, hills.Rect[3] + 10, GROUND_Y, z)).equal("downtown")
		end)

		t.test("a point on North Boulevard keeps the last zone", function()
			local x, z = 0, -480
			t.expect(Zones.at(zones, x, GROUND_Y, z)).equal(nil)
			t.expect(Zones.resolve(zones, x, GROUND_Y, z, "loop")).equal("loop")
			t.expect(Zones.resolve(zones, x, GROUND_Y, z, "downtown")).equal("downtown")
			t.expect(Zones.resolve(zones, x, GROUND_Y, z, nil)).equal(nil)
		end)

		t.test("resolve prefers the zone the point is in", function()
			t.expect(Zones.resolve(zones, 300, GROUND_Y, 0, "harbor")).equal("loop")
		end)

		t.test("the list is in the order the world expects", function()
			local ids = {}
			for index, zone in zones do
				ids[index] = zone.Id
			end
			local function position(id: string): number
				return table.find(ids, id) or 0
			end
			t.expect(position("green") > 0 and position("green") < position("loop")).truthy()
			t.expect(position("hills") > 0 and position("hills") < position("downtown")).truthy()
		end)
	end)
end

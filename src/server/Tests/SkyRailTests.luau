--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Runner = require(Shared.Tests.Runner)
local SkyRail = require(Shared.SkyRail)
local Balance = require(Shared.Config.Balance) :: any
local World = require(Shared.Config.World) :: any

local CLOSE = 1e-3

local function roadOf(id: string): any
	for _, row in World.Roads do
		if row.Id == id then
			return row
		end
	end
	error("no road " .. id)
end

local function point(p: { number }): Vector3
	return Vector3.new(p[1], p[3] or 0, p[2])
end

return function(t: Runner.Context)
	local config = World.CloudBuild.Rail
	local road = roadOf(config.Road)
	local first, last = point(road.Points[1]), point(road.Points[#road.Points])

	t.describe("SkyRail", function()
		t.test("the rail runs through every point of the road, from the first to the last", function()
			local rail = SkyRail.build(World, config.Road, config.SamplesPerSegment)
			t.expect((rail.Samples[1] - first).Magnitude < CLOSE).truthy()
			t.expect((rail.Samples[#rail.Samples] - last).Magnitude < CLOSE).truthy()
			for index = 2, #road.Points - 1 do
				local sample = rail.Samples[(index - 1) * config.SamplesPerSegment + 1]
				t.expect((sample - point(road.Points[index])).Magnitude < CLOSE).truthy()
			end
		end)

		t.test("lengths grow with every sample and add up to the length", function()
			local rail = SkyRail.build(World, config.Road, config.SamplesPerSegment)
			local chords = 0
			for index = 2, #road.Points do
				chords += (point(road.Points[index]) - point(road.Points[index - 1])).Magnitude
			end
			for index = 2, #rail.Lengths do
				t.expect(rail.Lengths[index] > rail.Lengths[index - 1]).truthy()
			end
			t.expect(math.abs(rail.Lengths[#rail.Lengths] - rail.Length) < CLOSE).truthy()
			t.expect(rail.Length >= chords - CLOSE).truthy()
		end)

		t.test("at gives the ends at shares 0 and 1, clamps outside them, and a unit heading", function()
			local rail = SkyRail.build(World, config.Road, config.SamplesPerSegment)
			local a, heading = SkyRail.at(rail, 0)
			t.expect((a - first).Magnitude < CLOSE).truthy()
			t.expect(math.abs(heading.Magnitude - 1) < CLOSE).truthy()
			local b = SkyRail.at(rail, 1)
			t.expect((b - last).Magnitude < CLOSE).truthy()
			t.expect((SkyRail.at(rail, -1) - first).Magnitude < CLOSE).truthy()
			t.expect((SkyRail.at(rail, 2) - last).Magnitude < CLOSE).truthy()
			local half = SkyRail.at(rail, 0.5)
			local walked = 0
			for index = 2, #rail.Samples do
				if rail.Lengths[index] >= rail.Length / 2 then
					local a0, a1 = rail.Samples[index - 1], rail.Samples[index]
					walked = (half - a0).Magnitude + (a1 - half).Magnitude - (a1 - a0).Magnitude
					break
				end
			end
			t.expect(math.abs(walked) < CLOSE).truthy()
		end)

		t.test("ease starts and ends at rest and never runs back", function()
			t.expect(SkyRail.ease(0)).equal(0)
			t.expect(SkyRail.ease(1)).equal(1)
			t.expect(math.abs(SkyRail.ease(0.5) - 0.5) < CLOSE).truthy()
			t.expect(SkyRail.ease(-1)).equal(0)
			t.expect(SkyRail.ease(2)).equal(1)
			local previous = 0
			for step = 1, 100 do
				local value = SkyRail.ease(step / 100)
				t.expect(value >= previous).truthy()
				previous = value
			end
			t.expect(SkyRail.ease(0.01) < 0.01).truthy()
		end)

		t.test("the launch lands where the rail ends, on the main island's top", function()
			local launch = SkyRail.ride(World, "launch")
			local landing = launch.Samples[#launch.Samples]
			t.expect((landing - last).Magnitude < CLOSE).truthy()
			local main
			for _, entry in World.Land do
				if entry.Id == World.CloudBuild.Main then
					main = entry
				end
			end
			t.expect(main ~= nil).truthy()
			t.expect(math.abs(landing.Y - main.Y) < CLOSE).truthy()
		end)

		t.test("the slide runs the rail backward and ends at the runway's return spot, west of the cloud gate", function()
			local launch = SkyRail.ride(World, "launch")
			local slide = SkyRail.ride(World, "slide")
			local back = World.SkyReturn.Position
			t.expect((slide.Samples[1] - last).Magnitude < CLOSE).truthy()
			local tail = slide.Samples[#slide.Samples]
			t.expect(math.abs(tail.X - back[1]) < CLOSE and math.abs(tail.Z - back[2]) < CLOSE).truthy()
			t.expect(math.abs(tail.Y - first.Y) < CLOSE).truthy()
			t.expect(math.abs(slide.Length - launch.Length - (Vector3.new(back[1], first.Y, back[2]) - first).Magnitude) < CLOSE).truthy()
			local gate
			for _, row in World.Gates do
				if row.District == World.SkyRide.District then
					gate = row
				end
			end
			t.expect(gate ~= nil).truthy()
			local angle = math.rad(gate.FacingDeg)
			local into = Vector2.new(math.sin(angle), -math.cos(angle))
			local fromGate = Vector2.new(back[1] - gate.Position[1], back[2] - gate.Position[2])
			t.expect(fromGate:Dot(into) < 0).truthy()
		end)

		t.test("a ride's frame sits on the rail's top plus its lift, and stands level for riders on foot", function()
			local launch = SkyRail.ride(World, "launch")
			local seconds = Balance.SkyLaunchSeconds
			local top = config.RailStuds / 2
			local start = SkyRail.frame(World, launch, 0, seconds, 0)
			t.expect((start.Position - (first + Vector3.yAxis * top)).Magnitude < CLOSE).truthy()
			local done = SkyRail.frame(World, launch, seconds * 2, seconds, 0)
			t.expect((done.Position - (last + Vector3.yAxis * top)).Magnitude < CLOSE).truthy()
			local climbing = SkyRail.frame(World, launch, seconds * 0.4, seconds, 4)
			local centre = SkyRail.frame(World, launch, seconds * 0.4, seconds, 0)
			t.expect(math.abs((climbing.Position - centre.Position).Magnitude - 4) < CLOSE).truthy()
			t.expect(climbing.UpVector.Y < 0.99).truthy()
			local upright = SkyRail.frame(World, launch, seconds * 0.4, seconds, 4, true)
			t.expect(math.abs(upright.UpVector.Y - 1) < CLOSE).truthy()
			t.expect(math.abs(upright.Position.Y - centre.Position.Y - 4) < CLOSE).truthy()
		end)
	end)
end

--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Runner = require(Shared.Tests.Runner)
local World = require(Shared.Config.World) :: any
local Ground = require(script.Parent.Parent.Build.Ground)

local FAR = 100000
local SAMPLE_STEP = 350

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
			t.expect(Ground.heightAt(World, west.Rect[1] + 1, west.Rect[2] + 1)).equal(nil)
			local inset = west.CornerRadius
			t.expect(Ground.heightAt(World, west.Rect[1] + inset, west.Rect[2] + inset)).equal(west.Y)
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

		t.test("the surface is never under the sea floor", function()
			for x = World.Bounds.MinX, World.Bounds.MaxX, SAMPLE_STEP do
				for z = World.Bounds.MinZ, World.Bounds.MaxZ, SAMPLE_STEP do
					t.expect((Ground.surfaceAt(World, x, z)) >= World.SeaFloorY).truthy()
				end
			end
		end)
	end)
end

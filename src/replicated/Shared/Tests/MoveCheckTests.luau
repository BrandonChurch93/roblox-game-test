--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local MoveCheck = require(Shared.MoveCheck)
local Runner = require(Shared.Tests.Runner)
local Game = require(Shared.Config.Game) :: any

local SETTINGS: MoveCheck.Settings = Game.AntiExploit
local STEP: number = Game.AntiExploit.SampleSeconds

local function walk(speed: number, walkSpeed: number, seconds: number, push: number?): { MoveCheck.Sample }
	local samples = {}
	local x = 0
	local at = 0
	while at <= seconds + 1e-9 do
		table.insert(samples, { At = at, Position = Vector3.new(x, 3, 0), WalkSpeed = walkSpeed })
		x += speed * STEP
		if push and at < 1 then
			x += push * STEP
		end
		at += STEP
	end
	return samples
end

return function(t: Runner.Context)
	t.describe("Move check", function()
		t.test("a jump past the teleport limit across or up is a teleport, a fall of any height is not", function()
			local limit = SETTINGS.TeleportStuds
			t.expect(MoveCheck.isTeleport(Vector3.zero, Vector3.new(limit + 1, 0, 0), SETTINGS)).equal(true)
			t.expect(MoveCheck.isTeleport(Vector3.zero, Vector3.new(limit - 1, 0, 0), SETTINGS)).equal(false)
			t.expect(MoveCheck.isTeleport(Vector3.zero, Vector3.new(0, limit + 1, 0), SETTINGS)).equal(true)
			t.expect(MoveCheck.isTeleport(Vector3.zero, Vector3.new(0, -limit * 10, 0), SETTINGS)).equal(false)
		end)

		t.test("walking at the server's speed passes, three times that speed over the window is flagged", function()
			local walkSpeed = 16
			local fine = walk(walkSpeed, walkSpeed, SETTINGS.WindowSeconds)
			t.expect((MoveCheck.speed(fine, SETTINGS))).equal(false)
			local fast = walk(walkSpeed * 3, walkSpeed, SETTINGS.WindowSeconds)
			local flagged, moved, allowed = MoveCheck.speed(fast, SETTINGS)
			t.expect(flagged).equal(true)
			t.expect(moved > allowed).equal(true)
		end)

		t.test("a knockback on top of a walk is not flagged", function()
			local walkSpeed = 16
			local samples = walk(walkSpeed, walkSpeed, SETTINGS.WindowSeconds, 38)
			t.expect((MoveCheck.speed(samples, SETTINGS))).equal(false)
		end)

		t.test("no verdict before a full window, and the fastest speed the server set in the window counts", function()
			local short = walk(100, 16, SETTINGS.WindowSeconds / 2)
			t.expect((MoveCheck.speed(short, SETTINGS))).equal(false)
			local sprint = walk(40, 16, SETTINGS.WindowSeconds)
			sprint[#sprint].WalkSpeed = 40
			t.expect((MoveCheck.speed(sprint, SETTINGS))).equal(false)
		end)

		t.test("pruning keeps one sample a full window back", function()
			local samples = walk(16, 16, SETTINGS.WindowSeconds * 3)
			MoveCheck.prune(samples, SETTINGS)
			local span = samples[#samples].At - samples[1].At
			t.expect(span >= SETTINGS.WindowSeconds - 1e-9).equal(true)
			t.expect(span < SETTINGS.WindowSeconds + STEP + 1e-9).equal(true)
		end)
	end)
end

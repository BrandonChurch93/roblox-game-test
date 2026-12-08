--!strict
local Shared = script.Parent.Parent
local LockCycle = require(Shared.LockCycle)
local Snatch = require(Shared.Snatch)
local Runner = require(script.Parent.Runner)
local Rarities = require(Shared.Config.Rarities) :: any
local Roles = require(Shared.Config.Roles) :: any
local Showcase = require(Shared.Config.Showcase) :: any

local RULES = Showcase.Rules
local OPEN: number = RULES.ResidentLockOpenSeconds
local CLOSED: number = RULES.ResidentLockClosedSeconds
local GROWN: number = RULES.NewPlayerProtectionMinutes * 60 + 1

local function owner(fields: { [string]: any }?): Snatch.Party
	local party: any = { Resident = false, UserId = 1, Role = Roles.Order[1], TradingAllowed = true, PlaytimeSeconds = GROWN }
	for key, value in fields or {} do
		party[key] = value
	end
	return party
end

local function snatcher(fields: { [string]: any }?): Snatch.Party
	local party: any = { Resident = false, UserId = 2, Role = Roles.Order[1], TradingAllowed = true, PlaytimeSeconds = 0 }
	for key, value in fields or {} do
		party[key] = value
	end
	return party
end

local function pet(fields: { [string]: any }?): Snatch.Pet
	local value: any = { Bonded = false, Paid = "none" }
	for key, item in fields or {} do
		value[key] = item
	end
	return value
end

return function(t: Runner.Context)
	t.describe("Resident lock cycle", function()
		t.test("an unheld gate is open for its open time, then locked for its closed time", function()
			local cycle = LockCycle.new(0, OPEN, CLOSED)
			LockCycle.step(cycle, OPEN - 0.01)
			t.expect(cycle.Open).equal(true)
			LockCycle.step(cycle, OPEN)
			t.expect(cycle.Open).equal(false)
			LockCycle.step(cycle, OPEN + CLOSED - 0.01)
			t.expect(cycle.Open).equal(false)
			LockCycle.step(cycle, OPEN + CLOSED)
			t.expect(cycle.Open).equal(true)
		end)

		t.test("a held gate stays open past ResidentLockOpenSeconds and goes back to its cycle when released", function()
			local cycle = LockCycle.new(0, OPEN, CLOSED)
			LockCycle.hold(cycle, "sneak", 1)
			for now = OPEN, OPEN * 4, 1 do
				LockCycle.step(cycle, now)
				t.expect(cycle.Open).equal(true)
			end
			t.expect(LockCycle.secondsLeft(cycle, OPEN * 4)).equal(nil)
			local releasedAt = OPEN * 4
			LockCycle.release(cycle, "sneak", releasedAt)
			t.expect(cycle.Open).equal(false)
			t.expect(LockCycle.secondsLeft(cycle, releasedAt)).near(CLOSED)
			LockCycle.step(cycle, releasedAt + CLOSED)
			t.expect(cycle.Open).equal(true)
			LockCycle.step(cycle, releasedAt + CLOSED + OPEN)
			t.expect(cycle.Open).equal(false)
		end)

		t.test("a hold opens a locked gate at once, and two holds need two releases", function()
			local cycle = LockCycle.new(0, OPEN, CLOSED, false)
			t.expect(cycle.Open).equal(false)
			t.expect(LockCycle.hold(cycle, "a", 5)).equal(true)
			t.expect(cycle.Open).equal(true)
			LockCycle.hold(cycle, "b", 6)
			LockCycle.release(cycle, "a", 7)
			t.expect(cycle.Open).equal(true)
			LockCycle.release(cycle, "b", 8)
			t.expect(cycle.Open).equal(false)
		end)

		t.test("released inside its open time the gate finishes that open time", function()
			local cycle = LockCycle.new(0, OPEN, CLOSED)
			LockCycle.hold(cycle, "a", 2)
			LockCycle.release(cycle, "a", 4)
			t.expect(cycle.Open).equal(true)
			t.expect(LockCycle.secondsLeft(cycle, 4)).near(OPEN - 4)
		end)

		t.test("a long jump of the clock lands in the right phase", function()
			local cycle = LockCycle.new(0, OPEN, CLOSED)
			local period = OPEN + CLOSED
			LockCycle.step(cycle, period * 1000 + OPEN + 1)
			t.expect(cycle.Open).equal(false)
			LockCycle.step(cycle, period * 1001 + 1)
			t.expect(cycle.Open).equal(true)
		end)
	end)

	t.describe("Snatch rules", function()
		t.test("a plain showcase pet of a grown player can be snatched", function()
			t.expect(Snatch.refusal(pet(), owner(), snatcher(), 0, false)).equal(nil)
		end)

		t.test("never your own pet", function()
			t.expect(Snatch.refusal(pet(), owner(), snatcher({ UserId = 1 }), 0, false)).equal("own")
		end)

		t.test("Bonded and egg paid pets are never snatched, a pet fused from egg pets carries egg", function()
			t.expect(Snatch.refusal(pet({ Bonded = true }), owner(), snatcher(), 0, false)).equal("bonded")
			t.expect(Snatch.refusal(pet({ Paid = "egg" }), owner(), snatcher(), 0, false)).equal("bonded")
		end)

		t.test("a luck paid pet needs both players allowed to trade paid items", function()
			t.expect(Snatch.refusal(pet({ Paid = "luck" }), owner(), snatcher(), 0, false)).equal(nil)
			t.expect(Snatch.refusal(pet({ Paid = "luck" }), owner({ TradingAllowed = false }), snatcher(), 0, false)).equal("paid")
			t.expect(Snatch.refusal(pet({ Paid = "luck" }), owner(), snatcher({ TradingAllowed = false }), 0, false)).equal("paid")
		end)

		t.test("residents are not held to the paid trading rule", function()
			t.expect(Snatch.refusal(pet({ Paid = "luck" }), { Resident = true }, snatcher({ TradingAllowed = false }), 0, false)).equal(nil)
		end)

		t.test("safe time, the gate lock and new player protection refuse", function()
			t.expect(Snatch.refusal(pet({ SafeUntil = 10 }), owner(), snatcher(), 5, false)).equal("safe")
			t.expect(Snatch.refusal(pet({ SafeUntil = 10 }), owner(), snatcher(), 10, false)).equal(nil)
			t.expect(Snatch.refusal(pet(), owner(), snatcher(), 0, true)).equal("locked")
			t.expect(Snatch.refusal(pet(), owner({ PlaytimeSeconds = GROWN - 2 }), snatcher(), 0, false)).equal("protected")
			t.expect(Snatch.refusal(pet(), { Resident = true }, snatcher(), 0, false)).equal(nil)
		end)

		t.test("Bay Patrol cannot snatch, every other role can", function()
			for _, role in Roles.Order do
				local refusal = Snatch.refusal(pet(), owner(), snatcher({ Role = role }), 0, false)
				local perks = Roles.ById[role].Perks or {}
				t.expect(refusal).equal(if perks.CanSnatch == false then "patrol" else nil)
			end
		end)

		t.test("the channel: base, revenge, and shorter for a Rascal", function()
			local plain = Snatch.channelSeconds(Roles.Order[1], false)
			t.expect(plain).near(RULES.SnatchChannelSeconds)
			t.expect(Snatch.channelSeconds(Roles.Order[1], true)).near(RULES.RevengeChannelSeconds)
			local bonus = Roles.ById.rascal.Perks.SnatchSpeedBonus
			t.expect(Snatch.channelSeconds("rascal", false)).near(RULES.SnatchChannelSeconds / (1 + bonus))
		end)

		t.test("the feed names snatches from the announce rarity up", function()
			local floor = Rarities.ById[RULES.SnatchAnnounceMinRarity].Order
			for _, rarity in Rarities.Order do
				t.expect(Snatch.announced(rarity, Rarities)).equal(Rarities.ById[rarity].Order >= floor)
			end
		end)
	end)
end

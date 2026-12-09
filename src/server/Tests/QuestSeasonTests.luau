--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local QuestRules = require(Shared.QuestRules)
local Runner = require(Shared.Tests.Runner)
local SeasonRules = require(Shared.SeasonRules)
local Types = require(Shared.Types)
local Quests = require(Shared.Config.Quests) :: any
local Rewards = require(Shared.Config.Rewards) :: any
local Season = require(Shared.Config.Season) :: any
local Services = script.Parent.Parent:WaitForChild("Services")
local ClockService = require(Services.ClockService)
local DataService = require(Services.DataService)
local PolicyFlags = require(Services.PolicyFlags)
local QuestService = require(Services.QuestService)
local RewardService = require(Services.RewardService)
local SeasonService = require(Services.SeasonService)
local StatsService = require(Services.StatsService)

local FAKE_USER_ID = -995000
local DAY_SECONDS = 86400
local HOUR_SECONDS = 3600
local DRAWS = 400
local nextFake = FAKE_USER_ID

local function fakeActor(): Types.Actor
	nextFake -= 1
	local actor = {
		UserId = nextFake,
		Name = "QuestFake" .. math.abs(nextFake),
		Player = nil,
		Simulated = true,
		Data = DataService.template(),
		Profile = nil,
		getPosition = function()
			return Vector3.new(0, 10, 0)
		end,
	}
	PolicyFlags.setForTest(actor :: any, { PaidRandomRestricted = false })
	return actor :: any
end

local function data(actor: Types.Actor): any
	return actor.Data :: any
end

local function entry(actor: Types.Actor): any
	return SeasonService.entry(actor)
end

local function firstTierOf(kind: string): number
	for _, row in Season.Rewards do
		if row.Free.Kind == kind then
			return row.Tier
		end
	end
	error("no free reward of kind " .. kind)
end

local function questRow(kind: QuestRules.Kind, id: string): any
	return QuestRules.row(kind, id) :: any
end

local function setOnly(actor: Types.Actor, kind: QuestRules.Kind, id: string, tier: number)
	local quests = data(actor).Quests
	quests[kind .. "Key"] = QuestRules.key(kind, ClockService.now())
	quests[kind] = { { Id = id, Tier = tier, Progress = 0, Claimed = false } }
end

return function(t: Runner.Context)
	t.describe("Quests", function()
		t.test("a draw has the list's count, no repeats, and the tier of the Reach", function()
			local rng = Random.new(7)
			for reach = 1, #Quests.TierByReach do
				for _, kind in { "Daily", "Weekly" } :: { QuestRules.Kind } do
					local drawn = QuestRules.draw(kind, reach, { friend_in_server = true }, rng)
					t.expect(#drawn).equal(QuestRules.count(kind))
					local seen: { [string]: boolean } = {}
					for _, quest in drawn do
						t.expect(seen[quest.Id]).equal(nil)
						seen[quest.Id] = true
						t.expect(quest.Tier).equal(Quests.TierByReach[reach])
					end
				end
			end
		end)

		t.test("a quest with Requires is drawn only while it holds, and the call quests are in the draws", function()
			local rng = Random.new(11)
			local withFriend, without, dailyCalls, weeklyCalls = 0, 0, 0, 0
			for _ = 1, DRAWS do
				for _, quest in QuestRules.draw("Weekly", 1, { friend_in_server = false }, rng) do
					if questRow("Weekly", quest.Id).Requires then
						without += 1
					end
					if quest.Id == "w_calls" then
						weeklyCalls += 1
					end
				end
				for _, quest in QuestRules.draw("Weekly", 1, { friend_in_server = true }, rng) do
					if questRow("Weekly", quest.Id).Requires then
						withFriend += 1
					end
				end
				for _, quest in QuestRules.draw("Daily", 1, {}, rng) do
					if quest.Id == "d_calls" then
						dailyCalls += 1
					end
				end
			end
			t.expect(without).equal(0)
			t.expect(withFriend > 0).truthy()
			t.expect(dailyCalls > 0 and weeklyCalls > 0).truthy()
			t.expect(questRow("Daily", "d_calls").Metric).equal("calls_done")
			t.expect(questRow("Weekly", "w_calls").Metric).equal("calls_done")
		end)

		t.test("the daily key turns at the reset hour and the weekly key on the reset weekday", function()
			local base = 20000 * DAY_SECONDS + Quests.DailyResetHourUtc * HOUR_SECONDS
			t.expect(QuestRules.key("Daily", base - 1) ~= QuestRules.key("Daily", base)).truthy()
			t.expect(QuestRules.key("Daily", base)).equal(QuestRules.key("Daily", base + DAY_SECONDS - 1))
			local weekly = QuestRules.nextReset("Weekly", base)
			local day = math.floor((weekly - Quests.DailyResetHourUtc * HOUR_SECONDS) / DAY_SECONDS)
			t.expect(QuestRules.wday(day)).equal(Quests.WeeklyResetWeekdayUtc)
			t.expect(QuestRules.key("Weekly", weekly - 1) ~= QuestRules.key("Weekly", weekly)).truthy()
			t.expect(QuestRules.key("Weekly", weekly)).equal(QuestRules.key("Weekly", weekly + 6 * DAY_SECONDS))
			t.expect(QuestRules.wday(4)).equal(2)
		end)

		t.test("the service draws on the first look and again only after a reset", function()
			local actor = fakeActor()
			local now = ClockService.now()
			t.expect(QuestService.ensure(actor, now)).equal(true)
			t.expect(#data(actor).Quests.Daily).equal(Quests.DailyCount)
			t.expect(#data(actor).Quests.Weekly).equal(Quests.WeeklyCount)
			t.expect(QuestService.ensure(actor, now)).equal(false)
			local daily = data(actor).Quests.DailyKey
			local weekly = data(actor).Quests.WeeklyKey
			t.expect(QuestService.ensure(actor, QuestRules.nextReset("Daily", now))).equal(true)
			t.expect(data(actor).Quests.DailyKey ~= daily).truthy()
			t.expect(QuestService.ensure(actor, QuestRules.nextReset("Weekly", now))).equal(true)
			t.expect(data(actor).Quests.WeeklyKey ~= weekly).truthy()
		end)

		t.test("progress comes only from the named stat, stops at the target, and a claim pays gems and XP once", function()
			local actor = fakeActor()
			setOnly(actor, "Daily", "d_calls", 1)
			local row = questRow("Daily", "d_calls")
			local target = row.Targets[1]
			StatsService.add(actor, "fires_out")
			StatsService.add(actor, "sneaks_caught")
			t.expect(data(actor).Quests.Daily[1].Progress).equal(0)
			StatsService.add(actor, "calls_done", target - 1)
			t.expect(data(actor).Quests.Daily[1].Progress).equal(target - 1)
			t.expect(select(2, QuestService.claim(actor, "Daily", 1))).equal("not_ready")
			StatsService.add(actor, "calls_done", target + 5)
			t.expect(data(actor).Quests.Daily[1].Progress).equal(target)
			t.expect((QuestService.claim(actor, "Daily", 1))).equal(true)
			t.expect(data(actor).Gems).equal(row.Gems)
			t.expect(entry(actor).Xp).equal(row.SeasonXp)
			t.expect(select(2, QuestService.claim(actor, "Daily", 1))).equal("empty")
			t.expect(data(actor).Gems).equal(row.Gems)
			StatsService.add(actor, "calls_done")
			t.expect(data(actor).Quests.Daily[1].Progress).equal(target)
		end)

		t.test("the weekly call quest counts calls_done too", function()
			local actor = fakeActor()
			setOnly(actor, "Weekly", "w_calls", 2)
			StatsService.add(actor, "lost_pets_found")
			StatsService.add(actor, "calls_done", 3)
			t.expect(data(actor).Quests.Weekly[1].Progress).equal(3)
		end)
	end)

	t.describe("Bay Pass", function()
		t.test("tiers follow XpPerTier and playtime XP stops at the daily cap", function()
			local actor = fakeActor()
			SeasonService.addXp(actor, Season.XpPerTier * 3 - 1, "test")
			t.expect({ SeasonRules.position(entry(actor)) }).deepEqual({ 2, 2 })
			SeasonService.addXp(actor, 1, "test")
			t.expect({ SeasonRules.position(entry(actor)) }).deepEqual({ 3, 3 })
			local other = fakeActor()
			StatsService.add(other, "minutes_played", 9)
			t.expect(entry(other).Xp).equal(0)
			StatsService.add(other, "minutes_played", 1)
			t.expect(entry(other).Xp).equal(Season.PlaytimeXpPer10Minutes)
			StatsService.add(other, "minutes_played", 600)
			t.expect(entry(other).Xp).equal(Season.PlaytimeXpDailyCap)
			t.expect(entry(other).XpToday).equal(Season.PlaytimeXpDailyCap)
			SeasonService.addXp(other, 50, "quest")
			t.expect(entry(other).Xp).equal(Season.PlaytimeXpDailyCap + 50)
		end)

		t.test("a free reward is claimed once at its tier; premium needs the premium flag", function()
			local actor = fakeActor()
			t.expect(select(2, SeasonService.claim(actor, 1))).equal("not_allowed")
			SeasonService.addXp(actor, Season.XpPerTier, "test")
			local cash = RewardService.cashMinutesValue(actor, Season.Rewards[1].Free.Value)
			t.expect((SeasonService.claim(actor, 1))).equal(true)
			t.expect(data(actor).Cash).equal(cash)
			t.expect(select(2, SeasonService.claim(actor, 1))).equal("empty")
			t.expect(select(2, SeasonService.claim(actor, 2))).equal("not_allowed")
			t.expect(select(2, SeasonService.claim(actor, 1, true))).equal("not_allowed")
		end)

		t.test("turning premium on pays every premium reward already reached", function()
			local actor = fakeActor()
			SeasonService.addXp(actor, Season.XpPerTier * 2, "test")
			t.expect(SeasonService.setPremium(actor, true)).equal(2)
			t.expect(data(actor).Gems).equal(Season.Rewards[1].Premium.Value)
			t.expect(data(actor).Cosmetics.PaintFinishes[Season.Rewards[2].Premium.Value]).equal(true)
			t.expect(SeasonRules.isClaimed(entry(actor), "Premium", 2)).equal(true)
			t.expect(SeasonRules.isClaimed(entry(actor), "Premium", 3)).equal(false)
		end)

		t.test("the tier skip pays its tiers except tokens and potions, which wait for XP and then pay", function()
			local actor = fakeActor()
			local skip = 10
			t.expect((SeasonService.addTiers(actor, skip))).equal(true)
			t.expect({ SeasonRules.position(entry(actor)) }).deepEqual({ 0, skip })
			local tokenTier = firstTierOf("tokens")
			local potionTier = firstTierOf("potion_luck")
			for tier = 1, skip do
				local kind = Season.Rewards[tier].Free.Kind
				local earnedOnly = table.find(Season.EarnedOnlyKinds, kind) ~= nil
				t.expect({ tier, SeasonRules.isClaimed(entry(actor), "Free", tier) }).deepEqual({ tier, not earnedOnly })
			end
			t.expect(entry(actor).Tokens).equal(0)
			t.expect(data(actor).Potions.luck).equal(0)
			t.expect(SeasonRules.state(entry(actor), "Free", tokenTier)).equal("waiting")
			t.expect(select(2, SeasonService.claim(actor, tokenTier))).equal("not_allowed")
			SeasonService.addXp(actor, Season.XpPerTier * tokenTier, "test")
			t.expect(entry(actor).Tokens).equal(Season.Rewards[tokenTier].Free.Value)
			t.expect(data(actor).Potions.luck).equal(0)
			SeasonService.addXp(actor, Season.XpPerTier * (potionTier - tokenTier), "test")
			t.expect(data(actor).Potions.luck).equal(Season.Rewards[potionTier].Free.Value)
		end)

		t.test("the skip pays premium rewards on its tiers when premium is on, and is refused when fewer tiers remain", function()
			local actor = fakeActor()
			SeasonService.setPremium(actor, true)
			local skip = 10
			t.expect((SeasonService.addTiers(actor, skip))).equal(true)
			for tier = 1, skip do
				t.expect({ tier, SeasonRules.isClaimed(entry(actor), "Premium", tier) }).deepEqual({ tier, true })
			end
			local near = fakeActor()
			SeasonService.addXp(near, Season.XpPerTier * (Season.Tiers - skip + 1), "test")
			t.expect(SeasonRules.canSkip(entry(near), skip)).equal(false)
			t.expect(select(2, SeasonService.addTiers(near, skip))).equal("not_allowed")
			t.expect(entry(near).BoughtTiers).equal(0)
		end)

		t.test("a restricted player's waiting potion pays gems when XP reaches it", function()
			local actor = fakeActor()
			PolicyFlags.setForTest(actor, { PaidRandomRestricted = true })
			local potionTier = firstTierOf("potion_luck")
			SeasonService.addTiers(actor, potionTier)
			local gems = data(actor).Gems
			SeasonService.addXp(actor, Season.XpPerTier * potionTier, "test")
			t.expect(data(actor).Potions.luck).equal(0)
			t.expect(data(actor).Gems - gems).equal(Season.Rewards[potionTier].Free.Value * Rewards.PotionLuck.GemPrice)
		end)

		t.test("XP stops once XP alone reaches the last tier", function()
			local actor = fakeActor()
			SeasonService.addXp(actor, Season.XpPerTier * Season.Tiers, "test")
			local xp = entry(actor).Xp
			t.expect(SeasonService.addXp(actor, 100, "test")).equal(0)
			t.expect(entry(actor).Xp).equal(xp)
		end)
	end)
end

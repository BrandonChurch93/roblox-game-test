--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local DailyRules = require(Shared.DailyRules)
local RankRules = require(Shared.RankRules)
local RewardText = require(Shared.RewardText)
local Runner = require(Shared.Tests.Runner)
local Types = require(Shared.Types)
local Pets = require(Shared.Config.Pets) :: any
local Rank = require(Shared.Config.Rank) :: any
local Rewards = require(Shared.Config.Rewards) :: any
local Titles = require(Shared.Config.Titles) :: any
local Services = script.Parent.Parent:WaitForChild("Services")
local ClockService = require(Services.ClockService)
local DataService = require(Services.DataService)
local EconomyService = require(Services.EconomyService)
local PetService = require(Services.PetService)
local PlaytimeService = require(Services.PlaytimeService)
local PolicyFlags = require(Services.PolicyFlags)
local RankService = require(Services.RankService)
local RewardService = require(Services.RewardService)
local SocialService = require(Services.SocialService)
local StateService = require(Services.StateService)

local FAKE_USER_ID = -990000
local HOUR_SECONDS = 3600
local SECONDS_PER_MINUTE = 60
local nextFake = FAKE_USER_ID

local function fakeActor(): Types.Actor
	nextFake -= 1
	local actor = {
		UserId = nextFake,
		Name = "RewardFake" .. math.abs(nextFake),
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

local function record(petId: string, fields: { [string]: any }?): Types.PetRecord
	local made: any = {
		Id = petId,
		Finish = "Normal",
		Size = "Regular",
		Auras = {},
		Favorite = false,
		Bonded = false,
		Paid = "none",
		Origin = "test",
		HatchedAt = 0,
		Slot = nil,
	}
	for key, value in fields or {} do
		made[key] = value
	end
	return made
end

local function petOfRarity(rarity: string): string
	for id, row in Pets.ById do
		if row.Rarity == rarity and row.District == "green" then
			return id
		end
	end
	error("no green pet of rarity " .. rarity)
end

local function countPets(actor: Types.Actor, petId: string): number
	local count = 0
	for _, pet in data(actor).Pets do
		if pet.Id == petId then
			count += 1
		end
	end
	return count
end

-- Claims happen at the server clock; a test moves the last claim back instead of moving the clock.
local function lastClaim(actor: Types.Actor, streak: number, hoursAgo: number)
	local at = ClockService.now() - hoursAgo * HOUR_SECONDS
	data(actor).Daily = { Streak = streak, LastClaimAt = at, VipLastClaimAt = at }
end

local function dailyDay(kind: string): number
	for day, row in Rewards.Daily do
		if row.Reward.Kind == kind then
			return day
		end
	end
	error("no daily row of kind " .. kind)
end

local function codeOf(kind: string): string
	for _, row in Rewards.Codes do
		if row.Reward.Kind == kind then
			return row.Code
		end
	end
	error("no code of kind " .. kind)
end

return function(t: Runner.Context)
	t.describe("Rewards", function()
		t.test("the daily ladder starts at day one, waits a UTC day, keeps the streak in the grace and loops after the last day", function()
			local now = 20000 * 86400 + 12 * HOUR_SECONDS
			local fresh = DailyRules.state({ Streak = 0, LastClaimAt = 0, VipLastClaimAt = 0 }, now, false)
			t.expect({ fresh.Day, fresh.CanClaim, fresh.Restarts }).deepEqual({ 1, true, false })
			local today = DailyRules.state({ Streak = 2, LastClaimAt = now - HOUR_SECONDS, VipLastClaimAt = 0 }, now, false)
			t.expect({ today.Day, today.CanClaim, today.ClaimedToday }).deepEqual({ 2, false, true })
			local grace = Rewards.DailyStreakGraceHours * HOUR_SECONDS
			local kept = DailyRules.state({ Streak = 2, LastClaimAt = now - grace + HOUR_SECONDS, VipLastClaimAt = 0 }, now, false)
			t.expect({ kept.Day, kept.CanClaim, kept.Restarts }).deepEqual({ 3, true, false })
			local lost = DailyRules.state({ Streak = 5, LastClaimAt = now - grace - HOUR_SECONDS, VipLastClaimAt = 0 }, now, false)
			t.expect({ lost.Day, lost.Streak, lost.Restarts }).deepEqual({ 1, 0, true })
			local loop = DailyRules.state({ Streak = DailyRules.length(), LastClaimAt = now - 24 * HOUR_SECONDS, VipLastClaimAt = 0 }, now, false)
			t.expect(loop.Day).equal(1)
		end)

		t.test("VIP's second gift opens only after today's claim, once a day, and pays gems for a potion", function()
			local now = 20000 * 86400 + 12 * HOUR_SECONDS
			local unclaimed = DailyRules.state({ Streak = 1, LastClaimAt = now - 24 * HOUR_SECONDS, VipLastClaimAt = 0 }, now, true)
			t.expect(unclaimed.CanVip).equal(false)
			local claimed = DailyRules.state({ Streak = 2, LastClaimAt = now - HOUR_SECONDS, VipLastClaimAt = 0 }, now, true)
			t.expect(claimed.CanVip).equal(true)
			t.expect(DailyRules.state({ Streak = 2, LastClaimAt = now - HOUR_SECONDS, VipLastClaimAt = 0 }, now, false).CanVip).equal(false)
			t.expect(DailyRules.state({ Streak = 2, LastClaimAt = now - HOUR_SECONDS, VipLastClaimAt = now - 1 }, now, true).CanVip).equal(false)
			local potionDay = dailyDay("potion_luck")
			local potions = Rewards.Daily[potionDay].Reward.Value
			t.expect(DailyRules.vipReward(potionDay)).deepEqual({ Kind = "gems", Value = potions * Rewards.PotionLuck.GemPrice })
		end)

		t.test("a daily claim pays the day's reward once, the next day pays the next, and a long gap starts over", function()
			local actor = fakeActor()
			local cash = RewardService.cashMinutesValue(actor, Rewards.Daily[1].Reward.Value)
			t.expect((RewardService.claimDaily(actor))).equal(true)
			t.expect(data(actor).Cash).equal(cash)
			t.expect(data(actor).Daily.Streak).equal(1)
			t.expect(select(2, RewardService.claimDaily(actor))).equal("not_ready")
			lastClaim(actor, 1, 24)
			local gems = data(actor).Gems
			t.expect((RewardService.claimDaily(actor))).equal(true)
			t.expect(data(actor).Gems - gems).equal(Rewards.Daily[2].Reward.Value)
			lastClaim(actor, 2, Rewards.DailyStreakGraceHours + 1)
			t.expect(RewardService.dailyState(actor).Day).equal(1)
			t.expect((RewardService.claimDaily(actor))).equal(true)
			t.expect(data(actor).Daily.Streak).equal(1)
		end)

		t.test("the last day gives its pet once, then gems on the next loop", function()
			local actor = fakeActor()
			local last = Rewards.Daily[DailyRules.length()].Reward
			lastClaim(actor, DailyRules.length() - 1, 24)
			t.expect((RewardService.claimDaily(actor))).equal(true)
			t.expect(countPets(actor, last.Pet)).equal(1)
			t.expect(data(actor).Index[last.Pet]).equal(true)
			lastClaim(actor, DailyRules.length() * 2 - 1, 24)
			local gems = data(actor).Gems
			t.expect((RewardService.claimDaily(actor))).equal(true)
			t.expect(countPets(actor, last.Pet)).equal(1)
			t.expect(data(actor).Gems - gems).equal(last.Gems)
		end)

		t.test("VIP's second claim needs the pass and pays the potion day as gems; a restricted player's potion is gems too", function()
			local actor = fakeActor()
			local potionDay = dailyDay("potion_luck")
			lastClaim(actor, potionDay - 1, 24)
			t.expect((RewardService.claimDaily(actor))).equal(true)
			t.expect(data(actor).Potions.luck).equal(Rewards.Daily[potionDay].Reward.Value)
			t.expect((RewardService.claimDaily(actor, true))).equal(false)
			data(actor).Purchases.GiftedPasses.vip = true
			local gems = data(actor).Gems
			t.expect((RewardService.claimDaily(actor, true))).equal(true)
			t.expect(data(actor).Gems - gems).equal(Rewards.Daily[potionDay].Reward.Value * Rewards.PotionLuck.GemPrice)
			t.expect(data(actor).Potions.luck).equal(Rewards.Daily[potionDay].Reward.Value)
			t.expect((RewardService.claimDaily(actor, true))).equal(false)

			local restricted = fakeActor()
			PolicyFlags.setForTest(restricted, { PaidRandomRestricted = true })
			lastClaim(restricted, potionDay - 1, 24)
			t.expect((RewardService.claimDaily(restricted))).equal(true)
			t.expect(data(restricted).Potions.luck).equal(0)
			t.expect(data(restricted).Gems).equal(Rewards.Daily[potionDay].Reward.Value * Rewards.PotionLuck.GemPrice)
		end)

		t.test("a playtime gift waits for its minutes this session and pays once", function()
			local actor = fakeActor()
			local row = Rewards.Playtime[1]
			t.expect(select(2, RewardService.claimPlaytime(actor, 1))).equal("not_ready")
			PlaytimeService.accrue(actor, row.Minutes * SECONDS_PER_MINUTE)
			local cash = RewardService.cashMinutesValue(actor, row.Reward.Value)
			t.expect((RewardService.claimPlaytime(actor, 1))).equal(true)
			t.expect(data(actor).Cash).equal(cash)
			t.expect(RewardService.playtimeClaimed(actor, 1)).equal(true)
			t.expect(select(2, RewardService.claimPlaytime(actor, 1))).equal("not_allowed")
			t.expect(select(2, RewardService.claimPlaytime(actor, #Rewards.Playtime + 1))).equal("not_found")
		end)

		t.test("a code redeems once per account, in any case and with spaces around it", function()
			local actor = fakeActor()
			local row = Rewards.Codes[1]
			t.expect(row.Reward.Kind).equal("gems")
			t.expect((RewardService.redeemCode(actor, "  " .. string.lower(row.Code) .. " "))).equal(true)
			t.expect(data(actor).Gems).equal(row.Reward.Value)
			t.expect(data(actor).Codes[row.Code]).equal(true)
			t.expect(select(2, RewardService.redeemCode(actor, row.Code))).equal("not_allowed")
			t.expect(data(actor).Gems).equal(row.Reward.Value)
			t.expect(select(2, RewardService.redeemCode(actor, row.Code .. "X"))).equal("not_found")
		end)

		t.test("a potion code gives a potion, or its gems to a restricted player", function()
			local code = codeOf("potion_luck")
			local actor = fakeActor()
			t.expect((RewardService.redeemCode(actor, code))).equal(true)
			t.expect(data(actor).Potions.luck).equal(1)
			local restricted = fakeActor()
			PolicyFlags.setForTest(restricted, { PaidRandomRestricted = true })
			t.expect((RewardService.redeemCode(restricted, code))).equal(true)
			t.expect(data(restricted).Potions.luck).equal(0)
			t.expect(data(restricted).Gems).equal(Rewards.PotionLuck.GemPrice)
		end)

		t.test("a potion is bought with gems, runs its minutes on time played and ends; a restricted player can do neither", function()
			local actor = fakeActor()
			local potion = Rewards.PotionLuck
			t.expect(select(2, RewardService.usePotion(actor))).equal("empty")
			t.expect(select(2, RewardService.buyPotion(actor))).equal("cannot_afford")
			EconomyService.add(actor, "Gems", potion.GemPrice, EconomyService.Kind.Admin)
			t.expect((RewardService.buyPotion(actor))).equal(true)
			t.expect({ data(actor).Gems, data(actor).Potions.luck }).deepEqual({ 0, 1 })
			t.expect((RewardService.usePotion(actor))).equal(true)
			t.expect(data(actor).Potions.luck).equal(0)
			t.expect(data(actor).Boosts.potion_luck).equal(potion.Minutes * SECONDS_PER_MINUTE)
			PlaytimeService.accrue(actor, SECONDS_PER_MINUTE)
			t.expect(data(actor).Boosts.potion_luck).equal((potion.Minutes - 1) * SECONDS_PER_MINUTE)
			PlaytimeService.accrue(actor, potion.Minutes * SECONDS_PER_MINUTE)
			t.expect(data(actor).Boosts.potion_luck).equal(nil)

			local restricted = fakeActor()
			PolicyFlags.setForTest(restricted, { PaidRandomRestricted = true })
			EconomyService.add(restricted, "Gems", potion.GemPrice, EconomyService.Kind.Admin)
			data(restricted).Potions.luck = 1
			t.expect(select(2, RewardService.buyPotion(restricted))).equal("not_allowed")
			t.expect(select(2, RewardService.usePotion(restricted))).equal("not_allowed")
			t.expect({ data(restricted).Gems, data(restricted).Potions.luck }).deepEqual({ potion.GemPrice, 1 })
		end)

		t.test("joining the group gives the group pet once per account", function()
			local actor = fakeActor()
			local petId = Rewards.GroupJoin.Pet
			t.expect(RewardService.checkGroupPet(actor)).equal(false)
			SocialService.setInGroup(actor, true)
			task.wait()
			t.expect(countPets(actor, petId)).equal(1)
			t.expect(RewardService.checkGroupPet(actor)).equal(false)
			local uid = next(data(actor).Pets)
			PetService.take(actor, uid :: string)
			t.expect(RewardService.checkGroupPet(actor)).equal(false)
			SocialService.setInGroup(actor, false)
		end)

		t.test("every reward kind on the ladders, codes and Bay Pass can be granted", function()
			local rows: { any } = {}
			for _, row in Rewards.Daily do
				table.insert(rows, row.Reward)
			end
			for _, row in Rewards.Playtime do
				table.insert(rows, row.Reward)
			end
			for _, row in Rewards.Codes do
				table.insert(rows, row.Reward)
			end
			for _, row in (require(Shared.Config.Season) :: any).Rewards do
				table.insert(rows, row.Free)
				table.insert(rows, row.Premium)
			end
			for _, reward in rows do
				local actor = fakeActor()
				local label = RewardText.label(RewardService.describe(actor, reward))
				t.expect({ reward.Kind, string.find(label, "{", 1, true) == nil and #label > 0 }).deepEqual({ reward.Kind, true })
				local ok, reason = RewardService.canGrant(actor, reward)
				t.expect({ reward.Kind, ok, reason }).deepEqual({ reward.Kind, true, "ok" })
				t.expect({ reward.Kind, RewardService.grant(actor, reward, "test") }).deepEqual({ reward.Kind, true })
			end
		end)
	end)

	t.describe("Rank", function()
		local function richActor(): Types.Actor
			local actor = fakeActor()
			data(actor).Cash = RankRules.cost(0) :: number
			return actor
		end

		t.test("the plan keeps bonded pets, paid-egg pets and the oldest favorites up to the slots, and releases the rest for gems", function()
			local actor = fakeActor()
			local common = petOfRarity("Common")
			local rare = petOfRarity("Rare")
			local pets = data(actor).Pets
			pets.a = record(common)
			pets.b = record(rare)
			pets.c = record(common, { Bonded = true })
			pets.d = record(common, { Paid = "egg" })
			local slots = RankRules.favoriteSlots(0)
			for index = 1, slots + 1 do
				pets["f" .. index] = record(common, { Favorite = true, HatchedAt = index })
			end
			local plan = RankRules.plan(data(actor))
			local keep = { "c", "d" }
			for index = 1, slots do
				table.insert(keep, "f" .. index)
			end
			table.sort(keep)
			t.expect(plan.Keep).deepEqual(keep)
			t.expect(plan.Release).deepEqual({ "a", "b", "f" .. (slots + 1) })
			t.expect(plan.Gems).equal(Rank.ReleaseGemsByRarity.Common * 2 + Rank.ReleaseGemsByRarity.Rare)
		end)

		t.test("rank up refuses without the cash and at the top Rank", function()
			local actor = fakeActor()
			t.expect(select(2, RankService.rankUp(actor))).equal("cannot_afford")
			data(actor).Rank = Rank.MaxRank
			data(actor).Cash = math.huge
			t.expect(select(2, RankService.rankUp(actor))).equal("not_allowed")
		end)

		t.test("rank up resets cash, free eggs, unpaid incubators and the trunk, keeps the rest, and pays gems for released pets", function()
			local actor = richActor()
			local player = data(actor)
			local common = petOfRarity("Common")
			player.Pets.a = record(common)
			player.Pets.b = record(common, { Bonded = true })
			player.Eggs = { green_egg = { Free = 3, Paid = 1 }, blue_egg = { Free = 2, Paid = 0 } }
			player.Incubators = { { EggId = "green_egg", Paid = false, StartedAt = 0, Duration = 8 }, { EggId = "green_egg", Paid = true, StartedAt = 0, Duration = 8 }, false }
			player.Trunk = { green_egg = 2 }
			local gems = player.Gems
			local ok, result = RankService.rankUp(actor)
			t.expect(ok).equal(true)
			t.expect(result.Rank).equal(1)
			t.expect({ player.Rank, player.Cash }).deepEqual({ 1, 0 })
			t.expect(player.Pets.a).equal(nil)
			t.expect(player.Pets.b ~= nil).truthy()
			t.expect(player.Gems - gems).equal(Rank.ReleaseGemsByRarity.Common)
			t.expect(player.Eggs).deepEqual({ green_egg = { Free = 0, Paid = 1 } })
			t.expect(player.Incubators[1]).equal(false)
			t.expect(type(player.Incubators[2])).equal("table")
			t.expect(player.Trunk).deepEqual({})
			t.expect(player.Cosmetics.ActiveTitle).equal(RankService.rankTitle(1))
		end)

		t.test("a chosen title that is not a Rank title stays after rank up", function()
			local actor = richActor()
			local other = nil
			for _, row in Titles.List do
				if row.Unlock.Kind == "season_reward" then
					other = row.Id
					break
				end
			end
			data(actor).Cosmetics.Titles[other] = true
			data(actor).Cosmetics.ActiveTitle = other
			t.expect((RankService.rankUp(actor))).equal(true)
			t.expect(data(actor).Cosmetics.ActiveTitle).equal(other)
		end)

		t.test("favorites stop at the Rank's slots", function()
			local actor = fakeActor()
			local common = petOfRarity("Common")
			local slots = RankRules.favoriteSlots(0)
			for index = 1, slots + 1 do
				data(actor).Pets["p" .. index] = record(common)
			end
			for index = 1, slots do
				t.expect((PetService.favorite(actor, "p" .. index, true))).equal(true)
			end
			t.expect(select(2, PetService.favorite(actor, "p" .. (slots + 1), true))).equal("full")
			t.expect((PetService.favorite(actor, "p1", false))).equal(true)
			t.expect((PetService.favorite(actor, "p" .. (slots + 1), true))).equal(true)
			t.expect(PetService.favoriteCount(actor)).equal(slots)
		end)
	end)
end

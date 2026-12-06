--!strict
local Shared = script.Parent.Parent
local Config = Shared.Config
local Formulas = require(Shared.Formulas)
local Runner = require(script.Parent.Runner)
local Vectors = require(script.Parent.Vectors) :: any
local Balance = require(Config.Balance) :: any
local Districts = require(Config.Districts) :: any
local Races = require(Config.Races) :: any
local Vehicles = require(Config.Vehicles) :: any
local Showcase = require(Config.Showcase) :: any
local Finishes = require(Config.Finishes) :: any
local Eggs = require(Config.Eggs) :: any
local Pets = require(Config.Pets) :: any

local MEDALS = { "Bronze", "Silver", "Gold" }

return function(t: Runner.Context)
	t.describe("luckAdjustedOdds", function()
		for index, case in Vectors.luckAdjustedOdds do
			t.test(index .. " " .. case.egg .. " at luck " .. tostring(case.luck), function()
				local effective, percents = Formulas.adjustedOdds(case.egg, case.luck)
				t.expect(effective).near(case.effectiveLuck)
				t.expect(#percents).equal(#case.percents)
				local total = 0
				for position, want in case.percents do
					t.expect(percents[position].pet).equal(want.pet)
					t.expect(percents[position].percent).near(want.percent)
					total += percents[position].percent
				end
				t.expect(total).near(100)
			end)
		end
	end)

	t.describe("finishChances", function()
		for _, case in Vectors.finishChances do
			t.test("luck " .. tostring(case.luck), function()
				t.expect(Formulas.finishChances(case.luck)).deepEqual(case.percents)
			end)
		end
	end)

	t.describe("sizeChances", function()
		for _, case in Vectors.sizeChances do
			t.test("luck " .. tostring(case.luck), function()
				t.expect(Formulas.sizeChances(case.luck)).deepEqual(case.percents)
			end)
		end
	end)

	t.describe("petIncomePerSecond", function()
		for index, case in Vectors.petIncomePerSecond do
			t.test(index .. " " .. case.pet .. " reach " .. case.ownerReach, function()
				local income =
					Formulas.petIncome(case.pet, case.ownerReach, case.finish, case.size, case.auras, case.showcase)
				t.expect(income).near(case.income)
			end)
		end
	end)

	t.describe("playerMultiplier", function()
		for index, case in Vectors.playerMultiplier do
			t.test("case " .. index, function()
				local args = case.args
				local mult = Formulas.playerMultiplier({
					rank = args.rank,
					doubleCash = args.cash_pass,
					vip = args.vip,
					friends = args.friends,
					inGroup = args.group,
					indexCashBonus = args.index_bonus,
					boosts = args.boosts,
					globalCash = args.global_cash,
				})
				t.expect(mult).near(case.mult)
			end)
		end
	end)

	t.describe("sprint", function()
		for level, xp in Vectors.sprint.xpToNext do
			t.test("xpToNext " .. level, function()
				t.expect(Formulas.sprintXpToNext(tonumber(level) :: number)).near(xp)
			end)
		end
		for level, xp in Vectors.sprint.totalXpToLevel do
			t.test("totalXpToLevel " .. level, function()
				t.expect(Formulas.sprintTotalXpToLevel(tonumber(level) :: number)).near(xp)
			end)
		end
		for level, speed in Vectors.sprint.walkSpeedAtLevel do
			t.test("walkSpeedAtLevel " .. level, function()
				t.expect(Formulas.walkSpeed(tonumber(level) :: number)).near(speed)
			end)
		end
		for districtId, level in Vectors.sprint.recommendedLevelByDistrict do
			t.test("recommended level " .. districtId, function()
				t.expect(Formulas.recommendedSprintLevel(districtId)).equal(level)
				t.expect(Districts.ById[districtId].RecommendedSprintLevel).equal(level)
			end)
		end
		t.test("a getaway gives the treadmill rate times the getaway seconds", function()
			t.expect(Formulas.getawayXp(1)).near(Balance.GetawayXpSeconds * Formulas.treadmillXpPerSecond(1))
		end)
	end)

	t.describe("raceParSeconds", function()
		for index, case in Vectors.raceParSeconds do
			t.test(index .. " " .. case.route .. " in " .. case.car, function()
				t.expect(Formulas.rowById(Races.Routes, case.route).LengthStuds).equal(case.length)
				local seconds = Formulas.raceParSeconds(case.route, case.car)
				local direct = Formulas.raceMedalSeconds(case.length, Vehicles.ById[case.car].TopSpeed)
				for _, medal in MEDALS do
					t.expect(seconds[medal]).near(case[medal])
					t.expect(direct[medal]).near(case[medal])
				end
			end)
		end
	end)

	t.describe("offlineEarnings", function()
		for index, case in Vectors.offlineEarnings do
			t.test("case " .. index, function()
				local cash = Formulas.offlineEarnings(case.income, case.elapsedSeconds, case.homeTier, case.member)
				t.expect(cash).near(case.cash)
			end)
		end
		t.test("time that runs backward earns nothing", function()
			t.expect(Formulas.offlineEarnings(100, -50, 1, false)).equal(0)
		end)
	end)

	t.describe("cashMinutesValue", function()
		for index, case in Vectors.cashMinutesValue do
			t.test("case " .. index, function()
				t.expect(Formulas.cashMinutes(case.minutes, case.income, case.reach)).near(case.cash)
			end)
		end
	end)

	t.describe("jobPay", function()
		for index, case in Vectors.jobPay do
			t.test(index .. " " .. case.job, function()
				local cash = Formulas.jobPay(
					case.job,
					case.reach,
					case.speedBonus,
					case.streakBonus,
					case.roleBonus,
					case.playerMult
				)
				t.expect(cash).near(case.cash)
			end)
		end
	end)

	t.describe("totalLuck", function()
		for index, case in Vectors.totalLuck do
			t.test("case " .. index, function()
				local args = case.args
				local total, bought, free = Formulas.luck({
					charmPercent = args.charm_percent,
					indexPercent = args.index_percent,
					rank = args.rank,
					luckyHatcher = args.lucky_hatcher,
					potion = args.potion,
					luckBoost = args.personal_boost,
					luckyHour = args.server_boost,
					globalBonus = args.global_bonus,
					restricted = args.restricted,
				})
				t.expect(total).near(case.luck)
				t.expect(bought).near(case.boughtLuck)
				t.expect(1 + free + bought).near(case.luck)
			end)
		end
	end)

	t.describe("contrastRatio", function()
		for index, case in Vectors.contrastRatio do
			t.test(index .. " " .. case.text .. " on " .. case.on, function()
				t.expect(Formulas.contrastRatio(case.text, case.on)).near(case.ratio)
			end)
		end
	end)

	t.describe("blend", function()
		for index, case in Vectors.blend do
			t.test(index .. " " .. case.over .. " over " .. case.under, function()
				t.expect(Formulas.blend(case.over, case.under, case.transparency)).equal(case.color)
			end)
		end
	end)

	t.describe("seasonTier", function()
		for index, case in Vectors.seasonTier do
			t.test(index .. " xp " .. case.xp .. " bought " .. case.boughtTiers, function()
				local earnedTier, tier = Formulas.seasonTier(case.xp, case.boughtTiers)
				t.expect(earnedTier).equal(case.earnedTier)
				t.expect(tier).equal(case.tier)
				t.expect(Formulas.seasonEarnedOnlyTiers(earnedTier)).deepEqual(case.earnedOnlyTiers)
			end)
		end
		t.test("an earned only reward is paid at the earned tier", function()
			t.expect(Formulas.seasonRewardPaid("tokens", 3, 2, 12)).falsy()
			t.expect(Formulas.seasonRewardPaid("tokens", 3, 3, 12)).truthy()
			t.expect(Formulas.seasonRewardPaid("gems", 3, 2, 12)).truthy()
			t.expect(Formulas.seasonRewardPaid("gems", 13, 2, 12)).falsy()
		end)
	end)

	t.describe("Formulas", function()
		t.test("egg sell price", function()
			local base = Districts.ById[Districts.Order[3]].BaseIncome
			t.expect(Formulas.eggSellPrice(3, 2)).near(Balance.EggSellSecondsOfIncome * base * 2)
		end)
		t.test("pet sell price", function()
			t.expect(Formulas.petSellPrice(40, 1.5)).near(Balance.PetSellSecondsOfIncome * 40 * 1.5)
		end)
		t.test("rescue bounty", function()
			t.expect(Formulas.rescueBounty(40, 1)).near(Showcase.Rules.RescueBountyIncomeSeconds * 40 * 2)
		end)
		t.test("job speed bonus is clamped", function()
			t.expect(Formulas.jobSpeedBonus("delivery", 60, 600)).equal(0)
			t.expect(Formulas.jobSpeedBonus("delivery", 60, 60)).equal(0)
		end)
		t.test("a pet never earns above the owner's Reach", function()
			local far = Districts.Order[#Districts.Order]
			local petId = Pets.ByDistrict[far][1]
			t.expect(Formulas.effectiveDistrictOrder(petId, 2)).equal(2)
			t.expect(Formulas.effectiveDistrictOrder(petId, #Districts.Order)).equal(#Districts.Order)
		end)
		t.test("variant chances never pass the cap", function()
			for _, luck in { 1, 10, 100, 100000 } do
				local chances = Formulas.finishChances(luck)
				local default = chances[Finishes.Finishes[1].Id]
				t.expect(default >= 100 - Finishes.VariantChanceCapPercent - 1e-9).truthy()
				local total = 0
				for _, percent in chances do
					t.expect(percent >= 0).truthy()
					total += percent
				end
				t.expect(total).near(100)
			end
		end)
		t.test("luck leaves pet odds alone when every pet is at or above the luck rarity", function()
			for eggId, egg in Eggs.ById do
				if not Formulas.luckChangesPetOdds(eggId) then
					local _, percents = Formulas.adjustedOdds(eggId, 4)
					for position, entry in egg.Odds do
						t.expect(percents[position].percent).near(entry.Percent)
					end
				end
			end
		end)
		t.test("hex round trip", function()
			t.expect(Formulas.channelsToHex(Formulas.hexToChannels("#1D2233"))).equal("#1D2233")
		end)
	end)
end

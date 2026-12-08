--!strict
local Config = script.Parent:WaitForChild("Config")
local Balance = require(Config.Balance) :: any
local Districts = require(Config.Districts) :: any
local Rarities = require(Config.Rarities) :: any
local Finishes = require(Config.Finishes) :: any
local Eggs = require(Config.Eggs) :: any
local Pets = require(Config.Pets) :: any
local Sprint = require(Config.Sprint) :: any
local Jobs = require(Config.Jobs) :: any
local Races = require(Config.Races) :: any
local Vehicles = require(Config.Vehicles) :: any
local Homes = require(Config.Homes) :: any
local Monetization = require(Config.Monetization) :: any
local Season = require(Config.Season) :: any
local Rewards = require(Config.Rewards) :: any
local Showcase = require(Config.Showcase) :: any
local Upgrades = require(Config.Upgrades) :: any
local Callouts = require(Config.Callouts) :: any
local Roles = require(Config.Roles) :: any
local Game = require(Config.Game) :: any
local Budgets = require(Config.Budgets) :: any

local Formulas = {}

local PERCENT_TOTAL = 100
local SECONDS_PER_MINUTE = 60
local SECONDS_PER_HOUR = 3600
local CHANNEL_MAX = 255
local SRGB_LINEAR_LIMIT = 0.03928
local SRGB_LINEAR_DIVISOR = 12.92
local SRGB_OFFSET = 0.055
local SRGB_GAMMA = 2.4
local LUMA_RED = 0.2126
local LUMA_GREEN = 0.7152
local LUMA_BLUE = 0.0722
local CONTRAST_FLARE = 0.05

export type PlayerMultiplierArgs = {
	rank: number?,
	doubleCash: boolean?,
	vip: boolean?,
	friends: number?,
	inGroup: boolean?,
	indexCashBonus: number?,
	boosts: number?,
	globalCash: number?,
}

export type LuckArgs = {
	charmPercent: number?,
	indexPercent: number?,
	rank: number?,
	luckyHatcher: boolean?,
	potion: boolean?,
	luckBoost: boolean?,
	luckyHour: boolean?,
	globalBonus: number?,
	restricted: boolean?,
}

export type OddsEntry = { pet: string, percent: number }

local function rowById(list: { any }, id: string): any
	for _, row in list do
		if row.Id == id then
			return row
		end
	end
	error("Formulas: no row with Id " .. tostring(id), 2)
end

function Formulas.rowById(list: { any }, id: string): any
	return rowById(list, id)
end

function Formulas.districtByOrder(order: number): any
	return Districts.ById[Districts.Order[order]]
end

function Formulas.effectiveDistrictOrder(petId: string, ownerReach: number): number
	local pet = Pets.ById[petId]
	if pet.Scales then
		return ownerReach
	end
	return math.min(Districts.ById[pet.District].Order, ownerReach)
end

function Formulas.petIncome(
	petId: string,
	ownerReach: number,
	finishId: string,
	sizeId: string,
	auraIds: { string },
	onShowcase: boolean
): number
	local pet = Pets.ById[petId]
	local district = Formulas.districtByOrder(Formulas.effectiveDistrictOrder(petId, ownerReach))
	local auraBonus = 0
	for _, auraId in auraIds do
		auraBonus += rowById(Finishes.Auras, auraId).IncomeBonus
	end
	return district.BaseIncome
		* Rarities.ById[pet.Rarity].IncomeMult
		* rowById(Finishes.Finishes, finishId).IncomeMult
		* rowById(Finishes.Sizes, sizeId).IncomeMult
		* (1 + auraBonus)
		* (if onShowcase then Balance.ShowcaseBonus else 1)
end

function Formulas.playerMultiplier(args: PlayerMultiplierArgs): number
	local friends = math.min(args.friends or 0, Balance.FriendBonusMaxFriends)
	local additive = 1
		+ (if args.vip then Balance.VipCashBonus else 0)
		+ Balance.FriendBonusEach * friends
		+ (if args.inGroup then Balance.GroupCashBonus else 0)
		+ (args.indexCashBonus or 0)
	return (1 + Balance.RankCashBonusPerRank * (args.rank or 0))
		* (if args.doubleCash then Balance.CashPassMultiplier else 1)
		* additive
		* math.min(args.boosts or 1, Balance.BoostMultiplierCap)
		* (args.globalCash or 1)
end

function Formulas.luck(args: LuckArgs): (number, number, number)
	local free = (args.indexPercent or 0) / PERCENT_TOTAL + (args.globalBonus or 0)
	local bought = 0
	if not args.restricted then
		bought = Balance.RankLuckBonusPerRank * (args.rank or 0)
			+ (args.charmPercent or 0) / PERCENT_TOTAL
			+ (if args.luckyHatcher then Balance.LuckyHatcherLuckBonus else 0)
			+ (if args.potion then Rewards.PotionLuck.LuckBonus else 0)
			+ (if args.luckBoost then rowById(Monetization.Products, "luck_boost").Payload.LuckBonus else 0)
			+ (if args.luckyHour then rowById(Monetization.Products, "lucky_hour").Payload.LuckBonus else 0)
	end
	return 1 + free + bought, bought, free
end

function Formulas.effectiveLuck(eggId: string, totalLuck: number): number
	return totalLuck * Eggs.ById[eggId].LuckMultiplier
end

local function petWeight(entry: any, effective: number): number
	local rarityOrder = Rarities.ById[Pets.ById[entry.Pet].Rarity].Order
	return entry.Percent * (if rarityOrder >= Balance.LuckAppliesFromRarityOrder then effective else 1)
end

function Formulas.adjustedOdds(eggId: string, totalLuck: number): (number, { OddsEntry })
	local egg = Eggs.ById[eggId]
	local effective = Formulas.effectiveLuck(eggId, totalLuck)
	local weights = table.create(#egg.Odds)
	local sum = 0
	for index, entry in egg.Odds do
		local weight = petWeight(entry, effective)
		weights[index] = weight
		sum += weight
	end
	local percents: { OddsEntry } = table.create(#egg.Odds)
	for index, entry in egg.Odds do
		percents[index] = { pet = entry.Pet, percent = weights[index] / sum * PERCENT_TOTAL }
	end
	return effective, percents
end

function Formulas.luckChangesPetOdds(eggId: string): boolean
	local sawBelow = false
	local sawAtOrAbove = false
	for _, entry in Eggs.ById[eggId].Odds do
		local rarityOrder = Rarities.ById[Pets.ById[entry.Pet].Rarity].Order
		if rarityOrder >= Balance.LuckAppliesFromRarityOrder then
			sawAtOrAbove = true
		else
			sawBelow = true
		end
	end
	return sawBelow and sawAtOrAbove
end

function Formulas.variantChances(rows: { any }, effectiveLuck: number): { [string]: number }
	local chances: { [string]: number } = {}
	local assigned = 0
	for index = #rows, 2, -1 do
		local row = rows[index]
		local percent = math.min(row.HatchChancePercent * effectiveLuck, Finishes.VariantChanceCapPercent - assigned)
		percent = math.max(percent, 0)
		chances[row.Id] = percent
		assigned += percent
	end
	chances[rows[1].Id] = PERCENT_TOTAL - assigned
	return chances
end

function Formulas.finishChances(effectiveLuck: number): { [string]: number }
	return Formulas.variantChances(Finishes.Finishes, effectiveLuck)
end

function Formulas.sizeChances(effectiveLuck: number): { [string]: number }
	return Formulas.variantChances(Finishes.Sizes, effectiveLuck)
end

function Formulas.rollPet(eggId: string, totalLuck: number, rng: Random): string
	local odds = Eggs.ById[eggId].Odds
	local effective = Formulas.effectiveLuck(eggId, totalLuck)
	local sum = 0
	for _, entry in odds do
		sum += petWeight(entry, effective)
	end
	local roll = rng:NextNumber() * sum
	local cumulative = 0
	for _, entry in odds do
		cumulative += petWeight(entry, effective)
		if roll < cumulative then
			return entry.Pet
		end
	end
	return odds[#odds].Pet
end

function Formulas.rollVariant(rows: { any }, effectiveLuck: number, rng: Random): string
	local chances = Formulas.variantChances(rows, effectiveLuck)
	local roll = rng:NextNumber() * PERCENT_TOTAL
	local cumulative = 0
	for index = #rows, 2, -1 do
		cumulative += chances[rows[index].Id]
		if roll < cumulative then
			return rows[index].Id
		end
	end
	return rows[1].Id
end

function Formulas.rollFinish(effectiveLuck: number, rng: Random): string
	return Formulas.rollVariant(Finishes.Finishes, effectiveLuck, rng)
end

function Formulas.rollSize(effectiveLuck: number, rng: Random): string
	return Formulas.rollVariant(Finishes.Sizes, effectiveLuck, rng)
end

function Formulas.sprintXpToNext(level: number): number
	return Sprint.XpBase + Sprint.XpPerLevel * level
end

function Formulas.sprintTotalXpToLevel(level: number): number
	local total = 0
	for n = 0, level - 1 do
		total += Formulas.sprintXpToNext(n)
	end
	return total
end

function Formulas.walkSpeed(level: number): number
	return Balance.WalkSpeedBase + Balance.WalkSpeedPerSprintLevel * level
end

function Formulas.recommendedSprintLevel(districtId: string): number
	local needed = Districts.ById[districtId].GuardianSpeed + Balance.SprintRecommendMargin
	for level = 0, Sprint.MaxLevel do
		if Formulas.walkSpeed(level) >= needed then
			return level
		end
	end
	return Sprint.MaxLevel
end

function Formulas.treadmillXpPerSecond(tier: number): number
	return Sprint.Treadmills[tier].XpPerSecond
end

function Formulas.getawayXp(treadmillTier: number): number
	return Balance.GetawayXpSeconds * Formulas.treadmillXpPerSecond(treadmillTier)
end

function Formulas.jobSpeedBonus(jobId: string, parSeconds: number, timeSeconds: number): number
	local job = Jobs[jobId]
	if not job.SpeedBonusMax or parSeconds <= 0 then
		return 0
	end
	return job.SpeedBonusMax * math.clamp((parSeconds - timeSeconds) / parSeconds, 0, 1)
end

function Formulas.jobStreakBonus(jobId: string, streak: number): number
	local job = Jobs[jobId]
	if not job.StreakBonusEach then
		return 0
	end
	return math.min(job.StreakBonusEach * streak, job.StreakBonusMax)
end

function Formulas.jobPay(
	jobId: string,
	reachOrder: number,
	speedBonus: number,
	streakBonus: number,
	roleBonus: number,
	playerMult: number
): number
	return Balance.JobPayBaseIncomeSeconds
		* Formulas.districtByOrder(reachOrder).BaseIncome
		* Jobs[jobId].PayFactor
		* (1 + speedBonus + streakBonus + roleBonus)
		* playerMult
end

-- A role's perk number by its key in `Roles.ById[role].Perks`, 0 when the role has no such perk.
function Formulas.rolePerk(roleId: string?, key: string): number
	local row = roleId and Roles.ById[roleId]
	local value = row and row.Perks[key]
	return if type(value) == "number" then value else 0
end

local JOB_PERKS = { delivery = "DeliveryPayBonus", taxi = "TaxiPayBonus", rescue = "RescuePayBonus" }

function Formulas.roleJobBonus(roleId: string?, jobId: string): number
	local key = JOB_PERKS[jobId]
	return if key then Formulas.rolePerk(roleId, key) else 0
end

function Formulas.nitroRechargeSeconds(roleId: string?): number
	return Vehicles.NitroRechargeSeconds / (1 + Formulas.rolePerk(roleId, "NitroRechargeBonus"))
end

function Formulas.racePrize(cash: number, roleId: string?): number
	return cash * (1 + Formulas.rolePerk(roleId, "RacePayBonus"))
end

-- The role a car belongs to, or nil for a car anyone may drive.
function Formulas.carRole(vehicleId: string): string?
	local row = Vehicles.ById[vehicleId]
	return row and row.Role
end

function Formulas.callBase(kind: string, reachOrder: number): number
	return Balance.JobPayBaseIncomeSeconds
		* Formulas.districtByOrder(reachOrder).BaseIncome
		* Callouts.Kinds[kind].PayFactor
end

function Formulas.callPay(kind: string, reachOrder: number, speedBonus: number, streakBonus: number, playerMult: number): number
	return Formulas.callBase(kind, reachOrder) * (1 + speedBonus + streakBonus) * playerMult
end

function Formulas.callHelperPay(kind: string, reachOrder: number, playerMult: number): number
	return Formulas.callBase(kind, reachOrder) * Callouts.HelperPayShare * playerMult
end

function Formulas.callSpeedBonus(kind: string, seconds: number): number
	local par = Callouts.Kinds[kind].ParSeconds
	return Callouts.SpeedBonusMax * math.clamp((par - seconds) / par, 0, 1)
end

function Formulas.callStreakBonus(streak: number): number
	return math.min(Callouts.StreakBonusEach * streak, Callouts.StreakBonusMax)
end

function Formulas.calloutGapRange(players: number, hasHolder: boolean): { number }
	if hasHolder then
		return { Callouts.OnDutyGapSeconds[1], Callouts.OnDutyGapSeconds[2] }
	end
	local t = (math.clamp(players, 1, Game.MaxPlayers) - 1) / (Game.MaxPlayers - 1)
	local solo, full = Callouts.AmbientGapSoloSeconds, Callouts.AmbientGapFullSeconds
	return { solo[1] + (full[1] - solo[1]) * t, solo[2] + (full[2] - solo[2]) * t }
end

function Formulas.pedestriansWithPets(count: number): number
	return math.floor(count * Budgets.PedestrianPets.Share + 0.5)
end

-- A quality level from 1 to Budgets.Quality.Levels as a share between the lowest and the highest.
function Formulas.qualityShare(level: number): number
	return math.clamp((level - 1) / (Budgets.Quality.Levels - 1), 0, 1)
end

-- A count from a { High, Low } budget row at a quality share.
function Formulas.qualityCount(row: { High: number, Low: number }, share: number): number
	return math.floor(row.Low + (row.High - row.Low) * math.clamp(share, 0, 1) + 0.5)
end

function Formulas.raceMedalSeconds(lengthStuds: number, topSpeed: number): { [string]: number }
	local seconds: { [string]: number } = {}
	for medal, pace in Races.MedalPace do
		seconds[medal] = lengthStuds / (pace * topSpeed)
	end
	return seconds
end

function Formulas.raceParSeconds(routeId: string, vehicleId: string): { [string]: number }
	return Formulas.raceMedalSeconds(rowById(Races.Routes, routeId).LengthStuds, Vehicles.ById[vehicleId].TopSpeed)
end

function Formulas.cashMinutes(minutes: number, incomePerSecond: number, reachOrder: number): number
	local floorIncome = Balance.CashMinutesFloorIncomeMult * Formulas.districtByOrder(reachOrder).BaseIncome
	return minutes * SECONDS_PER_MINUTE * math.max(incomePerSecond, floorIncome)
end

function Formulas.offlineSecondsCap(homeTier: number, member: boolean): number
	local hours = Homes.Tiers[homeTier].OfflineHours
	if member then
		hours *= Monetization.Subscription.OfflineHoursMultiplier
	end
	return hours * SECONDS_PER_HOUR
end

function Formulas.offlineEarnings(incomePerSecond: number, elapsedSeconds: number, homeTier: number, member: boolean): number
	local rate = if member then Balance.MemberOfflineIncomeRate else Balance.OfflineIncomeRate
	local seconds = math.clamp(elapsedSeconds, 0, Formulas.offlineSecondsCap(homeTier, member))
	return incomePerSecond * rate * seconds
end

function Formulas.carryCapacity(backpackLevel: number): number
	return Formulas.upgradeValue("backpack", backpackLevel)
end

-- Level 0 is the game without the upgrade: the base each system already uses.
function Formulas.upgradeBase(id: string): number
	local rules = Showcase.Rules
	if id == "backpack" then
		return Balance.CarryCapacityBase
	elseif id == "bonker" then
		return rules.BonkStunSeconds
	elseif id == "gate_lock_time" then
		return rules.GateLockSeconds
	elseif id == "gate_lock_cooldown" then
		return rules.GateLockCooldownSeconds
	end
	return 0
end

function Formulas.upgradeValue(id: string, level: number): number
	local values = Upgrades.ById[id].Values
	if level > 0 then
		return values[math.min(level, #values)]
	end
	return Formulas.upgradeBase(id)
end

function Formulas.eggSellPrice(districtOrder: number, playerMult: number): number
	return Balance.EggSellSecondsOfIncome * Formulas.districtByOrder(districtOrder).BaseIncome * playerMult
end

function Formulas.petSellPrice(petIncome: number, playerMult: number): number
	return Balance.PetSellSecondsOfIncome * petIncome * playerMult
end

function Formulas.rescueBounty(petIncome: number, roleBountyBonus: number): number
	return Showcase.Rules.RescueBountyIncomeSeconds * petIncome * (1 + roleBountyBonus)
end

function Formulas.seasonTier(xp: number, boughtTiers: number): (number, number)
	local earnedTier = math.min(Season.Tiers, math.floor(xp / Season.XpPerTier))
	local tier = math.min(Season.Tiers, earnedTier + boughtTiers)
	return earnedTier, tier
end

function Formulas.isEarnedOnlyKind(kind: string): boolean
	return table.find(Season.EarnedOnlyKinds, kind) ~= nil
end

function Formulas.seasonEarnedOnlyTiers(earnedTier: number): { number }
	local tiers = {}
	for _, row in Season.Rewards do
		if row.Tier <= earnedTier and Formulas.isEarnedOnlyKind(row.Free.Kind) then
			table.insert(tiers, row.Tier)
		end
	end
	return tiers
end

function Formulas.seasonRewardPaid(kind: string, rewardTier: number, earnedTier: number, tier: number): boolean
	if Formulas.isEarnedOnlyKind(kind) then
		return rewardTier <= earnedTier
	end
	return rewardTier <= tier
end

function Formulas.hexToChannels(hex: string): (number, number, number)
	local digits = string.gsub(hex, "#", "")
	local red = tonumber(string.sub(digits, 1, 2), 16)
	local green = tonumber(string.sub(digits, 3, 4), 16)
	local blue = tonumber(string.sub(digits, 5, 6), 16)
	if not red or not green or not blue then
		error("Formulas: bad hex color " .. tostring(hex), 2)
	end
	return red, green, blue
end

function Formulas.channelsToHex(red: number, green: number, blue: number): string
	return string.format("#%02X%02X%02X", red, green, blue)
end

local function linear(channel: number): number
	local value = channel / CHANNEL_MAX
	if value <= SRGB_LINEAR_LIMIT then
		return value / SRGB_LINEAR_DIVISOR
	end
	return ((value + SRGB_OFFSET) / (1 + SRGB_OFFSET)) ^ SRGB_GAMMA
end

function Formulas.luminance(hex: string): number
	local red, green, blue = Formulas.hexToChannels(hex)
	return LUMA_RED * linear(red) + LUMA_GREEN * linear(green) + LUMA_BLUE * linear(blue)
end

function Formulas.contrastRatio(textHex: string, onHex: string): number
	local a = Formulas.luminance(textHex)
	local b = Formulas.luminance(onHex)
	local lighter = math.max(a, b)
	local darker = math.min(a, b)
	return (lighter + CONTRAST_FLARE) / (darker + CONTRAST_FLARE)
end

function Formulas.blend(overHex: string, underHex: string, transparency: number): string
	local overRed, overGreen, overBlue = Formulas.hexToChannels(overHex)
	local underRed, underGreen, underBlue = Formulas.hexToChannels(underHex)
	local function mix(over: number, under: number): number
		return math.floor(over * (1 - transparency) + under * transparency + 0.5)
	end
	return Formulas.channelsToHex(mix(overRed, underRed), mix(overGreen, underGreen), mix(overBlue, underBlue))
end

return Formulas

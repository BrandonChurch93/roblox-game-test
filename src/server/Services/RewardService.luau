--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local DailyRules = require(Shared.DailyRules)
local Format = require(Shared.Format)
local Formulas = require(Shared.Formulas)
local IndexBook = require(Shared.IndexBook)
local Net = require(Shared.Net)
local RewardText = require(Shared.RewardText)
local Signal = require(Shared.Signal)
local Types = require(Shared.Types)
local Balance = require(Shared.Config.Balance) :: any
local Monetization = require(Shared.Config.Monetization) :: any
local Pets = require(Shared.Config.Pets) :: any
local Rewards = require(Shared.Config.Rewards) :: any
local Titles = require(Shared.Config.Titles) :: any
local Vehicles = require(Shared.Config.Vehicles) :: any
local ActorService = require(script.Parent.ActorService)
local AdminService = require(script.Parent.AdminService)
local ClockService = require(script.Parent.ClockService)
local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)
local EggService = require(script.Parent.EggService)
local PetService = require(script.Parent.PetService)
local PlaytimeService = require(script.Parent.PlaytimeService)
local PolicyFlags = require(script.Parent.PolicyFlags)
local SocialService = require(script.Parent.SocialService)
local StateService = require(script.Parent.StateService)
local VehicleService = require(script.Parent.VehicleService)

local RewardService = {}

type Actor = Types.Actor
export type Reward = { Kind: string, Value: any }
export type Welcome = {
	Cash: number,
	Seconds: number,
	CapSeconds: number,
	Rate: number,
	Capped: boolean,
	CanDouble: boolean,
	Doubled: boolean?,
}

local KNOWN_KINDS: { [string]: boolean } = {
	gems = true,
	pet = true,
	pet_or_gems = true,
	cash_bonus_percent = true,
	luck_bonus_percent = true,
	cash_minutes = true,
	tokens = true,
	potion_luck = true,
	egg_best_district = true,
	gems_and_egg = true,
	title = true,
	decor_theme = true,
	vehicle = true,
}
local TITLE_IDS: { [string]: boolean } = {}
for _, row in Titles.List do
	TITLE_IDS[row.Id] = true
end
local REWARD_ORIGIN = "reward"
local HOUR_SECONDS = 3600
local SECONDS_PER_MINUTE = 60
local DAILY_SKU = "daily"
local DAILY_VIP_SKU = "daily_vip"
local PLAYTIME_SKU = "playtime_"
local CODE_SKU = "code_"
local GROUP_SKU = "group_pet"
local POTION_SKU = "potion_luck"
local VIP_PASS = "vip"
local POTION_BOOST = "potion_luck"
local PET_KINDS: { [string]: boolean } = { pet = true, pet_or_gems = true }
local WELCOME_SKU = "welcome_back"
local WELCOME_PATH = { "Session", "WelcomeBack" }
local INDEX_NOTICES: { [string]: string } = {
	cash_bonus_percent = "Index.Cash",
	luck_bonus_percent = "Index.Luck",
	gems = "Index.Gems",
	pet = "Index.Pet",
}

RewardService.IndexClaimed = Signal.new() :: Signal.Signal<Actor, number>
RewardService.Granted = Signal.new() :: Signal.Signal<Actor, any, string>

local welcomes: { [Actor]: Welcome } = {}
local KEY_CHEST_SKU = "key_chest"
local doubleRule: (actor: Actor) -> boolean = function()
	return false
end

local function data(actor: Actor): Types.PlayerData
	return actor.Data :: Types.PlayerData
end

local function notify(actor: Actor, key: string, values: { [string]: any })
	if actor.Player then
		Net.fire("Notice", actor.Player, key, values)
	end
end

local function givePet(actor: Actor, petId: string): boolean
	local uid = PetService.add(actor, {
		Id = petId,
		Finish = "Normal",
		Size = "Regular",
		Auras = {},
		Favorite = false,
		Bonded = true,
		Paid = "none",
		Origin = REWARD_ORIGIN,
		HatchedAt = ClockService.now(),
		Slot = nil,
	})
	if not uid then
		return false
	end
	PetService.addToIndex(actor, petId)
	return true
end

local COSMETIC_SLOTS: { [string]: string } = {
	paint_finish = "PaintFinishes",
	rims = "Rims",
	underglow = "Underglow",
	horn = "Horns",
	nitro_trail = "Trails",
}

local function petOwnedBefore(actor: Actor, petId: string): boolean
	return data(actor).Index[petId] == true
end

local function reachDayEgg(actor: Actor): string
	return Formulas.districtByOrder(data(actor).Reach).Eggs.Day
end

function RewardService.cashMinutesValue(actor: Actor, minutes: number): number
	return math.floor(Formulas.cashMinutes(minutes, PetService.incomePerSecond(actor), data(actor).Reach) + 0.5)
end

-- What a reward pays this player now, for the screens: a restricted player sees gems where a potion would be.
function RewardService.describe(actor: Actor, reward: any): { [string]: any }
	return RewardText.describe(reward, {
		Income = PetService.incomePerSecond(actor),
		Reach = data(actor).Reach,
		Restricted = PolicyFlags.isRestricted(actor),
		Index = data(actor).Index,
	})
end

function RewardService.canGrant(actor: Actor, reward: any): (boolean, string)
	local kind = reward.Kind
	if kind == "pet" or (kind == "pet_or_gems" and not petOwnedBefore(actor, reward.Pet)) then
		local petId = if kind == "pet" then reward.Value else reward.Pet
		if not Pets.ById[petId] then
			return false, Net.Reason.NotFound
		end
		if not PetService.hasRoom(actor) then
			return false, Net.Reason.Full
		end
		return true, Net.Reason.Ok
	end
	if kind == "title" and not TITLE_IDS[reward.Value] then
		return false, Net.Reason.NotFound
	end
	if kind == "vehicle" and not Vehicles.ById[reward.Value] then
		return false, Net.Reason.NotFound
	end
	if COSMETIC_SLOTS[kind] == nil and not KNOWN_KINDS[kind] then
		return false, Net.Reason.NotAllowed
	end
	return true, Net.Reason.Ok
end

function RewardService.grant(actor: Actor, reward: any, sku: string): boolean
	local kind = reward.Kind
	local gameplay = EconomyService.Kind.TimedReward
	if kind == "gems" then
		return EconomyService.add(actor, "Gems", reward.Value, gameplay, sku)
	elseif kind == "pet" then
		return givePet(actor, reward.Value)
	elseif kind == "pet_or_gems" then
		if petOwnedBefore(actor, reward.Pet) then
			return EconomyService.add(actor, "Gems", reward.Gems, gameplay, sku)
		end
		return givePet(actor, reward.Pet)
	elseif kind == "cash_bonus_percent" or kind == "luck_bonus_percent" then
		-- The bonus is the sum of claimed milestones, read where it applies: claiming is the grant.
		return true
	elseif kind == "cash_minutes" then
		return EconomyService.add(actor, "Cash", RewardService.cashMinutesValue(actor, reward.Value), gameplay, sku)
	elseif kind == "tokens" then
		return EconomyService.add(actor, "FestivalTokens", reward.Value, gameplay, sku)
	elseif kind == "potion_luck" then
		if PolicyFlags.isRestricted(actor) then
			return EconomyService.add(actor, "Gems", reward.Value * Rewards.PotionLuck.GemPrice, gameplay, sku)
		end
		StateService.set(actor, { "Potions", "luck" }, data(actor).Potions.luck + reward.Value)
		return true
	elseif kind == "egg_best_district" then
		for _ = 1, reward.Value do
			EggService.addToInventory(actor, reachDayEgg(actor), false)
		end
		return true
	elseif kind == "gems_and_egg" then
		EggService.addToInventory(actor, reachDayEgg(actor), false)
		return EconomyService.add(actor, "Gems", reward.Value, gameplay, sku)
	elseif kind == "title" then
		StateService.set(actor, { "Cosmetics", "Titles", reward.Value }, true)
		return true
	elseif kind == "decor_theme" then
		StateService.set(actor, { "Home", "OwnedDecor", reward.Value }, true)
		return true
	elseif kind == "vehicle" then
		VehicleService.grant(actor, reward.Value, true)
		return VehicleService.owns(actor, reward.Value)
	elseif COSMETIC_SLOTS[kind] then
		StateService.set(actor, { "Cosmetics", COSMETIC_SLOTS[kind], reward.Value }, true)
		return true
	end
	return false
end

-- The request names the milestone so a double tap never claims two.
function RewardService.claimIndex(actor: Actor, count: number): (boolean, string)
	local row = IndexBook.milestone(count)
	if not row then
		return false, Net.Reason.NotFound
	end
	local player = data(actor)
	if player.IndexClaimed[IndexBook.key(count)] or IndexBook.districtFound(player.Index) < count then
		return false, Net.Reason.NotAllowed
	end
	local ok, reason = RewardService.canGrant(actor, row.Reward)
	if not ok then
		return false, reason
	end
	StateService.set(actor, { "IndexClaimed", IndexBook.key(count) }, true)
	if not RewardService.grant(actor, row.Reward, `index_{count}`) then
		StateService.set(actor, { "IndexClaimed", IndexBook.key(count) }, nil)
		return false, Net.Reason.Failed
	end
	PetService.refresh(actor)
	local reward = row.Reward
	notify(actor, INDEX_NOTICES[reward.Kind], {
		value = reward.Value,
		pet = if reward.Kind == "pet" then Pets.ById[reward.Value].Name else nil,
	})
	RewardService.IndexClaimed:Fire(actor, count)
	return true, Net.Reason.Ok
end

local function saveIncome(actor: Actor)
	data(actor).SavedIncome = PetService.incomePerSecond(actor, true)
end

local function publishWelcome(actor: Actor, offer: Welcome?)
	welcomes[actor] = offer
	StateService.set(actor, WELCOME_PATH, if offer then table.clone(offer) else nil)
end

function RewardService.offerWelcome(actor: Actor, awaySeconds: number): Welcome?
	local player = data(actor)
	local member = EconomyService.isMember(actor)
	local tier = player.Home.Tier
	local cash = math.floor(Formulas.offlineEarnings(player.SavedIncome, awaySeconds, tier, member))
	if awaySeconds < Balance.WelcomeBackMinSeconds or cash <= 0 then
		publishWelcome(actor, nil)
		return nil
	end
	local cap = Formulas.offlineSecondsCap(tier, member)
	local offer: Welcome = {
		Cash = cash,
		Seconds = math.floor(awaySeconds),
		CapSeconds = cap,
		Rate = if member then Balance.MemberOfflineIncomeRate else Balance.OfflineIncomeRate,
		Capped = awaySeconds >= cap,
		CanDouble = doubleRule(actor),
	}
	publishWelcome(actor, offer)
	return offer
end

-- Membership is known only after the join, so an open offer is made again with the member's rate and cap.
function RewardService.refreshWelcome(actor: Actor)
	local offer = welcomes[actor]
	if offer then
		RewardService.offerWelcome(actor, offer.Seconds)
	end
end

function RewardService.setDoubleRule(rule: (actor: Actor) -> boolean)
	doubleRule = rule
end

-- The rewarded ad doubles the open offer once; it is paid with the claim like the rest.
function RewardService.doubleWelcome(actor: Actor): boolean
	local offer = welcomes[actor]
	if not offer or offer.Doubled then
		return false
	end
	local doubled = table.clone(offer)
	doubled.Cash *= 2
	doubled.Doubled = true
	doubled.CanDouble = false
	publishWelcome(actor, doubled)
	return true
end

function RewardService.keyChestValue(actor: Actor): (number, number)
	local chest = Monetization.Subscription.DailyChest
	return RewardService.cashMinutesValue(actor, chest.CashMinutes), chest.Gems
end

function RewardService.keyChestReady(actor: Actor): boolean
	return EconomyService.isMember(actor) and data(actor).MemberChestDayKey ~= ClockService.dayKey()
end

function RewardService.claimKeyChest(actor: Actor): (boolean, string)
	if not EconomyService.isMember(actor) then
		return false, Net.Reason.NotAllowed
	end
	if not RewardService.keyChestReady(actor) then
		return false, Net.Reason.NotReady
	end
	local cash, gems = RewardService.keyChestValue(actor)
	StateService.set(actor, { "MemberChestDayKey" }, ClockService.dayKey())
	EconomyService.add(actor, "Cash", cash, EconomyService.Kind.TimedReward, KEY_CHEST_SKU)
	EconomyService.add(actor, "Gems", gems, EconomyService.Kind.TimedReward, KEY_CHEST_SKU)
	notify(actor, "KeyChest.Claimed", { cash = Format.cash(cash), gems = gems })
	return true, Net.Reason.Ok
end

local function payWelcome(actor: Actor, offer: Welcome): boolean
	welcomes[actor] = nil
	if EconomyService.add(actor, "Cash", offer.Cash, EconomyService.Kind.TimedReward, WELCOME_SKU) then
		return true
	end
	welcomes[actor] = offer
	return false
end

function RewardService.claimWelcome(actor: Actor): (boolean, string)
	local offer = welcomes[actor]
	if not offer then
		return false, Net.Reason.Empty
	end
	if not payWelcome(actor, offer) then
		return false, Net.Reason.Failed
	end
	StateService.set(actor, WELCOME_PATH, nil)
	notify(actor, "WelcomeBack.Claimed", { cash = Format.cash(offer.Cash) })
	return true, Net.Reason.Ok
end

-- The claim is marked before the grant and cleared if the grant fails, so a refused grant never spends the claim.
local function pay(actor: Actor, reward: any, sku: string, mark: () -> (), unmark: () -> ()): (boolean, string, string)
	local ok, reason = RewardService.canGrant(actor, reward)
	if not ok then
		return false, reason, ""
	end
	local label = RewardText.label(RewardService.describe(actor, reward))
	mark()
	if not RewardService.grant(actor, reward, sku) then
		unmark()
		return false, Net.Reason.Failed, ""
	end
	if PET_KINDS[reward.Kind] then
		PetService.refresh(actor)
	end
	RewardService.Granted:Fire(actor, reward, sku)
	return true, Net.Reason.Ok, label
end

function RewardService.dailyState(actor: Actor): DailyRules.State
	return DailyRules.state(data(actor).Daily, ClockService.now(), EconomyService.hasPass(actor, VIP_PASS))
end

local function setDaily(actor: Actor, values: { [string]: number })
	for key, value in values do
		StateService.set(actor, { "Daily", key }, value)
	end
end

function RewardService.claimDaily(actor: Actor, vip: boolean?): (boolean, string)
	local state = RewardService.dailyState(actor)
	local before = table.clone(data(actor).Daily)
	local at = ClockService.now()
	if vip then
		if not state.CanVip then
			return false, Net.Reason.NotAllowed
		end
		local ok, reason, label = pay(actor, DailyRules.vipReward(state.Day), DAILY_VIP_SKU, function()
			setDaily(actor, { VipLastClaimAt = at })
		end, function()
			setDaily(actor, { VipLastClaimAt = before.VipLastClaimAt })
		end)
		if ok then
			notify(actor, "Daily.VipClaimed", { reward = label })
		end
		return ok, reason
	end
	if not state.CanClaim then
		return false, Net.Reason.NotReady
	end
	local ok, reason, label = pay(actor, DailyRules.reward(state.Day), DAILY_SKU, function()
		setDaily(actor, { Streak = state.Streak + 1, LastClaimAt = at })
	end, function()
		setDaily(actor, { Streak = before.Streak, LastClaimAt = before.LastClaimAt })
	end)
	if ok then
		notify(actor, "Daily.Claimed", { day = state.Day, reward = label })
	end
	return ok, reason
end

local function giftPath(index: number): { string }
	return { "Session", "GiftsClaimed", tostring(index) }
end

function RewardService.playtimeClaimed(actor: Actor, index: number): boolean
	return StateService.get(actor, giftPath(index)) == true
end

function RewardService.claimPlaytime(actor: Actor, index: number): (boolean, string)
	local row = Rewards.Playtime[index]
	if not row then
		return false, Net.Reason.NotFound
	end
	if RewardService.playtimeClaimed(actor, index) then
		return false, Net.Reason.NotAllowed
	end
	local wait = row.Minutes * SECONDS_PER_MINUTE - PlaytimeService.sessionSeconds(actor)
	if wait > 0 then
		notify(actor, "Playtime.Waits", { time = Format.clock(wait) })
		return false, Net.Reason.NotReady
	end
	local ok, reason, label = pay(actor, row.Reward, PLAYTIME_SKU .. index, function()
		StateService.set(actor, giftPath(index), true)
	end, function()
		StateService.set(actor, giftPath(index), nil)
	end)
	if ok then
		notify(actor, "Playtime.Claimed", { reward = label })
	end
	return ok, reason
end

-- Phase 15 moves this list behind LiveConfig so a new code can go live without an update.
local function codeRows(): { any }
	return Rewards.Codes
end

function RewardService.normalizeCode(text: string): string
	return string.upper(string.match(text, "^%s*(.-)%s*$") or "")
end

function RewardService.redeemCode(actor: Actor, text: string): (boolean, string)
	local code = RewardService.normalizeCode(text)
	local found: any = nil
	for _, row in codeRows() do
		if row.Code == code then
			found = row
			break
		end
	end
	if not found then
		notify(actor, "Codes.Unknown", {})
		return false, Net.Reason.NotFound
	end
	if data(actor).Codes[code] then
		notify(actor, "Codes.Used", {})
		return false, Net.Reason.NotAllowed
	end
	local ok, reason, label = pay(actor, found.Reward, CODE_SKU .. string.lower(code), function()
		StateService.set(actor, { "Codes", code }, true)
	end, function()
		StateService.set(actor, { "Codes", code }, nil)
	end)
	if ok then
		notify(actor, "Codes.Redeemed", { reward = label })
	end
	return ok, reason
end

function RewardService.usePotion(actor: Actor): (boolean, string)
	if PolicyFlags.isRestricted(actor) then
		return false, Net.Reason.NotAllowed
	end
	local player = data(actor)
	if player.Potions.luck <= 0 then
		notify(actor, "Potion.None", {})
		return false, Net.Reason.Empty
	end
	local potion = Rewards.PotionLuck
	StateService.set(actor, { "Potions", "luck" }, player.Potions.luck - 1)
	StateService.set(actor, { "Boosts", POTION_BOOST }, (player.Boosts[POTION_BOOST] or 0) + potion.Minutes * SECONDS_PER_MINUTE)
	notify(actor, "Potion.Used", { luck = potion.LuckBonus * 100, minutes = potion.Minutes })
	return true, Net.Reason.Ok
end

function RewardService.buyPotion(actor: Actor): (boolean, string)
	if PolicyFlags.isRestricted(actor) then
		return false, Net.Reason.NotAllowed
	end
	local price = Rewards.PotionLuck.GemPrice
	if not EconomyService.spend(actor, "Gems", price, EconomyService.Kind.Shop, POTION_SKU) then
		notify(actor, "Potion.Gems", { gems = price })
		return false, Net.Reason.CannotAfford
	end
	StateService.set(actor, { "Potions", "luck" }, data(actor).Potions.luck + 1)
	notify(actor, "Potion.Bought", {})
	return true, Net.Reason.Ok
end

-- The group pet is given once per account: leaving the group later keeps it, rejoining never gives a second.
function RewardService.checkGroupPet(actor: Actor): boolean
	local petId = Rewards.GroupJoin.Pet
	if not SocialService.inGroup(actor) or petOwnedBefore(actor, petId) then
		return false
	end
	local ok = pay(actor, { Kind = "pet", Value = petId }, GROUP_SKU, function() end, function() end)
	if ok then
		notify(actor, "Group.Pet", { pet = Pets.ById[petId].Name })
	end
	return ok
end

local function withActor(handler: (Actor, ...any) -> (boolean, string))
	return function(player: Player, ...: any)
		local actor = ActorService.get(player)
		if not actor or not actor.Data then
			return false, Net.Reason.NotReady
		end
		return handler(actor, ...)
	end
end

function RewardService.init()
	AdminService.register("setIndex", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		local wanted = math.clamp(math.floor(tonumber(arguments.Amount) or 0), 0, Pets.DistrictPetCount)
		local seen: { [string]: boolean } = {}
		local placed = 0
		for _, page in IndexBook.pages() do
			if page.Id == IndexBook.SPECIALS then
				continue
			end
			for _, id in page.Pets do
				if placed >= wanted then
					break
				end
				seen[id] = true
				placed += 1
			end
		end
		StateService.set(actor, { "Index" }, seen)
		if arguments.Flag then
			StateService.set(actor, { "IndexClaimed" }, {})
		end
		PetService.refresh(actor)
		PetService.IndexChanged:Fire(actor)
		return { Found = IndexBook.districtFound(seen), Milestones = #Rewards.IndexMilestones }
	end)
	AdminService.register("welcomeBack", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		local income = tonumber(arguments.Income)
		if income then
			data(actor).SavedIncome = math.max(0, income)
		end
		return RewardService.offerWelcome(actor, math.max(0, tonumber(arguments.Seconds) or 0)) or false
	end)
	-- Moves the last claims back in time instead of moving the clock, so a test never ages anything else.
	AdminService.register("setDaily", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		local at = ClockService.now()
		local hoursAgo = tonumber(arguments.Hours)
		setDaily(actor, {
			Streak = math.max(0, math.floor(tonumber(arguments.Amount) or data(actor).Daily.Streak)),
			LastClaimAt = if hoursAgo then at - hoursAgo * HOUR_SECONDS else data(actor).Daily.LastClaimAt,
			VipLastClaimAt = if hoursAgo then at - hoursAgo * HOUR_SECONDS else data(actor).Daily.VipLastClaimAt,
		})
		return RewardService.dailyState(actor)
	end)
	AdminService.register("claimDaily", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		local ok, reason = RewardService.claimDaily(actor, arguments.Flag == true)
		return { Ok = ok, Reason = reason, State = RewardService.dailyState(actor) }
	end)
	AdminService.register("claimPlaytime", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		local ok, reason = RewardService.claimPlaytime(actor, math.floor(tonumber(arguments.Amount) or 0))
		return { Ok = ok, Reason = reason }
	end)
	AdminService.register("addPlaytime", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		PlaytimeService.accrue(actor, math.max(0, tonumber(arguments.Amount) or 0))
		return PlaytimeService.sessionSeconds(actor)
	end)
	AdminService.register("redeemCode", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		local ok, reason = RewardService.redeemCode(actor, tostring(arguments.Text or ""))
		return { Ok = ok, Reason = reason }
	end)
	AdminService.register("potion", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		local ok, reason
		if arguments.Flag == true then
			ok, reason = RewardService.buyPotion(actor)
		else
			ok, reason = RewardService.usePotion(actor)
		end
		local player = data(actor)
		return { Ok = ok, Reason = reason, Potions = player.Potions.luck, Seconds = player.Boosts[POTION_BOOST] or 0 }
	end)
end

function RewardService.start()
	Net.on("ClaimIndex", withActor(RewardService.claimIndex))
	Net.on("ClaimWelcome", withActor(RewardService.claimWelcome))
	Net.on("ClaimDaily", withActor(RewardService.claimDaily))
	Net.on("ClaimPlaytime", withActor(RewardService.claimPlaytime))
	Net.on("RedeemCode", withActor(RewardService.redeemCode))
	Net.on("UsePotion", withActor(RewardService.usePotion))
	Net.on("BuyPotion", withActor(RewardService.buyPotion))
	Net.on("ClaimKeyChest", withActor(RewardService.claimKeyChest))
	SocialService.GroupChanged:Connect(function(actor: Actor, inGroup: boolean)
		if inGroup and actor.Data then
			RewardService.checkGroupPet(actor)
		end
	end)
	ActorService.Added:Connect(function(actor: Actor)
		local seen = DataService.previousSeenAt(actor)
		if seen > 0 then
			RewardService.offerWelcome(actor, ClockService.now() - seen)
		end
	end)
	-- Leaving without a tap still pays: the cash was earned.
	ActorService.Removing:Connect(function(actor: Actor)
		saveIncome(actor)
		local offer = welcomes[actor]
		if offer then
			payWelcome(actor, offer)
		end
		welcomes[actor] = nil
	end)
	DataService.onSave(function(saved: any)
		for _, actor in ActorService.all() do
			if actor.Data == saved then
				saveIncome(actor)
			end
		end
	end)
end

return RewardService

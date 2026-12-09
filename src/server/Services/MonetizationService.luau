--!strict
local AdService = game:GetService("AdService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Format = require(Shared.Format)
local Log = require(Shared.Log)
local Net = require(Shared.Net)
local ShopRules = require(Shared.ShopRules)
local Signal = require(Shared.Signal)
local Types = require(Shared.Types)
local Balance = require(Shared.Config.Balance) :: any
local Monetization = require(Shared.Config.Monetization) :: any
local Pets = require(Shared.Config.Pets) :: any
local Vehicles = require(Shared.Config.Vehicles) :: any
local ActorService = require(script.Parent.ActorService)
local AdminService = require(script.Parent.AdminService)
local AnalyticsHub = require(script.Parent.AnalyticsHub)
local ClockService = require(script.Parent.ClockService)
local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)
local EggService = require(script.Parent.EggService)
local IncubatorService = require(script.Parent.IncubatorService)
local PetService = require(script.Parent.PetService)
local PlaytimeService = require(script.Parent.PlaytimeService)
local PlotService = require(script.Parent.PlotService)
local PolicyFlags = require(script.Parent.PolicyFlags)
local RewardService = require(script.Parent.RewardService)
local SeasonService = require(script.Parent.SeasonService)
local ShowcaseService = require(script.Parent.ShowcaseService)
local SprintService = require(script.Parent.SprintService)
local StateService = require(script.Parent.StateService)
local TitleService = require(script.Parent.TitleService)
local VehicleService = require(script.Parent.VehicleService)

local MonetizationService = {}

type Actor = Types.Actor
export type Settle = {
	Profile: any,
	PurchaseId: string,
	Grant: () -> boolean,
	WaitSeconds: number?,
	Ended: (() -> boolean)?,
}
export type CatalogRow = { Kind: string, Id: string, Name: string, Description: string, ReferencePrice: any, RobloxId: any }

MonetizationService.GRANTED = "granted"
MonetizationService.NOT_PROCESSED = "not_processed"
MonetizationService.Granted = Signal.new() :: Signal.Signal<Actor, string>

local TAG = "MonetizationService"
local GRANTED = MonetizationService.GRANTED
local NOT_PROCESSED = MonetizationService.NOT_PROCESSED
local SKU_PREFIX = "robux_"
local PASS_GRANT_PREFIX = "pass_"
local STARTER_ORIGIN = "starter_pack"
local MEMBER_ORIGIN = "membership"
local SECONDS_PER_MINUTE = 60
local SUBSCRIPTION = Monetization.Subscription
local FUNNEL = Monetization.FunnelName
local FUNNEL_STEPS = { view = 1, tap = 2, prompt = 3, granted = 4 }
local CUSTOM_STEPS: { [string]: string } = { tab = "shop_tab", details = "shop_details" }
local SERVER_KINDS: { [string]: boolean } = { server_luck = true, server_cash = true }
local PERSONAL_KINDS: { [string]: boolean } = { personal_luck = true, personal_cash = true }
local CASH_BOOST = "cash_boost"

local passCars: { [string]: { string } } = {}
local carPass: { [string]: string } = {}
for id, row in Vehicles.ById do
	local grant = row.Grant
	if type(grant) == "string" and string.sub(grant, 1, #PASS_GRANT_PREFIX) == PASS_GRANT_PREFIX then
		local pass = string.sub(grant, #PASS_GRANT_PREFIX + 1)
		passCars[pass] = passCars[pass] or {}
		table.insert(passCars[pass], id)
		carPass[id] = pass
	end
end

-- Bought (not a free trial) per player, from `GetPassOwnershipAsync().Owned`: what a gift is checked against.
local bought: { [number]: { [string]: boolean } } = {}
local recheckThreads: { [number]: thread } = {}
local funnelRuns: { [number]: number } = {}
local promptsOpened = 0
local thanked: { [string]: boolean } = {}
local connections: { any } = {}

local function data(actor: Actor): Types.PlayerData
	return actor.Data :: Types.PlayerData
end

local function notify(actor: Actor, key: string, values: { [string]: any }?)
	if actor.Player then
		Net.fire("Notice", actor.Player, key, values or {})
	end
end

local function displayName(actor: Actor): string
	return if actor.Player then actor.Player.DisplayName else actor.Name
end

function MonetizationService.itemName(id: string): string
	local item = ShopRules.item(id)
	if not item then
		return id
	end
	return Copy.row(item.Row, "Name")
end

-- Analytics: view, tap, prompt and grant are funnel steps; a tab or Details is a custom event.
local function funnel(actor: Actor, step: string, id: string?)
	local custom = CUSTOM_STEPS[step]
	if custom then
		AnalyticsHub.custom(actor, custom, nil, if id then { id } else nil)
		return
	end
	local index = FUNNEL_STEPS[step]
	if not index then
		return
	end
	if step == "view" then
		funnelRuns[actor.UserId] = (funnelRuns[actor.UserId] or 0) + 1
	end
	local run = `{actor.UserId}_{funnelRuns[actor.UserId] or 0}`
	AnalyticsHub.funnel(actor, FUNNEL, run, index, if id then `{step}_{id}` else step)
end

-- The pass-only cars: granted while the pass lasts, kept in the garage, driven only with the pass.
local function mayDrivePassCar(actor: Actor, id: string): boolean
	local pass = carPass[id]
	return pass == nil or EconomyService.hasPass(actor, pass)
end

-- After any pass or membership change: cars, incubators, the home model, followers and income follow the new perks.
local function afterPerks(actor: Actor)
	if not actor.Data then
		return
	end
	for pass, cars in passCars do
		if EconomyService.hasPass(actor, pass) then
			for _, car in cars do
				VehicleService.grant(actor, car)
			end
		end
	end
	local active = data(actor).Vehicles.Active
	if active and active ~= "" and not VehicleService.mayDrive(actor, active) then
		local best = VehicleService.bestAllowed(actor)
		if best then
			VehicleService.setActive(actor, best)
		end
	end
	if IncubatorService.fitSlots(actor) then
		PlotService.refresh(actor, false)
	end
	PetService.refresh(actor)
end

function MonetizationService.setPass(actor: Actor, passId: string, on: boolean)
	if not ShopRules.pass(passId) then
		error("no pass named " .. tostring(passId), 0)
	end
	local before = EconomyService.hasPass(actor, passId)
	EconomyService.setPass(actor, passId, on)
	if EconomyService.hasPass(actor, passId) ~= before then
		afterPerks(actor)
	end
end

local function ownership(player: Player, passId: number): (boolean?, boolean?)
	local ok, result = pcall(function()
		return (MarketplaceService :: any):GetPassOwnershipAsync(player, passId)
	end)
	if ok and type(result) == "table" then
		return result.Active == true, result.Owned == true
	end
	local fallbackOk, owns = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(player.UserId, passId)
	end)
	if fallbackOk then
		return owns == true, owns == true
	end
	Log.info(TAG, "Pass %d could not be checked for %s: %s", passId, player.Name, tostring(owns))
	return nil, nil
end

-- A failed check keeps the last answer: a short outage must not take a paid perk away mid session.
local function checkPasses(actor: Actor)
	local player = actor.Player
	if not player then
		return
	end
	for _, row in Monetization.Passes do
		if row.GamePassId == 0 then
			continue
		end
		local active, owned = ownership(player, row.GamePassId)
		if not ActorService.isActive(actor) then
			return
		end
		if active ~= nil then
			bought[actor.UserId] = bought[actor.UserId] or {}
			bought[actor.UserId][row.Id] = owned == true
			MonetizationService.setPass(actor, row.Id, active == true)
		end
	end
end

function MonetizationService.ownsForGift(actor: Actor, passId: string): boolean
	local gifted = data(actor).Purchases.GiftedPasses[passId] == true
	local own = bought[actor.UserId]
	return gifted or (own ~= nil and own[passId] == true)
end

local function givePet(actor: Actor, petId: string, origin: string): string?
	local uid = PetService.add(actor, {
		Id = petId,
		Finish = "Normal",
		Size = "Regular",
		Auras = {},
		Favorite = false,
		Bonded = true,
		Paid = "none",
		Origin = origin,
		HatchedAt = ClockService.now(),
		Slot = nil,
	}, true)
	if uid then
		PetService.addToIndex(actor, petId)
		PetService.refresh(actor)
	end
	return uid
end

-- The car, pet and title of the membership arrive once and stay when it ends.
local function grantMemberOnce(actor: Actor)
	local purchases = data(actor).Purchases
	if purchases.MemberGranted then
		return
	end
	local grants = SUBSCRIPTION.GrantsOnce
	VehicleService.grant(actor, grants.Vehicle, true)
	givePet(actor, grants.Pet, MEMBER_ORIGIN)
	StateService.set(actor, { "Cosmetics", "Titles", grants.Title }, true)
	StateService.set(actor, { "Purchases", "MemberGranted" }, true)
	TitleService.check(actor)
	DataService.save(actor)
end

function MonetizationService.setSubscribed(actor: Actor, on: boolean)
	local was = EconomyService.isMember(actor)
	if on then
		grantMemberOnce(actor)
	end
	if was == on then
		return
	end
	EconomyService.setMember(actor, on)
	notify(actor, if on then "Shop.MemberOn" else "Shop.MemberEnded", {
		car = Vehicles.ById[SUBSCRIPTION.GrantsOnce.Vehicle].Name,
		pet = Pets.ById[SUBSCRIPTION.GrantsOnce.Pet].Name,
	})
	afterPerks(actor)
	RewardService.refreshWelcome(actor)
end

local function checkMember(actor: Actor)
	local player = actor.Player
	if not player or SUBSCRIPTION.SubscriptionId == "" then
		return
	end
	local ok, status = pcall(function()
		return MarketplaceService:GetUserSubscriptionStatusAsync(player, SUBSCRIPTION.SubscriptionId)
	end)
	if not ok or type(status) ~= "table" then
		Log.info(TAG, "Membership of %s could not be checked: %s", player.Name, tostring(status))
		return
	end
	if ActorService.isActive(actor) then
		MonetizationService.setSubscribed(actor, status.IsSubscribed == true)
	end
end

function MonetizationService.context(actor: Actor, recipient: Actor?): ShopRules.Context
	local flags = PolicyFlags.get(actor)
	local player = data(actor)
	local passes: { [string]: boolean } = {}
	for _, row in Monetization.Passes do
		if EconomyService.hasPass(actor, row.Id) then
			passes[row.Id] = true
		end
	end
	local context: ShopRules.Context = {
		Known = flags.Known,
		Restricted = flags.PaidRandomRestricted,
		SubscriptionAllowed = flags.SubscriptionAllowed,
		AdsAllowed = flags.AdsAllowed,
		Passes = passes,
		Member = EconomyService.isMember(actor),
		ProductCounts = player.Purchases.ProductCounts,
		StarterPack = player.Purchases.StarterPack,
		EggCount = EggService.inventoryCount(actor),
		SprintLevel = player.Sprint.Level,
		Season = SeasonService.entry(actor),
		HatchLongest = IncubatorService.longestLeft(actor),
		HasPlot = PlotService.plotOf(actor) ~= nil,
	}
	if recipient and recipient.Data then
		local owned: { [string]: boolean } = {}
		for _, row in Monetization.Passes do
			if MonetizationService.ownsForGift(recipient, row.Id) then
				owned[row.Id] = true
			end
		end
		context.Recipient = { Passes = owned, Restricted = PolicyFlags.isRestricted(recipient) }
	end
	return context
end

local function holds(list: any, id: string): boolean
	return type(list) == "table" and table.find(list, id) ~= nil
end

local function savedHolds(saved: any, id: string): boolean
	return type(saved) == "table" and type(saved.Purchases) == "table" and holds(saved.Purchases.ReceiptIds, id)
end

local function waitForSave(profile: any, id: string, seconds: number, ended: (() -> boolean)?): string
	local thread = coroutine.running()
	local result: boolean? = nil
	local waiting = false
	local listeners: { any } = {}
	local timer: thread? = nil
	local function finish(landed: boolean, fromTimer: boolean?)
		if result ~= nil then
			return
		end
		result = landed
		for _, listener in listeners do
			listener:Disconnect()
		end
		if timer and not fromTimer then
			task.cancel(timer)
		end
		-- A save can land inside Save itself, before this thread yields: then there is nothing to resume.
		if waiting then
			task.defer(thread)
		end
	end
	table.insert(listeners, profile.OnAfterSave:Connect(function(saved: any)
		if savedHolds(saved, id) then
			finish(true)
		end
	end))
	if profile.OnSessionEnd then
		table.insert(listeners, profile.OnSessionEnd:Connect(function()
			finish(false)
		end))
	end
	timer = task.delay(seconds, function()
		finish(false, true)
	end)
	if ended and ended() then
		finish(false)
	else
		profile:Save()
	end
	if result == nil then
		waiting = true
		coroutine.yield()
	end
	return if result == true then GRANTED else NOT_PROCESSED
end

-- `09-MONETIZATION.md` section 6, steps 1 to 6, on any profile: the unit test passes a fake one whose save never lands.
function MonetizationService.settle(args: Settle): string
	local profile = args.Profile
	if not profile or type(profile.Data) ~= "table" then
		return NOT_PROCESSED
	end
	local id = args.PurchaseId
	if savedHolds(profile.LastSavedData, id) then
		return GRANTED
	end
	if profile.IsActive and not profile:IsActive() then
		return NOT_PROCESSED
	end
	local live = profile.Data.Purchases.ReceiptIds
	if not holds(live, id) then
		if not args.Grant() then
			return NOT_PROCESSED
		end
		table.insert(live, id)
		while #live > Balance.ReceiptHistoryMax do
			table.remove(live, 1)
		end
	end
	return waitForSave(profile, id, args.WaitSeconds or Balance.ReceiptSaveWaitSeconds, args.Ended)
end

local function addCount(actor: Actor, kind: string)
	local counts = data(actor).Purchases.ProductCounts
	StateService.set(actor, { "Purchases", "ProductCounts", kind }, (counts[kind] or 0) + 1)
end

-- A bought egg is kept even past a full inventory: the shop refuses before the prompt, and a receipt never loses one.
local function addPaidEggs(actor: Actor, eggId: string, count: number)
	local owned = StateService.get(actor, { "Eggs", eggId }) or { Free = 0, Paid = 0 }
	StateService.set(actor, { "Eggs", eggId }, { Free = owned.Free, Paid = owned.Paid + count })
	EggService.InventoryChanged:Fire(actor)
end

local function addBoost(actor: Actor, id: string, seconds: number)
	StateService.set(actor, { "Boosts", id }, (data(actor).Boosts[id] or 0) + seconds)
	PetService.refresh(actor)
end

local function announceBoost(actor: Actor, row: any)
	local endsAt = StateService.getWorld({ "BoostEnds", row.Id })
	for _, other in ActorService.all() do
		if other.Player and not (row.Kind == "server_luck" and PolicyFlags.isRestricted(other)) then
			Net.fire("ServerBoost", other.Player, {
				Id = row.Id,
				Buyer = displayName(actor),
				BuyerId = actor.UserId,
				EndsAt = endsAt,
				Mine = other == actor,
			})
		end
	end
end

local function grantGift(actor: Actor, row: any): boolean
	local target = data(actor).Purchases.GiftTo[row.Id]
	local recipient = if target then ActorService.byUserId(target) else nil
	if not recipient or not recipient.Data then
		Log.info(TAG, "Gift %s from %s waits: the player it is for is not here", row.Id, actor.Name)
		return false
	end
	StateService.set(recipient, { "Purchases", "GiftedPasses", row.Payload }, true)
	StateService.set(actor, { "Purchases", "GiftTo", row.Id }, nil)
	EconomyService.PerksChanged:Fire(recipient)
	afterPerks(recipient)
	DataService.save(recipient)
	local pass = MonetizationService.itemName(row.Payload)
	notify(actor, "Shop.Gifted", { pass = pass, player = displayName(recipient) })
	notify(recipient, "Shop.GiftReceived", { pass = pass, player = displayName(actor) })
	return true
end

local function grantStarter(actor: Actor, row: any): boolean
	local pack = row.Payload
	if not givePet(actor, pack.Pet, STARTER_ORIGIN) then
		return false
	end
	SprintService.addLevels(actor, pack.SprintLevels)
	addBoost(actor, CASH_BOOST, pack.CashBoostMinutes * SECONDS_PER_MINUTE)
	StateService.set(actor, { "Cosmetics", "PaintFinishes", pack.PaintFinish }, true)
	StateService.set(actor, { "Purchases", "StarterPack" }, true)
	return true
end

-- One grant per product kind (`09-MONETIZATION.md` section 5). False leaves the receipt for a later retry.
local function grantProduct(actor: Actor, row: any): boolean
	local kind = row.Kind
	local sku = SKU_PREFIX .. row.Id
	local purchase = EconomyService.Kind.Purchase
	local name = MonetizationService.itemName(row.Id)
	if kind == "cash_minutes" then
		local cash = RewardService.cashMinutesValue(actor, row.Payload)
		if not EconomyService.add(actor, "Cash", cash, purchase, sku) then
			return false
		end
		notify(actor, "Shop.Cash", { item = name, cash = Format.cash(cash) })
	elseif kind == "egg" then
		addPaidEggs(actor, row.Payload.Egg, row.Payload.Count)
		notify(actor, "Shop.Eggs", { item = name })
	elseif SERVER_KINDS[kind] then
		EconomyService.startServerBoost(row.Id, row.Payload.Minutes * SECONDS_PER_MINUTE, actor.UserId)
		for _, other in ActorService.all() do
			if other.Data then
				PetService.refresh(other)
			end
		end
		announceBoost(actor, row)
	elseif PERSONAL_KINDS[kind] then
		addBoost(actor, row.Id, row.Payload.Minutes * SECONDS_PER_MINUTE)
		notify(actor, "Shop.Boost", { item = name, minutes = row.Payload.Minutes })
	elseif kind == "hatch_now" then
		local count = IncubatorService.finishWithin(actor, row.Payload.MaxSeconds)
		notify(actor, "Shop.HatchNow", { count = count })
	elseif kind == "sprint_levels" then
		SprintService.addLevels(actor, row.Payload)
		notify(actor, "Shop.Sprint", { level = data(actor).Sprint.Level })
	elseif kind == "gate_lock_minutes" then
		ShowcaseService.lockdown(actor, row.Payload * SECONDS_PER_MINUTE)
		notify(actor, "Shop.Lockdown", { minutes = row.Payload })
	elseif kind == "showcase_slot" then
		StateService.set(actor, { "Home", "ExtraStands" }, (data(actor).Home.ExtraStands or 0) + row.Payload)
		PlotService.refresh(actor, false)
		PetService.refresh(actor)
		notify(actor, "Shop.Stand", {})
	elseif kind == "pet_storage" then
		StateService.set(actor, { "PetStorageExtra" }, data(actor).PetStorageExtra + row.Payload)
		PetService.refresh(actor)
		notify(actor, "Shop.Storage", { count = row.Payload })
	elseif kind == "starter_pack" then
		if not grantStarter(actor, row) then
			return false
		end
		notify(actor, "Shop.Starter", {})
	elseif kind == "season_premium" then
		SeasonService.setPremium(actor, true)
	elseif kind == "season_tiers" then
		SeasonService.addTiers(actor, row.Payload)
	elseif kind == "gift_pass" then
		if not grantGift(actor, row) then
			return false
		end
	elseif kind == "ad_reward" then
		RewardService.doubleWelcome(actor)
	else
		Log.warn(TAG, "No grant for product kind %s", tostring(kind))
		return false
	end
	addCount(actor, kind)
	return true
end

-- The test bus and the receipt handler both come here: one grant per purchase id, saved before it answers granted.
function MonetizationService.receipt(actor: Actor, productId: string, purchaseId: string, waitSeconds: number?): string
	local row = ShopRules.product(productId)
	if not row or not actor.Data then
		return NOT_PROCESSED
	end
	local result = MonetizationService.settle({
		Profile = actor.Profile,
		PurchaseId = purchaseId,
		Grant = function()
			return grantProduct(actor, row)
		end,
		WaitSeconds = waitSeconds,
		Ended = function()
			return not ActorService.isActive(actor)
		end,
	})
	if result == GRANTED then
		funnel(actor, "granted", row.Id)
		MonetizationService.Granted:Fire(actor, row.Id)
	end
	return result
end

local function onReceipt(info: any): string
	local productId = ShopRules.fromProductId(tonumber(info.ProductId) or 0)
	local player = Players:GetPlayerByUserId(info.PlayerId)
	local actor = if player then ActorService.get(player) else nil
	if not actor or not actor.Data or not actor.Profile then
		return NOT_PROCESSED
	end
	if not productId then
		Log.warn(TAG, "A receipt names product %s, which is not in Config", tostring(info.ProductId))
		return NOT_PROCESSED
	end
	return MonetizationService.receipt(actor, productId, tostring(info.PurchaseId))
end

local function bindReceipts()
	local bound, why = pcall(function()
		MarketplaceService:BindReceiptHandler(Enum.ReceiptType.DeveloperProduct, function(info: any)
			return if onReceipt(info) == GRANTED then Enum.ReceiptDecision.Processed else Enum.ReceiptDecision.NotProcessedYet
		end)
	end)
	if bound then
		return
	end
	Log.info(TAG, "BindReceiptHandler failed (%s); ProcessReceipt is used", tostring(why))
	MarketplaceService.ProcessReceipt = function(info: any)
		return if onReceipt(info) == GRANTED
			then Enum.ProductPurchaseDecision.PurchaseGranted
			else Enum.ProductPurchaseDecision.NotProcessedYet
	end
end

function MonetizationService.buy(actor: Actor, itemId: string, recipientId: number?): (boolean, string)
	local item = ShopRules.item(itemId)
	if not item or not actor.Data then
		return false, Net.Reason.NotFound
	end
	local gift = item.Kind == "product" and item.Row.Kind == "gift_pass"
	local recipient: Actor? = nil
	if gift then
		recipient = if recipientId then ActorService.byUserId(recipientId) else nil
		if not recipient or recipient == actor or not recipient.Data then
			return false, ShopRules.Reason.NoRecipient
		end
	end
	local blocker = ShopRules.blocker(item, MonetizationService.context(actor, recipient))
	if blocker then
		return false, blocker
	end
	local player = actor.Player
	if not player then
		return false, Net.Reason.NotReady
	end
	if gift and recipient then
		StateService.set(actor, { "Purchases", "GiftTo", item.Id }, recipient.UserId)
	end
	funnel(actor, "prompt", item.Id)
	promptsOpened += 1
	local robloxId = ShopRules.robloxId(item)
	local ok, why = pcall(function()
		if item.Kind == "pass" then
			MarketplaceService:PromptGamePassPurchase(player, robloxId)
		elseif item.Kind == "membership" then
			MarketplaceService:PromptSubscriptionPurchase(player, robloxId)
		else
			MarketplaceService:PromptProductPurchase(player, robloxId)
		end
	end)
	if not ok then
		Log.warn(TAG, "The prompt for %s did not open: %s", item.Id, tostring(why))
		return false, Net.Reason.Failed
	end
	return true, Net.Reason.Ok
end

-- For the gift sheet: each other player here, and for each gift whether it can go to them.
function MonetizationService.giftTargets(actor: Actor): { any }
	local list = {}
	for _, other in ActorService.all() do
		if other == actor or not other.Data or (not other.Player and not RunService:IsStudio()) then
			continue
		end
		local context = MonetizationService.context(actor, other)
		local gifts: { [string]: string } = {}
		for _, row in Monetization.Products do
			if row.Kind == "gift_pass" then
				gifts[row.Id] = ShopRules.blocker(ShopRules.item(row.Id) :: any, context) or Net.Reason.Ok
			end
		end
		table.insert(list, { UserId = other.UserId, Name = displayName(other), Gifts = gifts })
	end
	table.sort(list, function(a, b)
		return a.Name < b.Name
	end)
	return list
end

function MonetizationService.thank(actor: Actor, boostId: string): boolean
	local row = ShopRules.product(boostId)
	local endsAt = StateService.getWorld({ "BoostEnds", boostId })
	local buyerId = StateService.getWorld({ "BoostBuyers", boostId })
	if not row or not SERVER_KINDS[row.Kind] or type(endsAt) ~= "number" or buyerId == actor.UserId then
		return false
	end
	local key = `{boostId}_{endsAt}_{actor.UserId}`
	if thanked[key] then
		return false
	end
	thanked[key] = true
	local buyer = if type(buyerId) == "number" then ActorService.byUserId(buyerId) else nil
	if buyer then
		notify(buyer, "Shop.Thanked", { player = displayName(actor) })
	end
	return true
end

function MonetizationService.canDouble(actor: Actor): boolean
	local item = ShopRules.item("ad_double_offline")
	return Monetization.RewardedAdsEnabled == true and item ~= nil and ShopRules.isListed(item) and actor.Player ~= nil
end

function MonetizationService.watchAd(actor: Actor): (boolean, string)
	if not MonetizationService.canDouble(actor) then
		return false, Net.Reason.NotAllowed
	end
	local row = ShopRules.product("ad_double_offline")
	local player = actor.Player :: Player
	local ok, why = pcall(function()
		local reward = AdService:CreateAdRewardFromDevProductId(row.ProductId)
		return AdService:ShowRewardedVideoAdAsync(player, reward)
	end)
	if not ok then
		Log.info(TAG, "The rewarded ad did not play for %s: %s", player.Name, tostring(why))
		return false, Net.Reason.Failed
	end
	return true, Net.Reason.Ok
end

-- The catalog sheet for Brandon (`09-MONETIZATION.md` section 8): names and descriptions with every number filled in.
function MonetizationService.catalog(): { CatalogRow }
	local rows: { CatalogRow } = {}
	for _, row in Monetization.Passes do
		table.insert(rows, {
			Kind = "pass",
			Id = row.Id,
			Name = Copy.row(row, "Name"),
			Description = Copy.row(row, "Description"),
			ReferencePrice = row.ReferencePrice,
			RobloxId = row.GamePassId,
		})
	end
	for _, row in Monetization.Products do
		table.insert(rows, {
			Kind = row.Kind,
			Id = row.Id,
			Name = Copy.row(row, "Name"),
			Description = Copy.row(row, "Description"),
			ReferencePrice = row.ReferencePrice,
			RobloxId = row.ProductId,
		})
	end
	local benefits = {}
	for index in SUBSCRIPTION.Benefits do
		table.insert(benefits, Copy.row(SUBSCRIPTION, "Benefits", index))
	end
	table.insert(rows, {
		Kind = "membership",
		Id = SUBSCRIPTION.Id,
		Name = SUBSCRIPTION.Name,
		Description = table.concat(benefits, " "),
		ReferencePrice = `{SUBSCRIPTION.ReferencePrice} or {SUBSCRIPTION.RobuxAlternative} Robux`,
		RobloxId = SUBSCRIPTION.SubscriptionId,
	})
	return rows
end

-- The catalog sync check: ids still zero, and live prices more than the tolerance away from ReferencePrice.
function MonetizationService.syncCheck(): { Missing: { string }, PriceDrift: { string } }
	local missing, drift = {}, {}
	local function check(id: string, robloxId: number, infoType: Enum.InfoType, reference: number)
		if robloxId == 0 then
			table.insert(missing, id)
			return
		end
		local ok, info = pcall(function()
			return MarketplaceService:GetProductInfoAsync(robloxId, infoType)
		end)
		local price = if ok and type(info) == "table" then tonumber(info.PriceInRobux) else nil
		if price and reference > 0 and math.abs(price - reference) / reference > Monetization.SyncPriceTolerance then
			table.insert(drift, `{id}: live {price}, reference {reference}`)
		end
	end
	for _, row in Monetization.Passes do
		check(row.Id, row.GamePassId, Enum.InfoType.GamePass, row.ReferencePrice)
	end
	for _, row in Monetization.Products do
		check(row.Id, row.ProductId, Enum.InfoType.Product, row.ReferencePrice)
	end
	if SUBSCRIPTION.SubscriptionId == "" then
		table.insert(missing, SUBSCRIPTION.Id)
	end
	return { Missing = missing, PriceDrift = drift }
end

local function withActor(handler: (Actor, ...any) -> ...any)
	return function(player: Player, ...: any)
		local actor = ActorService.get(player)
		if not actor or not actor.Data then
			return false, Net.Reason.NotReady
		end
		return handler(actor, ...)
	end
end

local function registerCommands()
	AdminService.register("grantPass", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		MonetizationService.setPass(actor, tostring(arguments.Pass), arguments.On ~= false)
		return EconomyService.hasPass(actor, arguments.Pass)
	end)
	AdminService.register("setSubscribed", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		MonetizationService.setSubscribed(actor, arguments.On ~= false)
		return EconomyService.isMember(actor)
	end)
	AdminService.register("setMember", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		MonetizationService.setSubscribed(actor, arguments.On ~= false)
		return EconomyService.isMember(actor)
	end)
	AdminService.register("simulateReceipt", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		local purchaseId = tostring(arguments.PurchaseId or `test_{os.clock()}`)
		local result = MonetizationService.receipt(actor, tostring(arguments.Id), purchaseId, tonumber(arguments.Wait))
		return { Result = result, PurchaseId = purchaseId, Receipts = #data(actor).Purchases.ReceiptIds }
	end)
	AdminService.register("shopCheck", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		local other = if arguments.Other then AdminService.target({ Target = arguments.Other }, nil) else nil
		local item = ShopRules.item(tostring(arguments.Id))
		if not item then
			error("no shop item " .. tostring(arguments.Id), 0)
		end
		local context = MonetizationService.context(actor, other)
		return { Blocker = ShopRules.blocker(item, context) or false, Rule = ShopRules.ruleBlocker(item, context) or false }
	end)
	AdminService.register("buy", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		local other = if arguments.Other then AdminService.target({ Target = arguments.Other }, nil) else nil
		local ok, reason = MonetizationService.buy(actor, tostring(arguments.Id), if other then other.UserId else nil)
		return { Ok = ok, Reason = reason }
	end)
	-- G15.1: every pass, product and the membership granted through the test path, with what changed for the player.
	AdminService.register("grantTable", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		local quiet = { "Session.PlaySeconds", "Data.PlaytimeSeconds", "Session.Income", "Data.Stats", "Data.Purchases.ReceiptIds", "Data.Purchases.Funnel", "Data.Quests", "Data.Seasons" }
		local function flatten(value: any, prefix: string, into: { [string]: any })
			if type(value) == "table" then
				for key, child in value do
					flatten(child, prefix .. "." .. tostring(key), into)
				end
			else
				into[prefix] = value
			end
		end
		local recipient = if arguments.Recipient then AdminService.target({ Target = arguments.Recipient }, nil) else nil
		local function snapshot(who: Actor?): { [string]: any }
			local subject = who or actor
			local flat = {}
			flatten(subject.Data, "Data", flat)
			flatten(StateService.get(subject, { "Session" }), "Session", flat)
			local free, bought, total = IncubatorService.luck(subject)
			flat["Probe.Multiplier"] = EconomyService.multiplier(subject)
			flat["Probe.Luck"] = `{free}/{bought}/{total}`
			flat["Probe.Followers"] = PetService.followerCap(subject)
			flat["Probe.Incubators"] = IncubatorService.slotCount(subject)
			flat["Probe.HatchSeconds"] = IncubatorService.duration(subject, tostring(arguments.Egg or "green_egg"))
			return flat
		end
		local function changes(before: { [string]: any }, after: { [string]: any }): { string }
			local list = {}
			local keys: { [string]: boolean } = {}
			for key in before do
				keys[key] = true
			end
			for key in after do
				keys[key] = true
			end
			for key in keys do
				local skip = false
				for _, prefix in quiet do
					if string.sub(key, 1, #prefix) == prefix then
						skip = true
					end
				end
				if not skip and before[key] ~= after[key] then
					table.insert(list, `{key}: {tostring(before[key])} -> {tostring(after[key])}`)
				end
			end
			table.sort(list)
			return list
		end
		local rows = {}
		for _, row in Monetization.Passes do
			local before = snapshot()
			MonetizationService.setPass(actor, row.Id, true)
			table.insert(rows, { Id = row.Id, Kind = "pass", Changes = changes(before, snapshot()) })
			if arguments.Keep ~= true then
				MonetizationService.setPass(actor, row.Id, false)
			end
		end
		for _, row in Monetization.Products do
			local gift = row.Kind == "gift_pass" and recipient ~= nil
			if gift then
				StateService.set(actor, { "Purchases", "GiftTo", row.Id }, (recipient :: Actor).UserId)
			end
			local before = snapshot()
			local recipientBefore = if gift then snapshot(recipient) else nil
			local result = MonetizationService.receipt(actor, row.Id, `grant_table_{row.Id}_{os.clock()}`, tonumber(arguments.Wait))
			local entry: any = { Id = row.Id, Kind = row.Kind, Result = result, Changes = changes(before, snapshot()) }
			if recipientBefore then
				entry.RecipientChanges = changes(recipientBefore, snapshot(recipient))
			end
			table.insert(rows, entry)
		end
		local before = snapshot()
		MonetizationService.setSubscribed(actor, true)
		table.insert(rows, { Id = Monetization.Subscription.Id, Kind = "membership", Changes = changes(before, snapshot()) })
		return rows
	end)
	AdminService.register("shopPrompts", function()
		return promptsOpened
	end)
	AdminService.register("printCatalog", function()
		return MonetizationService.catalog()
	end)
	AdminService.register("catalogCheck", function()
		return MonetizationService.syncCheck()
	end)
	AdminService.register("giftTargets", function(arguments, caller)
		return MonetizationService.giftTargets(AdminService.target(arguments, caller))
	end)
end

function MonetizationService.init()
	registerCommands()
	VehicleService.setDriveRule(mayDrivePassCar)
	RewardService.setDoubleRule(MonetizationService.canDouble)
end

local function recheckLoop(actor: Actor)
	while ActorService.isActive(actor) do
		task.wait(Monetization.PassRecheckSeconds)
		if not ActorService.isActive(actor) then
			break
		end
		checkPasses(actor)
	end
end

local function joined(actor: Actor)
	if not actor.Data then
		return
	end
	afterPerks(actor)
	if not actor.Player then
		return
	end
	task.spawn(checkPasses, actor)
	task.spawn(checkMember, actor)
	recheckThreads[actor.UserId] = task.spawn(recheckLoop, actor)
end

function MonetizationService.start()
	bindReceipts()
	table.insert(connections, ActorService.Added:Connect(joined))
	for _, actor in ActorService.all() do
		joined(actor)
	end
	table.insert(connections, ActorService.Removing:Connect(function(actor: Actor)
		local thread = recheckThreads[actor.UserId]
		if thread then
			recheckThreads[actor.UserId] = nil
			pcall(task.cancel, thread)
		end
		bought[actor.UserId] = nil
		funnelRuns[actor.UserId] = nil
	end))
	table.insert(connections, MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, passId: number, purchased: boolean)
		local actor = ActorService.get(player)
		if actor and purchased and ShopRules.fromPassId(passId) then
			checkPasses(actor)
		end
	end))
	table.insert(connections, Players.UserSubscriptionStatusChanged:Connect(function(player: Player, subscriptionId: string)
		local actor = ActorService.get(player)
		if actor and subscriptionId == SUBSCRIPTION.SubscriptionId then
			checkMember(actor)
		end
	end))
	table.insert(connections, PolicyFlags.Changed:Connect(function(actor: Actor)
		if actor.Data then
			IncubatorService.autoFill(actor)
			PetService.refresh(actor)
		end
	end))
	table.insert(connections, PlaytimeService.BoostEnded:Connect(function(actor: Actor)
		if actor.Data then
			PetService.refresh(actor)
		end
	end))
	table.insert(connections, EconomyService.ServerBoostEnded:Connect(function()
		for _, actor in ActorService.all() do
			if actor.Data then
				PetService.refresh(actor)
			end
		end
	end))
	Net.on("Buy", withActor(MonetizationService.buy))
	Net.on("GiftTargets", withActor(function(actor: Actor)
		return true, MonetizationService.giftTargets(actor)
	end))
	Net.on("WatchAd", withActor(MonetizationService.watchAd))
	Net.on("ShopStep", function(player: Player, step: string, id: string?)
		local actor = ActorService.get(player)
		if actor then
			funnel(actor, step, id)
			-- The Starter Pack's "New" tag on the Shop button shows once: the first look at the Shop retires it.
			if step == "view" and actor.Data and not data(actor).Purchases.StarterTagSeen then
				StateService.set(actor, { "Purchases", "StarterTagSeen" }, true)
			end
		end
	end)
	Net.on("ThankBoost", function(player: Player, boostId: string)
		local actor = ActorService.get(player)
		if actor then
			MonetizationService.thank(actor, boostId)
		end
	end)
	if RunService:IsStudio() then
		task.spawn(function()
			local report = MonetizationService.syncCheck()
			Log.info(TAG, "Catalog sync check: %d items without an id, %d prices off reference", #report.Missing, #report.PriceDrift)
		end)
	end
end

function MonetizationService.stop()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	for userId, thread in recheckThreads do
		pcall(task.cancel, thread)
		recheckThreads[userId] = nil
	end
end

return MonetizationService

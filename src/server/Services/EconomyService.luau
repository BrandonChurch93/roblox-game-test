--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Formulas = require(Shared.Formulas)
local IndexBook = require(Shared.IndexBook)
local LiveConfig = require(Shared.LiveConfig)
local Log = require(Shared.Log)
local Signal = require(Shared.Signal)
local Types = require(Shared.Types)
local Balance = require(Shared.Config.Balance) :: any
local Monetization = require(Shared.Config.Monetization) :: any
local Season = require(Shared.Config.Season) :: any
local ActorService = require(script.Parent.ActorService)
local AnalyticsHub = require(script.Parent.AnalyticsHub)
local DataService = require(script.Parent.DataService)
local SocialService = require(script.Parent.SocialService)
local StateService = require(script.Parent.StateService)

local EconomyService = {}

type Actor = Types.Actor

EconomyService.PerksChanged = Signal.new() :: Signal.Signal<Actor>
EconomyService.ServerBoostEnded = Signal.new() :: Signal.Signal<string>
export type Currency = "Cash" | "Gems" | "BossTokens" | "FestivalTokens"
export type LogEntry = {
	UserId: number,
	Source: boolean,
	Currency: string,
	Amount: number,
	Balance: number,
	Kind: string,
	Sku: string?,
}

local TAG = "EconomyService"
local VIP_PASS = "vip"
local PUBLIC_VIP = "Vip"
local PUBLIC_MEMBER = "Member"
local transactionTypes = Enum.AnalyticsEconomyTransactionType

EconomyService.Kind = {
	Gameplay = transactionTypes.Gameplay.Name,
	Shop = transactionTypes.Shop.Name,
	TimedReward = transactionTypes.TimedReward.Name,
	Onboarding = transactionTypes.Onboarding.Name,
	Purchase = transactionTypes.IAP.Name,
	ContextualPurchase = transactionTypes.ContextualPurchase.Name,
	Admin = "Admin",
	RankUp = "RankUp",
	Trade = "Trade",
}

local INCOME_SKU = "pet_income"

local log: { LogEntry } = {}
local pendingIncome: { [number]: number } = {}
local PARTY_CASH = "party_cash"
local CASH_BOOST = "cash_boost"
local DOUBLE_CASH_PASS = "cash_x2"
local SERVER_BOOST_KINDS = { server_luck = true, server_cash = true }
local serverBoostEnds: { [string]: number } = {}
local lastIncomeLog: { [number]: number } = {}

local function path(currency: Currency): { string }
	if currency == "FestivalTokens" then
		return { "Seasons", Season.Id, "Tokens" }
	end
	return { currency }
end

local function valid(amount: number): boolean
	return type(amount) == "number" and amount == amount and amount >= 0 and amount < math.huge
end

local function record(actor: Actor, isSource: boolean, currency: Currency, amount: number, balance: number, kind: string, sku: string?)
	table.insert(log, {
		UserId = actor.UserId,
		Source = isSource,
		Currency = currency,
		Amount = amount,
		Balance = balance,
		Kind = kind,
		Sku = sku,
	})
	if #log > Balance.EconomyLogMax then
		table.remove(log, 1)
	end
	AnalyticsHub.economy(actor, isSource, currency, amount, balance, kind, sku)
end

local function seasonEntry(actor: Actor): Types.SeasonEntry
	local entry = StateService.get(actor, { "Seasons", Season.Id })
	if not entry then
		entry = DataService.newSeasonEntry()
		StateService.set(actor, { "Seasons", Season.Id }, entry)
	end
	return entry
end

function EconomyService.balance(actor: Actor, currency: Currency): number
	if currency == "FestivalTokens" then
		return seasonEntry(actor).Tokens
	end
	return StateService.get(actor, path(currency)) or 0
end

function EconomyService.add(actor: Actor, currency: Currency, amount: number, kind: string, sku: string?): boolean
	if not valid(amount) then
		Log.warn(TAG, "Refused to add %s %s to %s (%s)", tostring(amount), currency, actor.Name, kind)
		return false
	end
	if amount == 0 then
		return true
	end
	local balance = EconomyService.balance(actor, currency) + amount
	StateService.set(actor, path(currency), balance)
	if currency == "Cash" then
		StateService.set(actor, { "LifetimeCash" }, (actor.Data :: Types.PlayerData).LifetimeCash + amount)
	end
	record(actor, true, currency, amount, balance, kind, sku)
	return true
end

function EconomyService.canAfford(actor: Actor, currency: Currency, amount: number): boolean
	return valid(amount) and EconomyService.balance(actor, currency) >= amount
end

function EconomyService.spend(actor: Actor, currency: Currency, amount: number, kind: string, sku: string?): boolean
	if not EconomyService.canAfford(actor, currency, amount) then
		return false
	end
	if amount == 0 then
		return true
	end
	local balance = EconomyService.balance(actor, currency) - amount
	StateService.set(actor, path(currency), balance)
	record(actor, false, currency, amount, balance, kind, sku)
	return true
end

function EconomyService.reset(actor: Actor, currency: Currency, kind: string)
	local balance = EconomyService.balance(actor, currency)
	if balance > 0 then
		StateService.set(actor, path(currency), 0)
		record(actor, false, currency, balance, 0, kind, nil)
	end
end

function EconomyService.hasPass(actor: Actor, passId: string): boolean
	if StateService.get(actor, { "Session", "Passes", passId }) == true then
		return true
	end
	local data = actor.Data :: Types.PlayerData
	return data.Purchases.GiftedPasses[passId] == true
end

function EconomyService.isMember(actor: Actor): boolean
	return StateService.get(actor, { "Session", "Member" }) == true
end

-- Other players see the crown and the key on the nameplate, so the two flags are public.
local function publishMarks(actor: Actor)
	if not actor.Data then
		return
	end
	local vip = if EconomyService.hasPass(actor, VIP_PASS) then true else nil
	local member = if EconomyService.isMember(actor) then true else nil
	if StateService.getPublic(actor, PUBLIC_VIP) ~= vip then
		StateService.setPublic(actor, PUBLIC_VIP, vip)
	end
	if StateService.getPublic(actor, PUBLIC_MEMBER) ~= member then
		StateService.setPublic(actor, PUBLIC_MEMBER, member)
	end
end

function EconomyService.setPass(actor: Actor, passId: string, on: boolean)
	StateService.set(actor, { "Session", "Passes", passId }, if on then true else nil)
	publishMarks(actor)
	EconomyService.PerksChanged:Fire(actor)
end

function EconomyService.setMember(actor: Actor, on: boolean)
	StateService.set(actor, { "Session", "Member" }, if on then true else nil)
	publishMarks(actor)
	EconomyService.PerksChanged:Fire(actor)
end

local function serverProduct(id: string): any
	for _, row in Monetization.Products do
		if row.Id == id then
			return row
		end
	end
	return nil
end

-- Party Cash and a Cash Boost stack, under `Balance.BoostMultiplierCap` (applied in the formula).
function EconomyService.boostMultiplier(actor: Actor): number
	local data = actor.Data :: Types.PlayerData
	local boosts = 1
	if StateService.getWorld({ "Boosts", PARTY_CASH }) == true then
		boosts *= serverProduct(PARTY_CASH).Payload.Multiplier
	end
	if (data.Boosts[CASH_BOOST] or 0) > 0 then
		boosts *= serverProduct(CASH_BOOST).Payload.Multiplier
	end
	return boosts
end

-- `lasting` leaves the timed boosts out: Welcome Back pays from the income a player keeps while away.
function EconomyService.multiplier(actor: Actor, lasting: boolean?): number
	local data = actor.Data :: Types.PlayerData
	return Formulas.playerMultiplier({
		rank = data.Rank,
		friends = SocialService.friendsHere(actor),
		inGroup = SocialService.inGroup(actor),
		indexCashBonus = IndexBook.bonusPercent(data.IndexClaimed, "cash") / 100,
		globalCash = LiveConfig.get("GlobalCashMultiplier"),
		vip = EconomyService.hasPass(actor, VIP_PASS),
		doubleCash = EconomyService.hasPass(actor, DOUBLE_CASH_PASS),
		boosts = if lasting then nil else EconomyService.boostMultiplier(actor),
	})
end

-- A server boost (Lucky Hour, Party Cash) is a world flag for its time; a second start runs on from the later end.
-- `buyerId` names who started it, for the thank you; an admin start has none.
function EconomyService.startServerBoost(id: string, seconds: number, buyerId: number?): number
	local row = serverProduct(id)
	if not row or not SERVER_BOOST_KINDS[row.Kind] then
		error("not a server boost: " .. tostring(id), 0)
	end
	local endsAt = math.max(serverBoostEnds[id] or 0, os.clock()) + seconds
	serverBoostEnds[id] = endsAt
	StateService.setWorld({ "Boosts", id }, true)
	StateService.setWorld({ "BoostEnds", id }, workspace:GetServerTimeNow() + (endsAt - os.clock()))
	StateService.setWorld({ "BoostBuyers", id }, buyerId)
	task.delay(endsAt - os.clock(), function()
		if serverBoostEnds[id] == endsAt then
			serverBoostEnds[id] = nil
			StateService.setWorld({ "Boosts", id }, nil)
			StateService.setWorld({ "BoostEnds", id }, nil)
			StateService.setWorld({ "BoostBuyers", id }, nil)
			EconomyService.ServerBoostEnded:Fire(id)
		end
	end)
	Log.info(TAG, "server boost %s for %d s", id, seconds)
	return endsAt - os.clock()
end

local function flushIncome(actor: Actor)
	local amount = pendingIncome[actor.UserId]
	if amount and amount > 0 then
		pendingIncome[actor.UserId] = 0
		record(actor, true, "Cash", amount, EconomyService.balance(actor, "Cash"), EconomyService.Kind.Gameplay, INCOME_SKU)
	end
end

-- Income lands every tick but is logged once per IncomeLogSeconds: analytics allows about two events a minute per player.
function EconomyService.addIncome(actor: Actor, amount: number)
	if not valid(amount) or amount == 0 then
		return
	end
	local balance = EconomyService.balance(actor, "Cash") + amount
	StateService.set(actor, { "Cash" }, balance)
	StateService.set(actor, { "LifetimeCash" }, (actor.Data :: Types.PlayerData).LifetimeCash + amount)
	pendingIncome[actor.UserId] = (pendingIncome[actor.UserId] or 0) + amount
	if os.clock() - (lastIncomeLog[actor.UserId] or 0) >= Balance.IncomeLogSeconds then
		lastIncomeLog[actor.UserId] = os.clock()
		flushIncome(actor)
	end
end

function EconomyService.flushIncome(actor: Actor)
	flushIncome(actor)
	pendingIncome[actor.UserId] = nil
	lastIncomeLog[actor.UserId] = nil
end

function EconomyService.log(): { LogEntry }
	return table.clone(log)
end

function EconomyService.init() end

function EconomyService.start()
	ActorService.Removing:Connect(EconomyService.flushIncome)
	ActorService.Added:Connect(publishMarks)
end

return EconomyService

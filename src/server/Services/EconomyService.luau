--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Formulas = require(Shared.Formulas)
local Log = require(Shared.Log)
local Types = require(Shared.Types)
local Balance = require(Shared.Config.Balance) :: any
local Season = require(Shared.Config.Season) :: any
local AnalyticsHub = require(script.Parent.AnalyticsHub)
local DataService = require(script.Parent.DataService)
local StateService = require(script.Parent.StateService)

local EconomyService = {}

type Actor = Types.Actor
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

local log: { LogEntry } = {}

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

function EconomyService.multiplier(actor: Actor): number
	local data = actor.Data :: Types.PlayerData
	return Formulas.playerMultiplier({ rank = data.Rank, globalCash = Balance.GlobalCashMultiplier })
end

function EconomyService.log(): { LogEntry }
	return table.clone(log)
end

function EconomyService.init() end

function EconomyService.start() end

return EconomyService

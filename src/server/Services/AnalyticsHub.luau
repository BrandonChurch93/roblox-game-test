--!strict
local AnalyticsService = game:GetService("AnalyticsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Log = require(Shared.Log)
local Types = require(Shared.Types)
local Balance = require(Shared.Config.Balance) :: any

local AnalyticsHub = {}

type Actor = Types.Actor
export type Entry = { Kind: string, UserId: number, Name: string, Value: number, Detail: { [string]: any } }

local TAG = "AnalyticsHub"
local RECENT_MAX: number = Balance.AnalyticsRecentMax
local ERROR_EVENT = "ServerError"

local live = false
local recent: { Entry } = {}
local counts: { [string]: number } = {}

local function record(kind: string, actor: Actor, name: string, value: number, detail: { [string]: any })
	counts[kind] = (counts[kind] or 0) + 1
	table.insert(recent, { Kind = kind, UserId = actor.UserId, Name = name, Value = value, Detail = detail })
	if #recent > RECENT_MAX then
		table.remove(recent, 1)
	end
end

local function send(kind: string, actor: Actor, call: (player: Player) -> ())
	local player = actor.Player
	if not live or not player then
		return
	end
	local ok, why = pcall(call, player)
	if not ok then
		Log.warn(TAG, "%s event failed for %s: %s", kind, actor.Name, tostring(why))
	end
end

local function fields(values: { string }?): { [string]: string }?
	if not values then
		return nil
	end
	local keys = Enum.AnalyticsCustomFieldKeys
	local result: { [string]: string } = {}
	local names = { keys.CustomField01.Name, keys.CustomField02.Name, keys.CustomField03.Name }
	for index, name in names do
		if values[index] then
			result[name] = values[index]
		end
	end
	return result
end

function AnalyticsHub.economy(
	actor: Actor,
	isSource: boolean,
	currency: string,
	amount: number,
	endingBalance: number,
	transactionType: string,
	sku: string?
)
	record("Economy", actor, currency, amount, {
		Source = isSource,
		Balance = endingBalance,
		Type = transactionType,
		Sku = sku,
	})
	send("Economy", actor, function(player: Player)
		local flow = if isSource
			then Enum.AnalyticsEconomyFlowType.Source
			else Enum.AnalyticsEconomyFlowType.Sink
		AnalyticsService:LogEconomyEvent(player, flow, currency, amount, endingBalance, transactionType, sku)
	end)
end

function AnalyticsHub.onboarding(actor: Actor, step: number, stepName: string)
	record("Onboarding", actor, stepName, step, {})
	send("Onboarding", actor, function(player: Player)
		AnalyticsService:LogOnboardingFunnelStepEvent(player, step, stepName)
	end)
end

function AnalyticsHub.funnel(actor: Actor, funnelName: string, sessionId: string, step: number, stepName: string)
	record("Funnel", actor, funnelName, step, { Session = sessionId, Step = stepName })
	send("Funnel", actor, function(player: Player)
		AnalyticsService:LogFunnelStepEvent(player, funnelName, sessionId, step, stepName)
	end)
end

-- A one-time funnel: no session id, each step logged once per player.
function AnalyticsHub.milestone(actor: Actor, funnelName: string, step: number, stepName: string)
	record("Funnel", actor, funnelName, step, { Step = stepName })
	send("Funnel", actor, function(player: Player)
		AnalyticsService:LogFunnelStepEvent(player, funnelName, nil, step, stepName)
	end)
end

function AnalyticsHub.custom(actor: Actor, eventName: string, value: number?, customFields: { string }?)
	record("Custom", actor, eventName, value or 1, { Fields = customFields })
	send("Custom", actor, function(player: Player)
		AnalyticsService:LogCustomEvent(player, eventName, value, fields(customFields))
	end)
end

function AnalyticsHub.recent(): { Entry }
	return table.clone(recent)
end

function AnalyticsHub.counts(): { [string]: number }
	return table.clone(counts)
end

function AnalyticsHub.isLive(): boolean
	return live
end

function AnalyticsHub.init()
	live = not RunService:IsStudio()
	if live then
		Log.setErrorHook(function(tag: string)
			local player = Players:GetPlayers()[1]
			if not player then
				return
			end
			-- Not logged on failure: an error raised here would call this hook again.
			pcall(function()
				AnalyticsService:LogCustomEvent(player, ERROR_EVENT, 1, fields({ tag }))
			end)
		end)
	end
end

function AnalyticsHub.start() end

return AnalyticsHub

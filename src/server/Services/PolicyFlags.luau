--!strict
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Log = require(Shared.Log)
local Signal = require(Shared.Signal)
local Types = require(Shared.Types)
local Balance = require(Shared.Config.Balance) :: any
local ActorService = require(script.Parent.ActorService)
local StateService = require(script.Parent.StateService)

local PolicyFlags = {}

type Actor = Types.Actor
export type Flags = {
	Known: boolean,
	PaidRandomRestricted: boolean,
	TradingAllowed: boolean,
	SubscriptionAllowed: boolean,
	AdsAllowed: boolean,
}

local TAG = "PolicyFlags"
local POLICY_PATH = { "Session", "Policy" }

local UNKNOWN: Flags = {
	Known = false,
	PaidRandomRestricted = true,
	TradingAllowed = false,
	SubscriptionAllowed = false,
	AdsAllowed = false,
}

local OPEN: Flags = {
	Known = true,
	PaidRandomRestricted = false,
	TradingAllowed = true,
	SubscriptionAllowed = true,
	AdsAllowed = false,
}

local flags: { [number]: Flags } = {}

PolicyFlags.Changed = Signal.new() :: Signal.Signal<Actor>

local function publish(actor: Actor, value: Flags)
	flags[actor.UserId] = value
	StateService.set(actor, POLICY_PATH, table.clone(value))
	PolicyFlags.Changed:Fire(actor)
end

local function fetch(actor: Actor)
	publish(actor, UNKNOWN)
	local player = actor.Player
	if not player then
		publish(actor, OPEN)
		return
	end
	for attempt = 1, Balance.PolicyRetryMax do
		local ok, info = pcall(function()
			return PolicyService:GetPolicyInfoForPlayerAsync(player)
		end)
		if not ActorService.isActive(actor) then
			return
		end
		if ok and type(info) == "table" then
			publish(actor, {
				Known = true,
				PaidRandomRestricted = info.ArePaidRandomItemsRestricted == true,
				TradingAllowed = info.IsPaidItemTradingAllowed == true,
				SubscriptionAllowed = info.IsEligibleToPurchaseSubscription == true,
				AdsAllowed = info.AreAdsAllowed == true,
			})
			return
		end
		Log.info(TAG, "Policy for %s not known yet, try %d: %s", actor.Name, attempt, tostring(info))
		task.wait(Balance.PolicyRetrySeconds)
		if not ActorService.isActive(actor) then
			return
		end
	end
	Log.warn(TAG, "Policy for %s stays unknown. The player stays restricted", actor.Name)
end

function PolicyFlags.get(actor: Actor): Flags
	return flags[actor.UserId] or UNKNOWN
end

function PolicyFlags.isRestricted(actor: Actor): boolean
	return PolicyFlags.get(actor).PaidRandomRestricted
end

function PolicyFlags.canTrade(actor: Actor): boolean
	return PolicyFlags.get(actor).TradingAllowed
end

function PolicyFlags.setForTest(actor: Actor, value: { [string]: boolean })
	if not RunService:IsStudio() then
		return
	end
	local merged = table.clone(PolicyFlags.get(actor)) :: any
	for name, flag in value do
		if merged[name] ~= nil then
			merged[name] = flag
		end
	end
	publish(actor, merged)
end

function PolicyFlags.init() end

function PolicyFlags.start()
	ActorService.Added:Connect(fetch)
	ActorService.Removing:Connect(function(actor: Actor)
		flags[actor.UserId] = nil
	end)
end

return PolicyFlags

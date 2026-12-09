--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Net = require(Shared.Net)
local RankRules = require(Shared.RankRules)
local Signal = require(Shared.Signal)
local Types = require(Shared.Types)
local Titles = require(Shared.Config.Titles) :: any
local ActorService = require(script.Parent.ActorService)
local AdminService = require(script.Parent.AdminService)
local AnalyticsHub = require(script.Parent.AnalyticsHub)
local EconomyService = require(script.Parent.EconomyService)
local EggService = require(script.Parent.EggService)
local PetService = require(script.Parent.PetService)
local ShowcaseService = require(script.Parent.ShowcaseService)
local StateService = require(script.Parent.StateService)
local VehicleService = require(script.Parent.VehicleService)

local RankService = {}

type Actor = Types.Actor

local SKU = "rank_up"

RankService.RankedUp = Signal.new() :: Signal.Signal<Actor, number, { [string]: any }>

local function data(actor: Actor): Types.PlayerData
	return actor.Data :: Types.PlayerData
end

local function notify(actor: Actor, key: string, values: { [string]: any }?)
	if actor.Player then
		Net.fire("Notice", actor.Player, key, values)
	end
end

function RankService.rankTitle(rank: number): string?
	for _, row in Titles.List do
		if row.Unlock.Kind == "rank" and row.Unlock.Value == rank then
			return row.Id
		end
	end
	return nil
end

local function anyPetAway(actor: Actor): boolean
	for uid in data(actor).Pets do
		if PetService.isAway(actor, uid) then
			return true
		end
	end
	return false
end

-- Refusals the player can act on come back as a notice; the plan itself is the one the screen showed.
function RankService.rankUp(actor: Actor): (boolean, any)
	local player = data(actor)
	local plan = RankRules.plan(player)
	if not plan.Next then
		return false, Net.Reason.NotAllowed
	end
	if not RankRules.canAfford(plan) then
		return false, Net.Reason.CannotAfford
	end
	if ShowcaseService.isCarrier(actor) or anyPetAway(actor) then
		notify(actor, "Rank.Busy")
		return false, Net.Reason.Busy
	end
	EggService.returnCarried(actor)
	plan = RankRules.plan(player)
	for _, uid in plan.Release do
		PetService.take(actor, uid)
	end
	EconomyService.add(actor, "Gems", plan.Gems, EconomyService.Kind.RankUp, SKU)
	for eggId, count in player.Eggs do
		if count.Free > 0 then
			StateService.set(actor, { "Eggs", eggId }, if count.Paid > 0 then { Free = 0, Paid = count.Paid } else nil)
		end
	end
	for _, index in plan.Incubators do
		StateService.set(actor, { "Incubators", index }, false)
	end
	StateService.set(actor, { "Trunk" }, {})
	EconomyService.reset(actor, "Cash", EconomyService.Kind.RankUp)
	local rank = plan.Next :: number
	StateService.set(actor, { "Rank" }, rank)
	local active = player.Cosmetics.ActiveTitle
	local title = RankService.rankTitle(rank)
	if title and (active == Titles.DefaultTitle or string.sub(active, 1, 5) == "rank_") then
		StateService.set(actor, { "Cosmetics", "ActiveTitle" }, title)
	end
	PetService.refresh(actor)
	VehicleService.checkGates(actor)
	local result = { Rank = rank, Released = #plan.Release, Gems = plan.Gems, Kept = #plan.Keep, Title = title }
	notify(actor, if plan.Gems > 0 then "Rank.UpGems" else "Rank.Up", { rank = rank, gems = plan.Gems })
	AnalyticsHub.custom(actor, "rank_up", rank)
	RankService.RankedUp:Fire(actor, rank, result)
	return true, result
end

function RankService.init()
	AdminService.register("rankUp", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		local ok, result = RankService.rankUp(actor)
		return { Ok = ok, Result = result }
	end)
	AdminService.register("rankPlan", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		return RankRules.plan(data(actor))
	end)
end

function RankService.start()
	Net.on("RankUp", function(player: Player)
		local actor = ActorService.get(player)
		if not actor or not actor.Data then
			return false, Net.Reason.NotReady
		end
		return RankService.rankUp(actor)
	end)
end

return RankService

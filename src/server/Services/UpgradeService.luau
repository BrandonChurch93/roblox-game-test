--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Formulas = require(Shared.Formulas)
local Net = require(Shared.Net)
local Signal = require(Shared.Signal)
local Types = require(Shared.Types)
local Upgrades = require(Shared.Config.Upgrades) :: any
local ActorService = require(script.Parent.ActorService)
local AdminService = require(script.Parent.AdminService)
local EconomyService = require(script.Parent.EconomyService)
local PolicyFlags = require(script.Parent.PolicyFlags)
local StateService = require(script.Parent.StateService)

local UpgradeService = {}

type Actor = Types.Actor

UpgradeService.Changed = Signal.new() :: Signal.Signal<Actor, string, number>

function UpgradeService.levelOf(actor: Actor, id: string): number
	return (actor.Data :: Types.PlayerData).Upgrades[id] or 0
end

-- A restricted player gets nothing from an upgrade that changes paid random odds, so it reads as level 0 for them.
function UpgradeService.value(actor: Actor, id: string): number
	local row = Upgrades.ById[id]
	if row.IsPaidRandomModifier and PolicyFlags.isRestricted(actor) then
		return Formulas.upgradeBase(id)
	end
	return Formulas.upgradeValue(id, UpgradeService.levelOf(actor, id))
end

-- The request names the level so a double tap never buys two.
function UpgradeService.buy(actor: Actor, id: string, level: number): (boolean, string)
	local row = Upgrades.ById[id]
	if not row then
		return false, Net.Reason.NotFound
	end
	if row.IsPaidRandomModifier and PolicyFlags.isRestricted(actor) then
		return false, Net.Reason.NotAllowed
	end
	if level ~= UpgradeService.levelOf(actor, id) + 1 or level > #row.Values then
		return false, Net.Reason.NotAllowed
	end
	if not EconomyService.spend(actor, "Cash", row.Prices[level], EconomyService.Kind.Gameplay, `upgrade_{id}_{level}`) then
		return false, Net.Reason.CannotAfford
	end
	StateService.set(actor, { "Upgrades", id }, level)
	if actor.Player then
		Net.fire("Notice", actor.Player, "Upgrades.Bought", { name = row.Name, level = level })
	end
	UpgradeService.Changed:Fire(actor, id, level)
	return true, Net.Reason.Ok
end

function UpgradeService.init()
	AdminService.register("setUpgrade", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		local id = arguments.Id
		local row = if type(id) == "string" then Upgrades.ById[id] else nil
		if not row then
			return { Error = "no upgrade" }
		end
		local level = math.clamp(math.floor(tonumber(arguments.Amount) or 0), 0, #row.Values)
		StateService.set(actor, { "Upgrades", id }, level)
		UpgradeService.Changed:Fire(actor, id, level)
		return { Id = id, Level = level, Value = UpgradeService.value(actor, id) }
	end)
end

function UpgradeService.start()
	Net.on("BuyUpgrade", function(player: Player, id: string, level: number)
		local actor = ActorService.get(player)
		if not actor or not actor.Data then
			return false, Net.Reason.NotReady
		end
		return UpgradeService.buy(actor, id, level)
	end)
end

return UpgradeService

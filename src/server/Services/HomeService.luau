--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Net = require(Shared.Net)
local Signal = require(Shared.Signal)
local Types = require(Shared.Types)
local HomePaint = require(Shared.HomePaint)
local Homes = require(Shared.Config.Homes) :: any
local HomePalette = require(Shared.Config.HomePalette) :: any
local ActorService = require(script.Parent.ActorService)
local AdminService = require(script.Parent.AdminService)
local EconomyService = require(script.Parent.EconomyService)
local IncubatorService = require(script.Parent.IncubatorService)
local PetService = require(script.Parent.PetService)
local PlotService = require(script.Parent.PlotService)
local StateService = require(script.Parent.StateService)

local HomeService = {}

type Actor = Types.Actor

HomeService.Upgraded = Signal.new() :: Signal.Signal<Actor, number>

local connections: { Signal.Connection } = {}

local function home(actor: Actor): any
	return (actor.Data :: any).Home
end

local function notify(actor: Actor, key: string, values: { [string]: any })
	if actor.Player then
		Net.fire("Notice", actor.Player, key, values)
	end
end

local function theme(id: string): any
	for _, row in Homes.DecorThemes do
		if row.Id == id then
			return row
		end
	end
	return nil
end

local function freeWithPass(actor: Actor, row: any): boolean
	return row.FreeWithPass ~= nil and EconomyService.hasPass(actor, row.FreeWithPass)
end

local function setTier(actor: Actor, tier: number)
	StateService.set(actor, { "Home", "Tier" }, tier)
	IncubatorService.ensureSlots(actor)
	PlotService.refresh(actor, true)
	HomeService.Upgraded:Fire(actor, tier)
end

-- The request names the tier so a double tap never buys two.
function HomeService.upgrade(actor: Actor, tier: number): (boolean, string)
	local row = Homes.Tiers[tier]
	if not row then
		return false, Net.Reason.NotFound
	end
	if tier ~= home(actor).Tier + 1 or (actor.Data :: any).Rank < row.MinRank then
		return false, Net.Reason.NotAllowed
	end
	if not EconomyService.spend(actor, "Cash", row.Price, EconomyService.Kind.Gameplay, `home_tier_{tier}`) then
		return false, Net.Reason.CannotAfford
	end
	setTier(actor, tier)
	notify(actor, "Home.Upgraded", { home = row.Name })
	return true, Net.Reason.Ok
end

function HomeService.setPaint(actor: Actor, wall: string, trim: string): (boolean, string)
	if not HomePaint.colors(HomePalette, wall, trim) then
		return false, Net.Reason.NotFound
	end
	StateService.set(actor, { "Home", "Wall" }, wall)
	StateService.set(actor, { "Home", "Trim" }, trim)
	PlotService.repaint(actor)
	return true, Net.Reason.Ok
end

function HomeService.owns(actor: Actor, id: string): boolean
	local row = theme(id)
	return row ~= nil and (home(actor).OwnedDecor[id] == true or freeWithPass(actor, row))
end

function HomeService.setDecor(actor: Actor, id: string): (boolean, string)
	if not theme(id) then
		return false, Net.Reason.NotFound
	end
	if not HomeService.owns(actor, id) then
		return false, Net.Reason.NotAllowed
	end
	StateService.set(actor, { "Home", "Decor" }, id)
	PlotService.repaint(actor)
	return true, Net.Reason.Ok
end

function HomeService.buyDecor(actor: Actor, id: string): (boolean, string)
	local row = theme(id)
	if not row then
		return false, Net.Reason.NotFound
	end
	if HomeService.owns(actor, id) then
		return false, Net.Reason.NotAllowed
	end
	if not EconomyService.spend(actor, "Gems", row.GemPrice, EconomyService.Kind.Shop, `decor_{id}`) then
		return false, Net.Reason.CannotAfford
	end
	StateService.set(actor, { "Home", "OwnedDecor", id }, true)
	notify(actor, "Home.DecorBought", { theme = row.Name })
	return HomeService.setDecor(actor, id)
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

function HomeService.init()
	AdminService.register("setHome", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		local tier = math.clamp(math.floor(tonumber(arguments.Tier) or 1), 1, #Homes.Tiers)
		setTier(actor, tier)
		return { Tier = tier }
	end)
end

function HomeService.start()
	Net.on("UpgradeHome", withActor(HomeService.upgrade))
	Net.on("SetHomePaint", withActor(HomeService.setPaint))
	Net.on("SetDecor", withActor(HomeService.setDecor))
	Net.on("BuyDecor", withActor(HomeService.buyDecor))
	connections = { PetService.IndexChanged:Connect(PlotService.showIndex) }
end

function HomeService.stop()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
end

return HomeService

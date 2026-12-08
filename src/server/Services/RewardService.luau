--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Format = require(Shared.Format)
local Formulas = require(Shared.Formulas)
local IndexBook = require(Shared.IndexBook)
local Net = require(Shared.Net)
local Signal = require(Shared.Signal)
local Types = require(Shared.Types)
local Balance = require(Shared.Config.Balance) :: any
local Pets = require(Shared.Config.Pets) :: any
local Rewards = require(Shared.Config.Rewards) :: any
local ActorService = require(script.Parent.ActorService)
local AdminService = require(script.Parent.AdminService)
local ClockService = require(script.Parent.ClockService)
local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)
local PetService = require(script.Parent.PetService)
local StateService = require(script.Parent.StateService)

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
}

local REWARD_ORIGIN = "reward"
local WELCOME_SKU = "welcome_back"
local WELCOME_PATH = { "Session", "WelcomeBack" }
local INDEX_NOTICES: { [string]: string } = {
	cash_bonus_percent = "Index.Cash",
	luck_bonus_percent = "Index.Luck",
	gems = "Index.Gems",
	pet = "Index.Pet",
}

RewardService.IndexClaimed = Signal.new() :: Signal.Signal<Actor, number>

local welcomes: { [Actor]: Welcome } = {}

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

-- Only the kinds a reward table already uses are paid here; a kind added by a later system is refused until that system pays it.
function RewardService.canGrant(actor: Actor, reward: Reward): (boolean, string)
	if reward.Kind == "pet" then
		if not Pets.ById[reward.Value] then
			return false, Net.Reason.NotFound
		end
		if not PetService.hasRoom(actor) then
			return false, Net.Reason.Full
		end
		return true, Net.Reason.Ok
	end
	if reward.Kind == "gems" or reward.Kind == "cash_bonus_percent" or reward.Kind == "luck_bonus_percent" then
		return true, Net.Reason.Ok
	end
	return false, Net.Reason.NotAllowed
end

function RewardService.grant(actor: Actor, reward: Reward, sku: string): boolean
	if reward.Kind == "gems" then
		return EconomyService.add(actor, "Gems", reward.Value, EconomyService.Kind.Gameplay, sku)
	elseif reward.Kind == "pet" then
		return givePet(actor, reward.Value)
	elseif reward.Kind == "cash_bonus_percent" or reward.Kind == "luck_bonus_percent" then
		-- The bonus is the sum of claimed milestones, read where it applies: claiming is the grant.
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

-- Timed boosts never reach this number: the multiplier holds only lasting bonuses.
local function saveIncome(actor: Actor)
	data(actor).SavedIncome = PetService.incomePerSecond(actor)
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
		-- Rewarded ads come with monetization; until then the offer never shows the second button.
		CanDouble = false,
	}
	publishWelcome(actor, offer)
	return offer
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
end

function RewardService.start()
	Net.on("ClaimIndex", withActor(RewardService.claimIndex))
	Net.on("ClaimWelcome", withActor(RewardService.claimWelcome))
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
	-- Counted in real seconds, never from the game clock: a clock advanced for a test must not age a new player.
	local owed = 0
	RunService.Heartbeat:Connect(function(dt: number)
		owed += dt
		if owed < Balance.PlaytimeTickSeconds then
			return
		end
		local seconds = owed
		owed = 0
		for _, actor in ActorService.all() do
			if actor.Data and not actor.Simulated then
				StateService.increment(actor, { "PlaytimeSeconds" }, seconds)
			end
		end
	end)
end

return RewardService

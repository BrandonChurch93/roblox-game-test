--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Net = require(Shared.Net)
local RewardText = require(Shared.RewardText)
local SeasonRules = require(Shared.SeasonRules)
local Signal = require(Shared.Signal)
local Types = require(Shared.Types)
local Season = require(Shared.Config.Season) :: any
local ActorService = require(script.Parent.ActorService)
local AdminService = require(script.Parent.AdminService)
local AnalyticsHub = require(script.Parent.AnalyticsHub)
local ClockService = require(script.Parent.ClockService)
local DataService = require(script.Parent.DataService)
local PetService = require(script.Parent.PetService)
local RewardService = require(script.Parent.RewardService)
local StateService = require(script.Parent.StateService)
local StatsService = require(script.Parent.StatsService)

local SeasonService = {}

type Actor = Types.Actor
type Track = SeasonRules.Track

local PLAYTIME_STAT = "minutes_played"
local PLAYTIME_BLOCK_MINUTES = 10
local TRACKS: { Track } = { "Free", "Premium" }

SeasonService.TierReached = Signal.new() :: Signal.Signal<Actor, number>
SeasonService.Paid = Signal.new() :: Signal.Signal<Actor, Track, number>

local function notify(actor: Actor, key: string, values: { [string]: any }?)
	if actor.Player then
		Net.fire("Notice", actor.Player, key, values)
	end
end

function SeasonService.entry(actor: Actor): Types.SeasonEntry
	local entry = StateService.get(actor, { "Seasons", Season.Id })
	if not entry then
		entry = DataService.newSeasonEntry()
		StateService.set(actor, { "Seasons", Season.Id }, entry)
	end
	return entry
end

local function set(actor: Actor, key: string, value: any)
	SeasonService.entry(actor)
	StateService.set(actor, { "Seasons", Season.Id, key }, value)
end

local function setClaimed(actor: Actor, track: Track, tier: number, value: boolean?)
	SeasonService.entry(actor)
	StateService.set(actor, { "Seasons", Season.Id, "Claimed" .. track, tostring(tier) }, value)
end

local function sku(track: Track, tier: number): string
	return `season_{string.lower(track)}_{tier}`
end

-- Pays one reward if its state allows it; a grant that fails (a full pet storage) leaves it to claim later.
local function pay(actor: Actor, track: Track, tier: number, quiet: boolean?): (boolean, string)
	local entry = SeasonService.entry(actor)
	local state = SeasonRules.state(entry, track, tier)
	if state ~= "claimable" then
		return false, if state == "claimed" then Net.Reason.Empty else Net.Reason.NotAllowed
	end
	local reward = (SeasonRules.row(tier) :: any)[track]
	local ok, reason = RewardService.canGrant(actor, reward)
	if not ok then
		return false, reason
	end
	local label = RewardText.label(RewardService.describe(actor, reward))
	setClaimed(actor, track, tier, true)
	if not RewardService.grant(actor, reward, sku(track, tier)) then
		setClaimed(actor, track, tier, nil)
		return false, Net.Reason.Failed
	end
	if reward.Kind == "pet" then
		PetService.refresh(actor)
	end
	if not quiet then
		notify(actor, "Season.Claimed", { tier = tier, reward = label })
	end
	SeasonService.Paid:Fire(actor, track, tier)
	return true, Net.Reason.Ok
end

function SeasonService.claim(actor: Actor, tier: number, premium: boolean?): (boolean, string)
	return pay(actor, if premium then "Premium" else "Free", tier)
end

local function payAll(actor: Actor, tracks: { Track }, from: number, to: number): number
	local count = 0
	for tier = from, to do
		for _, track in tracks do
			if SeasonRules.state(SeasonService.entry(actor), track, tier) == "claimable" and pay(actor, track, tier, true) then
				count += 1
			end
		end
	end
	return count
end

-- A waiting earned-only reward is one the player stood on before XP reached it: XP reaching it pays it at once.
function SeasonService.addXp(actor: Actor, amount: number, source: string): number
	if amount <= 0 or not SeasonRules.isActive(ClockService.now()) then
		return 0
	end
	local entry = SeasonService.entry(actor)
	local earnedBefore, tierBefore = SeasonRules.position(entry)
	if earnedBefore >= Season.Tiers then
		return 0
	end
	set(actor, "Xp", entry.Xp + amount)
	local earnedAfter, tierAfter = SeasonRules.position(SeasonService.entry(actor))
	for tier = earnedBefore + 1, math.min(earnedAfter, tierBefore) do
		for _, track in TRACKS do
			if SeasonRules.state(SeasonService.entry(actor), track, tier) == "claimable" then
				pay(actor, track, tier)
			end
		end
	end
	if tierAfter > tierBefore then
		notify(actor, "Season.Tier", { tier = tierAfter })
		SeasonService.TierReached:Fire(actor, tierAfter)
	end
	AnalyticsHub.custom(actor, "season_xp_" .. source, amount)
	return amount
end

-- Called by the purchase grant (Phase 15) and by the test bus: premium pays every premium reward already reached.
function SeasonService.setPremium(actor: Actor, on: boolean): number
	set(actor, "Premium", on)
	if not on then
		return 0
	end
	local _, tier = SeasonRules.position(SeasonService.entry(actor))
	local paid = payAll(actor, { "Premium" }, 1, tier)
	notify(actor, "Season.Premium", {})
	return paid
end

-- The tier skip pays every reward on the tiers it adds, except the earned-only kinds, which wait for XP.
function SeasonService.addTiers(actor: Actor, tiers: number): (boolean, string)
	local entry = SeasonService.entry(actor)
	if tiers <= 0 or not SeasonRules.canSkip(entry, tiers) then
		return false, Net.Reason.NotAllowed
	end
	local _, before = SeasonRules.position(entry)
	set(actor, "BoughtTiers", entry.BoughtTiers + tiers)
	local _, after = SeasonRules.position(SeasonService.entry(actor))
	local tracks: { Track } = if SeasonService.entry(actor).Premium then TRACKS else { "Free" }
	payAll(actor, tracks, before + 1, after)
	notify(actor, "Season.Tier", { tier = after })
	SeasonService.TierReached:Fire(actor, after)
	return true, Net.Reason.Ok
end

-- Playtime XP comes in blocks of ten minutes played, up to the daily cap of the UTC day.
local function playtimeXp(actor: Actor, value: number, delta: number)
	local blocks = math.floor(value / PLAYTIME_BLOCK_MINUTES) - math.floor((value - delta) / PLAYTIME_BLOCK_MINUTES)
	if blocks <= 0 then
		return
	end
	local entry = SeasonService.entry(actor)
	local today = ClockService.dayKey()
	local used = if entry.XpDayKey == today then entry.XpToday else 0
	local amount = math.min(blocks * Season.PlaytimeXpPer10Minutes, Season.PlaytimeXpDailyCap - used)
	if amount <= 0 then
		return
	end
	set(actor, "XpDayKey", today)
	set(actor, "XpToday", used + amount)
	SeasonService.addXp(actor, amount, "playtime")
end

function SeasonService.init()
	AdminService.register("seasonXp", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		SeasonService.addXp(actor, math.max(0, tonumber(arguments.Amount) or 0), "admin")
		return SeasonService.entry(actor)
	end)
	AdminService.register("seasonPremium", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		local paid = SeasonService.setPremium(actor, arguments.Flag ~= false)
		return { Paid = paid, Entry = SeasonService.entry(actor) }
	end)
	AdminService.register("seasonTiers", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		local ok, reason = SeasonService.addTiers(actor, math.floor(tonumber(arguments.Amount) or 0))
		return { Ok = ok, Reason = reason, Entry = SeasonService.entry(actor) }
	end)
	AdminService.register("seasonReset", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		StateService.set(actor, { "Seasons", Season.Id }, DataService.newSeasonEntry())
		return SeasonService.entry(actor)
	end)
end

function SeasonService.start()
	Net.on("ClaimSeason", function(player: Player, tier: number, premium: boolean?)
		local actor = ActorService.get(player)
		if not actor or not actor.Data then
			return false, Net.Reason.NotReady
		end
		return SeasonService.claim(actor, tier, premium)
	end)
	StatsService.Counted:Connect(function(actor: Actor, id: string, value: number, delta: number)
		if id == PLAYTIME_STAT and actor.Data then
			playtimeXp(actor, value, delta)
		end
	end)
	ActorService.Added:Connect(function(actor: Actor)
		if actor.Data then
			SeasonService.entry(actor)
		end
	end)
end

return SeasonService

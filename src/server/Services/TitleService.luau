--!strict
local BadgeService = game:GetService("BadgeService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Log = require(Shared.Log)
local Net = require(Shared.Net)
local Signal = require(Shared.Signal)
local TitleRules = require(Shared.TitleRules)
local Types = require(Shared.Types)
local Pets = require(Shared.Config.Pets) :: any
local Titles = require(Shared.Config.Titles) :: any
local ActorService = require(script.Parent.ActorService)
local AdminService = require(script.Parent.AdminService)
local EconomyService = require(script.Parent.EconomyService)
local HomeService = require(script.Parent.HomeService)
local IncubatorService = require(script.Parent.IncubatorService)
local PetService = require(script.Parent.PetService)
local RaceService = require(script.Parent.RaceService)
local RankService = require(script.Parent.RankService)
local SeasonService = require(script.Parent.SeasonService)
local SprintService = require(script.Parent.SprintService)
local StateService = require(script.Parent.StateService)
local StatsService = require(script.Parent.StatsService)

local TitleService = {}

type Actor = Types.Actor

local TAG = "TitleService"
local PUBLIC_TITLE = "Title"
local PASS_KIND = "pass"
local VEHICLES_STAT = "vehicles_bought"

-- Only a stat some title or badge reads triggers a check: studs_driven counts every few frames.
local WATCHED_STATS: { [string]: boolean } = { [VEHICLES_STAT] = true }
for _, row in Titles.List do
	if row.Unlock.Stat then
		WATCHED_STATS[row.Unlock.Stat] = true
	end
end
for _, row in TitleRules.badges() do
	if row.Trigger.Stat then
		WATCHED_STATS[row.Trigger.Stat] = true
	end
end

-- A badge with id zero is earned for the session only, so tests and the screens can see it without the platform.
TitleService.BadgeEarned = Signal.new() :: Signal.Signal<Actor, string>
TitleService.TitleGained = Signal.new() :: Signal.Signal<Actor, string>

local earned: { [Actor]: { [string]: boolean } } = {}
local known: { [Actor]: { [string]: boolean } } = {}

local function data(actor: Actor): Types.PlayerData
	return actor.Data :: Types.PlayerData
end

local function notify(actor: Actor, key: string, values: { [string]: any }?)
	if actor.Player then
		Net.fire("Notice", actor.Player, key, values)
	end
end

function TitleService.context(actor: Actor): TitleRules.Context
	local passes: { [string]: boolean } = {}
	for _, row in Titles.List do
		if row.Unlock.Kind == PASS_KIND then
			passes[row.Unlock.Pass] = EconomyService.hasPass(actor, row.Unlock.Pass)
		end
	end
	return { Passes = passes }
end

function TitleService.holds(actor: Actor, id: string): boolean
	return TitleRules.holds(data(actor), id, TitleService.context(actor))
end

function TitleService.held(actor: Actor): { string }
	return TitleRules.held(data(actor), TitleService.context(actor))
end

-- Stats count many times a second while driving: the nameplate is sent only when the title changes.
local function publish(actor: Actor)
	local active = data(actor).Cosmetics.ActiveTitle
	if StateService.getPublic(actor, PUBLIC_TITLE) ~= active then
		StateService.setPublic(actor, PUBLIC_TITLE, active)
	end
end

function TitleService.setTitle(actor: Actor, id: string): (boolean, string)
	if not TitleRules.row(id) or not TitleService.holds(actor, id) then
		return false, Net.Reason.NotAllowed
	end
	StateService.set(actor, { "Cosmetics", "ActiveTitle" }, id)
	publish(actor)
	return true, Net.Reason.Ok
end

-- A title held only through a pass goes back to the default when the pass is gone.
local function checkTitles(actor: Actor)
	if not actor.Data then
		return
	end
	local active = data(actor).Cosmetics.ActiveTitle
	if not TitleService.holds(actor, active) then
		StateService.set(actor, { "Cosmetics", "ActiveTitle" }, Titles.DefaultTitle)
	end
	local seen = known[actor]
	local now: { [string]: boolean } = {}
	for _, id in TitleService.held(actor) do
		now[id] = true
		if seen and not seen[id] then
			local row = TitleRules.row(id) :: any
			notify(actor, "Titles.Gained", { title = row.Name })
			TitleService.TitleGained:Fire(actor, id)
		end
	end
	known[actor] = now
	publish(actor)
end

function TitleService.hasBadge(actor: Actor, id: string): boolean
	return data(actor).BadgesAwarded[id] == true or (earned[actor] ~= nil and (earned[actor] :: any)[id] == true)
end

local function award(actor: Actor, row: any)
	if TitleService.hasBadge(actor, row.Id) then
		return
	end
	local set = earned[actor] or {}
	earned[actor] = set
	set[row.Id] = true
	TitleService.BadgeEarned:Fire(actor, row.Id)
	local player = actor.Player
	if row.BadgeId == 0 or not player then
		return
	end
	task.spawn(function()
		local ok, result = pcall(function()
			return BadgeService:AwardBadgeAsync(player.UserId, row.BadgeId)
		end)
		if ok and result and ActorService.isActive(actor) then
			StateService.set(actor, { "BadgesAwarded", row.Id }, true)
		elseif not ok then
			set[row.Id] = nil
			Log.warn(TAG, "Badge %s not awarded: %s", row.Id, tostring(result))
		end
	end)
end

local function checkBadges(actor: Actor)
	if not actor.Data then
		return
	end
	local context = TitleService.context(actor)
	for _, row in TitleRules.badges() do
		if TitleRules.meets(data(actor), row.Trigger, context) then
			award(actor, row)
		end
	end
end

function TitleService.check(actor: Actor)
	checkTitles(actor)
	checkBadges(actor)
end

local function onHatch(actor: Actor, hatch: any)
	local pet = Pets.ById[hatch.Pet]
	local moment = { Rarity = if pet then pet.Rarity else "", Size = hatch.Size, Finish = hatch.Finish }
	for _, row in TitleRules.badges() do
		if TitleRules.hatchMeets(row.Trigger, moment) then
			award(actor, row)
		end
	end
	TitleService.check(actor)
end

function TitleService.init()
	AdminService.register("titles", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		return { Held = TitleService.held(actor), Active = data(actor).Cosmetics.ActiveTitle }
	end)
	AdminService.register("setTitle", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		local ok, reason = TitleService.setTitle(actor, tostring(arguments.Id))
		return { Ok = ok, Reason = reason }
	end)
	AdminService.register("badges", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		local list = {}
		for _, row in TitleRules.badges() do
			if TitleService.hasBadge(actor, row.Id) then
				table.insert(list, row.Id)
			end
		end
		return list
	end)
end

function TitleService.start()
	Net.on("SetTitle", function(player: Player, id: string)
		local actor = ActorService.get(player)
		if not actor or not actor.Data then
			return false, Net.Reason.NotReady
		end
		return TitleService.setTitle(actor, id)
	end)
	ActorService.Added:Connect(function(actor: Actor)
		TitleService.check(actor)
	end)
	ActorService.Removing:Connect(function(actor: Actor)
		earned[actor] = nil
		known[actor] = nil
	end)
	StatsService.Counted:Connect(function(actor: Actor, id: string)
		if WATCHED_STATS[id] then
			TitleService.check(actor)
		end
	end)
	RankService.RankedUp:Connect(TitleService.check)
	EconomyService.PerksChanged:Connect(TitleService.check)
	PetService.IndexChanged:Connect(TitleService.check)
	PetService.Added:Connect(TitleService.check)
	HomeService.Upgraded:Connect(TitleService.check)
	SprintService.LevelChanged:Connect(TitleService.check)
	RaceService.Finished:Connect(TitleService.check)
	SeasonService.Paid:Connect(TitleService.check)
	IncubatorService.Hatched:Connect(onHatch)
end

return TitleService

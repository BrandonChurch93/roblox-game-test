--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Net = require(Shared.Net)
local QuestRules = require(Shared.QuestRules)
local Signal = require(Shared.Signal)
local Types = require(Shared.Types)
local ActorService = require(script.Parent.ActorService)
local AdminService = require(script.Parent.AdminService)
local AnalyticsHub = require(script.Parent.AnalyticsHub)
local ClockService = require(script.Parent.ClockService)
local EconomyService = require(script.Parent.EconomyService)
local SeasonService = require(script.Parent.SeasonService)
local SocialService = require(script.Parent.SocialService)
local StateService = require(script.Parent.StateService)
local StatsService = require(script.Parent.StatsService)

local QuestService = {}

type Actor = Types.Actor
type Kind = QuestRules.Kind

local KINDS: { Kind } = { "Daily", "Weekly" }
local FRIEND_CONDITION = "friend_in_server"

QuestService.Completed = Signal.new() :: Signal.Signal<Actor, Kind, string>
QuestService.Claimed = Signal.new() :: Signal.Signal<Actor, Kind, string>

local rng = Random.new()
local resetTimer: thread? = nil

local function data(actor: Actor): Types.PlayerData
	return actor.Data :: Types.PlayerData
end

local function notify(actor: Actor, key: string, values: { [string]: any }?)
	if actor.Player then
		Net.fire("Notice", actor.Player, key, values)
	end
end

function QuestService.conditions(actor: Actor): { [string]: boolean }
	return { [FRIEND_CONDITION] = SocialService.friendsHere(actor) > 0 }
end

-- Draws a list again when its reset key is not the one saved: the first look after a reset makes the new list.
function QuestService.ensure(actor: Actor, at: number?): boolean
	if not actor.Data then
		return false
	end
	local now = at or ClockService.now()
	local changed = false
	for _, kind in KINDS do
		local key = QuestRules.key(kind, now)
		if (data(actor).Quests :: any)[kind .. "Key"] ~= key then
			local drawn = QuestRules.draw(kind, data(actor).Reach, QuestService.conditions(actor), rng)
			StateService.set(actor, { "Quests", kind }, drawn)
			StateService.set(actor, { "Quests", kind .. "Key" }, key)
			changed = true
		end
	end
	return changed
end

function QuestService.list(actor: Actor, kind: Kind): { Types.QuestEntry }
	QuestService.ensure(actor)
	return (data(actor).Quests :: any)[kind]
end

function QuestService.text(kind: Kind, entry: Types.QuestEntry): string
	local row = QuestRules.row(kind, entry.Id)
	return if row then Copy.quest(row.Text, QuestRules.target(kind, entry.Id, entry.Tier), row.TextOne) else entry.Id
end

-- Progress comes only from the stat a quest names, and stops at its target.
local function counted(actor: Actor, id: string, delta: number)
	QuestService.ensure(actor)
	for _, kind in KINDS do
		for index, entry in QuestService.list(actor, kind) do
			local row = QuestRules.row(kind, entry.Id)
			if row and row.Metric == id and not entry.Claimed then
				local target = QuestRules.target(kind, entry.Id, entry.Tier)
				if entry.Progress < target then
					local progress = math.min(target, entry.Progress + delta)
					StateService.set(actor, { "Quests", kind, index, "Progress" }, progress)
					if progress >= target then
						notify(actor, "Quests.Done", { quest = QuestService.text(kind, entry) })
						QuestService.Completed:Fire(actor, kind, entry.Id)
					end
				end
			end
		end
	end
end

function QuestService.claim(actor: Actor, kind: Kind, index: number): (boolean, string)
	QuestService.ensure(actor)
	local entry = QuestService.list(actor, kind)[index]
	if not entry then
		return false, Net.Reason.NotFound
	end
	if entry.Claimed then
		return false, Net.Reason.Empty
	end
	local row = QuestRules.row(kind, entry.Id)
	if not row or entry.Progress < QuestRules.target(kind, entry.Id, entry.Tier) then
		return false, Net.Reason.NotReady
	end
	StateService.set(actor, { "Quests", kind, index, "Claimed" }, true)
	EconomyService.add(actor, "Gems", row.Gems, EconomyService.Kind.Gameplay, "quest_" .. entry.Id)
	SeasonService.addXp(actor, row.SeasonXp, "quest")
	notify(actor, "Quests.Claimed", { gems = row.Gems, xp = row.SeasonXp })
	AnalyticsHub.custom(actor, "quest_" .. entry.Id, entry.Tier)
	QuestService.Claimed:Fire(actor, kind, entry.Id)
	return true, Net.Reason.Ok
end

local function ensureAll()
	for _, actor in ActorService.all() do
		QuestService.ensure(actor)
	end
end

-- One timer to the nearer reset; the clock moved for a test also redraws.
local function schedule()
	if resetTimer then
		task.cancel(resetTimer)
	end
	local now = ClockService.now()
	local nextAt = math.min(QuestRules.nextReset("Daily", now), QuestRules.nextReset("Weekly", now))
	resetTimer = task.delay(math.max(1, nextAt - now + 1), function()
		resetTimer = nil
		ensureAll()
		schedule()
	end)
end

function QuestService.init()
	AdminService.register("quests", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		QuestService.ensure(actor)
		return data(actor).Quests
	end)
	AdminService.register("questRedraw", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		StateService.set(actor, { "Quests", "DailyKey" }, "")
		StateService.set(actor, { "Quests", "WeeklyKey" }, "")
		QuestService.ensure(actor)
		return data(actor).Quests
	end)
	AdminService.register("claimQuest", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		local kind: Kind = if arguments.Kind == "Weekly" then "Weekly" else "Daily"
		local ok, reason = QuestService.claim(actor, kind, math.floor(tonumber(arguments.Amount) or 0))
		return { Ok = ok, Reason = reason }
	end)
end

function QuestService.start()
	Net.on("ClaimQuest", function(player: Player, kind: Kind, index: number)
		local actor = ActorService.get(player)
		if not actor or not actor.Data then
			return false, Net.Reason.NotReady
		end
		return QuestService.claim(actor, kind, index)
	end)
	ActorService.Added:Connect(function(actor: Actor)
		QuestService.ensure(actor)
	end)
	StatsService.Counted:Connect(function(actor: Actor, id: string, _value: number, delta: number)
		if actor.Data then
			counted(actor, id, delta)
		end
	end)
	ClockService.Advanced:Connect(function()
		ensureAll()
		schedule()
	end)
	schedule()
end

function QuestService.stop()
	if resetTimer then
		task.cancel(resetTimer)
		resetTimer = nil
	end
end

return QuestService

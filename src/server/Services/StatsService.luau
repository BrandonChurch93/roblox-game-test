--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Signal = require(Shared.Signal)
local Types = require(Shared.Types)
local Districts = require(Shared.Config.Districts) :: any
local Stats = require(Shared.Config.Stats) :: any
local ActorService = require(script.Parent.ActorService)
local AdminService = require(script.Parent.AdminService)
local ClockService = require(script.Parent.ClockService)
local SocialService = require(script.Parent.SocialService)
local StateService = require(script.Parent.StateService)
local ZoneService = require(script.Parent.ZoneService)

local StatsService = {}

type Actor = Types.Actor

local KNOWN: { [string]: boolean } = {}
for _, row in Stats.List do
	KNOWN[row.Id] = true
end

StatsService.Counted = Signal.new() :: Signal.Signal<Actor, string, number, number>

function StatsService.isStat(id: string): boolean
	return KNOWN[id] == true
end

function StatsService.value(actor: Actor, id: string): number
	local data = actor.Data :: Types.PlayerData?
	return if data then data.Stats[id] or 0 else 0
end

-- The one way a stat moves: quests, titles, badges and leaderboards hear every count through Counted.
function StatsService.add(actor: Actor, id: string, amount: number?)
	if not KNOWN[id] then
		error("StatsService: no stat " .. tostring(id), 2)
	end
	local delta = amount or 1
	if not actor.Data or delta <= 0 or delta ~= delta then
		return
	end
	local value = StateService.increment(actor, { "Stats", id }, delta)
	StatsService.Counted:Fire(actor, id, value, delta)
end

function StatsService.joined(actor: Actor): boolean
	local data = actor.Data :: Types.PlayerData?
	if not data then
		return false
	end
	local today = ClockService.dayKey()
	if data.LastDayKey == today then
		return false
	end
	StateService.set(actor, { "LastDayKey" }, today)
	StateService.set(actor, { "DaysPlayed" }, data.DaysPlayed + 1)
	StatsService.add(actor, "days_played")
	return true
end

function StatsService.visit(actor: Actor, zoneId: string): boolean
	local data = actor.Data :: Types.PlayerData?
	if not data or not Districts.ById[zoneId] then
		return false
	end
	local today = ClockService.dayKey()
	if data.Visits.DayKey ~= today then
		StateService.set(actor, { "Visits" }, { DayKey = today, Ids = {} })
	end
	if data.Visits.Ids[zoneId] then
		return false
	end
	StateService.set(actor, { "Visits", "Ids", zoneId }, true)
	StatsService.add(actor, "districts_visited")
	return true
end

function StatsService.init()
	AdminService.register("stat", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		local id = tostring(arguments.Id)
		local amount = tonumber(arguments.Amount)
		if amount then
			StatsService.add(actor, id, amount)
		elseif not KNOWN[id] then
			error("no stat " .. id, 0)
		end
		return StatsService.value(actor, id)
	end)
	AdminService.register("statsOf", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		return table.clone((actor.Data :: Types.PlayerData).Stats)
	end)
	AdminService.register("setFriend", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		local other = ActorService.byName(tostring(arguments.Other))
		if not other then
			error("no actor " .. tostring(arguments.Other), 0)
		end
		SocialService.setFriends(actor, other, arguments.Flag ~= false)
		return { Friends = SocialService.friendsHere(actor), Other = SocialService.friendsHere(other) }
	end)
	AdminService.register("setGroup", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		SocialService.setInGroup(actor, arguments.Flag ~= false)
		return SocialService.inGroup(actor)
	end)
end

function StatsService.start()
	ActorService.Added:Connect(function(actor: Actor)
		StatsService.joined(actor)
		local zone = ZoneService.zoneOf(actor)
		if zone then
			StatsService.visit(actor, zone)
		end
	end)
	ZoneService.Changed:Connect(function(actor: Actor, zone: string)
		StatsService.visit(actor, zone)
	end)
end

return StatsService

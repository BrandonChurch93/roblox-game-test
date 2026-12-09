--!strict
-- The admin panel's actions (10-LIVE-OPS.md section 4, Config/Admin). Each is a remote admin command panel_<id>:
-- AdminService checks the caller is an admin, then the action runs for that caller with the AdminAction fields.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Formulas = require(Shared.Formulas)
local Net = require(Shared.Net)
local Types = require(Shared.Types)
local Admin = require(Shared.Config.Admin) :: any
local Districts = require(Shared.Config.Districts) :: any
local Homes = require(Shared.Config.Homes) :: any
local Rank = require(Shared.Config.Rank) :: any
local Sprint = require(Shared.Config.Sprint) :: any
local Vehicles = require(Shared.Config.Vehicles) :: any
local AdminService = require(script.Parent.AdminService)
local BotService = require(script.Parent.BotService)
local CityEventService = require(script.Parent.CityEventService)
local ClockService = require(script.Parent.ClockService)
local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)
local EggService = require(script.Parent.EggService)
local ResidentService = require(script.Parent.ResidentService)
local SprintService = require(script.Parent.SprintService)
local StateService = require(script.Parent.StateService)
local VehicleService = require(script.Parent.VehicleService)
local ZoneService = require(script.Parent.ZoneService)

type Actor = Types.Actor
type Arguments = AdminService.Arguments

local AdminPanelService = {}

local PREFIX = "panel_"
local SECONDS_PER_MINUTE = 60
local TOKEN_IDS = { boss = true, festival = true }

local function call(name: string, arguments: Arguments, caller: Actor?): any
	local ok, result = AdminService.run(name, arguments, caller)
	if not ok then
		error(result, 0)
	end
	return result
end

local function need(value: any, what: string): any
	if value == nil then
		error("give " .. what, 0)
	end
	return value
end

local function districtOf(id: any): string
	if type(id) ~= "string" or not Districts.ById[id] then
		error("Id must be a district", 0)
	end
	return id
end

local function positionOf(actor: Actor): Vector3
	local at = actor:getPosition()
	if not at then
		error("the caller has no position", 0)
	end
	return at
end

local function caller(actor: Actor?): Actor
	return need(actor, "a caller")
end

local function register(id: string, run: (arguments: Arguments, actor: Actor) -> any, studioOnly: boolean?)
	AdminService.register(PREFIX .. id, function(arguments: Arguments, actor: Actor?)
		if studioOnly and not RunService:IsStudio() then
			error("Studio only", 0)
		end
		return run(arguments, caller(actor))
	end, true)
end

local function feedAll(key: string, values: { [string]: any })
	for _, player in Players:GetPlayers() do
		Net.fire("Feed", player, key, values)
	end
end

local function registerTime()
	register("set_clock", function(arguments)
		local hour = need(arguments.Amount, "an hour")
		ClockService.setClockTime(hour)
		return { ClockTime = ClockService.clockTime() }
	end)
	register("pause_clock", function(arguments)
		ClockService.setPaused(arguments.Flag == true)
		return { Paused = arguments.Flag == true }
	end)
	register("skip_clock", function(arguments)
		local mark = need(arguments.Id, "dawn or dusk")
		if not table.find(Admin.ClockMarks, mark) then
			error("Id must be dawn or dusk", 0)
		end
		-- Skipping lands on the next change: when that change is the other mark, one more skip reaches this one.
		if ClockService.isNight() == (mark == "dusk") then
			ClockService.skipToChange()
		end
		ClockService.skipToChange()
		return { ClockTime = ClockService.clockTime(), Night = ClockService.isNight() }
	end)
end

local function registerWorld()
	register("start_weather", function(arguments)
		return call("setWeather", { Id = arguments.Id })
	end)
	register("clear_weather", function()
		return call("clearWeather", {})
	end)
	register("start_event", function(arguments)
		local result = call("startEvent", { Id = need(arguments.Id, "an event"), Warning = Admin.EventWarningSeconds })
		if not result.Ok then
			error("the event did not start: " .. tostring(result.Why), 0)
		end
		return { Ok = true }
	end)
	register("end_event", function()
		if not CityEventService.endCurrent() then
			error("no event is running", 0)
		end
		return { Ok = true }
	end)
	register("golden_nest", function(arguments)
		if not EggService.goldenIn(districtOf(arguments.Id)) then
			error("no free nest for a Golden egg", 0)
		end
		return { Ok = true }
	end)
	local function drop(eventId: string, actor: Actor)
		local zone = ZoneService.zoneOf(actor)
		local district = if zone and Districts.ById[zone] then zone else Districts.Order[1]
		local ok, why = CityEventService.drop(eventId, positionOf(actor), district)
		if not ok then
			error("needs its event running: " .. tostring(why), 0)
		end
		return { Ok = true }
	end
	register("drop_crate", function(_arguments, actor)
		return drop("egg_rush", actor)
	end)
	register("drop_meteor", function(_arguments, actor)
		return drop("meteor_shower", actor)
	end)
	register("server_boost", function(arguments)
		local minutes = need(arguments.Amount, "minutes")
		local seconds = EconomyService.startServerBoost(need(arguments.Id, "a boost"), minutes * SECONDS_PER_MINUTE)
		return { Seconds = seconds }
	end)
end

local function registerPlayers()
	register("give_cash", function(arguments, actor)
		return call("giveCash", { Amount = arguments.Amount }, actor)
	end)
	register("give_gems", function(arguments, actor)
		return call("giveGems", { Amount = arguments.Amount }, actor)
	end)
	register("give_tokens", function(arguments, actor)
		if not TOKEN_IDS[arguments.Id] then
			error("Id must be boss or festival", 0)
		end
		return call("giveTokens", { Amount = arguments.Amount, Id = arguments.Id }, actor)
	end)
	register("give_egg", function(arguments, actor)
		return call("giveEgg", { Id = arguments.Id, Amount = arguments.Amount }, actor)
	end)
	register("give_pet", function(arguments, actor)
		return call("givePet", { Id = arguments.Id, Finish = arguments.Finish, Size = arguments.Size }, actor)
	end)
	register("give_car", function(arguments, actor)
		local id = need(arguments.Id, "a car")
		if not Vehicles.ById[id] then
			error("no car " .. tostring(id), 0)
		end
		return { Granted = VehicleService.grant(actor, id) }
	end)
	register("give_sprint", function(arguments, actor)
		local levels = math.floor(need(arguments.Amount, "levels"))
		local sprint = (actor.Data :: Types.PlayerData).Sprint
		local xp = -sprint.Xp
		for level = sprint.Level, math.min(sprint.Level + levels, Sprint.MaxLevel) - 1 do
			xp += Formulas.sprintXpToNext(level)
		end
		return { Level = SprintService.addXp(actor, math.max(xp, 0)) }
	end)
	register("set_rank", function(arguments, actor)
		local rank = tonumber(need(arguments.Id, "a Rank"))
		if not rank or rank < 0 or rank > #Rank.Costs or rank ~= math.floor(rank) then
			error("Rank must be 0 to " .. #Rank.Costs, 0)
		end
		StateService.set(actor, { "Rank" }, rank)
		return { Rank = rank, Opened = VehicleService.checkGates(actor) }
	end)
	register("set_reach", function(arguments, actor)
		local district = districtOf(arguments.Id)
		StateService.set(actor, { "Reach" }, Districts.ById[district].Order)
		return { Reach = Districts.ById[district].Order }
	end)
	register("set_home", function(arguments, actor)
		local tier = tonumber(need(arguments.Id, "a home tier"))
		if not tier or not Homes.Tiers[tier] then
			error("no home tier " .. tostring(arguments.Id), 0)
		end
		return call("setHome", { Tier = tier }, actor)
	end)
	register("unlock_district", function(arguments, actor)
		local district = districtOf(arguments.Id)
		StateService.set(actor, { "UnlockedDistricts", district }, true)
		return { District = district }
	end)
	register("reset_tutorial", function(_arguments, actor)
		return call("tutorial", { Reset = true }, actor)
	end)
	register("wipe_data", function(_arguments, actor)
		for key, value in DataService.template() :: any do
			StateService.set(actor, { key }, value)
		end
		return { Ok = true }
	end, true)
end

local function registerCity()
	register("announce", function(arguments)
		local id = need(arguments.Id, "a line")
		if not table.find(Admin.Announcements, id) then
			error("no preset line " .. tostring(id), 0)
		end
		feedAll("Announce." .. id, {})
		return { Ok = true }
	end)
	register("fireworks", function(_arguments, actor)
		Net.fireAll("Fireworks", positionOf(actor) + Vector3.new(0, Admin.FireworksLiftStuds, 0))
		return { Ok = true }
	end)
	register("summon_residents", function()
		local count = 0
		for _, row in ResidentService.list() do
			ResidentService.summon(row.Plot, "wave", Admin.ResidentSummonSeconds)
			count += 1
		end
		return { Residents = count }
	end)
	register("force_raccoon", function()
		local ok, why = CityEventService.force("raccoon_raid", 0)
		if not ok then
			error("the raid did not start: " .. tostring(why), 0)
		end
		return { Ok = true }
	end)
	register("start_call", function(arguments)
		local result = call("startCall", { Kind = need(arguments.Id, "a call kind") })
		if not result.Ok then
			error("the call did not start: " .. tostring(result.Why), 0)
		end
		return { Ok = true }
	end)
	register("end_calls", function()
		call("endCalls", {})
		return { Ok = true }
	end)
end

local function registerDebug()
	-- The full run outlasts a remote's wait, so the result comes back as a notice.
	register("run_tests", function(_arguments, actor)
		task.spawn(function()
			local ok, summary = AdminService.run("runTests", {})
			if actor.Player then
				local passed = if ok then summary.passed else 0
				local failed = if ok then summary.failed else 1
				Net.fire("Notice", actor.Player, "AdminScreen.Tests", { passed = passed, failed = failed })
			end
		end)
		return { Started = true }
	end)
	register("run_bot", function(arguments, actor)
		return call("runBot", { Name = need(arguments.Id, "a bot") }, actor)
	end)
	register("lists", function()
		return { Bots = BotService.names() }
	end)
end

function AdminPanelService.init()
	registerTime()
	registerWorld()
	registerPlayers()
	registerCity()
	registerDebug()
end

function AdminPanelService.start() end

return AdminPanelService

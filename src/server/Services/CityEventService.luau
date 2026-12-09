--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local CityEventRules = require(Shared.CityEventRules)
local Formulas = require(Shared.Formulas)
local Log = require(Shared.Log)
local Net = require(Shared.Net)
local Signal = require(Shared.Signal)
local Types = require(Shared.Types)
local Events = require(Shared.Config.Events) :: any
local World = require(Shared.Config.World) :: any
local ActorService = require(script.Parent.ActorService)
local AdminService = require(script.Parent.AdminService)
local AnalyticsHub = require(script.Parent.AnalyticsHub)
local CalloutService = require(script.Parent.CalloutService)
local ClockService = require(script.Parent.ClockService)
local EconomyService = require(script.Parent.EconomyService)
local PetService = require(script.Parent.PetService)
local StateService = require(script.Parent.StateService)
local StatsService = require(script.Parent.StatsService)
local WeatherService = require(script.Parent.WeatherService)

local Modules = script.Parent:WaitForChild("CityEvents")

local CityEventService = {}

type Actor = Types.Actor
export type Run = {
	Id: string,
	Phase: string,
	WarnAt: number,
	StartsAt: number,
	EndsAt: number,
	Info: { [string]: any },
	Marker: Vector3?,
	Radius: number?,
	Joined: { [number]: boolean },
	Done: boolean,
	Result: { Key: string, Values: { [string]: any } }?,
	State: any,
	Forced: boolean,
}
type Entry = { Id: string, WarnAt: number, StartsAt: number, EndsAt: number?, Outcome: string?, Forced: boolean }
export type Context = {
	now: () -> number,
	actors: () -> { Actor },
	players: () -> number,
	join: (run: Run, actor: Actor) -> (),
	notify: (actor: Actor, key: string, values: { [string]: any }?) -> (),
	feed: (key: string, values: { [string]: any }, except: Actor?) -> (),
	publish: () -> (),
	landing: (center: Vector3, inner: number, count: number) -> { Vector3 },
	incomeCash: (actor: Actor, seconds: number) -> number,
	random: () -> Random,
	folder: () -> Instance,
	nameOf: (actor: Actor) -> string,
}

local TAG = "CityEventService"
local WORLD_PATH = "CityEvent"
local FOLDER = "Events"
local SECONDS_PER_MINUTE = 60
local PLAY = Events.Play
local TICK_SECONDS: number = 1 / PLAY.TickHz
local SYNC_SECONDS: number = 1 / PLAY.SyncHz

local MODULE_NAMES = {
	egg_rush = "EggRush",
	meteor_shower = "MeteorShower",
	grand_prix = "GrandPrix",
	raccoon_raid = "RaccoonRaid",
	guardian_rampage = "GuardianRampage",
}

CityEventService.Started = Signal.new() :: Signal.Signal<string>
CityEventService.Ended = Signal.new() :: Signal.Signal<string, string>

local modules: { [string]: any } = {}
local current: Run? = nil
local results: { Id: string, Key: string, Values: { [string]: any }, Until: number }? = nil
local timeline: { Entry } = {}
local startedAt = 0
local lastStart: number? = nil
local nextAt = 0
local lastTick = 0
local accumulated = 0
local syncAccumulated = 0
local random = Random.new()
local connections: { RBXScriptConnection } = {}
local context: Context

local function nameOf(actor: Actor): string
	return if actor.Player then actor.Player.DisplayName else actor.Name
end

local function notify(actor: Actor, key: string, values: { [string]: any }?)
	if actor.Player then
		Net.fire("Notice", actor.Player, key, values or {})
	end
end

local function feed(key: string, values: { [string]: any }, except: Actor?)
	for _, player in Players:GetPlayers() do
		if not (except and except.Player == player) then
			Net.fire("Feed", player, key, values)
		end
	end
end

local function actors(): { Actor }
	local list = {}
	for _, actor in ActorService.all() do
		if actor.Data then
			table.insert(list, actor)
		end
	end
	return list
end

local function folder(): Instance
	local root = workspace:FindFirstChild(World.Runtime.Root)
	if not root then
		root = Instance.new("Folder")
		root.Name = World.Runtime.Root
		root.Parent = workspace
	end
	local found = (root :: Instance):FindFirstChild(FOLDER)
	if not found then
		found = Instance.new("Folder")
		found.Name = FOLDER
		found.Parent = root
	end
	return found :: Instance
end

local landingParams = RaycastParams.new()
landingParams.FilterType = Enum.RaycastFilterType.Include
landingParams.IgnoreWater = false
local terrainParams = RaycastParams.new()
terrainParams.FilterType = Enum.RaycastFilterType.Include
terrainParams.FilterDescendantsInstances = { workspace.Terrain }

-- Open ground around a center: no roof, no water, no steep slope, not on top of another pick. A spot is
-- measured against the terrain under it, so a district whose habitat sits on a roof still gets street spots.
local function landing(center: Vector3, inner: number, count: number): { Vector3 }
	local look = PLAY.Landing
	local include: { Instance } = { workspace.Terrain }
	local world = workspace:FindFirstChild("World")
	if world then
		table.insert(include, world)
	end
	landingParams.FilterDescendantsInstances = include
	local picks: { Vector3 } = {}
	local tries = 0
	while #picks < count and tries < count * look.Tries do
		tries += 1
		local angle = random:NextNumber(0, 2 * math.pi)
		local reach = inner + random:NextNumber(look.RingStuds[1], look.RingStuds[2])
		local probe = Vector3.new(center.X + math.cos(angle) * reach, center.Y + look.ProbeAboveStuds, center.Z + math.sin(angle) * reach)
		local down = Vector3.new(0, -look.ProbeDepthStuds, 0)
		local hit = workspace:Raycast(probe, down, landingParams)
		if not hit or hit.Material == Enum.Material.Water or hit.Normal.Y < look.MinNormalY then
			continue
		end
		local ground = workspace:Raycast(probe, down, terrainParams)
		if ground then
			if hit.Position.Y - ground.Position.Y > look.MaxOverGroundStuds then
				continue
			end
		elseif math.abs(hit.Position.Y - center.Y) > look.MaxRiseStuds then
			continue
		end
		local clear = true
		for _, other in picks do
			if (other - hit.Position).Magnitude < look.MinGapStuds then
				clear = false
				break
			end
		end
		if clear then
			table.insert(picks, hit.Position)
		end
	end
	return picks
end

local function incomeCash(actor: Actor, seconds: number): number
	local data = actor.Data :: Types.PlayerData
	local floor = Formulas.districtByOrder(data.Reach).BaseIncome * EconomyService.multiplier(actor)
	return math.floor(seconds * math.max(PetService.incomePerSecond(actor), floor) + 0.5)
end

local function publish()
	local run = current
	if run then
		StateService.setWorld({ WORLD_PATH }, {
			Id = run.Id,
			Phase = run.Phase,
			WarnAt = run.WarnAt,
			StartsAt = run.StartsAt,
			EndsAt = run.EndsAt,
			Marker = if run.Marker then { run.Marker.X, run.Marker.Y, run.Marker.Z } else nil,
			Radius = run.Radius,
			Info = run.Info,
		})
	elseif results then
		StateService.setWorld({ WORLD_PATH }, { Id = results.Id, Phase = "results", Result = { Key = results.Key, Values = results.Values }, Until = results.Until })
	else
		StateService.setWorld({ WORLD_PATH }, nil)
	end
end

local function join(run: Run, actor: Actor)
	if run.Joined[actor.UserId] or not actor.Data then
		return
	end
	run.Joined[actor.UserId] = true
	StatsService.add(actor, "events_joined")
	AnalyticsHub.custom(actor, "event_joined", nil, { run.Id })
end

local function runnable(): { [string]: boolean }
	local allowed: { [string]: boolean } = {}
	for id, module in modules do
		local ok, can = pcall(module.canRun, context)
		if ok and can then
			allowed[id] = true
		elseif not ok then
			Log.warn(TAG, "%s canRun failed: %s", id, tostring(can))
		end
	end
	return allowed
end

local function record(run: Run, outcome: string?)
	for index = #timeline, 1, -1 do
		local entry = timeline[index]
		if entry.Id == run.Id and entry.StartsAt == run.StartsAt then
			entry.EndsAt = if outcome then run.EndsAt else entry.EndsAt
			entry.Outcome = outcome
			return
		end
	end
end

local function warn(id: string, startsAt: number, forced: boolean)
	local row = CityEventRules.rowOf(id)
	local run: Run = {
		Id = id,
		Phase = "warning",
		WarnAt = startsAt - Events.CityEventWarningSeconds,
		StartsAt = startsAt,
		EndsAt = startsAt + row.Minutes * SECONDS_PER_MINUTE,
		Info = {},
		Marker = nil,
		Radius = nil,
		Joined = {},
		Done = false,
		Result = nil,
		State = nil,
		Forced = forced,
	}
	local module = modules[id]
	if module.prepare then
		module.prepare(context, run)
	end
	current = run
	results = nil
	lastStart = startsAt
	nextAt = CityEventRules.nextStart(startedAt, lastStart)
	table.insert(timeline, { Id = id, WarnAt = run.WarnAt, StartsAt = startsAt, EndsAt = nil, Outcome = nil, Forced = forced })
	feed("Events.Warning", { event = row.Name })
	publish()
	Log.info(TAG, "%s warned, starts at %.1f", id, startsAt)
end

local function finish(run: Run, outcome: string)
	if current ~= run then
		return
	end
	local module = modules[run.Id]
	local ok, why = pcall(module.finish, context, run, outcome)
	if not ok then
		Log.warn(TAG, "%s finish failed: %s", run.Id, tostring(why))
	end
	current = nil
	run.EndsAt = math.min(run.EndsAt, ClockService.now())
	record(run, outcome)
	local result = run.Result
	if result and outcome ~= "cancelled" then
		-- The result line lives in world state for ResultSeconds and the strip draws it; a feed line too would say it twice.
		results = { Id = run.Id, Key = result.Key, Values = result.Values, Until = ClockService.now() + PLAY.ResultSeconds }
	end
	publish()
	CityEventService.Ended:Fire(run.Id, outcome)
	Log.info(TAG, "%s %s", run.Id, outcome)
end

local function begin(run: Run)
	local module = modules[run.Id]
	local ok, started = pcall(module.start, context, run)
	if not ok then
		Log.warn(TAG, "%s start failed: %s", run.Id, tostring(started))
	end
	if not ok or not started then
		run.Result = nil
		finish(run, "no_target")
		return
	end
	run.Phase = "running"
	local row = CityEventRules.rowOf(run.Id)
	feed("Events.Started", { event = row.Name })
	publish()
	CityEventService.Started:Fire(run.Id)
end

-- One transition per pass, in time order, so a clock jumped far ahead still runs each event's warning, start and end.
local function advance(now: number, dt: number)
	for _ = 1, 64 do
		local run = current
		if run then
			if run.Phase == "warning" then
				if now < run.StartsAt then
					return
				end
				begin(run)
			else
				local module = modules[run.Id]
				local ok, why = pcall(module.step, context, run, now, dt)
				if not ok then
					Log.warn(TAG, "%s step failed: %s", run.Id, tostring(why))
					finish(run, "failed")
				elseif run.Done then
					finish(run, "done")
				elseif now >= run.EndsAt then
					finish(run, "time")
				else
					return
				end
			end
		else
			if results and now >= results.Until then
				results = nil
				publish()
			end
			if now < nextAt - Events.CityEventWarningSeconds then
				return
			end
			local startsAt = nextAt
			local id = CityEventRules.choose(runnable(), random:NextNumber())
			if id then
				warn(id, startsAt, false)
			else
				lastStart = startsAt
				nextAt = CityEventRules.nextStart(startedAt, lastStart)
				table.insert(timeline, { Id = "none", WarnAt = startsAt - Events.CityEventWarningSeconds, StartsAt = startsAt, EndsAt = startsAt, Outcome = "none", Forced = false })
			end
		end
	end
end

local function tick()
	local now = ClockService.now()
	local dt = math.max(now - lastTick, 0)
	lastTick = now
	advance(now, dt)
	for _, module in modules do
		if module.always then
			module.always(context, now)
		end
	end
end

local function sync(now: number)
	local rows = {}
	local run = current
	if run and run.Phase == "running" then
		local module = modules[run.Id]
		if module.sync then
			for _, row in module.sync(context, run) do
				table.insert(rows, row)
			end
		end
	end
	if #rows > 0 then
		Net.fireAll("EventSync", now, rows)
	end
end

function CityEventService.current(): Run?
	return current
end

function CityEventService.isActive(): boolean
	return current ~= nil
end

function CityEventService.timeline(): { Entry }
	return table.clone(timeline)
end

function CityEventService.force(id: string, warning: number?): (boolean, string?)
	if not modules[id] then
		return false, "unknown"
	end
	if current then
		return false, "running"
	end
	if not modules[id].canRun(context) then
		return false, "cannot_run"
	end
	warn(id, ClockService.now() + (warning or Events.CityEventWarningSeconds), true)
	return true, nil
end

function CityEventService.endCurrent(): boolean
	local run = current
	if not run then
		return false
	end
	if run.Phase == "warning" then
		finish(run, "cancelled")
	else
		finish(run, "ended")
	end
	return true
end

-- An admin drop (a crate, a meteor) belongs to its running event, which owns its egg, its marker and its cleanup.
function CityEventService.drop(id: string, near: Vector3, district: string): (boolean, string?)
	local run = current
	if not run or run.Id ~= id or run.Phase ~= "running" then
		return false, "not_running"
	end
	local module = modules[id]
	if not module.drop then
		return false, "unknown"
	end
	local include: { Instance } = { workspace.Terrain }
	local world = workspace:FindFirstChild("World")
	if world then
		table.insert(include, world)
	end
	landingParams.FilterDescendantsInstances = include
	local look = PLAY.Landing
	local hit = workspace:Raycast(near + Vector3.new(0, look.ProbeAboveStuds, 0), Vector3.new(0, -look.ProbeDepthStuds, 0), landingParams)
	if not hit then
		return false, "no_ground"
	end
	module.drop(context, run, hit.Position, district)
	publish()
	return true, nil
end

function CityEventService.module(id: string): any
	return modules[id]
end

function CityEventService.info(): { [string]: any }
	local run = current
	local list = {}
	for id, module in modules do
		list[id] = if module.describe then module.describe(context, run) else nil
	end
	return {
		Current = if run then { Id = run.Id, Phase = run.Phase, WarnAt = run.WarnAt, StartsAt = run.StartsAt, EndsAt = run.EndsAt, Info = run.Info, Joined = run.Joined } else nil,
		Results = results,
		NextAt = nextAt,
		StartedAt = startedAt,
		Now = ClockService.now(),
		Runnable = runnable(),
		Modules = list,
		Timeline = CityEventService.timeline(),
	}
end

local function registerCommands()
	AdminService.register("startEvent", function(arguments)
		local id = tostring(arguments.Id)
		local ok, why = CityEventService.force(id, tonumber(arguments.Warning) or tonumber(arguments.Amount))
		return { Ok = ok, Why = why, Info = CityEventService.info() }
	end, true)
	AdminService.register("endEvent", function()
		return { Ok = CityEventService.endCurrent(), Info = CityEventService.info() }
	end, true)
	AdminService.register("eventInfo", function()
		return CityEventService.info()
	end)
	AdminService.register("eventAction", function(arguments, caller)
		local run = current
		local id = tostring(arguments.Event or (run and run.Id) or "")
		local module = modules[id]
		if not module or not module.action then
			error("no event action for " .. id, 0)
		end
		return module.action(context, run, arguments, AdminService.target(arguments, caller))
	end, true)
	if not RunService:IsStudio() then
		return
	end
	-- Test only: G13.4 runs the schedule from a fresh start.
	AdminService.register("eventSchedule", function(arguments)
		if arguments.Reset then
			if current then
				finish(current, "cancelled")
			end
			table.clear(timeline)
			startedAt = ClockService.now()
			lastStart = nil
			results = nil
			nextAt = CityEventRules.firstStart(startedAt)
			publish()
		end
		if type(arguments.Seed) == "number" then
			random = Random.new(arguments.Seed)
		end
		return CityEventService.info()
	end)
end

function CityEventService.init()
	context = {
		now = ClockService.now,
		actors = actors,
		players = function(): number
			return #actors()
		end,
		join = join,
		notify = notify,
		feed = feed,
		publish = publish,
		landing = landing,
		incomeCash = incomeCash,
		random = function(): Random
			return random
		end,
		folder = folder,
		nameOf = nameOf,
	}
	for id, name in MODULE_NAMES do
		modules[id] = require(Modules:WaitForChild(name) :: any)
	end
	registerCommands()
end

function CityEventService.start()
	startedAt = ClockService.now()
	lastTick = startedAt
	nextAt = CityEventRules.firstStart(startedAt)
	for _, child in folder():GetChildren() do
		child:Destroy()
	end
	for _, module in modules do
		if module.setup then
			module.setup(context)
		end
	end
	publish()
	CalloutService.setCityEventCheck(CityEventService.isActive)
	WeatherService.setEventAura(function(): string?
		local run = current
		if not run or run.Phase ~= "running" then
			return nil
		end
		local row = CityEventRules.rowOf(run.Id)
		return if row and row.Aura ~= "" then row.Aura else nil
	end)
	table.insert(connections, ClockService.Advanced:Connect(tick))
	table.insert(connections, RunService.Heartbeat:Connect(function(step: number)
		accumulated += step
		syncAccumulated += step
		if accumulated >= TICK_SECONDS then
			accumulated = 0
			tick()
		end
		if syncAccumulated >= SYNC_SECONDS then
			syncAccumulated = 0
			sync(ClockService.now())
		end
	end))
end

function CityEventService.stop()
	if current then
		finish(current, "cancelled")
	end
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	for _, module in modules do
		if module.teardown then
			module.teardown(context)
		end
	end
end

return CityEventService

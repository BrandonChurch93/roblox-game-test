--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local LiveConfig = require(Shared.LiveConfig)
local Net = require(Shared.Net)
local Signal = require(Shared.Signal)
local Types = require(Shared.Types)
local WeatherRules = require(Shared.WeatherRules)
local Events = require(Shared.Config.Events) :: any
local Finishes = require(Shared.Config.Finishes) :: any
local Pets = require(Shared.Config.Pets) :: any
local ActorService = require(script.Parent.ActorService)
local AdminService = require(script.Parent.AdminService)
local ClockService = require(script.Parent.ClockService)
local PetService = require(script.Parent.PetService)
local StateService = require(script.Parent.StateService)

local WeatherService = {}

type Actor = Types.Actor
export type Current = { Id: string, StartedAt: number, LeadInUntil: number, EndsAt: number }
export type Entry = { At: number, Kind: string, Id: string? }

local SECONDS_PER_MINUTE = 60
local ROLL_SECONDS: number = Events.WeatherRollMinutes * SECONDS_PER_MINUTE
local AURA_SECONDS = SECONDS_PER_MINUTE
local TICK_SECONDS = 1
local TIMELINE_MAX = 400
local WEATHER_PATH = { "Weather" }
local INFO_PATH = { "WeatherInfo" }
local SHOWCASE = "showcase"

local current: Current? = nil
local startedAt = 0
local lastTick = 0
local accumulated = 0
local chanceOverride: number? = nil
local auraOverride: number? = nil
local eventAura: (() -> string?)? = nil
local timeline: { Entry } = {}
local random = Random.new()
local connection: RBXScriptConnection? = nil

WeatherService.Changed = Signal.new() :: Signal.Signal<string?>

local function log(at: number, kind: string, id: string?)
	table.insert(timeline, { At = at - startedAt, Kind = kind, Id = id })
	if #timeline > TIMELINE_MAX then
		table.remove(timeline, 1)
	end
end

local function rowOf(id: string): any
	return WeatherRules.find(Events.Weather, id)
end

local function publish()
	local now = current
	StateService.setWorld(WEATHER_PATH, if now then now.Id else nil)
	StateService.setWorld(INFO_PATH, if now then table.clone(now) else nil)
end

local function feed(key: string, values: { [string]: any })
	for _, player in Players:GetPlayers() do
		Net.fire("Feed", player, key, values)
	end
end

local function begin(id: string, at: number)
	local row = rowOf(id)
	assert(row, "WeatherService: no weather " .. id)
	current = {
		Id = id,
		StartedAt = at,
		LeadInUntil = at + Events.WeatherLeadInSeconds,
		EndsAt = at + row.Minutes * SECONDS_PER_MINUTE,
	}
	log(at, "start", id)
	publish()
	feed("Weather.Coming", { name = row.Name, effect = Copy.row(row, "Effect") })
	WeatherService.Changed:Fire(id)
end

local function finish(at: number)
	local was = current
	if not was then
		return
	end
	current = nil
	log(at, "end", was.Id)
	publish()
	feed("Weather.Clears", {})
	WeatherService.Changed:Fire(nil)
end

function WeatherService.current(): Current?
	return current
end

function WeatherService.id(): string?
	return if current then current.Id else nil
end

function WeatherService.is(id: string): boolean
	return current ~= nil and current.Id == id
end

function WeatherService.setEventAura(source: () -> string?)
	eventAura = source
end

-- The auras on offer now: the weather's and the running city event's.
function WeatherService.activeAuras(): { string }
	local list = {}
	local row = current and rowOf(current.Id)
	if row and row.Aura and row.Aura ~= "" then
		table.insert(list, row.Aura)
	end
	local fromEvent = eventAura and eventAura()
	if fromEvent and fromEvent ~= "" and not table.find(list, fromEvent) then
		table.insert(list, fromEvent)
	end
	return list
end

local function auraName(id: string): string
	for _, row in Finishes.Auras do
		if row.Id == id then
			return row.Name
		end
	end
	return id
end

local function petName(id: string): string
	local row = Pets.ById[id]
	return if row then row.Name else id
end

-- One check for every showcased pet of the actors given. Returns the gains as { UserId, Uid, Aura, Replaced }.
function WeatherService.auraStep(actors: { Actor }, auraId: string, chance: number, roll: (() -> number)?): { any }
	local draw = roll or function(): number
		return random:NextNumber()
	end
	local gains = {}
	for _, actor in actors do
		if not actor.Data then
			continue
		end
		for index = 1, PetService.slotCount(actor, SHOWCASE) do
			local uid = PetService.occupant(actor, SHOWCASE, index)
			if uid and not PetService.isAway(actor, uid) and draw() < chance then
				local record = PetService.get(actor, uid)
				local gained, replaced = PetService.addAura(actor, uid, auraId)
				if gained and record then
					table.insert(gains, { UserId = actor.UserId, Uid = uid, Aura = auraId, Replaced = replaced })
					if actor.Player then
						local values = { pet = petName(record.Id), aura = auraName(auraId), lost = if replaced then auraName(replaced) else nil }
						Net.fire("Notice", actor.Player, if replaced then "Weather.AuraReplaced" else "Weather.AuraGained", values)
					end
				end
			end
		end
	end
	return gains
end

local function chance(): number
	return chanceOverride or LiveConfig.get("WeatherChance")
end

local function roll(at: number)
	log(at, "roll", nil)
	if current then
		return
	end
	local row = WeatherRules.choose(Events.Weather, ClockService.isNight(), chance(), random:NextNumber(), random:NextNumber())
	if row then
		begin(row.Id, at)
	end
end

local function tick()
	local now = ClockService.now()
	local from = lastTick
	lastTick = now
	if now <= from then
		return
	end
	local rolls = WeatherRules.dueTimes(startedAt + ROLL_SECONDS, ROLL_SECONDS, from, now)
	local auraTimes = WeatherRules.dueTimes(startedAt + AURA_SECONDS, AURA_SECONDS, from, now)
	local marks: { { At: number, Kind: string } } = {}
	for _, at in rolls do
		table.insert(marks, { At = at, Kind = "roll" })
	end
	for _, at in auraTimes do
		table.insert(marks, { At = at, Kind = "aura" })
	end
	table.sort(marks, function(a, b)
		return a.At < b.At
	end)
	for _, mark in marks do
		local live = current
		if live and live.EndsAt <= mark.At then
			finish(live.EndsAt)
		end
		if mark.Kind == "roll" then
			roll(mark.At)
		else
			for _, auraId in WeatherService.activeAuras() do
				WeatherService.auraStep(ActorService.all(), auraId, auraOverride or Events.AuraChancePerMinute)
			end
		end
	end
	local live = current
	if live and live.EndsAt <= now then
		finish(live.EndsAt)
	end
end

function WeatherService.force(id: string)
	if current then
		finish(ClockService.now())
	end
	begin(id, ClockService.now())
end

function WeatherService.clear()
	finish(ClockService.now())
end

function WeatherService.timeline(): { Entry }
	return table.clone(timeline)
end

local function registerCommands()
	AdminService.register("setWeather", function(arguments)
		local id = arguments.Id
		if type(id) ~= "string" or not rowOf(id) then
			error("Id must be a weather id", 0)
		end
		WeatherService.force(id)
		return current
	end, true)
	AdminService.register("clearWeather", function()
		WeatherService.clear()
		return true
	end, true)
	AdminService.register("weatherInfo", function()
		return { Current = current, Auras = WeatherService.activeAuras(), Timeline = WeatherService.timeline(), StartedAt = startedAt, Now = ClockService.now() }
	end)
	if not RunService:IsStudio() then
		return
	end
	-- Test only: G13.1 forces an aura chance of 1; G13.4 may force the weather chance.
	AdminService.register("weatherOdds", function(arguments)
		chanceOverride = if type(arguments.Weather) == "number" then arguments.Weather else nil
		auraOverride = if type(arguments.Aura) == "number" then arguments.Aura else nil
		return { Weather = chance(), Aura = auraOverride or Events.AuraChancePerMinute }
	end)
end

function WeatherService.init()
	registerCommands()
end

function WeatherService.start()
	startedAt = ClockService.now()
	lastTick = startedAt
	publish()
	connection = RunService.Heartbeat:Connect(function(step: number)
		accumulated += step
		if accumulated >= TICK_SECONDS then
			accumulated = 0
			tick()
		end
	end)
end

function WeatherService.stop()
	if connection then
		connection:Disconnect()
		connection = nil
	end
end

return WeatherService

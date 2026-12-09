--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local DayCycle = require(Shared.DayCycle)
local Signal = require(Shared.Signal)
local Balance = require(Shared.Config.Balance) :: any
local Events = require(Shared.Config.Events) :: any
local StateService = require(script.Parent.StateService)

local ClockService = {}

local SECONDS_PER_MINUTE = 60
local DAY_SECONDS: number = Events.DayLengthMinutes * SECONDS_PER_MINUTE
local NIGHT_SECONDS: number = Events.NightLengthMinutes * SECONDS_PER_MINUTE
local CYCLE_SECONDS = DAY_SECONDS + NIGHT_SECONDS
local MAX_CATCH_UP: number = Balance.ClockMaxCatchUpChanges
local TIMER_SLACK: number = Balance.ClockTimerSlackSeconds

local offset = 0
local anchor = 0
local paused = false
local pausedAt = 0
local lastPhase = 0
local timer: thread? = nil

ClockService.Dawn = Signal.new()
ClockService.Dusk = Signal.new()
ClockService.Advanced = Signal.new()

local function realNow(): number
	return workspace:GetServerTimeNow()
end

function ClockService.now(): number
	return realNow() + offset
end

function ClockService.cycleSeconds(): number
	if paused then
		return pausedAt
	end
	return ClockService.now() - anchor
end

local function phaseAt(cycleSeconds: number): number
	local cycles = math.floor(cycleSeconds / CYCLE_SECONDS)
	local position = cycleSeconds - cycles * CYCLE_SECONDS
	return cycles * 2 + (if position >= DAY_SECONDS then 1 else 0)
end

function ClockService.isNight(): boolean
	return phaseAt(ClockService.cycleSeconds()) % 2 == 1
end

-- Counts days and nights since the clock began: even is a day, odd a night, each one once.
function ClockService.phase(): number
	return phaseAt(ClockService.cycleSeconds())
end

function ClockService.clockTime(): number
	return DayCycle.clockTime(
		ClockService.cycleSeconds(),
		DAY_SECONDS,
		NIGHT_SECONDS,
		Events.DayStartClock,
		Events.NightStartClock
	)
end

function ClockService.secondsUntilChange(): number
	local position = ClockService.cycleSeconds() % CYCLE_SECONDS
	if position < DAY_SECONDS then
		return DAY_SECONDS - position
	end
	return CYCLE_SECONDS - position
end

function ClockService.dayKey(): string
	return os.date("!%Y-%m-%d", math.floor(ClockService.now())) :: string
end

local function publish()
	StateService.setWorld({ "Clock" }, {
		Anchor = anchor,
		Offset = offset,
		Paused = paused,
		PausedAt = pausedAt,
		DaySeconds = DAY_SECONDS,
		NightSeconds = NIGHT_SECONDS,
	})
end

local function catchUp()
	local phase = phaseAt(ClockService.cycleSeconds())
	local first = math.max(lastPhase + 1, phase - MAX_CATCH_UP + 1)
	lastPhase = phase
	for index = first, phase do
		if index % 2 == 1 then
			ClockService.Dusk:Fire()
		else
			ClockService.Dawn:Fire()
		end
	end
end

local function schedule()
	if timer then
		task.cancel(timer)
		timer = nil
	end
	if paused then
		return
	end
	timer = task.delay(ClockService.secondsUntilChange() + TIMER_SLACK, function()
		timer = nil
		catchUp()
		schedule()
	end)
end

function ClockService.advance(seconds: number)
	if seconds <= 0 then
		return
	end
	offset += seconds
	publish()
	catchUp()
	schedule()
	ClockService.Advanced:Fire(seconds)
end

function ClockService.setPaused(value: boolean)
	if value == paused then
		return
	end
	if value then
		pausedAt = ClockService.cycleSeconds()
		paused = true
	else
		anchor = ClockService.now() - pausedAt
		paused = false
	end
	publish()
	schedule()
end

function ClockService.skipToChange()
	local wasPaused = paused
	if wasPaused then
		ClockService.setPaused(false)
	end
	anchor -= ClockService.secondsUntilChange()
	publish()
	catchUp()
	schedule()
	if wasPaused then
		ClockService.setPaused(true)
	end
end

-- Moves the clock forward to the next time it reads this hour, so dawn and dusk in between still fire.
function ClockService.setClockTime(hour: number)
	local target = DayCycle.positionOf(hour, DAY_SECONDS, NIGHT_SECONDS, Events.DayStartClock, Events.NightStartClock)
	local at = ClockService.cycleSeconds() % CYCLE_SECONDS
	local ahead = (target - at) % CYCLE_SECONDS
	if ahead <= 0 then
		return
	end
	local wasPaused = paused
	if wasPaused then
		ClockService.setPaused(false)
	end
	anchor -= ahead
	publish()
	catchUp()
	schedule()
	if wasPaused then
		ClockService.setPaused(true)
	end
end

function ClockService.init()
	anchor = 0
	lastPhase = phaseAt(ClockService.cycleSeconds())
end

function ClockService.start()
	publish()
	schedule()
end

function ClockService.stop()
	if timer then
		task.cancel(timer)
		timer = nil
	end
end

return ClockService

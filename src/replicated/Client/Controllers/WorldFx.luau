--!strict
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local DayCycle = require(Shared.DayCycle)
local Signal = require(Shared.Signal)
local Events = require(Shared.Config.Events) :: any
local Config = require(Shared.Config.Lighting) :: any
local ClientTestBus = require(script.Parent.ClientTestBus)
local StateController = require(script.Parent.StateController)

local WorldFx = {}

WorldFx.NightChanged = Signal.new() :: Signal.Signal<boolean>

local STEP_SECONDS: number = 1 / Config.UpdateHz
local ZONE_PATH = { "Session", "Zone" }
local CLOCK_PATH = { "Clock" }

local prepared = DayCycle.prepare(Config)
local targets: DayCycle.Targets? = nil
local connection: RBXScriptConnection? = nil
local stopZone: (() -> ())? = nil
local elapsed = 0
local forcedClock: number? = nil
local night: boolean? = nil
local zone: string? = nil
local gradeFrom: any = nil
local gradeTo: any = nil
local gradeStart = 0

function WorldFx.clockTime(): number
	if forcedClock then
		return forcedClock
	end
	local clock = StateController.getWorld(CLOCK_PATH)
	if not clock then
		return Config.Looks[Config.EditLook].ClockTime
	end
	local position = if clock.Paused then clock.PausedAt else StateController.serverNow() - clock.Anchor
	return DayCycle.clockTime(
		position,
		clock.DaySeconds,
		clock.NightSeconds,
		Events.DayStartClock,
		Events.NightStartClock
	)
end

function WorldFx.isNight(): boolean
	return night == true
end

local function refresh()
	local found = targets
	if not found then
		return
	end
	local clock = WorldFx.clockTime()
	local values = DayCycle.blend(prepared, clock)
	local share = math.clamp((os.clock() - gradeStart) / Config.ZoneBlendSeconds, 0, 1)
	values = DayCycle.grade(values, gradeFrom, 1 - share)
	values = DayCycle.grade(values, gradeTo, share)
	Lighting.ClockTime = clock
	DayCycle.apply(values, found)

	local nowNight = DayCycle.isNight(clock, Events.DayStartClock, Events.NightStartClock)
	if nowNight ~= night then
		night = nowNight
		local sky = Lighting:FindFirstChildOfClass("Sky")
		if sky then
			sky.StarCount = if nowNight then Config.Sky.StarCount else Config.Sky.DayStarCount
		end
		WorldFx.NightChanged:Fire(nowNight)
	end
end

local function setZone(id: string?)
	if id == zone then
		return
	end
	zone = id
	gradeFrom = gradeTo
	gradeTo = if id then Config.ZoneGrades[id] else nil
	gradeStart = os.clock()
end

function WorldFx.init()
	ClientTestBus.register("worldClock", function(arguments: ClientTestBus.Arguments)
		forcedClock = arguments.Clock
		refresh()
		return { Clock = WorldFx.clockTime(), Night = WorldFx.isNight(), Zone = zone }
	end)
end

function WorldFx.start()
	targets = {
		Lighting = Lighting,
		Atmosphere = Lighting:WaitForChild("Atmosphere") :: Atmosphere,
		Bloom = Lighting:WaitForChild("Bloom") :: BloomEffect,
		ColorCorrection = Lighting:WaitForChild("ColorCorrection") :: ColorCorrectionEffect,
	}
	setZone(StateController.get(ZONE_PATH))
	stopZone = StateController.observe(ZONE_PATH, setZone)
	refresh()
	connection = RunService.Heartbeat:Connect(function(dt: number)
		elapsed += dt
		if elapsed >= STEP_SECONDS then
			elapsed = 0
			refresh()
		end
	end)
end

function WorldFx.stop()
	if connection then
		connection:Disconnect()
		connection = nil
	end
	if stopZone then
		stopZone()
		stopZone = nil
	end
end

return WorldFx

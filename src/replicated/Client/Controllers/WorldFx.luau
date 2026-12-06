--!strict
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local DayCycle = require(Shared.DayCycle)
local Signal = require(Shared.Signal)
local Budgets = require(Shared.Config.Budgets) :: any
local Events = require(Shared.Config.Events) :: any
local Config = require(Shared.Config.Lighting) :: any
local ClientTestBus = require(script.Parent.ClientTestBus)
local StateController = require(script.Parent.StateController)

local WorldFx = {}

WorldFx.NightChanged = Signal.new() :: Signal.Signal<boolean>

type Look = { Material: Enum.Material, Color: Color3 }

local STEP_SECONDS: number = 1 / Config.UpdateHz
local ZONE_PATH = { "Session", "Zone" }
local CLOCK_PATH = { "Clock" }
local LAMP_TAG = "Lamp"
local SIGN_TAG = "NeonSign"
local LAMP_COLOR = Color3.fromHex(Config.Lamp.Color)

local prepared = DayCycle.prepare(Config)
local targets: DayCycle.Targets? = nil
local connection: RBXScriptConnection? = nil
local stopZone: (() -> ())? = nil
local tagConnections: { RBXScriptConnection } = {}
local nightConnection: Signal.Connection? = nil
local elapsed = 0
local lampElapsed = 0
local switchedAt = 0
local forcedClock: number? = nil
local night: boolean? = nil
local zone: string? = nil
local gradeFrom: any = nil
local gradeTo: any = nil
local gradeStart = 0

local lampState: { [Instance]: boolean } = {}
local bulbDay: { [BasePart]: Look } = {}
local signState: { [Instance]: boolean } = {}
local signDay: { [Instance]: { [Instance]: any } } = {}
local lit: { [PointLight]: true } = {}

local function position(): number?
	local clock = StateController.getWorld(CLOCK_PATH)
	if not clock then
		return nil
	end
	return if clock.Paused then clock.PausedAt else StateController.serverNow() - clock.Anchor
end

function WorldFx.clockTime(): number
	if forcedClock then
		return forcedClock
	end
	local clock = StateController.getWorld(CLOCK_PATH)
	local at = position()
	if not clock or not at then
		return Config.Looks[Config.EditLook].ClockTime
	end
	return DayCycle.clockTime(at, clock.DaySeconds, clock.NightSeconds, Events.DayStartClock, Events.NightStartClock)
end

function WorldFx.isNight(): boolean
	return night == true
end

function WorldFx.nightNumber(): number
	local clock = StateController.getWorld(CLOCK_PATH)
	local at = position()
	if forcedClock or not clock or not at then
		return 0
	end
	return DayCycle.nightNumber(at, clock.DaySeconds, clock.NightSeconds)
end

function WorldFx.stagger(): number
	return math.random() * Config.NightSwitchStaggerSeconds
end

local function bulbOf(lamp: Instance): BasePart?
	local bulb = lamp:FindFirstChild("Bulb")
	return if bulb and bulb:IsA("BasePart") then bulb else nil
end

local function setLamp(lamp: Instance, on: boolean)
	if lampState[lamp] == on or lamp.Parent == nil then
		return
	end
	local bulb = bulbOf(lamp)
	if not bulb then
		return
	end
	lampState[lamp] = on
	local day = bulbDay[bulb]
	if not day then
		day = { Material = bulb.Material, Color = bulb.Color }
		bulbDay[bulb] = day
	end
	local look = day :: Look
	bulb.Material = if on then Enum.Material.Neon else look.Material
	bulb.Color = if on then LAMP_COLOR else look.Color
	if not on then
		local light = bulb:FindFirstChild("Light")
		if light and light:IsA("PointLight") then
			light.Enabled = false
			lit[light] = nil
		end
	end
end

local function setSign(sign: Instance, on: boolean)
	if signState[sign] == on or sign.Parent == nil then
		return
	end
	signState[sign] = on
	local saved = signDay[sign]
	if not saved then
		saved = {}
		signDay[sign] = saved
	end
	local found = saved :: { [Instance]: any }
	local guis = 0
	for _, item in sign:GetDescendants() do
		if item:IsA("SurfaceGui") then
			guis += 1
			if found[item] == nil then
				found[item] = item.LightInfluence
			end
		end
	end
	if guis == 0 and sign:IsA("BasePart") and found[sign] == nil then
		found[sign] = sign.Material
	end
	for item, value in found do
		if item:IsA("SurfaceGui") then
			item.LightInfluence = if on then 0 else value
		elseif item:IsA("BasePart") then
			item.Material = if on then Enum.Material.Neon else value
		end
	end
end

local function switchAll()
	switchedAt = os.clock()
	for _, lamp in CollectionService:GetTagged(LAMP_TAG) do
		task.delay(WorldFx.stagger(), function()
			setLamp(lamp, night == true)
		end)
	end
	for _, sign in CollectionService:GetTagged(SIGN_TAG) do
		task.delay(WorldFx.stagger(), function()
			setSign(sign, night == true)
		end)
	end
end

local function forget(lamp: Instance)
	local bulb = bulbOf(lamp)
	if bulb then
		bulbDay[bulb] = nil
		local light = bulb:FindFirstChild("Light")
		if light and light:IsA("PointLight") then
			lit[light] = nil
		end
	end
	lampState[lamp] = nil
end

-- Real lights only on the lamps nearest the camera, inside the light budget. Every other bulb glows as Neon alone.
local function refreshLights()
	local camera = workspace.CurrentCamera
	if not camera or (not night and next(lit) == nil) then
		return
	end
	local eye = camera.CFrame.Position
	local ranked: { { light: PointLight, distance: number } } = {}
	local settled = os.clock() - switchedAt >= Config.NightSwitchStaggerSeconds
	for _, lamp in CollectionService:GetTagged(LAMP_TAG) do
		if night and settled and lampState[lamp] ~= true then
			setLamp(lamp, true)
		end
		if lampState[lamp] then
			local bulb = bulbOf(lamp)
			local light = bulb and bulb:FindFirstChild("Light")
			if bulb and light and light:IsA("PointLight") then
				table.insert(ranked, { light = light, distance = (bulb.Position - eye).Magnitude })
			end
		end
	end
	table.sort(ranked, function(a, b)
		return a.distance < b.distance
	end)
	local keep: { [PointLight]: true } = {}
	for index = 1, math.min(#ranked, Budgets.LightsInViewMax) do
		keep[ranked[index].light] = true
	end
	for light in lit do
		if not keep[light] then
			light.Enabled = false
		end
	end
	for light in keep do
		if not lit[light] then
			light.Range = Config.Lamp.Range
			light.Brightness = Config.Lamp.Brightness
			light.Color = LAMP_COLOR
		end
		light.Enabled = true
	end
	lit = keep
end

function WorldFx.lightStats(): { [string]: number }
	local lamps, on, lights = 0, 0, 0
	for _, lamp in CollectionService:GetTagged(LAMP_TAG) do
		lamps += 1
		if lampState[lamp] then
			on += 1
		end
	end
	for light in lit do
		if light.Enabled then
			lights += 1
		end
	end
	return { Lamps = lamps, On = on, Lights = lights }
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
	ClientTestBus.register("lights", function()
		refreshLights()
		return WorldFx.lightStats()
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
	nightConnection = WorldFx.NightChanged:Connect(switchAll)
	table.insert(tagConnections, CollectionService:GetInstanceAddedSignal(LAMP_TAG):Connect(function(lamp: Instance)
		if night then
			setLamp(lamp, true)
		end
	end))
	table.insert(tagConnections, CollectionService:GetInstanceRemovedSignal(LAMP_TAG):Connect(forget))
	table.insert(tagConnections, CollectionService:GetInstanceAddedSignal(SIGN_TAG):Connect(function(sign: Instance)
		if night then
			setSign(sign, true)
		end
	end))
	table.insert(tagConnections, CollectionService:GetInstanceRemovedSignal(SIGN_TAG):Connect(function(sign: Instance)
		signState[sign] = nil
		signDay[sign] = nil
	end))
	refresh()
	connection = RunService.Heartbeat:Connect(function(dt: number)
		elapsed += dt
		lampElapsed += dt
		if elapsed >= STEP_SECONDS then
			elapsed = 0
			refresh()
		end
		if lampElapsed >= Config.LampRefreshSeconds then
			lampElapsed = 0
			refreshLights()
		end
	end)
end

function WorldFx.stop()
	if connection then
		connection:Disconnect()
		connection = nil
	end
	if nightConnection then
		nightConnection:Disconnect()
		nightConnection = nil
	end
	for _, tagConnection in tagConnections do
		tagConnection:Disconnect()
	end
	table.clear(tagConnections)
	if stopZone then
		stopZone()
		stopZone = nil
	end
end

return WorldFx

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
local WEATHER_PATH = { "WeatherInfo" }
local MIN_SPAN = 1e-3
local LAMP_TAG = "Lamp"
local SIGN_TAG = "NeonSign"
local LAMP_COLOR = Color3.fromHex(Config.Lamp.Color)
local SPOT_COLOR = Color3.fromHex(Config.Lamp.Spot.Color)
local POOL = Config.Lamp.Pool
local POOL_COLOR = Color3.fromHex(POOL.Color)
local DAY_MATERIAL = "DayMaterial"
local DAY_COLOR = "DayColor"

local prepared = DayCycle.prepare(Config)
local targets: DayCycle.Targets? = nil
local connection: RBXScriptConnection? = nil
local stopZone: (() -> ())? = nil
local stopWeather: (() -> ())? = nil
local tagConnections: { RBXScriptConnection } = {}
local elapsed = 0
local lampElapsed = 0
local switchedAt = 0
local forcedClock: number? = nil
local night: boolean? = nil
local lampsOn: boolean? = nil
local zone: string? = nil
local weatherNow: any = nil
local weatherGone: string? = nil
local weatherGoneShare = 0
local weatherGoneAt = 0
local cloudBase = { Cover = Config.Clouds.Cover, Density = Config.Clouds.Density, Color = Color3.fromHex(Config.Clouds.Color) }
local gradeFrom: any = nil
local gradeTo: any = nil
local gradeStart = 0

local lampState: { [Instance]: boolean } = {}
local signState: { [Instance]: boolean } = {}
local signDay: { [Instance]: { [Instance]: any } } = {}
local lit: { [Light]: true } = {}
local pools: { [Instance]: { BasePart } } = {}
local poolShown: { [Instance]: boolean } = {}
local poolFolder: Folder? = nil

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

function WorldFx.lampsOn(): boolean
	return lampsOn == true
end

-- How far in each weather look is, 0 to 1: the running one ramps in over its lead in, the one that just ended fades out.
function WorldFx.weatherShares(): { [string]: number }
	local shares: { [string]: number } = {}
	local gone = weatherGone
	if gone then
		local share = weatherGoneShare * (1 - math.clamp((os.clock() - weatherGoneAt) / Config.WeatherFadeSeconds, 0, 1))
		if share > 0 then
			shares[gone] = share
		else
			weatherGone = nil
		end
	end
	local info = weatherNow
	if info then
		local span = math.max(info.LeadInUntil - info.StartedAt, MIN_SPAN)
		local share = math.clamp((StateController.serverNow() - info.StartedAt) / span, 0, 1)
		shares[info.Id] = math.max(shares[info.Id] or 0, share)
	end
	return shares
end

local function setWeather(info: any)
	local was = weatherNow
	if was and (not info or info.Id ~= was.Id or info.StartedAt ~= was.StartedAt) then
		weatherGoneShare = WorldFx.weatherShares()[was.Id] or 0
		weatherGone = was.Id
		weatherGoneAt = os.clock()
	end
	weatherNow = info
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

local function poolOf(lamp: Instance, bulb: BasePart): { BasePart }?
	local found = pools[lamp]
	if found then
		return found
	end
	local world = workspace:FindFirstChild("World")
	if not world then
		return nil
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { world, workspace.Terrain }
	local start = bulb.Position - Vector3.yAxis * bulb.Size.Magnitude
	local hit = workspace:Raycast(start, Vector3.yAxis * -POOL.ProbeStuds, params)
	if not hit then
		return nil
	end
	local folder = poolFolder
	if not folder then
		local made = Instance.new("Folder")
		made.Name = "LampPools"
		made.Parent = workspace
		folder = made
		poolFolder = made
	end
	local rings: { BasePart } = {}
	for index, ring in POOL.Rings do
		local disc = Instance.new("Part")
		disc.Name = "Pool"
		disc.Shape = Enum.PartType.Cylinder
		disc.Anchored = true
		disc.CanCollide = false
		disc.CanQuery = false
		disc.CanTouch = false
		disc.CastShadow = false
		disc.Material = Enum.Material.Neon
		disc.Color = POOL_COLOR
		disc.Transparency = 1
		disc.Size = Vector3.new(POOL.ThicknessStuds, ring[1], ring[1])
		disc.CFrame = CFrame.new(hit.Position + Vector3.yAxis * (POOL.LiftStuds + index * POOL.StepStuds)) * CFrame.Angles(0, 0, math.pi / 2)
		disc.Parent = folder
		table.insert(rings, disc)
	end
	pools[lamp] = rings
	return rings
end

-- The light budget gives real light to the nearest lamps only; a faint glow disc stands in under every other lit street lamp, so the roads read lit from the air.
local function showPool(lamp: Instance, bulb: BasePart, on: boolean)
	if (poolShown[lamp] == true) == on then
		return
	end
	local rings = if on then poolOf(lamp, bulb) else pools[lamp]
	poolShown[lamp] = on
	if not rings then
		return
	end
	for index, disc in rings do
		disc.Transparency = if on then POOL.Rings[index][2] else 1
	end
end

local function dropPool(lamp: Instance)
	local rings = pools[lamp]
	if rings then
		for _, disc in rings do
			disc:Destroy()
		end
	end
	pools[lamp] = nil
	poolShown[lamp] = nil
end

-- The bulb keeps its day look in attributes, not in a table: a bulb streamed out before its lamp model stayed held
-- by the table after the lamp left (Phase 16 soak, up to 333 unparented parts).
local function dayLook(bulb: BasePart): Look
	local material = bulb:GetAttribute(DAY_MATERIAL)
	local color = bulb:GetAttribute(DAY_COLOR)
	if type(material) == "string" and typeof(color) == "Color3" then
		return { Material = (Enum.Material :: any)[material], Color = color }
	end
	bulb:SetAttribute(DAY_MATERIAL, bulb.Material.Name)
	bulb:SetAttribute(DAY_COLOR, bulb.Color)
	return { Material = bulb.Material, Color = bulb.Color }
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
	local look = dayLook(bulb)
	bulb.Material = if on then Enum.Material.Neon else look.Material
	local nightColor = bulb:GetAttribute("NightColor")
	bulb.Color = if not on then look.Color elseif typeof(nightColor) == "Color3" then nightColor else LAMP_COLOR
	if not on then
		local light = bulb:FindFirstChild("Light", true)
		if light and light:IsA("Light") then
			light.Enabled = false
			lit[light] = nil
		end
		showPool(lamp, bulb, false)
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
				found[item] = { item.LightInfluence, item.Brightness }
			end
		end
	end
	if guis == 0 and sign:IsA("BasePart") and found[sign] == nil then
		found[sign] = { sign.Material, sign.Color, sign.Transparency }
	end
	for item, value in found do
		if item:IsA("SurfaceGui") then
			item.LightInfluence = if on then 0 else value[1]
			item.Brightness = if on then Config.SignNightBrightness else value[2]
		elseif item:IsA("BasePart") then
			-- A sign may carry its own night tint and see-through share: a solid glowing cloud belly read as four lamps (Skyport night, loop pass 2).
			local nightColor, nightShare = item:GetAttribute("NightColor"), item:GetAttribute("NightTransparency")
			item.Material = if on then Enum.Material.Neon else value[1]
			item.Color = if on and typeof(nightColor) == "Color3" then nightColor else value[2]
			item.Transparency = if on and type(nightShare) == "number" then nightShare else value[3]
		end
	end
end

local function switchAll()
	switchedAt = os.clock()
	for _, lamp in CollectionService:GetTagged(LAMP_TAG) do
		task.delay(WorldFx.stagger(), function()
			setLamp(lamp, lampsOn == true)
		end)
	end
	for _, sign in CollectionService:GetTagged(SIGN_TAG) do
		task.delay(WorldFx.stagger(), function()
			setSign(sign, lampsOn == true)
		end)
	end
end

local function forget(lamp: Instance)
	local bulb = bulbOf(lamp)
	if bulb then
		local light = bulb:FindFirstChild("Light", true)
		if light and light:IsA("Light") then
			lit[light] = nil
		end
	end
	lampState[lamp] = nil
	dropPool(lamp)
end

-- Real lights only on the lamps nearest the camera, inside the light budget. Every other bulb glows as Neon alone.
local function refreshLights()
	local camera = workspace.CurrentCamera
	if not camera or (not lampsOn and next(lit) == nil) then
		return
	end
	local eye = camera.CFrame.Position
	local ranked: { { light: Light, distance: number, lamp: Instance, bulb: BasePart } } = {}
	local settled = os.clock() - switchedAt >= Config.NightSwitchStaggerSeconds
	for _, lamp in CollectionService:GetTagged(LAMP_TAG) do
		if lampsOn and settled and lampState[lamp] ~= true then
			setLamp(lamp, true)
		end
		if lampState[lamp] then
			local bulb = bulbOf(lamp)
			local light = bulb and bulb:FindFirstChild("Light", true)
			if bulb and light and light:IsA("Light") then
				local share = if light:GetAttribute("Priority") == true then Config.Lamp.PriorityShare else 1
				table.insert(ranked, { light = light, distance = (bulb.Position - eye).Magnitude * share, lamp = lamp, bulb = bulb })
			end
		end
	end
	table.sort(ranked, function(a, b)
		return a.distance < b.distance
	end)
	local keep: { [Light]: true } = {}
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
			local look = if light:IsA("SpotLight") then Config.Lamp.Spot else Config.Lamp
			local shaped: any = light
			local range, brightness = light:GetAttribute("Range"), light:GetAttribute("Brightness")
			shaped.Range = if type(range) == "number" then range else look.Range
			light.Brightness = if type(brightness) == "number" then brightness else look.Brightness
			local tint = light:GetAttribute("Color")
			light.Color = if typeof(tint) == "Color3" then tint elseif light:IsA("SpotLight") then SPOT_COLOR else LAMP_COLOR
		end
		light.Enabled = true
	end
	lit = keep
	for _, entry in ranked do
		showPool(entry.lamp, entry.bulb, entry.light:IsA("SpotLight") and entry.light:GetAttribute("Pool") ~= false and not keep[entry.light])
	end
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
	local shown = 0
	for _, on in poolShown do
		if on then
			shown += 1
		end
	end
	return { Lamps = lamps, On = on, Lights = lights, Pools = shown }
end

local function refresh()
	local found = targets
	if not found then
		return
	end
	local clock = WorldFx.clockTime()
	local values = DayCycle.blend(prepared, clock)
	local share = math.clamp((os.clock() - gradeStart) / Config.ZoneBlendSeconds, 0, 1)
	local window = Config.ZoneDayWindow
	local day = math.clamp(math.min(clock - window.From, window.To - clock) / window.RampHours, 0, 1)
	values = DayCycle.grade(values, gradeFrom, 1 - share)
	values = DayCycle.grade(values, gradeTo, share)
	values = DayCycle.grade(values, gradeFrom and gradeFrom.Day, (1 - share) * day)
	values = DayCycle.grade(values, gradeTo and gradeTo.Day, share * day)
	values = DayCycle.grade(values, gradeFrom and gradeFrom.Night, (1 - share) * (1 - day))
	values = DayCycle.grade(values, gradeTo and gradeTo.Night, share * (1 - day))
	local cover, density, cloudColor = cloudBase.Cover, cloudBase.Density, cloudBase.Color
	local weatherLamps = false
	for id, weatherShare in WorldFx.weatherShares() do
		local grade = Config.WeatherGrades[id]
		if not grade then
			continue
		end
		values = DayCycle.grade(values, grade, weatherShare)
		values = DayCycle.grade(values, grade.Day, weatherShare * day)
		values = DayCycle.grade(values, grade.Night, weatherShare * (1 - day))
		local sky = grade.Clouds
		if sky then
			cover += (sky.Cover - cover) * weatherShare
			density += (sky.Density - density) * weatherShare
			cloudColor = cloudColor:Lerp(Color3.fromHex(sky.Color), weatherShare)
		end
		if grade.Lamps and weatherShare >= Config.WeatherLampShare then
			weatherLamps = true
		end
	end
	Lighting.ClockTime = clock
	DayCycle.apply(values, found)
	local clouds = workspace.Terrain:FindFirstChildOfClass("Clouds")
	if clouds then
		clouds.Cover = cover
		clouds.Density = density
		clouds.Color = cloudColor
	end

	local nowNight = DayCycle.isNight(clock, Events.DayStartClock, Events.NightStartClock)
	if nowNight ~= night then
		night = nowNight
		local sky = Lighting:FindFirstChildOfClass("Sky")
		if sky then
			sky.StarCount = if nowNight then Config.Sky.StarCount else Config.Sky.DayStarCount
		end
		WorldFx.NightChanged:Fire(nowNight)
	end
	local nowLamps = nowNight or weatherLamps
	if nowLamps ~= lampsOn then
		lampsOn = nowLamps
		switchAll()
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
		return { Clock = WorldFx.clockTime(), Night = WorldFx.isNight(), Lamps = WorldFx.lampsOn(), Zone = zone, Weather = WorldFx.weatherShares() }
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
	setWeather(StateController.getWorld(WEATHER_PATH))
	stopWeather = StateController.observeWorld(WEATHER_PATH, setWeather)
	table.insert(tagConnections, CollectionService:GetInstanceAddedSignal(LAMP_TAG):Connect(function(lamp: Instance)
		if lampsOn then
			setLamp(lamp, true)
		end
	end))
	table.insert(tagConnections, CollectionService:GetInstanceRemovedSignal(LAMP_TAG):Connect(forget))
	table.insert(tagConnections, CollectionService:GetInstanceAddedSignal(SIGN_TAG):Connect(function(sign: Instance)
		if lampsOn then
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
	if stopWeather then
		stopWeather()
		stopWeather = nil
	end
	for _, tagConnection in tagConnections do
		tagConnection:Disconnect()
	end
	table.clear(tagConnections)
	if poolFolder then
		poolFolder:Destroy()
		poolFolder = nil
	end
	table.clear(pools)
	table.clear(poolShown)
	if stopZone then
		stopZone()
		stopZone = nil
	end
end

return WorldFx

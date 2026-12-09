--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Districts = require(Shared.Config.Districts) :: any
local Events = require(Shared.Config.Events) :: any
local Races = require(Shared.Config.Races) :: any
local Signal = require(Shared.Signal)
local Text = require(Shared.Config.Text) :: any
local World = require(Shared.Config.World) :: any
local UI = script.Parent.Parent:WaitForChild("UI")
local Theme = require(UI.Theme)
local Minimap = require(UI.Hud.Minimap)
local ClientTestBus = require(script.Parent.ClientTestBus)
local HudController = require(script.Parent.HudController)
local StateController = require(script.Parent.StateController)
local VehicleController = require(script.Parent.VehicleController)

local MinimapController = {}

-- At is a world point (X, Z). A marker with RadiusStuds also draws a ring of that radius around At. A Nest marker hides in fog.
export type Marker = { Glyph: string, Fill: string, At: Vector2, RadiusStuds: number?, Name: string?, Nest: boolean? }
export type Place = { Kind: string, Id: string, Name: string, Glyph: string, Fill: string, At: Vector2, District: string? }

MinimapController.Changed = Signal.new() :: Signal.Signal<()>
MinimapController.StationChosen = Signal.new() :: Signal.Signal<string>

local MAP = Theme.Map
local KINDS = MAP.Kinds
local HUD = Theme.Hud

local markers: { [string]: Marker } = {}
local pin: Vector2? = nil
local placeList: { Place }? = nil
local WEATHER_PATH = { "Weather" }
local FOG = "fog"

local running = false
local dotsKey = ""
local screenProbe: (() -> { [string]: any })? = nil

local function landmarkOf(id: string): any
	for _, row in World.Landmarks do
		if row.Id == id then
			return row
		end
	end
	return nil
end

local function raceStart(route: any): Vector2?
	local ring = route.Ring
	if ring then
		local build = World.RaceBuild.Routes[route.Id]
		local bearing = math.rad(if build and build.StartBearingDeg then build.StartBearingDeg else 0)
		return Vector2.new(ring.Center[1] + math.sin(bearing) * ring.Radius, ring.Center[2] - math.cos(bearing) * ring.Radius)
	end
	local first = route.Points and route.Points[1]
	return if first then Vector2.new(first[1], first[2]) else nil
end

local function place(kind: string, id: string, name: string, at: Vector2, glyph: string?, district: string?): Place
	local look = KINDS[kind]
	return { Kind = kind, Id = id, Name = name, Glyph = glyph or look.Glyph, Fill = look.Fill, At = at, District = district }
end

-- Every fixed place the Map screen draws, from Config: stations, race starts, service counters, taxi stands, habitats.
function MinimapController.places(): { Place }
	if placeList then
		return placeList
	end
	local list: { Place } = {}
	for _, station in World.Stations do
		table.insert(list, place("Station", station.Zone, station.Name, Vector2.new(station.Position[1], station.Position[2])))
	end
	for _, route in Races.Routes do
		local at = raceStart(route)
		if at then
			table.insert(list, place("Race", route.Id, route.Name, at))
		end
	end
	for _, point in World.ServicePoints do
		local landmark = landmarkOf(point.Landmark)
		if landmark then
			table.insert(list, place("Service", point.Id, landmark.Name, Vector2.new(landmark.Position[1], landmark.Position[2]), MAP.ServiceGlyphs[point.Service]))
		end
	end
	for _, stand in World.JobPoints.Taxi.Stands do
		table.insert(list, place("Taxi", stand.Id, Text.Stand.Taxi, Vector2.new(stand.At[1], stand.At[2])))
	end
	for _, habitat in World.Habitats do
		local district = Districts.ById[habitat.District]
		local name = Copy.named(Text.Map.Habitat, { habitat = habitat.Name, district = if district then district.Name else habitat.District })
		table.insert(list, place("Habitat", habitat.District, name, Vector2.new(habitat.Center[1], habitat.Center[2]), nil, habitat.District))
	end
	placeList = list
	return list
end

function MinimapController.isOpen(districtId: string): boolean
	local row = Districts.ById[districtId]
	if not row then
		return false
	end
	if row.MinCarSpeed == 0 and row.MinRank == 0 then
		return true
	end
	local unlocked = StateController.get("UnlockedDistricts") or {}
	return unlocked[districtId] == true
end

function MinimapController.home(): Vector2?
	local plotIndex = StateController.getPublic(StateController.localKey(), "Plot")
	local plot = if type(plotIndex) == "number" then World.Plots[plotIndex] else nil
	return if plot then Vector2.new(plot.Center[1], plot.Center[2]) else nil
end

function MinimapController.car(): Vector2?
	if VehicleController.isDriving() then
		return nil
	end
	local car = VehicleController.ownCar()
	local root = car and car.PrimaryPart
	return if root then Vector2.new(root.Position.X, root.Position.Z) else nil
end

local function changed()
	dotsKey = ""
	MinimapController.Changed:Fire()
end

function MinimapController.setMarker(id: string, marker: Marker?)
	markers[id] = marker
	changed()
end

function MinimapController.markers(): { [string]: Marker }
	return markers
end

-- The player's own marker, set by a tap on the Map screen.
function MinimapController.setPin(point: Vector2?)
	pin = point
	changed()
end

function MinimapController.pin(): Vector2?
	return pin
end

-- The open Map screen reports what it drew, for the test bus.
function MinimapController.setScreenProbe(probe: (() -> { [string]: any })?)
	screenProbe = probe
end

local function sortedMarkers(): { { Id: string, Marker: Marker } }
	local list = {}
	for id, marker in markers do
		table.insert(list, { Id = id, Marker = marker })
	end
	table.sort(list, function(a, b)
		return a.Id < b.Id
	end)
	return list
end

local function dot(kind: string, at: Vector2, inView: boolean?): Minimap.Dot
	local look = KINDS[kind]
	local point = HudController.mapPoint(at.X, at.Y)
	return { Fill = look.Fill, Glyph = look.Glyph, X = point.X, Y = point.Y, InView = inView }
end

local function refreshDots()
	local reached: number = StateController.get("Reach") or 1
	local home = MinimapController.home()
	local car = MinimapController.car()
	local goal = HudController.marker()
	local function round(point: Vector2?): string
		return if point then `{math.floor(point.X / 10)},{math.floor(point.Y / 10)}` else "-"
	end
	local foggy = Events.FogHidesNestMarkers and StateController.getWorld(WEATHER_PATH) == FOG
	local key = `{reached}/{round(home)}/{round(car)}/{round(goal)}/{round(pin)}/{foggy}`
	if key == dotsKey then
		return
	end
	dotsKey = key
	local dots: { Minimap.Dot } = {}
	local rings: { Minimap.Ring } = {}
	-- Only reached habitats: muted dots for locked ones looked alike and crowded the rim once the roads filled the map.
	for index, habitat in World.Habitats do
		if index <= reached and not foggy then
			local point = HudController.mapPoint(habitat.Center[1], habitat.Center[2])
			table.insert(dots, { Fill = KINDS.Habitat.Fill, X = point.X, Y = point.Y })
		end
	end
	for _, station in World.Stations do
		local point = HudController.mapPoint(station.Position[1], station.Position[2])
		table.insert(dots, { Fill = KINDS.Station.Fill, X = point.X, Y = point.Y, InView = true })
	end
	if car then
		table.insert(dots, dot("Car", car))
	end
	if home then
		table.insert(dots, dot("Home", home))
	end
	if goal then
		local point = HudController.mapPoint(goal.X, goal.Y)
		table.insert(dots, { Fill = KINDS.Goal.Fill, X = point.X, Y = point.Y })
	end
	if pin then
		table.insert(dots, dot("Pin", pin))
	end
	for _, entry in sortedMarkers() do
		local marker = entry.Marker
		if foggy and marker.Nest then
			continue
		end
		local point = HudController.mapPoint(marker.At.X, marker.At.Y)
		table.insert(dots, { Fill = marker.Fill, Glyph = marker.Glyph, X = point.X, Y = point.Y })
		if marker.RadiusStuds then
			table.insert(rings, { X = point.X, Y = point.Y, Radius = marker.RadiusStuds / HudController.mapRange(), Color = marker.Fill })
		end
	end
	HudController.setMapDots(dots)
	HudController.setMapRings(rings)
end

local function registerCommands()
	ClientTestBus.register("mapMarker", function(arguments: ClientTestBus.Arguments)
		local at = arguments.At
		MinimapController.setMarker(arguments.Id, if type(at) == "table"
			then { Glyph = arguments.Glyph, Fill = arguments.Fill, At = Vector2.new(at[1], at[2]), RadiusStuds = arguments.RadiusStuds, Name = arguments.Name }
			else nil)
		return true
	end)
	ClientTestBus.register("mapClear", function()
		table.clear(markers)
		pin = nil
		changed()
		return true
	end)
	ClientTestBus.register("mapPin", function(arguments: ClientTestBus.Arguments)
		local at = arguments.At
		MinimapController.setPin(if type(at) == "table" then Vector2.new(at[1], at[2]) else nil)
		return true
	end)
	ClientTestBus.register("mapState", function()
		local list = {}
		local minimap = HudController.minimap()
		local rings = 0
		for _, entry in sortedMarkers() do
			local marker = entry.Marker
			local drawn: number? = nil
			if marker.RadiusStuds then
				rings += 1
				drawn = if minimap then minimap:ringRadiusPixels(rings) else nil
			end
			table.insert(list, { Id = entry.Id, Glyph = marker.Glyph, At = { marker.At.X, marker.At.Y }, RadiusStuds = marker.RadiusStuds, RingPixels = drawn })
		end
		local habitatDots = 0
		for _, shown in HudController.mapDots() do
			if shown.Fill == KINDS.Habitat.Fill then
				habitatDots += 1
			end
		end
		return {
			Markers = list,
			HabitatDots = habitatDots,
			Weather = StateController.getWorld(WEATHER_PATH),
			Pin = if pin then { pin.X, pin.Y } else nil,
			Places = #MinimapController.places(),
			Minimap = if minimap then { UnitPixels = minimap:unitPixels(), MapRange = HudController.mapRange() } else nil,
			Screen = if screenProbe then screenProbe() else nil,
		}
	end)
end

function MinimapController.init()
	registerCommands()
end

function MinimapController.start()
	MinimapController.places()
	HudController.MarkerChanged:Connect(refreshDots)
	MinimapController.Changed:Connect(refreshDots)
	StateController.observe("Reach", function()
		refreshDots()
	end)
	StateController.observeWorld(WEATHER_PATH, function()
		refreshDots()
	end)
	running = true
	task.spawn(function()
		while running do
			refreshDots()
			task.wait(HUD.ClockRefreshSeconds)
		end
	end)
end

function MinimapController.stop()
	running = false
end

return MinimapController

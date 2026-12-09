--!strict
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Formulas = require(Shared.Formulas)
local Net = require(Shared.Net)
local RaceCourse = require(Shared.RaceCourse)
local Signal = require(Shared.Signal)
local Types = require(Shared.Types)
local Districts = require(Shared.Config.Districts) :: any
local RaceLines = require(Shared.Config.RaceLines) :: any
local Races = require(Shared.Config.Races) :: any
local Vehicles = require(Shared.Config.Vehicles) :: any
local World = require(Shared.Config.World) :: any
local ActorService = require(script.Parent.ActorService)
local AdminService = require(script.Parent.AdminService)
local CalloutService = require(script.Parent.CalloutService)
local EconomyService = require(script.Parent.EconomyService)
local EggService = require(script.Parent.EggService)
local JobService = require(script.Parent.JobService)
local PetService = require(script.Parent.PetService)
local RoleService = require(script.Parent.RoleService)
local ShowcaseService = require(script.Parent.ShowcaseService)
local StateService = require(script.Parent.StateService)
local StatsService = require(script.Parent.StatsService)
local VehicleService = require(script.Parent.VehicleService)
local ZoneService = require(script.Parent.ZoneService)

local RaceService = {}

type Actor = Types.Actor
export type Course = {
	Id: string,
	Route: any,
	Gates: { RaceCourse.Gate },
	Count: number,
	Closed: boolean,
	ZoneFrame: CFrame,
	ZoneSize: Vector3,
	Ground: Vector3,
	Facing: Vector3,
}
export type Race = {
	Course: Course,
	Run: RaceCourse.Run,
	Phase: string,
	GoAt: number,
	CarId: string,
	Medals: { [string]: number },
	Limit: number,
	Last: Vector3?,
	LastAt: number,
	Splits: { number },
	Event: string?,
}
export type BeginOptions = { GoAt: number?, Ground: Vector3?, Facing: Vector3?, Event: string?, CarId: string? }

local RACE_PATH = { "Session", "Race" }
local BUSY_PATH = { "Session", "Busy" }
local BUSY_MARK = "race"
local BUILD = World.RaceBuild

RaceService.Finished = Signal.new() :: Signal.Signal<Actor, string, number, string?>

local courses: { [string]: Course } = {}
local races: { [number]: Race } = {}
local held: { [string]: boolean } = {}
local zonesIn: { [number]: { [string]: boolean } } = {}
local rearm: { [number]: string } = {}
local connections: { RBXScriptConnection } = {}

local function serverNow(): number
	return workspace:GetServerTimeNow()
end

local function data(actor: Actor): Types.PlayerData
	return actor.Data :: Types.PlayerData
end

local function notify(actor: Actor, key: string, values: { [string]: any }?)
	if actor.Player then
		Net.fire("Notice", actor.Player, key, values or {})
	end
end

local function routeOf(id: string): any
	for _, row in Races.Routes do
		if row.Id == id then
			return row
		end
	end
	return nil
end

local function flatUnit(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 1e-6 then f.Unit else -Vector3.zAxis
end

local function loadCourse(id: string): Course?
	local route = routeOf(id)
	if not route then
		return nil
	end
	local zone: BasePart? = nil
	for _, start in CollectionService:GetTagged(BUILD.StartTag) do
		if start:GetAttribute("Route") == id then
			local found = start:FindFirstChild("StartZone", true)
			if found and found:IsA("BasePart") then
				zone = found
			end
		end
	end
	if not zone then
		return nil
	end
	local gates: { RaceCourse.Gate } = {}
	for _, part in CollectionService:GetTagged(BUILD.CheckpointTag) do
		if part:IsA("BasePart") and part:GetAttribute("Route") == id then
			table.insert(gates, {
				Index = part:GetAttribute("Index") :: number,
				Finish = part:GetAttribute("Finish") == true,
				Frame = part.CFrame,
				Size = part.Size,
				Travel = flatUnit(part.CFrame.LookVector),
			})
		end
	end
	if #gates == 0 then
		return nil
	end
	table.sort(gates, function(a, b)
		return a.Index < b.Index
	end)
	local closed = route.Ring ~= nil or (route.Points and #route.Points > 1 and route.Points[1][1] == route.Points[#route.Points][1] and route.Points[1][2] == route.Points[#route.Points][2])
	local ground = (zone :: BasePart).Position - Vector3.yAxis * ((zone :: BasePart).Size.Y / 2)
	local facing = flatUnit((zone :: BasePart).CFrame.LookVector)
	local line = RaceLines[id]
	if line and #line >= 2 then
		local first, second = line[1], line[2]
		ground = Vector3.new(first[1], first[2], first[3])
		facing = flatUnit(Vector3.new(second[1] - first[1], 0, second[3] - first[3]))
	end
	return {
		Id = id,
		Route = route,
		Gates = gates,
		Count = #gates,
		Closed = closed == true,
		ZoneFrame = (zone :: BasePart).CFrame,
		ZoneSize = (zone :: BasePart).Size,
		Ground = ground,
		Facing = facing,
	}
end

local function loadCourses()
	table.clear(courses)
	for _, route in Races.Routes do
		local course = loadCourse(route.Id)
		if course then
			courses[route.Id] = course
		end
	end
end

function RaceService.courses(): { [string]: Course }
	return courses
end

function RaceService.current(actor: Actor): Race?
	return races[actor.UserId]
end

function RaceService.inRace(actor: Actor): boolean
	return races[actor.UserId] ~= nil
end

local function gateOf(race: Race): RaceCourse.Gate?
	return race.Course.Gates[race.Run.Expected]
end

local function publish(actor: Actor)
	local race = races[actor.UserId]
	if not race then
		StateService.set(actor, RACE_PATH, false)
		return
	end
	local gate = gateOf(race)
	local best = data(actor).Races[race.Course.Id]
	local target: any = nil
	if gate then
		local p = gate.Frame.Position
		target = { p.X, p.Y - gate.Size.Y / 2, p.Z, gate.Size.X, math.deg(math.atan2(-gate.Travel.X, -gate.Travel.Z)) }
	end
	StateService.set(actor, RACE_PATH, {
		Route = race.Course.Id,
		Phase = race.Phase,
		GoAt = race.GoAt,
		Lap = race.Run.Lap,
		Laps = race.Run.Laps,
		Next = race.Run.Expected,
		Count = race.Run.Count,
		Target = target,
		Car = race.CarId,
		Medals = race.Medals,
		Limit = race.Limit,
		Best = if best then best.BestTime else nil,
	})
end

local function clearBusy(actor: Actor)
	if StateService.get(actor, BUSY_PATH) == BUSY_MARK then
		StateService.set(actor, BUSY_PATH, nil)
	end
end

function RaceService.leave(actor: Actor, reason: string?, quiet: boolean?): boolean
	local race = races[actor.UserId]
	if not race then
		return false
	end
	races[actor.UserId] = nil
	rearm[actor.UserId] = race.Course.Id
	clearBusy(actor)
	publish(actor)
	local why = reason or "left"
	if not quiet then
		notify(actor, if why == "missed" then "Races.Missed" elseif why == "time" then "Races.OutOfTime" else "Races.Left")
	end
	RaceService.Finished:Fire(actor, race.Course.Id, -1, nil)
	return true
end

-- The cash a first medal pays: CashIncomeSeconds of the player's income, never less than their Reach's base income, so a player with no pets placed still earns it.
function RaceService.prizeCash(actor: Actor, seconds: number?): number
	local income = PetService.incomePerSecond(actor)
	local floor = Formulas.districtByOrder(data(actor).Reach).BaseIncome * EconomyService.multiplier(actor)
	return Formulas.racePrize((seconds or Races.Rewards.CashIncomeSeconds) * math.max(income, floor), RoleService.get(actor))
end

-- While a Grand Prix holds a route, driving into its start zone starts nothing: the event starts everyone together.
function RaceService.setHeld(routeId: string, on: boolean)
	held[routeId] = if on then true else nil
end

local function finish(actor: Actor, race: Race, seconds: number)
	local id = race.Course.Id
	races[actor.UserId] = nil
	rearm[actor.UserId] = id
	clearBusy(actor)
	local medal = RaceCourse.medal(seconds, race.Medals)
	local previous = data(actor).Races[id]
	local had: string? = if previous and previous.Medal ~= "" then previous.Medal else nil
	local best = if previous and previous.BestTime > 0 then math.min(previous.BestTime, seconds) else seconds
	local newBest = previous == nil or previous.BestTime <= 0 or seconds < previous.BestTime
	local kept = if RaceCourse.isBetter(medal, had) then medal else had
	StateService.set(actor, { "Races", id }, { BestTime = best, Medal = kept or "" })
	local prizes: { { Medal: string, Gems: number, Cash: number } } = {}
	for _, earned in RaceCourse.medalsEarned(medal) do
		if not race.Event and RaceCourse.isBetter(earned, had) then
			local gems: number = Races.Rewards[earned .. "Gems"] or 0
			local cash = math.floor(RaceService.prizeCash(actor) + 0.5)
			EconomyService.add(actor, "Gems", gems, "race", id)
			EconomyService.add(actor, "Cash", cash, "race", id)
			table.insert(prizes, { Medal = earned, Gems = gems, Cash = cash })
		end
	end
	if medal then
		StatsService.add(actor, "race_medals")
		RoleService.count(actor, "race_medals")
		if medal == RaceCourse.medalOrder()[1] then
			StatsService.add(actor, "gold_medals")
		end
	end
	publish(actor)
	if actor.Player then
		Net.fire("RaceResult", actor.Player, {
			Route = id,
			Seconds = seconds,
			Medal = medal,
			Best = best,
			NewBest = newBest,
			Prizes = prizes,
			Medals = race.Medals,
			Splits = race.Splits,
			Event = race.Event,
		})
	end
	RaceService.Finished:Fire(actor, id, seconds, medal)
end

local function refusal(actor: Actor, course: Course): (string?, { [string]: any }?)
	if ShowcaseService.isCarrier(actor) or EggService.isHotCarrier(actor) or JobService.inJob(actor) then
		return "Races.Busy", nil
	end
	local zone: string = course.Route.Zone
	if not ZoneService.canEnter(actor, zone) then
		local row = Districts.ById[zone]
		return "Races.Locked", { district = if row then row.Name else zone }
	end
	return nil, nil
end

-- A simulated racer has no car: it names one, and whoever drives it calls advance.
function RaceService.begin(actor: Actor, routeId: string, options: BeginOptions?): (boolean, string)
	local course = courses[routeId]
	if not course then
		return false, Net.Reason.NotFound
	end
	if races[actor.UserId] then
		return false, Net.Reason.Busy
	end
	local car = VehicleService.carOf(actor)
	local carId = if actor.Simulated and options and options.CarId then options.CarId elseif car then car.Id else nil
	if not carId or (not actor.Simulated and not VehicleService.isDriving(actor)) then
		return false, Net.Reason.NotAllowed
	end
	local notice, values = refusal(actor, course)
	if notice then
		notify(actor, notice, values)
		return false, Net.Reason.NotAllowed
	end
	local row = Vehicles.ById[carId]
	if not row then
		return false, Net.Reason.NotFound
	end
	local route = course.Route
	local now = serverNow()
	local goAt = if options and options.GoAt then options.GoAt else now + Races.CountdownSeconds
	races[actor.UserId] = {
		Course = course,
		Run = { Expected = 1, Lap = 1, Laps = route.Laps, Count = course.Count, Closed = course.Closed },
		Phase = "countdown",
		GoAt = goAt,
		CarId = carId,
		Medals = Formulas.raceParSeconds(route.Id, carId),
		Limit = route.LengthStuds / (Races.TimeLimitPace * row.TopSpeed),
		Last = nil,
		LastAt = now,
		Splits = {},
		Event = if options then options.Event else nil,
	}
	if not actor.Simulated then
		local ground = if options and options.Ground then options.Ground else course.Ground
		local facing = if options and options.Facing then options.Facing else course.Facing
		VehicleService.holdAt(actor, ground, facing, math.max(goAt - now, 0))
	end
	StateService.set(actor, BUSY_PATH, BUSY_MARK)
	publish(actor)
	return true, Net.Reason.Ok
end

-- A car that cannot start this route now, and why, for the Grand Prix's sign up.
function RaceService.refusalFor(actor: Actor, routeId: string): string?
	local course = courses[routeId]
	if not course then
		return Net.Reason.NotFound
	end
	if races[actor.UserId] then
		return Net.Reason.Busy
	end
	local notice = refusal(actor, course)
	return notice
end

local function insideZone(course: Course, position: Vector3): boolean
	local p = course.ZoneFrame:PointToObjectSpace(position)
	local half = course.ZoneSize / 2
	return math.abs(p.X) <= half.X and math.abs(p.Y) <= half.Y and math.abs(p.Z) <= half.Z
end

-- A start only on entering the zone heading the race's way: a car that finishes on its own start line, idles in it, or leaves a race inside it, never starts again.
-- The zones are kept while racing too, so the memory is never stale when a race ends.
local function watchStarts(actor: Actor, chassis: BasePart, canStart: boolean)
	local was = zonesIn[actor.UserId] or {}
	local now: { [string]: boolean } = {}
	local waiting = rearm[actor.UserId]
	local waitingCourse = waiting and courses[waiting]
	if waitingCourse then
		local gap = chassis.Position - waitingCourse.ZoneFrame.Position
		if Vector3.new(gap.X, 0, gap.Z).Magnitude >= Races.RestartClearStuds then
			rearm[actor.UserId] = nil
			waiting = nil
		end
	end
	for id, course in courses do
		if insideZone(course, chassis.Position) then
			now[id] = true
			if canStart and not held[id] and id ~= waiting and not was[id] and not races[actor.UserId] and flatUnit(chassis.CFrame.LookVector):Dot(course.Facing) >= Races.HeadingDot then
				RaceService.begin(actor, id)
			end
		end
	end
	zonesIn[actor.UserId] = now
end

-- One step of the car from where it was to where it is: the server's own checkpoint timing.
function RaceService.advance(actor: Actor, to: Vector3, at: number)
	local race = races[actor.UserId]
	if not race or race.Phase ~= "racing" then
		return
	end
	local from = race.Last or to
	local fromAt = race.LastAt
	race.Last = to
	race.LastAt = at
	local passed = false
	for _, event in RaceCourse.step(race.Run, race.Course.Gates, from, to) do
		local when = fromAt + (at - fromAt) * event.Share
		if event.Kind == "finish" then
			finish(actor, race, when - race.GoAt)
			return
		elseif event.Kind == "missed" then
			RaceService.leave(actor, "missed")
			return
		else
			table.insert(race.Splits, when - race.GoAt)
			passed = true
		end
	end
	-- Called every heartbeat while racing: the whole race table goes to the client only when a gate is passed.
	if passed then
		publish(actor)
	end
end

local function step()
	local now = serverNow()
	for _, actor in ActorService.all() do
		if not actor.Data then
			continue
		end
		local race = races[actor.UserId]
		if actor.Simulated then
			if race and race.Phase == "countdown" and now >= race.GoAt then
				race.Phase = "racing"
				race.LastAt = now
				publish(actor)
			elseif race and race.Phase == "racing" and now - race.GoAt > race.Limit then
				RaceService.leave(actor, "time")
			end
			continue
		end
		local car = VehicleService.carOf(actor)
		local driving = car ~= nil and VehicleService.isDriving(actor)
		if race then
			if not driving or (car :: any).Id ~= race.CarId then
				RaceService.leave(actor, "left")
				continue
			end
			local chassis = (car :: any).Chassis :: BasePart
			watchStarts(actor, chassis, false)
			if race.Phase == "countdown" then
				if now >= race.GoAt then
					race.Phase = "racing"
					race.Last = chassis.Position
					race.LastAt = now
					publish(actor)
				end
			else
				RaceService.advance(actor, chassis.Position, now)
				local still = races[actor.UserId]
				if still and now - still.GoAt > still.Limit then
					RaceService.leave(actor, "time")
				end
			end
		elseif driving then
			-- The first step in the seat only notes the zones: getting into a car parked in a start zone is not driving into it.
			watchStarts(actor, (car :: any).Chassis, zonesIn[actor.UserId] ~= nil)
		else
			zonesIn[actor.UserId] = nil
		end
	end
end

local function registerCommands()
	AdminService.register("startRace", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		local id = tostring(arguments.Route)
		local course = courses[id]
		if course and arguments.Place ~= false then
			VehicleService.holdAt(actor, course.Ground, course.Facing, Races.CountdownSeconds)
		end
		local ok, reason = RaceService.begin(actor, id)
		return { Ok = ok, Reason = reason, Race = StateService.get(actor, RACE_PATH) }
	end)
	AdminService.register("leaveRace", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		return RaceService.leave(actor, "left")
	end)
	AdminService.register("raceInfo", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		local race = races[actor.UserId]
		return {
			Race = StateService.get(actor, RACE_PATH),
			Records = data(actor).Races,
			Splits = race and race.Splits,
			Stats = { race_medals = (data(actor).Stats :: any).race_medals, gold_medals = (data(actor).Stats :: any).gold_medals },
			Gems = data(actor).Gems,
			Cash = data(actor).Cash,
			PrizeCash = RaceService.prizeCash(actor),
		}
	end)
	AdminService.register("raceCourses", function()
		local list = {}
		for id, course in courses do
			local gates = {}
			for _, gate in course.Gates do
				local p = gate.Frame.Position
				table.insert(gates, { Index = gate.Index, Finish = gate.Finish, At = { p.X, p.Z }, Size = { gate.Size.X, gate.Size.Z }, Travel = { gate.Travel.X, gate.Travel.Z } })
			end
			list[id] = { Count = course.Count, Closed = course.Closed, Ground = { course.Ground.X, course.Ground.Y, course.Ground.Z }, Gates = gates }
		end
		return list
	end)
	AdminService.register("setRaceRecord", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		local id = tostring(arguments.Route)
		if arguments.Clear then
			StateService.set(actor, { "Races", id }, nil)
		else
			StateService.set(actor, { "Races", id }, { BestTime = tonumber(arguments.BestTime) or 0, Medal = tostring(arguments.Medal or "") })
		end
		return data(actor).Races[id]
	end)
end

function RaceService.init()
	registerCommands()
end

function RaceService.start()
	loadCourses()
	Net.on("LeaveRace", function(player: Player)
		local actor = ActorService.get(player)
		if not actor then
			return false, Net.Reason.NotReady
		end
		return RaceService.leave(actor, "left"), Net.Reason.Ok
	end)
	RoleService.addBlocker(function(actor: Actor): string?
		return if races[actor.UserId] then Net.Reason.Busy else nil
	end)
	JobService.addBlocker(RaceService.inRace)
	CalloutService.addBusyCheck(RaceService.inRace)
	table.insert(connections, ActorService.Added:Connect(function(actor: Actor)
		if actor.Data then
			StateService.set(actor, RACE_PATH, false)
		end
	end))
	table.insert(connections, ActorService.Removing:Connect(function(actor: Actor)
		RaceService.leave(actor, "left", true)
		zonesIn[actor.UserId] = nil
		rearm[actor.UserId] = nil
	end))
	table.insert(connections, RunService.Heartbeat:Connect(step))
end

function RaceService.stop()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	table.clear(races)
	table.clear(zonesIn)
	table.clear(rearm)
end

return RaceService

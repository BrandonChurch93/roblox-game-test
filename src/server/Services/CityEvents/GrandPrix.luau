--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local CityEventRules = require(Shared.CityEventRules)
local Types = require(Shared.Types)
local Districts = require(Shared.Config.Districts) :: any
local Events = require(Shared.Config.Events) :: any
local Races = require(Shared.Config.Races) :: any
local Vehicles = require(Shared.Config.Vehicles) :: any
local Services = script.Parent.Parent
local ActorService = require(Services.ActorService)
local EconomyService = require(Services.EconomyService)
local RaceService = require(Services.RaceService)
local VehicleService = require(Services.VehicleService)

local GrandPrix = {}

type Actor = Types.Actor
type Sim = { Pace: number, Along: number, Path: { Vector3 }, Lengths: { number } }

local GRID = Events.Play.GrandPrix
local ID = "grand_prix"

local function routeOf(id: string): any
	for _, row in Races.Routes do
		if row.Id == id then
			return row
		end
	end
	return nil
end

local function vector(v: Vector3): { number }
	return { v.X, v.Y, v.Z }
end

-- Routes with a built course whose zone at least half the server may enter; a zone that is no district is open to all.
local function routes(ctx: any): { string }
	local actors = ctx.actors()
	local need = CityEventRules.half(#actors)
	local list = {}
	for id in RaceService.courses() do
		local row = routeOf(id)
		if row then
			local count = 0
			for _, actor in actors do
				if not Districts.ById[row.Zone] or (actor.Data :: Types.PlayerData).UnlockedDistricts[row.Zone] then
					count += 1
				end
			end
			if count >= need then
				table.insert(list, id)
			end
		end
	end
	table.sort(list)
	return list
end

local function frameOf(route: string): (Vector3, Vector3, Vector3)
	local course = RaceService.courses()[route]
	local facing = course.Facing
	local right = facing:Cross(Vector3.yAxis).Unit
	return course.Ground, facing, right
end

local function slotAt(route: string, index: number): Vector3
	local ground, facing = frameOf(route)
	return CityEventRules.gridSlot(ground, facing, index)
end

local function inJoinArea(route: string, position: Vector3): boolean
	local ground, facing, right = frameOf(route)
	local offset = position - ground
	local back = -offset:Dot(facing)
	return back >= 0 and back <= GRID.JoinLengthStuds and math.abs(offset:Dot(right)) <= GRID.JoinAcrossStuds / 2
end

local function racerIndex(state: any, actor: Actor): number?
	for index, userId in state.Racers do
		if userId == actor.UserId then
			return index
		end
	end
	return nil
end

local function publishRacers(ctx: any, run: any)
	local names = {}
	for _, userId in run.State.Racers do
		local actor = ActorService.byUserId(userId)
		table.insert(names, { UserId = userId, Name = if actor then ctx.nameOf(actor) else "" })
	end
	run.Info.Racers = names
	ctx.publish()
end

local function signUp(ctx: any, run: any, actor: Actor, carId: string?): boolean
	local state = run.State
	if state.Phase ~= "signup" or racerIndex(state, actor) or #state.Racers >= GRID.MaxRacers then
		return false
	end
	if RaceService.refusalFor(actor, state.Route) then
		return false
	end
	table.insert(state.Racers, actor.UserId)
	if carId then
		state.SimCars[actor.UserId] = carId
	end
	ctx.join(run, actor)
	ctx.notify(actor, "Events.You.GrandPrixJoined", { route = run.Info.Name })
	publishRacers(ctx, run)
	return true
end

-- A simulated racer runs the gates in order at a set pace, lap after lap.
local function simPath(route: string): { Vector3 }
	local course = RaceService.courses()[route]
	local path = { course.Ground }
	for _ = 1, course.Route.Laps do
		for _, gate in course.Gates do
			table.insert(path, gate.Frame.Position)
		end
	end
	return path
end

local function stepSim(sim: Sim, dt: number): Vector3
	sim.Along += sim.Pace * dt
	local left = sim.Along
	for index = 2, #sim.Path do
		local length = sim.Lengths[index]
		if left <= length then
			return sim.Path[index - 1]:Lerp(sim.Path[index], if length > 0 then left / length else 1)
		end
		left -= length
	end
	return sim.Path[#sim.Path]
end

function GrandPrix.canRun(ctx: any): boolean
	return #routes(ctx) > 0
end

function GrandPrix.prepare(ctx: any, run: any)
	local list = routes(ctx)
	local random: Random = ctx.random()
	local route = list[random:NextInteger(1, #list)]
	local row = routeOf(route)
	local ground = frameOf(route)
	run.State = { Route = route, Phase = "signup", SignupEnds = 0, Racers = {} :: { number }, Finishes = {} :: { CityEventRules.Finish }, Out = {} :: { [number]: boolean }, SimCars = {} :: { [number]: string }, SimPace = {} :: { [number]: number }, Sims = {} :: { [number]: Sim }, Connection = nil :: any, GoAt = 0 }
	run.Marker = ground
	run.Info = { Route = route, Name = row.Name }
end

function GrandPrix.start(ctx: any, run: any): boolean
	local state = run.State
	if not RaceService.courses()[state.Route] then
		return false
	end
	local ground, facing = frameOf(state.Route)
	state.SignupEnds = ctx.now() + Events.Rewards.GrandPrixSignupSeconds
	run.EndsAt = math.max(run.EndsAt, state.SignupEnds)
	run.Info.Phase = "signup"
	run.Info.SignupEnds = state.SignupEnds
	run.Info.Grid = { ground.X, ground.Y, ground.Z, facing.X, facing.Z }
	run.Info.Racers = {}
	RaceService.setHeld(state.Route, true)
	state.Connection = RaceService.Finished:Connect(function(actor: Actor, route: string, seconds: number, _medal: string?)
		if route ~= state.Route or state.Phase ~= "racing" or not racerIndex(state, actor) or state.Out[actor.UserId] then
			return
		end
		state.Out[actor.UserId] = true
		if seconds >= 0 then
			table.insert(state.Finishes, { UserId = actor.UserId, Seconds = seconds })
		end
		local done = true
		for _, userId in state.Racers do
			if not state.Out[userId] then
				done = false
			end
		end
		if done then
			run.Done = true
		end
	end)
	return true
end

local function go(ctx: any, run: any, now: number)
	local state = run.State
	if #state.Racers == 0 then
		run.Done = true
		return
	end
	local _, facing = frameOf(state.Route)
	local goAt = now + Races.CountdownSeconds
	local started = {}
	local limit = 0
	for index, userId in state.Racers do
		local actor = ActorService.byUserId(userId)
		if actor then
			local ok = RaceService.begin(actor, state.Route, { GoAt = goAt, Ground = slotAt(state.Route, index), Facing = facing, Event = ID, CarId = state.SimCars[userId] })
			if ok then
				table.insert(started, userId)
				local race = RaceService.current(actor)
				if race then
					limit = math.max(limit, race.Limit)
				end
				local carId = state.SimCars[userId]
				if actor.Simulated and carId then
					local path = simPath(state.Route)
					local lengths = { 0 }
					for i = 2, #path do
						lengths[i] = (path[i] - path[i - 1]).Magnitude
					end
					local row = Vehicles.ById[carId]
					state.Sims[userId] = { Pace = state.SimPace[userId] or row.TopSpeed * Races.MedalPace.Silver, Along = 0, Path = path, Lengths = lengths }
				end
			end
		end
	end
	state.Racers = started
	if #started == 0 then
		run.Done = true
		return
	end
	state.Phase = "racing"
	state.GoAt = goAt
	run.EndsAt = goAt + limit + GRID.FinishGraceSeconds
	run.Info.Phase = "racing"
	run.Info.GoAt = goAt
	publishRacers(ctx, run)
end

function GrandPrix.step(ctx: any, run: any, now: number, dt: number)
	local state = run.State
	if state.Phase == "signup" then
		for _, actor in ctx.actors() do
			if actor.Player and VehicleService.isDriving(actor) and not racerIndex(state, actor) then
				local car = VehicleService.carOf(actor)
				if car and inJoinArea(state.Route, car.Chassis.Position) then
					signUp(ctx, run, actor, nil)
				end
			end
		end
		if now >= state.SignupEnds then
			go(ctx, run, now)
		end
	elseif state.Phase == "racing" and now >= state.GoAt then
		for userId, sim in state.Sims do
			local actor = ActorService.byUserId(userId)
			if actor and not state.Out[userId] then
				RaceService.advance(actor, stepSim(sim, dt), now)
			end
		end
	end
end

function GrandPrix.finish(ctx: any, run: any, _outcome: string)
	local state = run.State
	if not state then
		return
	end
	RaceService.setHeld(state.Route, false)
	if state.Connection then
		state.Connection:Disconnect()
		state.Connection = nil
	end
	for _, userId in state.Racers do
		local actor = ActorService.byUserId(userId)
		local race = actor and RaceService.current(actor)
		if actor and race and race.Event == ID then
			RaceService.leave(actor, "left", true)
		end
	end
	local places = CityEventRules.places(state.Finishes)
	local winner: string? = nil
	for _, placed in places do
		local actor = ActorService.byUserId(placed.UserId)
		if actor and actor.Data then
			local gems = CityEventRules.placeGems(placed.Place, Races.Rewards.GrandPrixGems)
			local cash = math.floor(RaceService.prizeCash(actor, Races.Rewards.GrandPrixCashIncomeSeconds) + 0.5)
			EconomyService.add(actor, "Gems", gems, "grand_prix", state.Route)
			EconomyService.add(actor, "Cash", cash, "grand_prix", state.Route)
			ctx.notify(actor, if gems > 0 then "Events.You.GrandPrixPlace" else "Events.You.GrandPrixFinished", { place = placed.Place, total = #state.Racers, gems = gems, amount = cash })
			if placed.Place == 1 then
				winner = ctx.nameOf(actor)
			end
		end
	end
	run.Info.Places = places
	if winner then
		run.Result = { Key = "Events.Result.grand_prix", Values = { player = winner, route = run.Info.Name } }
	else
		run.Result = { Key = "Events.Result.grand_prix_none", Values = { route = run.Info.Name } }
	end
end

-- Test and admin: a simulated racer signs up with a car and a pace in studs a second.
function GrandPrix.action(ctx: any, run: any, arguments: any, actor: Actor): any
	if not run or run.Id ~= ID then
		error("no Grand Prix is running", 0)
	end
	local carId = tostring(arguments.Car or "")
	if actor.Simulated and not Vehicles.ById[carId] then
		error("a simulated racer needs a Car", 0)
	end
	if type(arguments.Pace) == "number" then
		run.State.SimPace[actor.UserId] = arguments.Pace
	end
	return { Ok = signUp(ctx, run, actor, if actor.Simulated then carId else nil), Racers = run.State.Racers }
end

function GrandPrix.describe(_ctx: any, run: any): any
	if not run or run.Id ~= ID or not run.State then
		return nil
	end
	local state = run.State
	local slots = {}
	for index = 1, math.max(#state.Racers, 1) do
		table.insert(slots, vector(slotAt(state.Route, index)))
	end
	return { Route = state.Route, Phase = state.Phase, Racers = state.Racers, Finishes = state.Finishes, Out = state.Out, Slots = slots, GoAt = state.GoAt }
end

return GrandPrix

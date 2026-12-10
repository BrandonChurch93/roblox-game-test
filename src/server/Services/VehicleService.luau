--!strict
local CollectionService = game:GetService("CollectionService")
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Log = require(Shared.Log)
local Net = require(Shared.Net)
local PlotFrame = require(Shared.PlotFrame)
local Signal = require(Shared.Signal)
local SpeedGates = require(Shared.SpeedGates)
local Types = require(Shared.Types)
local VehicleSim = require(Shared.VehicleSim)
local VehicleTune = require(Shared.VehicleTune)
local Balance = require(Shared.Config.Balance) :: any
local Districts = require(Shared.Config.Districts) :: any
local Cosmetics = require(Shared.Config.VehicleCosmetics) :: any
local Looks = require(Shared.Config.VehicleLooks) :: any
local Physics = require(Shared.Config.VehiclePhysics) :: any
local Roles = require(Shared.Config.Roles) :: any
local Vehicles = require(Shared.Config.Vehicles) :: any
local World = require(Shared.Config.World) :: any
local ActorService = require(script.Parent.ActorService)
local AdminService = require(script.Parent.AdminService)
local AntiExploit = require(script.Parent.AntiExploit)
local AnalyticsHub = require(script.Parent.AnalyticsHub)
local ClockService = require(script.Parent.ClockService)
local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)
local EggService = require(script.Parent.EggService)
local PlotService = require(script.Parent.PlotService)
local StateService = require(script.Parent.StateService)
local StatsService = require(script.Parent.StatsService)
local ZoneService = require(script.Parent.ZoneService)

local VehicleService = {}

type Actor = Types.Actor
export type Car = {
	Actor: Actor,
	Id: string,
	Model: Model,
	Chassis: BasePart,
	Seat: Seat,
	Sim: VehicleSim.Sim,
	Driver: Player?,
	Check: { Position: Vector3, At: number },
	History: { CFrame },
	FarSince: number?,
	HeldUntil: number,
	Violations: number,
	Hook: RBXScriptConnection,
	Passengers: { Seat },
	Riders: { [Seat]: Player },
	Invited: { [Player]: Seat },
	RiderHooks: { RBXScriptConnection },
	Carried: boolean,
}

local TAG = "VehicleService"
local SIGNALS = Looks.CarSignals
local VEHICLE_TAG: string = SIGNALS.Tag
local BLOCKER_TAG = "VehicleBlocker"
local SEAT_WELD = "SeatWeld"
local SERVICE_TAG = "ServicePoint"
local DEALER_DESK = "dealership_desk"
local TUNE_BAY = "tune_bay"
local DEFAULT_GROUP = "Default"
local VALET_PATH = { "Session", "ValetAt" }
local CARRYING_PATH = { "Session", "Carrying" }
local SERVER = Physics.Server
local GROUPS = Physics.CollisionGroups
local RECOVERY = Physics.Recovery
local NITRO_FACTOR: number = 1 + Vehicles.NitroSpeedBonus
local BOUNDS = World.Bounds
local TINY = 1e-4

local cars: { [number]: Car } = {}
local resetAt: { [number]: number } = {}
local friendsOf: { [number]: { [number]: boolean } } = {}
local characterHooks: { [number]: { RBXScriptConnection } } = {}
local connections: { RBXScriptConnection } = {}
local elapsed = 0

VehicleService.Violation = Signal.new() :: Signal.Signal<Actor, string>
VehicleService.Spawned = Signal.new() :: Signal.Signal<Actor, Model>
VehicleService.Entered = Signal.new() :: Signal.Signal<Actor, string>
VehicleService.Bought = Signal.new() :: Signal.Signal<Actor, string>
VehicleService.Granted = Signal.new() :: Signal.Signal<Actor, string>
VehicleService.GateOpened = Signal.new() :: Signal.Signal<Actor, string>
VehicleService.TurnedBack = Signal.new() :: Signal.Signal<Actor, string>
VehicleService.Activated = Signal.new() :: Signal.Signal<Actor, string>
VehicleService.Honked = Signal.new() :: Signal.Signal<Actor, Vector3>

local function notify(actor: Actor, key: string, values: { [string]: any }?)
	if actor.Player then
		Net.fire("Notice", actor.Player, key, values)
	end
end

local function runtimeFolder(): Instance
	local root = workspace:FindFirstChild(World.Runtime.Root)
	if not root then
		root = Instance.new("Folder")
		root.Name = World.Runtime.Root
		root.Parent = workspace
	end
	local folder = (root :: Instance):FindFirstChild(Physics.Folders.Runtime)
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = Physics.Folders.Runtime
		folder.Parent = root
	end
	return folder :: Instance
end

local function template(id: string): Model?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local library = assets and assets:FindFirstChild(Physics.Folders.Library)
	local found = library and library:FindFirstChild(id)
	return if found and found:IsA("Model") then found else nil
end

local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Exclude
groundParams.CollisionGroup = GROUPS.Vehicles
groundParams.IgnoreWater = false

local function groundAt(x: number, z: number, fromY: number): Vector3?
	local root = workspace:FindFirstChild(World.Runtime.Root)
	groundParams.FilterDescendantsInstances = if root then { root } else {}
	local hit = workspace:Raycast(Vector3.new(x, fromY, z), Vector3.new(0, -2 * SERVER.ValetProbeStuds, 0), groundParams)
	if hit and hit.Material ~= Enum.Material.Water then
		return hit.Position
	end
	return nil
end

local function frameOn(ground: Vector3, facing: Vector3, chassis: BasePart): CFrame
	local height = (chassis:GetAttribute("WheelRadius") :: number) + chassis.Size.Y / 2 + SERVER.SpawnLiftStuds
	local flat = Vector3.new(facing.X, 0, facing.Z)
	flat = if flat.Magnitude > TINY then flat.Unit else -Vector3.zAxis
	local position = ground + Vector3.yAxis * height
	return CFrame.lookAt(position, position + flat)
end

local function drivewaySpot(actor: Actor): (Vector3?, Vector3?)
	local index = PlotService.plotOf(actor)
	local plot = index and World.Plots[index]
	if not plot then
		return nil, nil
	end
	local drive = World.PlotLayout.Driveway
	local x = (drive[1] + drive[3]) / 2
	local z = drive[2] + (drive[4] - drive[2]) * SERVER.DrivewayDepthShare
	local point = PlotFrame.point(plot, World.GroundY, x, z)
	local into = PlotFrame.cframe(plot, point.Y).LookVector
	return groundAt(point.X, point.Z, point.Y + SERVER.ValetProbeStuds) or point, -into
end

-- The nearest lane of a drivable road, facing with traffic (cars keep to the right of the road's middle).
local function roadSpot(near: Vector3): (Vector3?, Vector3?)
	local here = Vector2.new(near.X, near.Z)
	local best: Vector2? = nil
	local bestDirection = Vector2.zero
	local bestWidth = 0
	local bestDistance = math.huge
	local function consider(point: Vector2, direction: Vector2, width: number)
		local distance = (here - point).Magnitude
		if distance < bestDistance then
			best, bestDirection, bestWidth, bestDistance = point, direction, width, distance
		end
	end
	for _, road in World.Roads do
		if road.Kind == "ring" then
			local center = Vector2.new(road.Center[1], road.Center[2])
			local offset = here - center
			if offset.Magnitude > TINY then
				local unit = offset.Unit
				consider(center + unit * road.Radius, Vector2.new(-unit.Y, unit.X), road.Width)
			end
		elseif road.Points and road.Kind ~= "rail" then
			for index = 1, #road.Points - 1 do
				local a = Vector2.new(road.Points[index][1], road.Points[index][2])
				local b = Vector2.new(road.Points[index + 1][1], road.Points[index + 1][2])
				local span = b - a
				if span.Magnitude > TINY then
					local t = math.clamp((here - a):Dot(span) / span:Dot(span), 0, 1)
					consider(a + span * t, span.Unit, road.Width)
				end
			end
		end
	end
	if not best or bestDistance > SERVER.ValetRoadSearchStuds then
		return nil, nil
	end
	local normal = Vector2.new(-bestDirection.Y, bestDirection.X)
	local side = if (here - best):Dot(normal) >= 0 then 1 else -1
	local lane = best + normal * side * math.min(World.LaneWidth / 2, bestWidth / 2)
	local outward = normal * side
	local facing = Vector3.new(outward.Y, 0, -outward.X)
	local ground = groundAt(lane.X, lane.Y, near.Y + SERVER.ValetProbeStuds)
	if not ground then
		return nil, nil
	end
	return ground, facing
end

local function setOwner(chassis: BasePart, player: Player?)
	if chassis.Anchored or not chassis:IsDescendantOf(workspace) then
		return
	end
	local ok, why = pcall(function()
		chassis:SetNetworkOwner(player)
	end)
	if not ok then
		Log.warn(TAG, "Network owner not set: %s", tostring(why))
	end
end

local function resetCheck(car: Car)
	car.Check = { Position = car.Chassis.Position, At = ClockService.now() }
end

local function park(car: Car)
	VehicleSim.release(car.Sim)
	car.Chassis.AssemblyLinearVelocity = Vector3.zero
	car.Chassis.AssemblyAngularVelocity = Vector3.zero
	car.Chassis.Anchored = true
end

local function unseat(seat: Seat)
	local weld = seat:FindFirstChild(SEAT_WELD)
	if weld then
		weld:Destroy()
	end
end

local function clearSpot(spot: Vector3, car: Car, character: Model): boolean
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Exclude
	overlap.FilterDescendantsInstances = { car.Model, character }
	overlap.CollisionGroup = GROUPS.Characters
	return #workspace:GetPartBoundsInBox(CFrame.new(spot), Physics.Server.ExitClearStuds * Vector3.one, overlap) == 0
end

local function stepOut(car: Car, character: Model)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.Sit = false
	end
	local frame = car.Chassis.CFrame
	local reach = (car.Chassis:GetAttribute("Width") :: number) / 2 + SERVER.ExitSideStuds
	local lift = SERVER.ExitLiftStuds
	local ahead = Vector3.new(frame.LookVector.X, 0, frame.LookVector.Z)
	local spots = {
		(frame * CFrame.new(-reach, lift, 0)).Position,
		(frame * CFrame.new(reach, lift, 0)).Position,
		(frame * CFrame.new(0, (car.Chassis:GetAttribute("Height") :: number) + lift, 0)).Position,
	}
	local chosen = spots[#spots]
	for _, spot in spots do
		if clearSpot(spot, car, character) then
			chosen = spot
			break
		end
	end
	AntiExploit.pivot(character, CFrame.lookAt(chosen, chosen + (if ahead.Magnitude > TINY then ahead.Unit else -Vector3.zAxis)))
end

-- Pulled from the seat in the same step it was taken, the humanoid kept its SeatPart for good on server and client.
local function putOut(car: Car, seat: Seat, humanoid: Humanoid)
	task.delay(SERVER.SeatSettleSeconds, function()
		if seat.Occupant ~= humanoid then
			return
		end
		unseat(seat)
		local character = humanoid.Parent
		if character and character:IsA("Model") and car.Model.Parent then
			stepOut(car, character)
		end
	end)
end

-- Passenger seats cannot be touched; the server seats a rider it has checked, and puts anyone else out.
local function onRider(car: Car, seat: Seat)
	local humanoid = seat.Occupant
	if not humanoid then
		car.Riders[seat] = nil
		return
	end
	local player = Players:GetPlayerFromCharacter(humanoid.Parent)
	if not player or car.Invited[player] ~= seat then
		putOut(car, seat, humanoid)
		return
	end
	car.Invited[player] = nil
	car.Riders[seat] = player
end

local function onOccupant(car: Car)
	local humanoid = car.Seat.Occupant
	if humanoid then
		local player = Players:GetPlayerFromCharacter(humanoid.Parent)
		if not player or player ~= car.Actor.Player then
			putOut(car, car.Seat, humanoid)
			return
		end
		local entering = car.Driver ~= player
		car.Driver = player
		car.FarSince = nil
		if entering then
			VehicleService.Entered:Fire(car.Actor, car.Id)
		end
		-- The chassis stays anchored until the seat weld has reached the driver's client, which then moves the
		-- character onto the seat; unanchored at once, that client moved the car onto the character instead.
		task.delay(SERVER.SeatSettleSeconds, function()
			if car.Seat.Occupant ~= humanoid or car.Driver ~= player or not car.Model.Parent then
				return
			end
			car.Chassis.Anchored = false
			setOwner(car.Chassis, player)
			resetCheck(car)
		end)
	elseif car.Driver then
		car.Driver = nil
		car.Sim.Rest = 0
		car.Model:SetAttribute(SIGNALS.Boosting, false)
		setOwner(car.Chassis, nil)
	end
end

-- Nitro and the horn only show and sound; the driver's client reports them so other players see and hear them.
function VehicleService.boost(actor: Actor, on: boolean): boolean
	local car = cars[actor.UserId]
	if not car or not VehicleService.isDriving(actor) then
		return false
	end
	local row = Vehicles.ById[car.Id]
	if on and not (row and row.NitroSeconds > 0) then
		return false
	end
	car.Model:SetAttribute(SIGNALS.Boosting, on)
	return true
end

function VehicleService.honk(actor: Actor): boolean
	local car = cars[actor.UserId]
	if not car or not VehicleService.isDriving(actor) then
		return false
	end
	car.Model:SetAttribute(SIGNALS.HornAt, workspace:GetServerTimeNow())
	VehicleService.Honked:Fire(actor, car.Chassis.Position)
	return true
end

function VehicleService.carOf(actor: Actor): Car?
	return cars[actor.UserId]
end

function VehicleService.isDriving(actor: Actor): boolean
	local car = cars[actor.UserId]
	return car ~= nil and car.Driver ~= nil and car.Driver == actor.Player
end

function VehicleService.trunkCapacity(actor: Actor): number
	local car = cars[actor.UserId]
	local id = if car then car.Id else (actor.Data :: Types.PlayerData).Vehicles.Active
	local row = Vehicles.ById[id]
	return if row then row.Trunk else 0
end

function VehicleService.despawn(actor: Actor)
	local car = cars[actor.UserId]
	if not car then
		return
	end
	cars[actor.UserId] = nil
	car.Hook:Disconnect()
	for _, hook in car.RiderHooks do
		hook:Disconnect()
	end
	for seat, rider in car.Riders do
		unseat(seat)
		if rider.Character then
			stepOut(car, rider.Character)
		end
	end
	unseat(car.Seat)
	car.Model:Destroy()
	StateService.setPublic(actor, "Car", false)
end

function VehicleService.spawn(actor: Actor, ground: Vector3, facing: Vector3, id: string?): Car?
	VehicleService.despawn(actor)
	local data = actor.Data :: Types.PlayerData
	local source = template(id or data.Vehicles.Active) or template(Vehicles.StarterVehicle)
	if not source then
		Log.warn(TAG, "No car model for %s", actor.Name)
		return nil
	end
	local carId = source.Name
	local model = source:Clone()
	model.Name = string.format(Physics.Server.ModelName, actor.UserId)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:SetAttribute("OwnerId", actor.UserId)
	model:SetAttribute(Looks.SirenAttribute, Looks.SirenHorns[carId])
	VehicleTune.apply(model, carId, data.Vehicles.Owned[carId])
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = false
			part.CollisionGroup = GROUPS.Vehicles
		end
	end
	local chassis = model.PrimaryPart :: BasePart
	chassis.Anchored = true
	model:PivotTo(frameOn(ground, facing, chassis))
	CollectionService:AddTag(model, VEHICLE_TAG)
	model.Parent = runtimeFolder()
	local seat = model:FindFirstChild(Looks.Parts.DriverSeat) :: Seat
	local passengers: { Seat } = {}
	for _, item in model:GetChildren() do
		if item:IsA("Seat") and item ~= seat then
			item.CanTouch = false
			table.insert(passengers, item)
		end
	end
	table.sort(passengers, function(a: Seat, b: Seat)
		return a.Name < b.Name
	end)
	local car: Car
	car = {
		Actor = actor,
		Id = carId,
		Model = model,
		Chassis = chassis,
		Seat = seat,
		Sim = VehicleSim.new(model),
		Driver = nil,
		Check = { Position = chassis.Position, At = ClockService.now() },
		History = { chassis.CFrame },
		FarSince = nil,
		HeldUntil = 0,
		Violations = 0,
		Hook = seat:GetPropertyChangedSignal("Occupant"):Connect(function()
			onOccupant(car)
		end),
		Passengers = passengers,
		Riders = {},
		Invited = {},
		RiderHooks = {},
		Carried = false,
	}
	for _, passenger in passengers do
		table.insert(car.RiderHooks, passenger:GetPropertyChangedSignal("Occupant"):Connect(function()
			onRider(car, passenger)
		end))
	end
	cars[actor.UserId] = car
	StateService.setPublic(actor, "Car", model.Name)
	VehicleService.Spawned:Fire(actor, model)
	return car
end

function VehicleService.spawnHome(actor: Actor): Car?
	local ground, facing = drivewaySpot(actor)
	if not ground or not facing then
		return nil
	end
	return VehicleService.spawn(actor, ground, facing)
end

-- Moves a car while it may be driven: the server holds it for a moment so the driver's client cannot undo the move.
local function place(car: Car, frame: CFrame, holdSeconds: number?)
	local chassis = car.Chassis
	local hold = holdSeconds or SERVER.ReturnHoldSeconds
	setOwner(chassis, nil)
	chassis.AssemblyLinearVelocity = Vector3.zero
	chassis.AssemblyAngularVelocity = Vector3.zero
	car.Model:PivotTo(frame)
	VehicleSim.release(car.Sim)
	car.Sim.UpsideFor = 0
	local heldUntil = ClockService.now() + hold
	car.HeldUntil = heldUntil
	car.History = { frame }
	resetCheck(car)
	task.delay(hold, function()
		if cars[car.Actor.UserId] == car and car.Driver and car.HeldUntil == heldUntil then
			setOwner(chassis, car.Driver)
			resetCheck(car)
		end
	end)
end

-- Puts the driven car on the ground at a spot and keeps it there: the race countdown.
function VehicleService.holdAt(actor: Actor, ground: Vector3, facing: Vector3, seconds: number): boolean
	local car = cars[actor.UserId]
	if not car then
		return false
	end
	place(car, frameOn(ground, facing, car.Chassis), seconds)
	return true
end

-- The Sky Launch and the Cloud Slide carry a driven car: the server anchors and owns it, and nobody gets in or out, until it is set down.
function VehicleService.carry(actor: Actor): Model?
	local car = cars[actor.UserId]
	if not car or not VehicleService.isDriving(actor) or car.Carried then
		return nil
	end
	setOwner(car.Chassis, nil)
	VehicleSim.release(car.Sim)
	car.Chassis.AssemblyLinearVelocity = Vector3.zero
	car.Chassis.AssemblyAngularVelocity = Vector3.zero
	car.Chassis.Anchored = true
	car.Carried = true
	car.HeldUntil = math.huge
	return car.Model
end

function VehicleService.carryFrame(actor: Actor, railFrame: CFrame)
	local car = cars[actor.UserId]
	if car and car.Carried then
		local lift = (car.Chassis:GetAttribute("WheelRadius") :: number) + car.Chassis.Size.Y / 2
		car.Model:PivotTo(railFrame * CFrame.new(0, lift, 0))
	end
end

function VehicleService.isCarried(player: Player): boolean
	local actor = ActorService.get(player)
	local own = actor and cars[actor.UserId]
	if own and own.Carried and own.Driver == player then
		return true
	end
	local riding = VehicleService.ridingIn(player)
	return riding ~= nil and riding.Carried
end

-- Puts a driven car on the ground at a spot facing a way: a far move, or the end of a carry.
function VehicleService.setDown(actor: Actor, ground: Vector3, facing: Vector3): boolean
	local car = cars[actor.UserId]
	if not car then
		return false
	end
	car.Carried = false
	car.Chassis.Anchored = false
	place(car, frameOn(ground, facing, car.Chassis))
	return true
end

local function recover(car: Car, near: Vector3): boolean
	local ground, facing = roadSpot(near)
	if not ground or not facing then
		ground, facing = drivewaySpot(car.Actor)
	end
	if not ground or not facing then
		return false
	end
	place(car, frameOn(ground, facing, car.Chassis))
	return true
end

local function violate(car: Car, reason: string)
	car.Violations += 1
	local at = car.Chassis.Position
	Log.warn(TAG, "%s's car broke a rule: %s (%d so far) at %.0f, %.0f, %.0f", car.Actor.Name, reason, car.Violations, at.X, at.Y, at.Z)
	AnalyticsHub.custom(car.Actor, Physics.Server.ViolationEvent, car.Violations, { reason })
	VehicleService.Violation:Fire(car.Actor, reason)
	local last = car.History[#car.History]
	if last then
		place(car, last)
	else
		recover(car, car.Chassis.Position)
	end
end

local function outOfBounds(position: Vector3): boolean
	local margin = SERVER.BoundsMarginStuds
	return position.X < BOUNDS.MinX - margin
		or position.X > BOUNDS.MaxX + margin
		or position.Z < BOUNDS.MinZ - margin
		or position.Z > BOUNDS.MaxZ + margin
		or position.Y < SERVER.BoundsMinY
		or position.Y > SERVER.BoundsMaxY
end

local function inHabitat(position: Vector3): boolean
	for _, habitat in World.Habitats do
		local dx, dz = position.X - habitat.Center[1], position.Z - habitat.Center[2]
		local radius = habitat.Radius - SERVER.HabitatMarginStuds
		if dx * dx + dz * dz < radius * radius then
			return true
		end
	end
	return false
end

local function inDeepWater(position: Vector3): boolean
	return position.Y < World.WaterY - RECOVERY.WaterDepthStuds
end

local function topSpeed(car: Car): number
	local stats = car.Sim.Stats
	return stats.TopSpeed * (if stats.NitroSeconds > 0 then NITRO_FACTOR else 1)
end

local function checkDriven(car: Car, now: number)
	if now < car.HeldUntil then
		return
	end
	local position = car.Chassis.Position
	if inDeepWater(position) or outOfBounds(position) then
		local last = car.History[#car.History]
		recover(car, if last then last.Position else position)
		return
	end
	if inHabitat(position) then
		violate(car, "habitat")
		return
	end
	local check = car.Check
	local window = now - check.At
	local moved = Vector3.new(position.X - check.Position.X, 0, position.Z - check.Position.Z).Magnitude
	if moved > topSpeed(car) * Balance.VehicleSpeedTolerance * window + SERVER.CheckSlackStuds then
		violate(car, "speed")
		return
	end
	if moved > 0 then
		StatsService.add(car.Actor, "studs_driven", moved)
	end
	table.insert(car.History, car.Chassis.CFrame)
	if #car.History > SERVER.HistoryValid then
		table.remove(car.History, 1)
	end
	resetCheck(car)
end

local function checkEmpty(car: Car, now: number)
	local actor = car.Actor
	local chassis = car.Chassis
	if inDeepWater(chassis.Position) or outOfBounds(chassis.Position) then
		VehicleService.spawnHome(actor)
		return
	end
	local owner = actor:getPosition()
	if owner and (owner - chassis.Position).Magnitude <= SERVER.AbandonStuds then
		car.FarSince = nil
		return
	end
	car.FarSince = car.FarSince or now
	if now - (car.FarSince :: number) >= Balance.VehicleAbandonSeconds then
		if VehicleService.spawnHome(actor) then
			notify(actor, "Vehicle.WentHome")
		end
	end
end

local function stash(actor: Actor)
	if VehicleService.isDriving(actor) or #EggService.carried(actor) == 0 then
		return
	end
	local car = cars[actor.UserId]
	local position = actor:getPosition()
	if not car or not position or (position - car.Chassis.Position).Magnitude > Balance.TrunkStashRangeStuds then
		return
	end
	local capacity = VehicleService.trunkCapacity(actor)
	local moved = EggService.stash(actor, capacity)
	if moved == 1 then
		notify(actor, "Vehicle.Stashed")
	elseif moved > 1 then
		notify(actor, "Vehicle.StashedMany", { count = moved })
	elseif EggService.trunkCount(actor) >= capacity and not StateService.get(actor, { "Session", "TrunkFullSaid" }) then
		StateService.set(actor, { "Session", "TrunkFullSaid" }, true)
		notify(actor, "Vehicle.TrunkFull")
	end
end

local function check()
	local now = ClockService.now()
	for _, car in cars do
		if not ActorService.isActive(car.Actor) then
			continue
		end
		if car.Driver then
			checkDriven(car, now)
		else
			checkEmpty(car, now)
		end
	end
	for _, actor in ActorService.all() do
		if actor.Player and actor.Data and not cars[actor.UserId] and PlotService.plotOf(actor) then
			VehicleService.spawnHome(actor)
		end
		if actor.Data then
			stash(actor)
			if EggService.trunkCount(actor) < VehicleService.trunkCapacity(actor) and StateService.get(actor, { "Session", "TrunkFullSaid" }) then
				StateService.set(actor, { "Session", "TrunkFullSaid" }, nil)
			end
		end
	end
end

local function simulate(dt: number)
	local now = ClockService.now()
	for _, car in cars do
		local chassis = car.Chassis
		if chassis.Anchored or (car.Driver and now >= car.HeldUntil) then
			continue
		end
		VehicleSim.step(car.Sim, VehicleSim.Idle, dt)
		if not car.Driver and car.Sim.Rest >= SERVER.ParkSeconds then
			park(car)
		end
	end
end

local function heartbeat(dt: number)
	elapsed += dt
	if elapsed < SERVER.CheckSeconds then
		return
	end
	elapsed = 0
	check()
end

-- The notice that says why a carrier must stay on foot, or nil when nothing held keeps them out of a car.
local function onFootReason(actor: Actor): string?
	if StateService.get(actor, CARRYING_PATH) ~= nil then
		return "Showcase.CarrierOnFoot"
	end
	if not EggService.isHot(actor) then
		return nil
	end
	for _, eggId in EggService.carried(actor) do
		if EggService.isContestedFor(actor, eggId) then
			return "Vehicle.HotEgg"
		end
	end
	return nil
end

VehicleService.onFootReason = onFootReason

function VehicleService.enter(actor: Actor): (boolean, string)
	local player = actor.Player
	local car = cars[actor.UserId]
	if not player or not car then
		return false, Net.Reason.NotFound
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local position = actor:getPosition()
	if not humanoid or humanoid.Health <= 0 or not position then
		return false, Net.Reason.NotReady
	end
	if car.Seat.Occupant then
		return false, Net.Reason.Busy
	end
	if (position - car.Chassis.Position).Magnitude > SERVER.EnterRangeStuds then
		return false, Net.Reason.TooFar
	end
	local onFoot = onFootReason(actor)
	if onFoot then
		notify(actor, onFoot)
		return false, Net.Reason.NotAllowed
	end
	car.Seat:Sit(humanoid)
	return true, Net.Reason.Ok
end

-- Asked once per pair a session: the answer is a web call, and a friendship made mid session is rare.
local function areFriends(owner: Actor, rider: Player): boolean
	if not Balance.RideFriendsOnly then
		return true
	end
	if not owner.Player then
		return false
	end
	local known = friendsOf[owner.UserId] or {}
	friendsOf[owner.UserId] = known
	if known[rider.UserId] == nil then
		local ok, result = pcall(function()
			return (owner.Player :: Player):IsFriendsWithAsync(rider.UserId)
		end)
		if not ok then
			Log.warn(TAG, "Friend check failed: %s", tostring(result))
			return false
		end
		known[rider.UserId] = result == true
	end
	return known[rider.UserId]
end

function VehicleService.ridingIn(player: Player): (Car?, Seat?)
	for _, car in cars do
		for seat, rider in car.Riders do
			if rider == player then
				return car, seat
			end
		end
	end
	return nil, nil
end

function VehicleService.ride(actor: Actor, ownerId: number): (boolean, string)
	local player = actor.Player
	local car = cars[ownerId]
	if not player or not car or ownerId == actor.UserId then
		return false, Net.Reason.NotFound
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local position = actor:getPosition()
	if not humanoid or humanoid.Health <= 0 or not position or VehicleService.isDriving(actor) or VehicleService.ridingIn(player) then
		return false, Net.Reason.NotReady
	end
	if (position - car.Chassis.Position).Magnitude > SERVER.EnterRangeStuds then
		return false, Net.Reason.TooFar
	end
	local onFoot = onFootReason(actor)
	if onFoot then
		notify(actor, onFoot)
		return false, Net.Reason.NotAllowed
	end
	if not areFriends(car.Actor, player) then
		notify(actor, "Vehicle.FriendsOnly")
		return false, Net.Reason.NotAllowed
	end
	if cars[ownerId] ~= car or VehicleService.ridingIn(player) then
		return false, Net.Reason.Busy
	end
	for _, seat in car.Passengers do
		if not seat.Occupant then
			car.Invited[player] = seat
			seat:Sit(humanoid)
			return true, Net.Reason.Ok
		end
	end
	return false, Net.Reason.Full
end

function VehicleService.exit(actor: Actor): (boolean, string)
	local player = actor.Player
	if not player then
		return false, Net.Reason.NotFound
	end
	local car: Car? = cars[actor.UserId]
	local seat: Seat? = nil
	if car and car.Driver == player then
		seat = car.Seat
	else
		car, seat = VehicleService.ridingIn(player)
	end
	if not car or not seat then
		return false, Net.Reason.NotFound
	end
	if car.Carried then
		return false, Net.Reason.Busy
	end
	unseat(seat)
	if player.Character then
		stepOut(car, player.Character)
	end
	return true, Net.Reason.Ok
end

function VehicleService.valet(actor: Actor): (boolean, any)
	if VehicleService.isDriving(actor) then
		notify(actor, "Vehicle.Driving")
		return false, Net.Reason.NotAllowed
	end
	local now = ClockService.now()
	local readyAt = StateService.get(actor, VALET_PATH)
	if type(readyAt) == "number" and readyAt > now then
		return false, Net.Reason.Busy
	end
	local position = actor:getPosition()
	if not position then
		return false, Net.Reason.NotReady
	end
	local ground, facing = roadSpot(position)
	if not ground or not facing then
		notify(actor, "Vehicle.NoRoom")
		return false, Net.Reason.NotFound
	end
	if not VehicleService.spawn(actor, ground, facing) then
		return false, Net.Reason.Failed
	end
	local endsAt = now + Balance.ValetCooldownSeconds
	StateService.set(actor, VALET_PATH, endsAt)
	notify(actor, "Vehicle.Arrived")
	return true, endsAt
end

-- The whole showroom counts: a car is bought from its turntable as well as at the desk.
local function nearDealer(actor: Actor): boolean
	local position = actor:getPosition()
	if not position then
		return false
	end
	for _, point in CollectionService:GetTagged(SERVICE_TAG) do
		if point:IsA("BasePart") and point:GetAttribute("Id") == DEALER_DESK then
			return (point.Position - position).Magnitude <= Balance.DealershipRangeStuds
		end
	end
	return false
end

function VehicleService.owns(actor: Actor, id: string): boolean
	local data = actor.Data :: Types.PlayerData?
	return data ~= nil and data.Vehicles.Owned[id] ~= nil
end

function VehicleService.buy(actor: Actor, id: string): (boolean, string)
	local row = Vehicles.ById[id]
	if not row then
		return false, Net.Reason.NotFound
	end
	if row.Source ~= "cash" or VehicleService.owns(actor, id) then
		return false, Net.Reason.NotAllowed
	end
	if not nearDealer(actor) then
		return false, Net.Reason.TooFar
	end
	if not EconomyService.spend(actor, "Cash", row.Price, EconomyService.Kind.Gameplay, `car_{id}`) then
		return false, Net.Reason.CannotAfford
	end
	StateService.set(actor, { "Vehicles", "Owned", id }, DataService.defaultLook(id))
	StatsService.add(actor, "vehicles_bought")
	notify(actor, "Vehicle.Bought", { car = row.Name })
	VehicleService.Bought:Fire(actor, id)
	return true, Net.Reason.Ok
end

-- Role, pass, membership and Bay Pass cars arrive here from their owners' services; until those exist, the test bus.
-- Quiet when the caller drives the car out at once and says so itself: "find it in your garage" would be wrong.
function VehicleService.grant(actor: Actor, id: string, quiet: boolean?): boolean
	local row = Vehicles.ById[id]
	if not row or not actor.Data or VehicleService.owns(actor, id) then
		return false
	end
	StateService.set(actor, { "Vehicles", "Owned", id }, DataService.defaultLook(id))
	if not quiet then
		notify(actor, "Vehicle.Bought", { car = row.Name })
	end
	VehicleService.Granted:Fire(actor, id)
	return true
end

-- Opens every Speed Gate the player now passes, for good. A Rank up calls this too (Phase 13).
function VehicleService.checkGates(actor: Actor): { string }
	local data = actor.Data :: Types.PlayerData?
	if not data then
		return {}
	end
	local opened = SpeedGates.opens(data.Vehicles.Owned, data.Rank, data.UnlockedDistricts)
	for _, district in opened do
		StateService.set(actor, { "UnlockedDistricts", district }, true)
		if actor.Player then
			Net.fire("GateOpened", actor.Player, district)
			for _, player in Players:GetPlayers() do
				if player ~= actor.Player then
					Net.fire("Feed", player, "Gate.OpenedFeed", { player = actor.Name, district = Districts.ById[district].Name })
				end
			end
		end
		AnalyticsHub.custom(actor, SERVER.GateOpenedEvent, Districts.ById[district].MinCarSpeed, { district })
		VehicleService.GateOpened:Fire(actor, district)
	end
	return opened
end

-- A driver turned back at a Speed Gate goes with the car; a rider is put out first and walks back.
local function moveTurnedBack(actor: Actor, spot: Vector3, facing: Vector3): boolean
	local car = cars[actor.UserId]
	if car and VehicleService.isDriving(actor) then
		place(car, frameOn(spot, facing, car.Chassis))
		return true
	end
	if actor.Player and VehicleService.ridingIn(actor.Player) then
		VehicleService.exit(actor)
	end
	return false
end

-- A role car is driven only in its role (RoleService) and a pass car only while its pass lasts (MonetizationService).
local driveRules: { (actor: Actor, id: string) -> boolean } = {}

function VehicleService.setDriveRule(rule: (actor: Actor, id: string) -> boolean)
	table.insert(driveRules, rule)
end

function VehicleService.mayDrive(actor: Actor, id: string): boolean
	for _, rule in driveRules do
		if not rule(actor, id) then
			return false
		end
	end
	return true
end

-- The fastest owned car the player may drive now, for when the active car stops being allowed.
function VehicleService.bestAllowed(actor: Actor): string?
	local data = actor.Data :: Types.PlayerData?
	if not data then
		return nil
	end
	local best: string? = nil
	local top = -math.huge
	for id in data.Vehicles.Owned do
		local row = Vehicles.ById[id]
		if row and VehicleService.mayDrive(actor, id) and row.TopSpeed > top then
			best, top = id, row.TopSpeed
		end
	end
	return best
end

-- A car that is out stays where it stands and changes into the new one, so the player finds it in the same spot.
function VehicleService.setActive(actor: Actor, id: string): (boolean, string)
	local row = Vehicles.ById[id]
	if not row then
		return false, Net.Reason.NotFound
	end
	if not VehicleService.owns(actor, id) then
		return false, Net.Reason.NotAllowed
	end
	if not VehicleService.mayDrive(actor, id) then
		local role = Roles.ById[row.Role]
		notify(actor, "Roles.CarForRole", { car = row.Name, role = if role then role.Name else "" })
		return false, Net.Reason.NotAllowed
	end
	if (actor.Data :: Types.PlayerData).Vehicles.Active == id then
		return true, Net.Reason.Ok
	end
	if VehicleService.isDriving(actor) then
		notify(actor, "Vehicle.Driving")
		return false, Net.Reason.NotAllowed
	end
	StateService.set(actor, { "Vehicles", "Active" }, id)
	EggService.trimTrunk(actor, row.Trunk)
	local car = cars[actor.UserId]
	if car then
		local frame = car.Chassis.CFrame
		local position = frame.Position
		-- Probed from just over the old car: from high up a car parked under a canopy came back on the canopy's roof.
		local ground = groundAt(position.X, position.Z, position.Y + SERVER.SwapProbeStuds) or position
		VehicleService.spawn(actor, ground, frame.LookVector)
	end
	notify(actor, "Vehicle.Active", { car = row.Name })
	VehicleService.Activated:Fire(actor, id)
	return true, Net.Reason.Ok
end

local TUNE_SLOTS: { [string]: { Rows: { any }, Owned: string } } = {}
for slot, entry in Looks.TuneSlots do
	TUNE_SLOTS[slot] = { Rows = Cosmetics[entry.Rows], Owned = entry.Owned }
end
VehicleService.TuneSlots = TUNE_SLOTS

local function cosmeticRow(slot: string, id: string): any?
	local entry = TUNE_SLOTS[slot]
	if not entry then
		return nil
	end
	for _, row in entry.Rows do
		if row.Id == id then
			return row
		end
	end
	return nil
end

local function nearService(actor: Actor, pointId: string, range: number): boolean
	local position = actor:getPosition()
	if not position then
		return false
	end
	for _, point in CollectionService:GetTagged(SERVICE_TAG) do
		if point:IsA("BasePart") and point:GetAttribute("Id") == pointId then
			return (point.Position - position).Magnitude <= range
		end
	end
	return false
end

function VehicleService.ownsCosmetic(actor: Actor, slot: string, id: string): boolean
	local row = cosmeticRow(slot, id)
	if not row then
		return false
	end
	local data = actor.Data :: Types.PlayerData?
	local owned = data and (data.Cosmetics :: any)[TUNE_SLOTS[slot].Owned]
	return row.GemPrice == 0 or (owned ~= nil and owned[id] == true)
end

-- A tune is saved on the car's own row and shows at once on the car if it is out.
function VehicleService.tune(actor: Actor, carId: string, slot: string, value: string): (boolean, string)
	if not VehicleService.owns(actor, carId) then
		return false, Net.Reason.NotAllowed
	end
	if slot == "Paint" then
		if not VehicleTune.paintHex(value) then
			return false, Net.Reason.NotFound
		end
	elseif not cosmeticRow(slot, value) then
		return false, Net.Reason.NotFound
	elseif not VehicleService.ownsCosmetic(actor, slot, value) then
		return false, Net.Reason.NotAllowed
	end
	if not nearService(actor, TUNE_BAY, Balance.TuneShopRangeStuds) then
		return false, Net.Reason.TooFar
	end
	StateService.set(actor, { "Vehicles", "Owned", carId, slot }, value)
	local car = cars[actor.UserId]
	if car and car.Id == carId then
		VehicleTune.apply(car.Model, carId, (actor.Data :: Types.PlayerData).Vehicles.Owned[carId])
		for _, part in car.Model:GetDescendants() do
			if part:IsA("BasePart") and part.CollisionGroup ~= GROUPS.Vehicles then
				part.CollisionGroup = GROUPS.Vehicles
			end
		end
	end
	return true, Net.Reason.Ok
end

-- A bought item goes on the car at once: the player bought it while looking at it on that car.
function VehicleService.buyCosmetic(actor: Actor, carId: string, slot: string, id: string): (boolean, string)
	local row = cosmeticRow(slot, id)
	if not row then
		return false, Net.Reason.NotFound
	end
	if VehicleService.ownsCosmetic(actor, slot, id) or not VehicleService.owns(actor, carId) then
		return false, Net.Reason.NotAllowed
	end
	if not nearService(actor, TUNE_BAY, Balance.TuneShopRangeStuds) then
		return false, Net.Reason.TooFar
	end
	if not EconomyService.spend(actor, "Gems", row.GemPrice, EconomyService.Kind.Shop, `{string.lower(slot)}_{id}`) then
		return false, Net.Reason.CannotAfford
	end
	StateService.set(actor, { "Cosmetics", TUNE_SLOTS[slot].Owned, id }, true)
	notify(actor, "Vehicle.CosmeticBought", { item = row.Name })
	return VehicleService.tune(actor, carId, slot, id)
end

function VehicleService.reset(actor: Actor): (boolean, any)
	local car = cars[actor.UserId]
	if not car then
		return false, Net.Reason.NotFound
	end
	if car.Carried then
		return false, Net.Reason.Busy
	end
	local now = ClockService.now()
	if (resetAt[actor.UserId] or 0) > now then
		return false, Net.Reason.Busy
	end
	resetAt[actor.UserId] = now + SERVER.ResetCooldownSeconds
	if not recover(car, car.Chassis.Position) then
		return false, Net.Reason.NotFound
	end
	notify(actor, "Vehicle.Returned")
	return true, Net.Reason.Ok
end

local function groupCharacter(player: Player, character: Model)
	local hooks = characterHooks[player.UserId]
	if hooks and hooks[2] then
		hooks[2]:Disconnect()
	end
	for _, part in character:GetDescendants() do
		if part:IsA("BasePart") then
			part.CollisionGroup = GROUPS.Characters
		end
	end
	local added = character.DescendantAdded:Connect(function(part: Instance)
		if part:IsA("BasePart") then
			part.CollisionGroup = GROUPS.Characters
		end
	end)
	if hooks then
		hooks[2] = added
	end
end

local function hookPlayer(player: Player)
	characterHooks[player.UserId] = {
		player.CharacterAdded:Connect(function(character: Model)
			groupCharacter(player, character)
		end),
	}
	if player.Character then
		groupCharacter(player, player.Character)
	end
end

local function unhookPlayer(player: Player)
	for _, hook in characterHooks[player.UserId] or {} do
		hook:Disconnect()
	end
	characterHooks[player.UserId] = nil
	friendsOf[player.UserId] = nil
	for _, car in cars do
		car.Invited[player] = nil
	end
end

local function setupGroups()
	for _, name in { GROUPS.Vehicles, GROUPS.Characters, GROUPS.Barriers } do
		if not PhysicsService:IsCollisionGroupRegistered(name) then
			PhysicsService:RegisterCollisionGroup(name)
		end
	end
	PhysicsService:CollisionGroupSetCollidable(GROUPS.Vehicles, GROUPS.Vehicles, false)
	PhysicsService:CollisionGroupSetCollidable(GROUPS.Vehicles, GROUPS.Characters, false)
	PhysicsService:CollisionGroupSetCollidable(GROUPS.Barriers, DEFAULT_GROUP, false)
	PhysicsService:CollisionGroupSetCollidable(GROUPS.Barriers, GROUPS.Characters, false)
	PhysicsService:CollisionGroupSetCollidable(GROUPS.Barriers, GROUPS.Barriers, false)
	PhysicsService:CollisionGroupSetCollidable(GROUPS.Barriers, GROUPS.Vehicles, true)
	local count = 0
	for _, part in CollectionService:GetTagged(BLOCKER_TAG) do
		if part:IsA("BasePart") then
			part.CollisionGroup = GROUPS.Barriers
			part.CanCollide = true
			count += 1
		end
	end
	Log.info(TAG, "%d habitat barriers stop cars", count)

	local canopy = World.Canopy
	if not PhysicsService:IsCollisionGroupRegistered(canopy.Group) then
		PhysicsService:RegisterCollisionGroup(canopy.Group)
	end
	for _, other in { canopy.Group, GROUPS.Vehicles, GROUPS.Characters, GROUPS.Barriers } do
		PhysicsService:CollisionGroupSetCollidable(canopy.Group, other, false)
	end
	local function block(instance: Instance)
		if instance:IsA("BasePart") then
			instance.CollisionGroup = canopy.Group
			instance.CanCollide = true
		end
	end
	local crowns = CollectionService:GetTagged(canopy.Tag)
	for _, instance in crowns do
		block(instance)
	end
	CollectionService:GetInstanceAddedSignal(canopy.Tag):Connect(block)
	Log.info(TAG, "%d tree crowns stop the camera", #crowns)
end

local function describe(car: Car): { [string]: any }
	local chassis = car.Chassis
	local position = chassis.Position
	local velocity = chassis.AssemblyLinearVelocity
	local look = chassis.CFrame.LookVector
	local owner = if chassis.Anchored then nil else chassis:GetNetworkOwner()
	local riders = {}
	for seat, rider in car.Riders do
		riders[seat.Name] = rider.Name
	end
	return {
		Riders = riders,
		Seats = #car.Passengers,
		Id = car.Id,
		Name = car.Model.Name,
		Position = { position.X, position.Y, position.Z },
		Look = { look.X, look.Y, look.Z },
		Up = chassis.CFrame.UpVector.Y,
		Speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude,
		Anchored = chassis.Anchored,
		Driver = if car.Driver then car.Driver.Name else nil,
		Owner = if owner then owner.Name else "server",
		Violations = car.Violations,
		Trunk = EggService.trunkCount(car.Actor),
		TrunkCapacity = VehicleService.trunkCapacity(car.Actor),
	}
end

local function registerCommands()
	AdminService.register("carState", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		local car = cars[actor.UserId]
		return if car then describe(car) else nil
	end)
	AdminService.register("spawnCar", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		local car: Car?
		if type(arguments.Position) == "table" then
			local at = Vector3.new(table.unpack(arguments.Position))
			local yaw = math.rad(arguments.Yaw or 0)
			local ground = groundAt(at.X, at.Z, at.Y + SERVER.ValetProbeStuds) or at
			car = VehicleService.spawn(actor, ground, Vector3.new(-math.sin(yaw), 0, -math.cos(yaw)), arguments.Vehicle)
		else
			car = VehicleService.spawnHome(actor)
		end
		return if car then describe(car) else nil
	end)
	AdminService.register("enterCar", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		local car = cars[actor.UserId]
		local position = actor:getPosition()
		if car and position and arguments.Walk ~= false then
			local side = car.Chassis.CFrame * CFrame.new(-((car.Chassis:GetAttribute("Width") :: number) / 2 + SERVER.ExitSideStuds), SERVER.ExitLiftStuds, 0)
			local character = actor.Player and actor.Player.Character
			if character then
				AntiExploit.pivot(character, CFrame.new(side.Position))
			end
		end
		local ok, reason = VehicleService.enter(actor)
		return { Ok = ok, Reason = reason }
	end)
	AdminService.register("rideCar", function(arguments, caller)
		local ok, reason = VehicleService.ride(AdminService.target(arguments, caller), arguments.Owner)
		return { Ok = ok, Reason = reason }
	end)
	AdminService.register("exitCar", function(arguments, caller)
		local ok, reason = VehicleService.exit(AdminService.target(arguments, caller))
		return { Ok = ok, Reason = reason }
	end)
	AdminService.register("valet", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		if arguments.Flag then
			StateService.set(actor, VALET_PATH, nil)
		end
		local ok, result = VehicleService.valet(actor)
		return { Ok = ok, Result = result }
	end)
	AdminService.register("resetCar", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		resetAt[actor.UserId] = nil
		local ok, result = VehicleService.reset(actor)
		return { Ok = ok, Result = result }
	end)
	AdminService.register("parkCar", function(arguments, caller)
		local car = cars[AdminService.target(arguments, caller).UserId]
		if car and not car.Driver then
			park(car)
		end
		return if car then describe(car) else nil
	end)
	AdminService.register("grantCar", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		local granted = {}
		for id, row in Vehicles.ById do
			if id == arguments.Vehicle or row.Source == arguments.Source or arguments.Source == "all" then
				if VehicleService.grant(actor, id) then
					table.insert(granted, id)
				end
			end
		end
		table.sort(granted)
		return granted
	end)
	AdminService.register("setUnlocked", function(arguments, caller)
		assert(Districts.ById[arguments.District], "District must be a district id")
		local actor = AdminService.target(arguments, caller)
		StateService.set(actor, { "UnlockedDistricts", arguments.District }, if arguments.On then true else nil)
		return (actor.Data :: Types.PlayerData).UnlockedDistricts
	end)
	AdminService.register("checkGates", function(arguments, caller)
		return VehicleService.checkGates(AdminService.target(arguments, caller))
	end)
	AdminService.register("despawnCar", function(arguments, caller)
		VehicleService.despawn(AdminService.target(arguments, caller))
		return true
	end)
	if not RunService:IsStudio() then
		return
	end
	AdminService.register("rideFriendsOnly", function(arguments)
		Balance.RideFriendsOnly = arguments.On ~= false
		return Balance.RideFriendsOnly
	end)
	-- Rank comes with Phase 13; until then the gate tests set it here, and a Rank up opens gates through checkGates as this does.
	AdminService.register("setRank", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		assert(type(arguments.Rank) == "number" and arguments.Rank >= 0, "Rank must be a number from 0")
		StateService.set(actor, { "Rank" }, math.floor(arguments.Rank))
		return VehicleService.checkGates(actor)
	end)
	local Telemetry = require(script.Parent.Parent.Tests.VehicleTelemetry)
	local results: { any } = {}
	local running = false
	AdminService.register("carTelemetry", function(arguments)
		if running then
			error("telemetry is already running", 0)
		end
		local ids: { string } = {}
		if type(arguments.Vehicle) == "string" then
			ids = { arguments.Vehicle }
		else
			for _, order in { Vehicles.CashOrder, Vehicles.RoleOrder, Vehicles.PremiumOrder } do
				table.move(order, 1, #order, #ids + 1, ids)
			end
		end
		local names = if type(arguments.Test) == "string" then { arguments.Test } else Telemetry.Tests
		running = true
		table.clear(results)
		local function all()
			for _, id in ids do
				for _, name in names do
					table.insert(results, Telemetry.run(id, name))
				end
			end
			Telemetry.clear()
			running = false
		end
		if arguments.Async then
			task.spawn(all)
			return { Started = #ids * #names }
		end
		all()
		return results
	end)
	AdminService.register("telemetryResults", function()
		return { Running = running, Results = results }
	end)
	-- A server owned car drives the given points in the world; Watch names a model whose parts it must not touch.
	AdminService.register("driveRoute", function(arguments)
		assert(type(arguments.Vehicle) == "string" and Vehicles.ById[arguments.Vehicle], "Vehicle must be a car id")
		assert(type(arguments.Points) == "table" and #arguments.Points >= 2, "Points must list two or more points")
		assert(type(arguments.Speed) == "number" and arguments.Speed > 0, "Speed must be above zero")
		local points: { Vector3 } = {}
		for _, point in arguments.Points do
			table.insert(points, Vector3.new(point[1], point[2], point[3]))
		end
		local watch = if type(arguments.Watch) == "string" then workspace:FindFirstChild(arguments.Watch, true) else nil
		local report = Telemetry.drive(arguments.Vehicle, points, arguments.Speed, watch, workspace)
		return {
			Done = report.Done,
			Seconds = report.Seconds,
			Deviation = report.Deviation,
			MaxStep = report.MaxStep,
			StepAt = report.StepAt and { report.StepAt.X, report.StepAt.Y, report.StepAt.Z },
			MinUp = report.MinUp,
			Touched = report.Touched,
			Final = { report.Final.X, report.Final.Y, report.Final.Z },
			Watched = watch and watch:GetFullName(),
		}
	end)
end

function VehicleService.init()
	registerCommands()
end

function VehicleService.start()
	setupGroups()
	runtimeFolder()
	Log.info(TAG, "Workspace.AuthorityMode is %s", tostring((workspace :: any).AuthorityMode))
	for _, player in Players:GetPlayers() do
		hookPlayer(player)
	end
	table.insert(connections, Players.PlayerAdded:Connect(hookPlayer))
	table.insert(connections, Players.PlayerRemoving:Connect(unhookPlayer))
	table.insert(connections, ActorService.Removing:Connect(function(actor: Actor)
		VehicleService.despawn(actor)
		resetAt[actor.UserId] = nil
	end))
	ZoneService.setMover(moveTurnedBack)
	for _, signal in { VehicleService.Bought, VehicleService.Granted } do
		table.insert(connections, (signal :: any):Connect(function(actor: Actor)
			VehicleService.checkGates(actor)
		end))
	end
	table.insert(connections, ActorService.Added:Connect(function(actor: Actor)
		VehicleService.checkGates(actor)
	end))
	for _, actor in ActorService.all() do
		VehicleService.checkGates(actor)
	end
	table.insert(connections, EggService.Delivered:Connect(function(actor: Actor)
		if StateService.get(actor, { "Session", "TrunkFullSaid" }) then
			StateService.set(actor, { "Session", "TrunkFullSaid" }, nil)
		end
	end))

	Net.on("EnterCar", function(player: Player)
		local actor = ActorService.get(player)
		if not actor then
			return false, Net.Reason.NotReady
		end
		return VehicleService.enter(actor)
	end)
	Net.on("RideCar", function(player: Player, ownerId: number)
		local actor = ActorService.get(player)
		if not actor then
			return false, Net.Reason.NotReady
		end
		return VehicleService.ride(actor, ownerId)
	end)
	Net.on("ExitCar", function(player: Player)
		local actor = ActorService.get(player)
		if not actor then
			return false, Net.Reason.NotReady
		end
		return VehicleService.exit(actor)
	end)
	Net.on("Valet", function(player: Player)
		local actor = ActorService.get(player)
		if not actor then
			return false, Net.Reason.NotReady
		end
		return VehicleService.valet(actor)
	end)
	Net.on("ResetCar", function(player: Player)
		local actor = ActorService.get(player)
		if not actor then
			return false, Net.Reason.NotReady
		end
		return VehicleService.reset(actor)
	end)
	Net.on("BuyCar", function(player: Player, id: string)
		local actor = ActorService.get(player)
		if not actor or not actor.Data then
			return false, Net.Reason.NotReady
		end
		return VehicleService.buy(actor, id)
	end)
	Net.on("SetActiveCar", function(player: Player, id: string)
		local actor = ActorService.get(player)
		if not actor or not actor.Data then
			return false, Net.Reason.NotReady
		end
		return VehicleService.setActive(actor, id)
	end)
	Net.on("TuneCar", function(player: Player, carId: string, slot: string, value: string)
		local actor = ActorService.get(player)
		if not actor or not actor.Data then
			return false, Net.Reason.NotReady
		end
		return VehicleService.tune(actor, carId, slot, value)
	end)
	Net.on("BuyCosmetic", function(player: Player, carId: string, slot: string, id: string)
		local actor = ActorService.get(player)
		if not actor or not actor.Data then
			return false, Net.Reason.NotReady
		end
		return VehicleService.buyCosmetic(actor, carId, slot, id)
	end)
	Net.on("CarBoost", function(player: Player, on: boolean)
		local actor = ActorService.get(player)
		if actor then
			VehicleService.boost(actor, on)
		end
	end)
	Net.on("CarHorn", function(player: Player)
		local actor = ActorService.get(player)
		if actor then
			VehicleService.honk(actor)
		end
	end)

	table.insert(connections, RunService.PreSimulation:Connect(simulate))
	table.insert(connections, RunService.Heartbeat:Connect(heartbeat))
end

function VehicleService.stop()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	for _, player in Players:GetPlayers() do
		unhookPlayer(player)
	end
end

return VehicleService

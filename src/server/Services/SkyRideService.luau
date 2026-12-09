--!strict
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Log = require(Shared.Log)
local Net = require(Shared.Net)
local Signal = require(Shared.Signal)
local SkyRail = require(Shared.SkyRail)
local Types = require(Shared.Types)
local Balance = require(Shared.Config.Balance) :: any
local Physics = require(Shared.Config.VehiclePhysics) :: any
local World = require(Shared.Config.World) :: any
local ActorService = require(script.Parent.ActorService)
local AdminService = require(script.Parent.AdminService)
local AntiExploit = require(script.Parent.AntiExploit)
local VehicleService = require(script.Parent.VehicleService)
local ZoneService = require(script.Parent.ZoneService)

local SkyRideService = {}

type Actor = Types.Actor
type Ride = {
	Actor: Actor,
	Kind: string,
	Rail: SkyRail.Rail,
	StartedAt: number,
	Car: Model?,
	Character: Model?,
	Root: BasePart?,
	Lift: number,
	Riders: { Player },
}

local TAG = "SkyRideService"
local RIDE = World.SkyRide
local SECONDS: number = Balance.SkyLaunchSeconds
local DISTRICT: string = RIDE.District

local rides: { [number]: Ride } = {}
local lastAt: { [number]: number } = {}
local rails: { [string]: SkyRail.Rail } = {}
local touchHooks: { [Instance]: RBXScriptConnection } = {}
local connections: { RBXScriptConnection } = {}

SkyRideService.Started = Signal.new() :: Signal.Signal<Actor, string>
SkyRideService.Finished = Signal.new() :: Signal.Signal<Actor, string>
SkyRideService.Caught = Signal.new() :: Signal.Signal<Actor>

local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Exclude
groundParams.CollisionGroup = Physics.CollisionGroups.Vehicles

-- Cast from just over fromY: from high up it would meet the station's roof or the slide's arch.
local function groundAt(x: number, z: number, fromY: number): Vector3?
	local root = workspace:FindFirstChild(World.Runtime.Root)
	groundParams.FilterDescendantsInstances = if root then { root } else {}
	local hit = workspace:Raycast(Vector3.new(x, fromY + RIDE.SetDownLiftStuds, z), Vector3.new(0, -RIDE.ProbeStuds, 0), groundParams)
	return if hit then hit.Position else nil
end

-- Bearings as the map gives them: 0 is north (-z), 90 is east (+x).
local function bearing(deg: number): Vector3
	local angle = math.rad(deg)
	return Vector3.new(math.sin(angle), 0, -math.cos(angle))
end

local function railOf(kind: string): SkyRail.Rail
	local rail = rails[kind]
	if not rail then
		rail = SkyRail.ride(World, kind)
		rails[kind] = rail
	end
	return rail
end

local function tagged(tag: string): BasePart?
	for _, part in CollectionService:GetTagged(tag) do
		if part:IsA("BasePart") then
			return part
		end
	end
	return nil
end

local function stationRow(): any
	for _, row in World.Stations do
		if row.Zone == DISTRICT then
			return row
		end
	end
	return nil
end

-- Where a ride, or a fall from the clouds, sets its riders down: ground and the way they face.
local function destination(kind: string): (Vector3?, Vector3?)
	if kind == "launch" then
		local arrival = tagged(RIDE.ArrivalTag)
		if not arrival then
			return nil, nil
		end
		local _, heading = SkyRail.at(railOf("launch"), 1)
		local flat = Vector3.new(heading.X, 0, heading.Z)
		local at = arrival.Position
		return groundAt(at.X, at.Z, at.Y) or at, if flat.Magnitude > 1e-3 then flat.Unit else Vector3.xAxis
	elseif kind == "slide" then
		local back = World.SkyReturn
		local foot = railOf("slide").Samples[#railOf("slide").Samples]
		return groundAt(back.Position[1], back.Position[2], foot.Y), bearing(back.FacingDeg)
	end
	local row = stationRow()
	if not row then
		return nil, nil
	end
	local y = row.Y or World.GroundY
	local facing = World.StationBuild.Rows[DISTRICT] and World.StationBuild.Rows[DISTRICT].FacingDeg or 0
	return groundAt(row.Position[1], row.Position[2], y), bearing(facing)
end

local function stream(player: Player, at: Vector3)
	task.spawn(function()
		local ok, why = pcall(function()
			player:RequestStreamAroundAsync(at)
		end)
		if not ok then
			Log.warn(TAG, "Stream around failed: %s", tostring(why))
		end
	end)
end

local function footLift(character: Model): number
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or not root:IsA("BasePart") then
		return RIDE.FootLiftStuds
	end
	return humanoid.HipHeight + root.Size.Y / 2 + RIDE.FootLiftStuds
end

local function mark(player: Player, kind: string?, startedAt: number?)
	local character = player.Character
	if character then
		character:SetAttribute(RIDE.RideAttribute, kind)
		character:SetAttribute(RIDE.StartAttribute, startedAt)
	end
end

local function setDownOnFoot(character: Model, ground: Vector3, facing: Vector3)
	local at = ground + Vector3.yAxis * (footLift(character) + RIDE.SetDownLiftStuds)
	AntiExploit.pivot(character, CFrame.lookAt(at, at + facing))
	local root = character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		root.AssemblyLinearVelocity = Vector3.zero
	end
end

local function finish(ride: Ride)
	local actor = ride.Actor
	rides[actor.UserId] = nil
	lastAt[actor.UserId] = os.clock()
	local ground, facing = destination(ride.Kind)
	if ride.Car then
		if ground and facing then
			VehicleService.setDown(actor, ground, facing)
		end
	elseif ride.Character and ride.Root then
		ride.Root.Anchored = false
		if ground and facing and ride.Character.Parent then
			setDownOnFoot(ride.Character, ground, facing)
		end
	end
	local now = workspace:GetServerTimeNow()
	for _, rider in ride.Riders do
		mark(rider, nil, nil)
		local character = rider.Character
		if character then
			character:SetAttribute(World.Runtime.ArrivedAttribute, now)
		end
		lastAt[rider.UserId] = os.clock()
	end
	SkyRideService.Finished:Fire(actor, ride.Kind)
end

local function cooling(userId: number): boolean
	return os.clock() - (lastAt[userId] or -math.huge) < RIDE.CooldownSeconds
end

-- The players in the car this actor drives, other than the driver.
local function passengersOf(actor: Actor): { Player }
	local list: { Player } = {}
	local own = VehicleService.carOf(actor)
	if not own then
		return list
	end
	for _, other in Players:GetPlayers() do
		local riding = VehicleService.ridingIn(other)
		if riding and riding.Model == own.Model then
			table.insert(list, other)
		end
	end
	return list
end

function SkyRideService.begin(actor: Actor, kind: string): boolean
	local player = actor.Player
	if not player or rides[actor.UserId] or cooling(actor.UserId) then
		return false
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not character or not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
		return false
	end
	local riders = { player }
	local ride: Ride = {
		Actor = actor,
		Kind = kind,
		Rail = railOf(kind),
		StartedAt = workspace:GetServerTimeNow(),
		Car = nil,
		Character = nil,
		Root = nil,
		Lift = 0,
		Riders = riders,
	}
	if humanoid.SeatPart then
		if not VehicleService.isDriving(actor) then
			return false
		end
		for _, passenger in passengersOf(actor) do
			local other = ActorService.get(passenger)
			if kind == "launch" and other and other.Data and not ZoneService.canEnter(other, DISTRICT) then
				ZoneService.turnBack(other, DISTRICT)
			else
				table.insert(riders, passenger)
			end
		end
		ride.Car = VehicleService.carry(actor)
		if not ride.Car then
			return false
		end
	else
		root.Anchored = true
		ride.Character = character
		ride.Root = root
		ride.Lift = footLift(character)
	end
	rides[actor.UserId] = ride
	local ground = destination(kind)
	for _, rider in riders do
		mark(rider, kind, ride.StartedAt)
		lastAt[rider.UserId] = os.clock()
		if ground then
			stream(rider, ground)
		end
	end
	SkyRideService.Started:Fire(actor, kind)
	return true
end

function SkyRideService.isRiding(player: Player): boolean
	local character = player.Character
	return character ~= nil and character:GetAttribute(RIDE.RideAttribute) ~= nil
end

local function step()
	local now = workspace:GetServerTimeNow()
	for _, ride in rides do
		local elapsed = now - ride.StartedAt
		if ride.Car then
			if not ride.Car.Parent then
				rides[ride.Actor.UserId] = nil
				continue
			end
			VehicleService.carryFrame(ride.Actor, SkyRail.frame(World, ride.Rail, elapsed, SECONDS, 0))
		elseif ride.Character then
			if not ride.Character.Parent then
				rides[ride.Actor.UserId] = nil
				continue
			end
			AntiExploit.pivot(ride.Character, SkyRail.frame(World, ride.Rail, elapsed, SECONDS, ride.Lift, true))
		end
		if elapsed >= SECONDS then
			finish(ride)
		end
	end
end

-- The player a touching part belongs to, and whether it was their car that touched.
local function ownerOf(hit: BasePart): (Actor?, boolean)
	local node: Instance? = hit
	while node and node ~= workspace do
		if node:IsA("Model") then
			local player = Players:GetPlayerFromCharacter(node)
			if player then
				return ActorService.get(player), false
			end
			local ownerId = node:GetAttribute("OwnerId")
			if type(ownerId) == "number" then
				local owner = Players:GetPlayerByUserId(ownerId)
				return if owner then ActorService.get(owner) else nil, true
			end
		end
		node = node.Parent
	end
	return nil, false
end

local function onLaunch(hit: BasePart)
	local actor = ownerOf(hit)
	if not actor or not actor.Player or not actor.Data or rides[actor.UserId] or cooling(actor.UserId) then
		return
	end
	local character = actor.Player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.SeatPart and not VehicleService.isDriving(actor) then
		return
	end
	if not ZoneService.canEnter(actor, DISTRICT) then
		lastAt[actor.UserId] = os.clock()
		ZoneService.turnBack(actor, DISTRICT)
		return
	end
	SkyRideService.begin(actor, "launch")
end

local function onSlide(hit: BasePart)
	local actor = ownerOf(hit)
	if not actor or not actor.Player or rides[actor.UserId] or cooling(actor.UserId) then
		return
	end
	local character = actor.Player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.SeatPart and not VehicleService.isDriving(actor) then
		return
	end
	SkyRideService.begin(actor, "slide")
end

function SkyRideService.catch(actor: Actor, byCar: boolean): boolean
	local player = actor.Player
	if not player or rides[actor.UserId] or cooling(actor.UserId) then
		return false
	end
	local ground, facing = destination("net")
	if not ground or not facing then
		return false
	end
	if byCar and not VehicleService.isDriving(actor) then
		lastAt[actor.UserId] = os.clock()
		return VehicleService.spawnHome(actor) ~= nil
	end
	local riding = VehicleService.ridingIn(player)
	if riding and riding.Driver then
		return false
	end
	lastAt[actor.UserId] = os.clock()
	local moved = false
	if VehicleService.isDriving(actor) then
		for _, passenger in passengersOf(actor) do
			lastAt[passenger.UserId] = os.clock()
		end
		moved = VehicleService.setDown(actor, ground, facing)
	elseif player.Character then
		if riding then
			VehicleService.exit(actor)
		end
		setDownOnFoot(player.Character, ground, facing)
		moved = true
	end
	if moved then
		stream(player, ground)
		local row = stationRow()
		Net.fire("Notice", player, "Gate.SkyCaught", { station = if row then row.Name else "" })
		if player.Character then
			player.Character:SetAttribute(World.Runtime.ArrivedAttribute, workspace:GetServerTimeNow())
		end
		SkyRideService.Caught:Fire(actor)
	end
	return moved
end

local function onNet(hit: BasePart)
	local actor, byCar = ownerOf(hit)
	if actor then
		SkyRideService.catch(actor, byCar)
	end
end

local HANDLERS: { [string]: (BasePart) -> () } = {
	[RIDE.LaunchTag] = onLaunch,
	[RIDE.SlideTag] = onSlide,
	[RIDE.NetTag] = onNet,
}

local function hook(handler: (BasePart) -> ()): (Instance) -> ()
	return function(part: Instance)
		if part:IsA("BasePart") and not touchHooks[part] then
			touchHooks[part] = part.Touched:Connect(handler)
		end
	end
end

local function unhook(part: Instance)
	local connection = touchHooks[part]
	if connection then
		connection:Disconnect()
		touchHooks[part] = nil
	end
end

-- Cloud Garden's zone is in the sky, so a locked player is set back on the runway in front of its gate, out of the cradle.
local function gateSpot()
	for _, gate in World.Gates do
		if gate.District == DISTRICT then
			local into = bearing(gate.FacingDeg)
			local at = Vector3.new(gate.Position[1], World.GroundY, gate.Position[2]) - into * World.GateBuild.ReturnStuds
			local ground = groundAt(at.X, at.Z, at.Y)
			if ground then
				ZoneService.setGateSpot(DISTRICT, ground, -into)
			else
				Log.warn(TAG, "No ground in front of the %s gate", DISTRICT)
			end
		end
	end
end

local function registerCommands()
	AdminService.register("skyRide", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		return SkyRideService.begin(actor, if arguments.Kind == "slide" then "slide" else "launch")
	end)
	AdminService.register("skyCatch", function(arguments, caller)
		return SkyRideService.catch(AdminService.target(arguments, caller), false)
	end)
	AdminService.register("skyState", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		local ride = rides[actor.UserId]
		local rail = railOf("launch")
		return {
			Riding = ride ~= nil,
			Kind = ride and ride.Kind,
			Elapsed = ride and (workspace:GetServerTimeNow() - ride.StartedAt),
			Length = rail.Length,
			Seconds = SECONDS,
		}
	end)
end

function SkyRideService.init()
	registerCommands()
end

function SkyRideService.start()
	gateSpot()
	for tag, handler in HANDLERS do
		local attach = hook(handler)
		for _, part in CollectionService:GetTagged(tag) do
			attach(part)
		end
		table.insert(connections, CollectionService:GetInstanceAddedSignal(tag):Connect(attach))
		table.insert(connections, CollectionService:GetInstanceRemovedSignal(tag):Connect(unhook))
	end
	table.insert(connections, ActorService.Removing:Connect(function(actor: Actor)
		local ride = rides[actor.UserId]
		if ride then
			rides[actor.UserId] = nil
			for _, rider in ride.Riders do
				mark(rider, nil, nil)
			end
		end
		lastAt[actor.UserId] = nil
	end))
	table.insert(connections, RunService.Heartbeat:Connect(step))
end

function SkyRideService.stop()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	for part in touchHooks do
		unhook(part)
	end
end

return SkyRideService

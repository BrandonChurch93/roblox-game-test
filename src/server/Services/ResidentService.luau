--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Formulas = require(Shared.Formulas)
local LockCycle = require(Shared.LockCycle)
local Log = require(Shared.Log)
local Net = require(Shared.Net)
local PlotFrame = require(Shared.PlotFrame)
local Signal = require(Shared.Signal)
local Types = require(Shared.Types)
local Zones = require(Shared.Zones)
local Districts = require(Shared.Config.Districts) :: any
local Eggs = require(Shared.Config.Eggs) :: any
local Pets = require(Shared.Config.Pets) :: any
local Rarities = require(Shared.Config.Rarities) :: any
local Showcase = require(Shared.Config.Showcase) :: any
local World = require(Shared.Config.World) :: any
local ActorService = require(script.Parent.ActorService)
local AdminService = require(script.Parent.AdminService)
local ClockService = require(script.Parent.ClockService)
local PlotService = require(script.Parent.PlotService)
local StateService = require(script.Parent.StateService)
local VehicleService = require(script.Parent.VehicleService)

local ResidentService = {}

type Actor = Types.Actor
export type Pet = { Uid: string, Id: string, Finish: string, Size: string, Auras: { string } }
export type State = "porch" | "walk" | "water" | "wave" | "honk" | "chase" | "catch" | "return" | "rush"
type Resident = {
	Plot: number,
	Name: string,
	Tier: number,
	Order: number,
	Stands: number,
	Pets: { [number]: Pet | false },
	Respawn: { [number]: number },
	Away: { [number]: boolean },
	Gate: LockCycle.Cycle,
	Visits: { [number]: number },
	Waved: { [number]: number },
	Position: Vector3,
	Facing: number,
	State: State,
	Target: number?,
	Goal: Vector3?,
	Until: number,
	ChaseSpeed: number,
	Root: BasePart,
	Pose: State?,
	PoseSeconds: number?,
}

local TAG = "ResidentService"
local ROOT_TAG = "Resident"
local WORLD_PATH = "Residents"
local RULES = Showcase.Rules
local LIFE = Showcase.Life
local TICK_SECONDS: number = 1 / Showcase.Play.TickHz
local ROOT_SIZE = Vector3.new(2, 1, 2)
local NORMAL_FINISH = "Normal"
local REGULAR_SIZE = "Regular"

local residents: { [number]: Resident } = {}
local connections: { RBXScriptConnection } = {}
local rng = Random.new()
local elapsed = 0
local uidCounter = 0
local groundFilter = RaycastParams.new()
groundFilter.FilterType = Enum.RaycastFilterType.Include

ResidentService.Caught = Signal.new() :: Signal.Signal<Actor, number>
ResidentService.GateChanged = Signal.new() :: Signal.Signal<number, boolean>
ResidentService.MovedOut = Signal.new() :: Signal.Signal<number>

local function flat(vector: Vector3): Vector3
	return Vector3.new(vector.X, 0, vector.Z)
end

local function runtimeFolder(): Instance
	local root = workspace:FindFirstChild(World.Runtime.Root)
	if not root then
		root = Instance.new("Folder")
		root.Name = World.Runtime.Root
		root.Parent = workspace
	end
	local folder = (root :: Instance):FindFirstChild("Residents")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Residents"
		folder.Parent = root
	end
	return folder :: Instance
end

local function groundAt(position: Vector3, rise: number): Vector3
	local hit = workspace:Raycast(position + Vector3.new(0, rise, 0), Vector3.new(0, -LIFE.ProbeStuds, 0), groundFilter)
	if hit then
		return Vector3.new(position.X, hit.Position.Y, position.Z)
	end
	return position
end

local function spot(plot: number, point: { number }): Vector3
	return groundAt(PlotFrame.point(World.Plots[plot], World.GroundY, point[1], point[2]), LIFE.SpotRiseStuds)
end

-- Rolled from the district's day egg with every row above the resident cap left out, weights as the egg gives them.
function ResidentService.rollPet(order: number, random: Random?): string
	local district = Districts.ById[Districts.Order[order]]
	local egg = Eggs.ById[district.Eggs.Day]
	local cap = Rarities.ById[RULES.ResidentMaxRarity].Order
	local rows = {}
	local total = 0
	for _, row in egg.Odds do
		local pet = Pets.ById[row.Pet]
		if pet and Rarities.ById[pet.Rarity].Order <= cap then
			table.insert(rows, row)
			total += row.Percent
		end
	end
	local roll = (random or rng):NextNumber(0, total)
	for _, row in rows do
		roll -= row.Percent
		if roll <= 0 then
			return row.Pet
		end
	end
	return rows[#rows].Pet
end

local function newPet(resident: Resident): Pet
	uidCounter += 1
	return {
		Uid = `r{resident.Plot}_{uidCounter}`,
		Id = ResidentService.rollPet(resident.Order),
		Finish = NORMAL_FINISH,
		Size = REGULAR_SIZE,
		Auras = {},
	}
end

local function publish(resident: Resident)
	local slots: { [string]: any } = {}
	for index = 1, resident.Stands do
		local pet = resident.Pets[index]
		if pet and not resident.Away[index] then
			slots[`showcase_{index}`] = {
				Uid = pet.Uid,
				Id = pet.Id,
				Finish = pet.Finish,
				Size = pet.Size,
				Auras = table.clone(pet.Auras),
				Income = Formulas.petIncome(pet.Id, resident.Order, pet.Finish, pet.Size, pet.Auras, true),
			}
		end
	end
	StateService.setWorld({ WORLD_PATH, tostring(resident.Plot) }, {
		Name = resident.Name,
		Tier = resident.Tier,
		Slots = slots,
		Gate = { Open = resident.Gate.Open, Until = if LockCycle.held(resident.Gate) then nil else resident.Gate.Until },
	})
end

local function setState(resident: Resident, state: State)
	if resident.State ~= state then
		resident.State = state
		resident.Root:SetAttribute("State", state)
	end
end

local function face(resident: Resident, point: Vector3)
	local offset = flat(point - resident.Position)
	if offset.Magnitude > 1e-3 then
		resident.Facing = math.atan2(-offset.X, -offset.Z)
	end
end

local function faceStreet(resident: Resident)
	local plot = World.Plots[resident.Plot]
	local look = PlotFrame.cframe(plot, 0).LookVector
	resident.Facing = math.atan2(look.X, look.Z)
end

local function moveToward(resident: Resident, goal: Vector3, speed: number, dt: number): boolean
	local offset = flat(goal - resident.Position)
	local distance = offset.Magnitude
	if distance < 1e-3 then
		return true
	end
	local stepLength = math.min(distance, speed * dt)
	local direction = offset / distance
	-- A walk only climbs a step: probing from far above landed a resident on the entrance canopy and then the roof (p10_resident_t9_e).
	resident.Position = groundAt(resident.Position + direction * stepLength, LIFE.StepStuds)
	resident.Facing = math.atan2(-direction.X, -direction.Z)
	return distance - stepLength <= LIFE.ArriveStuds
end

function ResidentService.inCarryZone(position: Vector3): boolean
	local zone = Zones.at(World.Zones, position.X, position.Y, position.Z)
	return zone ~= nil and table.find(Showcase.Play.CarryZones, zone) ~= nil
end

local function nearestPlayer(resident: Resident, range: number): Actor?
	local best: Actor? = nil
	local bestDistance = range
	for _, actor in ActorService.all() do
		local position = actor:getPosition()
		if position and not actor.Simulated then
			local distance = flat(position - resident.Position).Magnitude
			if distance <= bestDistance then
				best, bestDistance = actor, distance
			end
		end
	end
	return best
end

local function porch(resident: Resident): Vector3
	return spot(resident.Plot, LIFE.PorchSpot)
end

local function pause(): number
	return rng:NextNumber(LIFE.PauseSeconds[1], LIFE.PauseSeconds[2])
end

local function idleStep(resident: Resident, now: number, dt: number)
	local state = resident.State
	if state == "rush" then
		local goal = resident.Goal or porch(resident)
		if moveToward(resident, goal, LIFE.WalkSpeed * LIFE.ReturnSpeedFactor, dt) then
			faceStreet(resident)
			setState(resident, resident.Pose or "wave")
			resident.Until = now + (resident.PoseSeconds or LIFE.WaveSeconds)
		end
		return
	end
	if state == "wave" or state == "honk" or state == "catch" then
		if now < resident.Until then
			return
		end
		setState(resident, "return")
		resident.Goal = porch(resident)
		state = "return"
	end
	if state == "porch" or state == "water" then
		local visitor = nearestPlayer(resident, LIFE.WaveRangeStuds)
		if visitor and (resident.Waved[visitor.UserId] or 0) <= now then
			resident.Waved[visitor.UserId] = now + LIFE.WaveAgainSeconds
			face(resident, (visitor:getPosition() :: Vector3))
			setState(resident, "wave")
			resident.Until = now + LIFE.WaveSeconds
			return
		end
		if now < resident.Until then
			return
		end
		if state == "porch" then
			local garden = LIFE.GardenSpots[rng:NextInteger(1, #LIFE.GardenSpots)]
			resident.Goal = spot(resident.Plot, garden)
		else
			resident.Goal = porch(resident)
		end
		setState(resident, "walk")
		return
	end
	if state == "walk" or state == "return" then
		local goal = resident.Goal or porch(resident)
		local speed = if state == "return" then LIFE.WalkSpeed * LIFE.ReturnSpeedFactor else LIFE.WalkSpeed
		if moveToward(resident, goal, speed, dt) then
			resident.Goal = nil
			local home = porch(resident)
			if flat(goal - home).Magnitude <= LIFE.ArriveStuds then
				faceStreet(resident)
				setState(resident, "porch")
			else
				setState(resident, "water")
			end
			resident.Until = now + pause()
		end
	end
end

local function chaseStep(resident: Resident, now: number, dt: number)
	local actor = resident.Target and ActorService.byUserId(resident.Target)
	local position = actor and actor:getPosition()
	if not actor or not position then
		ResidentService.stopChase(resident.Plot)
		return
	end
	local before = resident.Position
	moveToward(resident, position, resident.ChaseSpeed, dt)
	if not ResidentService.inCarryZone(resident.Position) then
		resident.Position = before
	end
	if flat(position - resident.Position).Magnitude <= LIFE.CatchStuds then
		face(resident, position)
		resident.Target = nil
		resident.Root:SetAttribute("Target", 0)
		setState(resident, "catch")
		resident.Until = now + LIFE.CelebrateSeconds
		ResidentService.Caught:Fire(actor, resident.Plot)
	end
end

local function tickGate(resident: Resident, now: number)
	if LockCycle.step(resident.Gate, now) then
		publish(resident)
		ResidentService.GateChanged:Fire(resident.Plot, resident.Gate.Open)
	end
end

local function tickPets(resident: Resident, now: number)
	local changed = false
	for index, at in resident.Respawn do
		if now >= at then
			resident.Respawn[index] = nil
			resident.Pets[index] = newPet(resident)
			changed = true
		end
	end
	if changed then
		publish(resident)
	end
end

local function sync()
	local rows = {}
	for _, resident in residents do
		local p = resident.Position
		table.insert(rows, { resident.Plot, p.X, p.Y, p.Z, resident.Facing })
	end
	local now = ClockService.now()
	for _, actor in ActorService.all() do
		local player = actor.Player
		if player and StateService.isBooted(actor) then
			Net.fire("ResidentSync", player, now, rows)
		end
	end
end

local function tick(dt: number)
	elapsed += dt
	if elapsed < TICK_SECONDS then
		return
	end
	local stepSeconds = elapsed
	elapsed = 0
	local now = ClockService.now()
	local clockNow = os.clock()
	for _, resident in residents do
		tickGate(resident, now)
		tickPets(resident, now)
		if resident.State == "chase" then
			chaseStep(resident, clockNow, stepSeconds)
		else
			idleStep(resident, clockNow, stepSeconds)
		end
		resident.Root.CFrame = CFrame.new(resident.Position) * CFrame.Angles(0, resident.Facing, 0)
	end
	if next(residents) then
		sync()
	end
end

local function standCount(plot: number): number
	local home = PlotService.homeOf(plot)
	local count = 0
	if home then
		for _, item in home:GetDescendants() do
			if item.Name == "Stand" and item:IsA("Model") then
				count += 1
			end
		end
	end
	return count
end

local function moveIn(plot: number, announce: boolean)
	if residents[plot] then
		return
	end
	local row = Showcase.Residents[(plot - 1) % #Showcase.Residents + 1]
	local home = PlotService.homeOf(plot)
	local builtTier = home and home:GetAttribute("Tier")
	local now = ClockService.now()
	local root = Instance.new("Part")
	root.Name = string.format("Resident%02d", plot)
	root.Size = ROOT_SIZE
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	root.Transparency = 1
	root.CastShadow = false
	root:SetAttribute("Plot", plot)
	root:SetAttribute("Name", row.Name)
	root:SetAttribute("State", "porch")
	root:SetAttribute("Target", 0)
	root:AddTag(ROOT_TAG)
	local resident: Resident = {
		Plot = plot,
		Name = row.Name,
		Tier = if type(builtTier) == "number" then builtTier else row.HomeTier,
		Order = row.PetDistrictOrder,
		Stands = standCount(plot),
		Pets = {},
		Respawn = {},
		Away = {},
		-- Each gate starts at its own point of the cycle so the street does not lock all at once.
		Gate = LockCycle.new(now - rng:NextNumber(0, RULES.ResidentLockOpenSeconds + RULES.ResidentLockClosedSeconds), RULES.ResidentLockOpenSeconds, RULES.ResidentLockClosedSeconds),
		Visits = {},
		Waved = {},
		Position = Vector3.zero,
		Facing = 0,
		State = "porch",
		Target = nil,
		Goal = nil,
		Until = os.clock() + pause(),
		ChaseSpeed = Districts.ById[Districts.Order[row.PetDistrictOrder]].GuardianSpeed + RULES.ResidentChaseSpeedBonus,
		Root = root,
	}
	LockCycle.step(resident.Gate, now)
	resident.Position = porch(resident)
	faceStreet(resident)
	root.CFrame = CFrame.new(resident.Position) * CFrame.Angles(0, resident.Facing, 0)
	root.Parent = runtimeFolder()
	for index = 1, resident.Stands do
		resident.Pets[index] = newPet(resident)
	end
	residents[plot] = resident
	publish(resident)
	if announce then
		Net.fireAll("MovingVan", plot, "in", row.Name)
	end
end

local function moveOut(plot: number)
	local resident = residents[plot]
	if not resident then
		return
	end
	residents[plot] = nil
	resident.Root:Destroy()
	StateService.setWorld({ WORLD_PATH, tostring(plot) }, nil)
	ResidentService.MovedOut:Fire(plot)
	Net.fireAll("MovingVan", plot, "out", resident.Name)
end

function ResidentService.at(plot: number): Resident?
	return residents[plot]
end

function ResidentService.pet(plot: number, slot: number): Pet?
	local resident = residents[plot]
	local pet = resident and resident.Pets[slot]
	if not resident or not pet or resident.Away[slot] then
		return nil
	end
	return pet
end

function ResidentService.isOpen(plot: number): boolean
	local resident = residents[plot]
	if not resident then
		return false
	end
	LockCycle.step(resident.Gate, ClockService.now())
	return resident.Gate.Open
end

-- Another service (a Sneak on a call, in Phase 11) keeps the gate open until it lets go; the cycle resumes from the release.
function ResidentService.holdGate(plot: number, key: string): boolean
	local resident = residents[plot]
	if not resident then
		return false
	end
	if LockCycle.hold(resident.Gate, key, ClockService.now()) then
		ResidentService.GateChanged:Fire(plot, true)
	end
	publish(resident)
	return true
end

function ResidentService.releaseGate(plot: number, key: string): boolean
	local resident = residents[plot]
	if not resident then
		return false
	end
	local changed = LockCycle.release(resident.Gate, key, ClockService.now())
	publish(resident)
	if changed then
		ResidentService.GateChanged:Fire(plot, resident.Gate.Open)
	end
	return true
end

function ResidentService.setAway(plot: number, slot: number, on: boolean)
	local resident = residents[plot]
	if resident then
		resident.Away[slot] = if on then true else nil
		publish(resident)
	end
end

function ResidentService.lose(plot: number, slot: number)
	local resident = residents[plot]
	if not resident then
		return
	end
	resident.Away[slot] = nil
	resident.Pets[slot] = false
	resident.Respawn[slot] = ClockService.now() + RULES.ResidentPetRespawnSeconds
	publish(resident)
end

function ResidentService.markVisit(plot: number, userId: number)
	local resident = residents[plot]
	if resident then
		resident.Visits[userId] = ClockService.now() + RULES.ResidentRevisitCooldownSeconds
	end
end

function ResidentService.revisitLeft(plot: number, userId: number): number
	local resident = residents[plot]
	local untilTime = resident and resident.Visits[userId]
	return if untilTime then math.max(untilTime - ClockService.now(), 0) else 0
end

function ResidentService.chase(plot: number, actor: Actor)
	local resident = residents[plot]
	if not resident then
		return
	end
	resident.Target = actor.UserId
	resident.Root:SetAttribute("Target", actor.UserId)
	resident.Goal = nil
	setState(resident, "chase")
end

function ResidentService.stopChase(plot: number)
	local resident = residents[plot]
	if not resident or resident.State ~= "chase" then
		return
	end
	resident.Target = nil
	resident.Root:SetAttribute("Target", 0)
	resident.Goal = porch(resident)
	setState(resident, "return")
end

-- A call sends the resident to the gate: "wave" asks for help, "catch" cheers. A chase keeps priority.
function ResidentService.summon(plot: number, pose: State, seconds: number)
	local resident = residents[plot]
	if not resident or resident.State == "chase" then
		return
	end
	resident.Goal = spot(plot, LIFE.GateCallSpot)
	resident.Pose = pose
	resident.PoseSeconds = seconds
	setState(resident, "rush")
end

function ResidentService.list(): { { [string]: any } }
	local rows = {}
	for plot, resident in residents do
		local pets = {}
		for index = 1, resident.Stands do
			local pet = resident.Pets[index]
			pets[index] = if pet then { Id = pet.Id, Away = resident.Away[index] == true } else false
		end
		table.insert(rows, {
			Plot = plot,
			Name = resident.Name,
			Tier = resident.Tier,
			State = resident.State,
			Open = resident.Gate.Open,
			Held = LockCycle.held(resident.Gate),
			SecondsLeft = LockCycle.secondsLeft(resident.Gate, ClockService.now()),
			Pets = pets,
			Position = { resident.Position.X, resident.Position.Y, resident.Position.Z },
		})
	end
	table.sort(rows, function(a, b)
		return a.Plot < b.Plot
	end)
	return rows
end

function ResidentService.init()
	AdminService.register("residents", function()
		return ResidentService.list()
	end)
	AdminService.register("residentGate", function(arguments)
		local plot = tonumber(arguments.Plot) or 0
		if arguments.Hold then
			ResidentService.holdGate(plot, tostring(arguments.Key or "bus"))
		elseif arguments.Release then
			ResidentService.releaseGate(plot, tostring(arguments.Key or "bus"))
		end
		local resident = residents[plot]
		if not resident then
			error("no resident on plot " .. tostring(plot), 0)
		end
		if type(arguments.Open) == "boolean" and not LockCycle.held(resident.Gate) then
			local now = ClockService.now()
			resident.Gate.Open = arguments.Open
			resident.Gate.Until = now + (if arguments.Open then RULES.ResidentLockOpenSeconds else RULES.ResidentLockClosedSeconds)
			publish(resident)
			ResidentService.GateChanged:Fire(plot, arguments.Open)
		end
		return { Open = resident.Gate.Open, Held = LockCycle.held(resident.Gate), SecondsLeft = LockCycle.secondsLeft(resident.Gate, ClockService.now()) }
	end)
end

function ResidentService.start()
	local ground: { Instance } = { workspace.Terrain }
	local worldFolder = workspace:FindFirstChild("World")
	if worldFolder then
		table.insert(ground, worldFolder)
	end
	local runtime = workspace:FindFirstChild(World.Runtime.Root)
	local homes = runtime and runtime:FindFirstChild(World.Runtime.Homes)
	if homes then
		table.insert(ground, homes)
	end
	groundFilter.FilterDescendantsInstances = ground
	for _, child in runtimeFolder():GetChildren() do
		child:Destroy()
	end
	for plot = 1, #World.Plots do
		if not PlotService.ownerOf(plot) then
			moveIn(plot, false)
		end
	end
	Log.info(TAG, "%d residents", #ResidentService.list())
	table.insert(connections, PlotService.Claimed:Connect(function(plot: number)
		moveOut(plot)
	end))
	table.insert(connections, PlotService.Freed:Connect(function(plot: number)
		moveIn(plot, true)
	end))
	table.insert(connections, VehicleService.Honked:Connect(function(_actor: Actor, at: Vector3)
		local now = os.clock()
		for _, resident in residents do
			local idle = resident.State == "porch" or resident.State == "water" or resident.State == "walk"
			if idle and flat(at - resident.Position).Magnitude <= LIFE.HonkRangeStuds then
				face(resident, at)
				setState(resident, "honk")
				resident.Until = now + LIFE.HonkSeconds
			end
		end
	end))
	table.insert(connections, RunService.Heartbeat:Connect(tick))
end

function ResidentService.stop()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
end

return ResidentService

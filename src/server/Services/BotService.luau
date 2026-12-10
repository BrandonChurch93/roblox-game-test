--!strict
local CollectionService = game:GetService("CollectionService")
local PathfindingService = game:GetService("PathfindingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Formulas = require(Shared.Formulas)
local Log = require(Shared.Log)
local TutorialFlow = require(Shared.TutorialFlow)
local Types = require(Shared.Types)
local Balance = require(Shared.Config.Balance) :: any
local Districts = require(Shared.Config.Districts) :: any
local Eggs = require(Shared.Config.Eggs) :: any
local Homes = require(Shared.Config.Homes) :: any
local JobRules = require(Shared.Config.JobRules) :: any
local Pets = require(Shared.Config.Pets) :: any
local Sprint = require(Shared.Config.Sprint) :: any
local Upgrades = require(Shared.Config.Upgrades) :: any
local VehiclePhysics = require(Shared.Config.VehiclePhysics) :: any
local World = require(Shared.Config.World) :: any
local AdminService = require(script.Parent.AdminService)
local ClockService = require(script.Parent.ClockService)
local EconomyService = require(script.Parent.EconomyService)
local EggService = require(script.Parent.EggService)
local GuardianService = require(script.Parent.GuardianService)
local HomeService = require(script.Parent.HomeService)
local JobService = require(script.Parent.JobService)
local PetService = require(script.Parent.PetService)
local PlotService = require(script.Parent.PlotService)
local RoleService = require(script.Parent.RoleService)
local SprintService = require(script.Parent.SprintService)
local UpgradeService = require(script.Parent.UpgradeService)
local VehicleService = require(script.Parent.VehicleService)
local ZoneService = require(script.Parent.ZoneService)

local BotService = {}

type Actor = Types.Actor
type Run = {
	Name: string,
	State: "running" | "done" | "failed",
	StartedAt: number,
	Marks: { [string]: number },
	Log: { string },
	Error: string?,
	Cleanup: { () -> () },
}

local TAG = "BotService"
local ARRIVE_STUDS = 3
local LEAD_STUDS = 5
local STEP_TIMEOUT_SECONDS = 4
local WALK_TIMEOUT_SECONDS = 60
local WAIT_TIMEOUT_SECONDS = 60
local MAX_TRIES = 3
local AGENT = { AgentRadius = 2, AgentHeight = 5, AgentCanJump = true, WaypointSpacing = 6 }
local NEST_TRAVEL_WEIGHT = 0.25
-- The growth bot plays like `kit/tools/sim.py`: a belt is bought at 1.5 times its price while training is needed,
-- an upgrade at 4 times, a home when every slot is full.
local GROWTH_SECONDS = 20 * 60
local GROWTH_WALK_SECONDS = 150
local GROWTH_TRAIN_SECONDS = 40
local GROWTH_BELT_MARGIN = 1.5
local GROWTH_UPGRADE_MARGIN = 4
local GROWTH_UPGRADES = { "backpack", "hatch_speed" }
local GROWTH_FAILED_TRIPS = 3
local GROWTH_SAMPLE_SECONDS = 1
local GROWTH_CAR_SECONDS = 2
local GROWTH_HATCH_WAIT_SECONDS = 30
local GROWTH_HATCH_SOON_SECONDS = 8
-- `kit/tools/sim.py` drives at 0.72 of the car's top speed on average, corners and stops included.
local CAR_AGENT = { AgentRadius = 5, AgentHeight = 6, AgentCanJump = false, WaypointSpacing = 12 }
local DRIVE_SPEED_SHARE = 0.72
local DRIVE_PARK_STUDS = 14
local DRIVE_CLEAR_STUDS = 14
local BOARD_SECONDS = 5
local ESCAPE_DIRECTIONS = 16
local ESCAPE_STUDS = 10
local ESCAPE_PROBE_STUDS = 60
local ESCAPE_CLIMB_STUDS = 8
local ESCAPE_SECONDS = 30
local ESCAPE_ARC_DEG = 15
local FLEE_STEP_STUDS = 24
local FLEE_EXTRA_SECONDS = 2
local FLEE_TURNS_DEG = { 0, 30, -30, 60, -60, 90, -90 }
local CHASE_STATES = { chase = true, windup = true, lunge = true }
local BAY_TAG = "TreadmillBay"
local SERVICE_TAG = "ServicePoint"
local GYM_DESK = "gym_desk"
-- G11.1: three deliveries in a row, one rescue of each challenge kind.
local JOB_DELIVERIES = 3
local JOB_CHALLENGES = { "tree", "fence", "roof", "boat", "skittish" }
local JOB_ARRIVE_MARGIN_STUDS = 2
local JOB_PARK_STUDS = 30
local JOB_WALK_SECONDS = 60
local JOB_PAY_WAIT_SECONDS = 10
local JOB_SETTLE_SECONDS = 1
local JOB_FINAL_STUDS = 60
local JOB_ROAD_STEP_STUDS = 10
local JOB_ROAD_SEARCH_STUDS = 200
local JOB_RESCUE_ATTEMPTS = 14
local JOB_LADDER_FOOT_STUDS = 3
local JOB_CLIMB_SECONDS = 15
local JOB_ROUTE_TRIES = 5
local JOB_ROUTE_RETRY_SECONDS = 1

local current: Run? = nil
local scripts: { [string]: (Actor, Run) -> () } = {}

local function note(run: Run, text: string)
	table.insert(run.Log, string.format("%6.2f %s", os.clock() - run.StartedAt, text))
end

local function mark(run: Run, name: string)
	run.Marks[name] = os.clock() - run.StartedAt
	note(run, "mark " .. name)
end

local function humanoidOf(actor: Actor): (Humanoid, BasePart)
	local character = actor.Player and actor.Player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not (humanoid and root and root:IsA("BasePart")) then
		error("no character", 0)
	end
	return humanoid, root
end

local function flatDistance(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

-- The next waypoint is sent while this one is still `LEAD_STUDS` away: the character's client stops at a reached
-- target until the server's next MoveTo arrives, which tripled the time of a long walk.
local function stepTo(humanoid: Humanoid, root: BasePart, point: Vector3, jump: boolean, last: boolean)
	humanoid:MoveTo(point)
	if jump then
		humanoid.Jump = true
	end
	local near = if last or jump then ARRIVE_STUDS else LEAD_STUDS
	local started = os.clock()
	while flatDistance(root.Position, point) > near and os.clock() - started < STEP_TIMEOUT_SECONDS do
		task.wait()
	end
end

local function walk(actor: Actor, run: Run, goal: Vector3, within: number, stop: (() -> boolean)?, seconds: number?): boolean
	local humanoid, root = humanoidOf(actor)
	local started = os.clock()
	while os.clock() - started < (seconds or WALK_TIMEOUT_SECONDS) do
		if flatDistance(root.Position, goal) <= within then
			return true
		end
		if stop and stop() then
			return false
		end
		local path = PathfindingService:CreatePath(AGENT)
		local ok = pcall(function()
			path:ComputeAsync(root.Position, goal)
		end)
		if ok and path.Status == Enum.PathStatus.Success then
			local waypoints = path:GetWaypoints()
			for index, point in waypoints do
				if flatDistance(root.Position, goal) <= within or (stop and stop()) then
					break
				end
				stepTo(humanoid, root, point.Position, point.Action == Enum.PathWaypointAction.Jump, index == #waypoints)
			end
		else
			note(run, "no path, walking straight")
			stepTo(humanoid, root, goal, true, true)
		end
	end
	return flatDistance(root.Position, goal) <= within
end

local function waitFor(check: () -> boolean, seconds: number?): boolean
	local started = os.clock()
	while os.clock() - started < (seconds or WAIT_TIMEOUT_SECONDS) do
		if check() then
			return true
		end
		task.wait()
	end
	return false
end

local function nestPoint(row: any): Vector3
	return Vector3.new(row.Point[1], row.Point[2], row.Point[3])
end

local function guardiansOf(district: string): { Vector3 }
	local list: { Vector3 } = {}
	local prefix = district .. "_"
	for _, row in GuardianService.list() do
		if string.sub(row.Id, 1, #prefix) == prefix then
			table.insert(list, Vector3.new(row.Position[1], row.Position[2], row.Position[3]))
		end
	end
	return list
end

local function chaser(district: string): Vector3?
	local prefix = district .. "_"
	for _, row in GuardianService.list() do
		if string.sub(row.Id, 1, #prefix) == prefix and CHASE_STATES[row.State] then
			return Vector3.new(row.Position[1], row.Position[2], row.Position[3])
		end
	end
	return nil
end

-- A player takes the egg the guardian is furthest from, not simply the nearest one: the hold leaves them standing still.
local function nearestNest(position: Vector3, district: string): any
	local threats = guardiansOf(district)
	local best, bestScore = nil, -math.huge
	for _, row in EggService.nests() do
		local egg = row.EggId and Eggs.ById[row.EggId]
		if row.District == district and egg and not EggService.isContested(row.EggId) then
			local point = nestPoint(row)
			local clear = math.huge
			for _, threat in threats do
				clear = math.min(clear, flatDistance(point, threat))
			end
			if clear == math.huge then
				clear = 0
			end
			local score = clear - NEST_TRAVEL_WEIGHT * flatDistance(point, position)
			if score > bestScore then
				best, bestScore = row, score
			end
		end
	end
	return best
end

local function grabEgg(actor: Actor, run: Run, district: string): (boolean, string?)
	local _, root = humanoidOf(actor)
	local row = nearestNest(root.Position, district)
	if not row then
		note(run, "no nest with an egg")
		return false
	end
	note(run, "walking to nest " .. row.Key)
	if not walk(actor, run, nestPoint(row), Balance.NestGrabRangeStuds - 1, nil, GROWTH_WALK_SECONDS) then
		note(run, "could not reach " .. row.Key)
		return false, "unreachable"
	end
	local ok, reason = EggService.beginHold(actor, row.Key)
	if not ok then
		note(run, "hold refused: " .. reason)
		return false
	end
	task.wait(Balance.NestGrabHoldSeconds)
	ok, reason = EggService.grab(actor, row.Key)
	note(run, "grab " .. row.Key .. ": " .. (if ok then "ok" else reason))
	return ok
end

local function plotGoal(actor: Actor): Vector3
	local index = PlotService.plotOf(actor)
	local frame = index and PlotService.spawnFrame(index)
	if not frame then
		error("no plot", 0)
	end
	return frame.Position
end

local function respawn(actor: Actor, run: Run)
	local player = actor.Player :: Player
	player:LoadCharacter()
	local arrived = waitFor(function()
		local character = player.Character
		return character ~= nil and character:GetAttribute(World.Runtime.ArrivedAttribute) ~= nil
	end)
	if not arrived then
		error("the character did not arrive home", 0)
	end
	run.StartedAt = os.clock()
	note(run, "spawned at home")
end

local function petCount(actor: Actor): number
	local count = 0
	for _ in (actor.Data :: Types.PlayerData).Pets do
		count += 1
	end
	return count
end

local function inventoryChanged(actor: Actor, before: number): () -> boolean
	return function()
		return EggService.inventoryCount(actor) ~= before or #EggService.carried(actor) == 0
	end
end

scripts.firstLoop = function(actor: Actor, run: Run)
	local fresh = petCount(actor) == 0 and ((actor.Data :: Types.PlayerData).Stats.eggs_hatched or 0) == 0
	note(run, "fresh profile: " .. tostring(fresh))
	respawn(actor, run)
	local district = World.Habitats[1].District
	local home = false
	for try = 1, MAX_TRIES do
		if grabEgg(actor, run, district) then
			if not run.Marks.EggInHand then
				mark(run, "EggInHand")
			end
			local lost = inventoryChanged(actor, EggService.inventoryCount(actor))
			walk(actor, run, plotGoal(actor), ARRIVE_STUDS, lost)
			local _, root = humanoidOf(actor)
			if EggService.onOwnPlot(actor, root.Position) then
				home = true
				break
			end
			note(run, "egg lost on the way, try " .. try)
		end
	end
	if not home then
		error("no egg reached home", 0)
	end
	mark(run, "Home")
	if not waitFor(function()
		return #EggService.carried(actor) == 0
	end) then
		error("the egg was not delivered", 0)
	end
	mark(run, "Delivered")
	if not waitFor(function()
		return PetService.incomePerSecond(actor) > 0
	end) then
		error("no pet started earning", 0)
	end
	mark(run, "FirstPetEarning")
	note(run, string.format("pets %d, income %.2f per second", petCount(actor), PetService.incomePerSecond(actor)))
end

local function servicePoint(id: string): BasePart?
	for _, point in CollectionService:GetTagged(SERVICE_TAG) do
		if point:IsA("BasePart") and point:GetAttribute("Id") == id then
			return point
		end
	end
	return nil
end

local function nearestBay(from: Vector3): (number?, BasePart?)
	local bestIndex, best, bestDistance = nil, nil, math.huge
	for _, bay in CollectionService:GetTagged(BAY_TAG) do
		local index = bay:GetAttribute("Index")
		if bay:IsA("BasePart") and type(index) == "number" then
			local distance = flatDistance(bay.Position, from)
			if distance < bestDistance then
				bestIndex, best, bestDistance = index, bay, distance
			end
		end
	end
	return bestIndex, best
end

-- Keeps the best earners in the slots, as a player sorting the Pets screen would, and sells the stored rest once
-- storage is full so hatching never stops.
local function tidyPets(actor: Actor, run: Run)
	local pets = (actor.Data :: Types.PlayerData).Pets
	for _ = 1, petCount(actor) do
		local stored, storedIncome = nil, -1
		local weak, weakIncome, weakSlot = nil, math.huge, nil
		for uid, record in pets do
			local income = PetService.income(actor, record)
			if record.Slot then
				if income < weakIncome then
					weak, weakIncome, weakSlot = uid, income, record.Slot
				end
			elseif income > storedIncome then
				stored, storedIncome = uid, income
			end
		end
		if not stored then
			break
		end
		local kind: PetService.SlotKind = "interior"
		local index = PetService.freeSlot(actor, kind)
		if not index then
			kind = "showcase"
			index = PetService.freeSlot(actor, kind)
		end
		if not index and weak and weakSlot and storedIncome > weakIncome then
			kind, index = weakSlot.Kind, weakSlot.Index
		end
		if not index or not PetService.place(actor, stored, kind, index) then
			break
		end
	end
	if PetService.hasRoom(actor) then
		return
	end
	local sell: { string } = {}
	for uid, record in pets do
		if not record.Slot and not record.Favorite and not record.Bonded then
			table.insert(sell, uid)
		end
	end
	if #sell > 0 then
		local ok, result = PetService.sell(actor, sell)
		note(run, string.format("storage full, sold %d pets: %s", #sell, if ok then "ok" else tostring(result)))
	end
end

local function shop(actor: Actor, run: Run)
	local data = actor.Data :: Types.PlayerData
	local nextHome = Homes.Tiers[data.Home.Tier + 1]
	local slots = PetService.slotCount(actor, "interior") + PetService.slotCount(actor, "showcase")
	if nextHome and petCount(actor) >= slots and data.Rank >= nextHome.MinRank and data.Cash >= nextHome.Price then
		local tier = data.Home.Tier + 1
		local _, reason = HomeService.upgrade(actor, tier)
		note(run, string.format("home tier %d: %s", tier, reason))
	end
	for _, id in GROWTH_UPGRADES do
		local level = UpgradeService.levelOf(actor, id)
		local price = Upgrades.ById[id].Prices[level + 1]
		if price and data.Cash >= price * GROWTH_UPGRADE_MARGIN then
			local _, reason = UpgradeService.buy(actor, id, level + 1)
			note(run, string.format("%s level %d: %s", id, level + 1, reason))
		end
	end
end

local function hasHabitat(district: string): boolean
	for _, row in World.Habitats do
		if row.District == district then
			return true
		end
	end
	return false
end

local function open(actor: Actor, district: string, blocked: { [string]: boolean }): boolean
	local row = Districts.ById[district]
	local data = actor.Data :: Types.PlayerData
	return row.MinCarSpeed == 0 and row.MinRank <= data.Rank and not blocked[district] and hasHabitat(district)
end

local function farmDistrict(actor: Actor, blocked: { [string]: boolean }): string
	local level = (actor.Data :: Types.PlayerData).Sprint.Level
	local best = Districts.Order[1]
	for _, id in Districts.Order do
		if open(actor, id, blocked) and level >= Districts.ById[id].RecommendedSprintLevel then
			best = id
		end
	end
	return best
end

local function trainTarget(actor: Actor, farm: string, blocked: { [string]: boolean }): number?
	local nextId = Districts.Order[Districts.ById[farm].Order + 1]
	if nextId and open(actor, nextId, blocked) then
		return Districts.ById[nextId].RecommendedSprintLevel
	end
	return nil
end

local function trainSession(actor: Actor, run: Run, target: number)
	local sprint = (actor.Data :: Types.PlayerData).Sprint
	local belt = Sprint.Treadmills[sprint.Treadmill + 1]
	local desk = servicePoint(GYM_DESK)
	if belt and desk and (actor.Data :: Types.PlayerData).Cash >= belt.Price * GROWTH_BELT_MARGIN then
		if walk(actor, run, desk.Position, Sprint.DeskRangeStuds - 1, nil, GROWTH_WALK_SECONDS) then
			local _, reason = SprintService.buyTreadmill(actor, sprint.Treadmill + 1)
			note(run, string.format("%s: %s", belt.Name, reason))
		end
	end
	local _, root = humanoidOf(actor)
	local index, bay = nearestBay(root.Position)
	if not index or not bay then
		note(run, "no treadmill bay")
		return
	end
	if not walk(actor, run, bay.Position, 1, nil, GROWTH_WALK_SECONDS) then
		note(run, "could not reach bay " .. index)
		return
	end
	-- The client asks when the body touches the deck; the bot asks as well, as that client would.
	local started = os.clock()
	while not SprintService.isTraining(actor) and os.clock() - started < STEP_TIMEOUT_SECONDS do
		SprintService.train(actor, index)
		task.wait(0.2)
	end
	if not SprintService.isTraining(actor) then
		note(run, "training refused on bay " .. index)
		return
	end
	local began = os.clock()
	while SprintService.isTraining(actor) and sprint.Level < target and os.clock() - began < GROWTH_TRAIN_SECONDS do
		task.wait(0.5)
	end
	note(run, string.format("trained on bay %d to Sprint %d", index, sprint.Level))
end

local function hopInCar(actor: Actor, run: Run)
	local car = VehicleService.carOf(actor) or VehicleService.spawnHome(actor)
	if not car then
		note(run, "no car to sit in")
		return
	end
	walk(actor, run, car.Chassis.Position, VehiclePhysics.Server.EnterRangeStuds - 1, nil, GROWTH_WALK_SECONDS)
	local _, reason = VehicleService.enter(actor)
	note(run, "sat in the car: " .. reason)
	task.wait(GROWTH_CAR_SECONDS)
	VehicleService.exit(actor)
end

local function board(actor: Actor, run: Run): any
	local car = VehicleService.carOf(actor) or VehicleService.spawnHome(actor)
	if not car then
		note(run, "no car")
		return nil
	end
	-- A sit sent while the last exit is still clearing the seat is lost, so the bot waits for an empty seat and tries again.
	for _ = 1, MAX_TRIES do
		waitFor(function()
			return car.Seat.Occupant == nil and car.Driver == nil
		end, BOARD_SECONDS)
		walk(actor, run, car.Chassis.Position, VehiclePhysics.Server.EnterRangeStuds - 1, nil, GROWTH_WALK_SECONDS)
		local ok, reason = VehicleService.enter(actor)
		if not ok then
			note(run, "could not get in the car: " .. reason)
			return nil
		end
		if waitFor(function()
			return not car.Chassis.Anchored and car.Driver == actor.Player
		end, BOARD_SECONDS) then
			-- The server moves the bot's car, so the server owns it.
			car.Chassis:SetNetworkOwner(nil)
			return car
		end
	end
	note(run, "the car did not start")
	return nil
end

-- The car's own parts block a route that starts at the car, so the route starts beside it, ahead first.
-- The server's own habitat rule for a driven car (VehicleService): a gliding bot car passes no barrier, so a path that
-- cuts across a habitat would be flagged and set back (seen once in the Phase 16 soak).
local function inHabitat(point: Vector3): boolean
	for _, habitat in World.Habitats do
		local dx, dz = point.X - habitat.Center[1], point.Z - habitat.Center[2]
		local radius = habitat.Radius - VehiclePhysics.Server.HabitatMarginStuds
		if dx * dx + dz * dz < radius * radius then
			return true
		end
	end
	return false
end

local function carRoute(chassis: BasePart, goal: Vector3, stopAt: (Vector3) -> boolean): { Vector3 }?
	local frame = chassis.CFrame
	local ahead = Vector3.new(frame.LookVector.X, 0, frame.LookVector.Z).Unit
	local side = ahead:Cross(Vector3.yAxis)
	for _, offset in { ahead, side, -side, -ahead } do
		local path = PathfindingService:CreatePath(CAR_AGENT)
		local ok = pcall(function()
			path:ComputeAsync(frame.Position + offset * DRIVE_CLEAR_STUDS, goal)
		end)
		if ok and path.Status == Enum.PathStatus.Success then
			local points: { Vector3 } = { frame.Position }
			local clear = true
			for _, waypoint in path:GetWaypoints() do
				if inHabitat(waypoint.Position) then
					clear = false
					break
				end
				table.insert(points, waypoint.Position)
				if stopAt(waypoint.Position) then
					break
				end
			end
			if clear then
				return points
			end
		end
	end
	return nil
end

-- The bot's drive is timed, not steered: the car glides along the car route at `DRIVE_SPEED_SHARE` of its top speed,
-- the average `kit/tools/sim.py` assumes. A steered drive (the telemetry's pure pursuit) hit palms leaving the plot.
local function glide(actor: Actor, run: Run, car: any, points: { Vector3 }): boolean
	local chassis: BasePart = car.Chassis
	local lift = chassis.Position.Y - points[2].Y
	points[1] = Vector3.new(points[1].X, points[2].Y, points[1].Z)
	local lengths: { number } = {}
	local total = 0
	for index = 1, #points - 1 do
		local a, b = points[index], points[index + 1]
		lengths[index] = Vector3.new(b.X - a.X, 0, b.Z - a.Z).Magnitude
		total += lengths[index]
	end
	local speed: number = car.Sim.Stats.TopSpeed * DRIVE_SPEED_SHARE
	chassis.Anchored = true
	local started = os.clock()
	local travelled, leg, legStart = 0, 1, 0
	while leg < #points and car.Driver == actor.Player do
		travelled += speed * RunService.Heartbeat:Wait()
		while leg < #points and travelled >= legStart + lengths[leg] do
			legStart += lengths[leg]
			leg += 1
		end
		local a, b = points[math.min(leg, #points - 1)], points[math.min(leg + 1, #points)]
		local share = if leg < #points and lengths[leg] > 0 then (travelled - legStart) / lengths[leg] else 1
		local at = a:Lerp(b, share) + Vector3.yAxis * lift
		local flat = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
		if flat.Magnitude > 0 then
			car.Model:PivotTo(CFrame.lookAt(at, at + flat.Unit))
		end
	end
	local arrived = leg >= #points
	note(run, string.format("drove %.0f of %.0f studs in %.0f s", math.min(travelled, total), total, os.clock() - started))
	return arrived
end

-- Drives to the point where `stopAt` first holds on the route to `goal`, then steps out. False leaves the bot on foot.
-- `edge` gives a second goal from the car's position when `goal` has no car route.
local function driveTo(actor: Actor, run: Run, goal: Vector3, stopAt: (Vector3) -> boolean, edge: ((Vector3) -> Vector3)?): boolean
	local parked = VehicleService.carOf(actor)
	if parked and stopAt(parked.Chassis.Position) then
		return true
	end
	local car = board(actor, run)
	if not car then
		return false
	end
	local points = carRoute(car.Chassis, goal, stopAt) or (edge and carRoute(car.Chassis, edge(car.Chassis.Position), stopAt))
	local arrived = false
	if points then
		arrived = glide(actor, run, car, points)
	else
		note(run, "no road there")
	end
	VehicleService.exit(actor)
	return arrived
end

-- Parks `DRIVE_PARK_STUDS` outside the habitat wall; a habitat whose center has no car route is aimed at its near edge.
local function driveToHabitat(actor: Actor, run: Run, habitat: any): boolean
	local center = Vector3.new(habitat.Center[1], World.GroundY, habitat.Center[2])
	local outside = habitat.Radius + DRIVE_PARK_STUDS
	return driveTo(actor, run, center, function(point: Vector3): boolean
		return flatDistance(point, center) <= outside + 1
	end, function(from: Vector3): Vector3
		local away = Vector3.new(from.X - center.X, 0, from.Z - center.Z)
		return center + (if away.Magnitude > 0 then away.Unit else Vector3.xAxis) * outside
	end)
end

local function hasPetFrom(actor: Actor, district: string): boolean
	for _, record in (actor.Data :: Types.PlayerData).Pets do
		local row = Pets.ById[record.Id]
		if row and row.District == district then
			return true
		end
	end
	return false
end

-- Hatching happens only on the plot, so the bot stays while an egg is ready or nearly ready, as a player watching would,
-- and for the whole of the first egg from a new district.
local function hatchWaiting(actor: Actor, run: Run)
	local started = os.clock()
	while os.clock() - started < GROWTH_HATCH_WAIT_SECONDS and PetService.hasRoom(actor) do
		local now = ClockService.now()
		local soon = false
		for _, entry in (actor.Data :: Types.PlayerData).Incubators do
			if type(entry) == "table" then
				local left = entry.StartedAt + entry.Duration - now
				local egg = Eggs.ById[entry.EggId]
				local first = egg ~= nil and not hasPetFrom(actor, egg.District)
				if left <= GROWTH_HATCH_SOON_SECONDS or first then
					soon = true
				end
			end
		end
		if not soon then
			break
		end
		task.wait(GROWTH_SAMPLE_SECONDS)
	end
	if os.clock() - started >= GROWTH_SAMPLE_SECONDS then
		note(run, string.format("waited %.0f s at home for hatching", os.clock() - started))
	end
end

local function habitatOf(district: string): any
	for _, row in World.Habitats do
		if row.District == district then
			return row
		end
	end
	return nil
end

local function fillHands(actor: Actor, run: Run, district: string): string?
	local capacity = EggService.capacity(actor)
	while #EggService.carried(actor) < capacity do
		local ok, reason = grabEgg(actor, run, district)
		if not ok then
			return reason or "none"
		end
	end
	return nil
end

-- A player with an egg runs straight out of the habitat away from its guardian, then walks round to the car: the
-- guardian gives up at the wall. The way out is the dry point just past the wall that is furthest from the guardian
-- for the distance to run.
local function escape(actor: Actor, run: Run, habitat: any, car: any)
	local _, root = humanoidOf(actor)
	local from = root.Position
	local center = Vector3.new(habitat.Center[1], from.Y, habitat.Center[2])
	local threat: Vector3? = nil
	for _, position in guardiansOf(habitat.District) do
		if not threat or flatDistance(position, from) < flatDistance(threat :: Vector3, from) then
			threat = position
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { root.Parent :: Instance }
	local best, bestScore = nil, -math.huge
	for step = 0, ESCAPE_DIRECTIONS - 1 do
		local angle = 2 * math.pi * step / ESCAPE_DIRECTIONS
		local point = center + Vector3.new(math.cos(angle), 0, math.sin(angle)) * (habitat.Radius + ESCAPE_STUDS)
		local hit = workspace:Raycast(point + Vector3.yAxis * ESCAPE_PROBE_STUDS, -Vector3.yAxis * 2 * ESCAPE_PROBE_STUDS, params)
		local ground = hit and hit.Material ~= Enum.Material.Water and hit.Position.Y > World.WaterY and hit.Position.Y < from.Y + ESCAPE_CLIMB_STUDS
		if hit and ground then
			local score = (if threat then flatDistance(point, threat) else 0) - flatDistance(point, from)
			if score > bestScore then
				best, bestScore = hit.Position, score
			end
		end
	end
	if not best then
		return
	end
	local lost = function()
		return #EggService.carried(actor) == 0
	end
	walk(actor, run, best, ARRIVE_STUDS, lost, ESCAPE_SECONDS)
	-- The chase only ends past `Balance.GuardianLeashStuds` beyond the wall or after `GuardianChaseSeconds`: until then
	-- the bot keeps running straight away from the guardian, turning only to stay on dry ground.
	local fleeing = os.clock()
	while not lost() and os.clock() - fleeing < Balance.GuardianChaseSeconds + FLEE_EXTRA_SECONDS do
		local hunter = chaser(habitat.District)
		if not hunter then
			break
		end
		local here = root.Position
		local away = Vector3.new(here.X - hunter.X, 0, here.Z - hunter.Z)
		away = if away.Magnitude > 0 then away.Unit else Vector3.xAxis
		local step: Vector3? = nil
		for _, turn in FLEE_TURNS_DEG do
			local direction = CFrame.Angles(0, math.rad(turn), 0):VectorToWorldSpace(away)
			local point = here + direction * FLEE_STEP_STUDS
			local hit = workspace:Raycast(point + Vector3.yAxis * ESCAPE_PROBE_STUDS, -Vector3.yAxis * 2 * ESCAPE_PROBE_STUDS, params)
			if hit and hit.Material ~= Enum.Material.Water and hit.Position.Y > World.WaterY and hit.Position.Y < here.Y + ESCAPE_CLIMB_STUDS then
				step = hit.Position
				break
			end
		end
		if not step then
			break
		end
		walk(actor, run, step, LEAD_STUDS, lost, ESCAPE_SECONDS)
	end
	if not car or lost() then
		return
	end
	-- Back inside the wall the chase starts again, so the way to the car follows the wall's outside, on the dry side.
	local radius = habitat.Radius + ESCAPE_STUDS
	local function angleOf(point: Vector3): number
		return math.atan2(point.Z - center.Z, point.X - center.X)
	end
	local start, finish = angleOf(best), angleOf(car.Chassis.Position)
	local short = (finish - start + math.pi) % (2 * math.pi) - math.pi
	for _, sweep in { short, short - math.sign(short) * 2 * math.pi } do
		local steps = math.max(1, math.ceil(math.abs(sweep) / math.rad(ESCAPE_ARC_DEG)))
		local points: { Vector3 } = {}
		for step = 1, steps do
			local angle = start + sweep * step / steps
			local point = center + Vector3.new(math.cos(angle), 0, math.sin(angle)) * radius
			local hit = workspace:Raycast(point + Vector3.yAxis * ESCAPE_PROBE_STUDS, -Vector3.yAxis * 2 * ESCAPE_PROBE_STUDS, params)
			if not (hit and hit.Material ~= Enum.Material.Water and hit.Position.Y > World.WaterY) then
				points = {}
				break
			end
			table.insert(points, hit.Position)
		end
		if #points > 0 then
			for _, point in points do
				if lost() then
					return
				end
				walk(actor, run, point, LEAD_STUDS, lost, ESCAPE_SECONDS)
			end
			return
		end
	end
end

-- Past the first district a player drives, as `kit/tools/sim.py` does: park outside the habitat, fill the trunk a
-- handful at a time, then drive home with the last handful.
local function driveOut(actor: Actor, run: Run, district: string): string?
	local habitat = habitatOf(district)
	driveToHabitat(actor, run, habitat)
	local car = VehicleService.carOf(actor)
	local room = VehicleService.trunkCapacity(actor)
	local losses = 0
	while true do
		local failed = fillHands(actor, run, district)
		if #EggService.carried(actor) > 0 then
			escape(actor, run, habitat, car)
		end
		if failed or not car or EggService.trunkCount(actor) >= room then
			return failed
		end
		local before = EggService.trunkCount(actor)
		walk(actor, run, car.Chassis.Position, Balance.TrunkStashRangeStuds - 2, nil, GROWTH_WALK_SECONDS)
		if not waitFor(function()
			return #EggService.carried(actor) == 0 or EggService.trunkCount(actor) >= room
		end) then
			note(run, "could not stash at the car")
			return nil
		end
		if EggService.trunkCount(actor) > before then
			losses = 0
		else
			losses += 1
			note(run, "the guardian took the egg back")
			if losses >= GROWTH_FAILED_TRIPS then
				return "lost"
			end
		end
	end
end

local function gatherTrip(actor: Actor, run: Run, district: string): (boolean, string?)
	local drive = district ~= Districts.Order[1] and habitatOf(district) ~= nil
	local failed = if drive then driveOut(actor, run, district) else fillHands(actor, run, district)
	local lost = function()
		return #EggService.carried(actor) == 0 and EggService.trunkCount(actor) == 0
	end
	if lost() then
		return false, failed
	end
	if drive then
		driveTo(actor, run, plotGoal(actor), function(point: Vector3): boolean
			return EggService.onOwnPlot(actor, point)
		end)
	end
	walk(actor, run, plotGoal(actor), ARRIVE_STUDS, lost, GROWTH_WALK_SECONDS)
	local _, root = humanoidOf(actor)
	if not EggService.onOwnPlot(actor, root.Position) then
		note(run, "eggs lost on the way home")
		return false, "lost"
	end
	local delivered = waitFor(lost)
	hatchWaiting(actor, run)
	return delivered, nil
end

local function watch(actor: Actor, run: Run)
	local data = actor.Data :: Types.PlayerData
	local nextSample = 0
	while run.State == "running" do
		for _, record in data.Pets do
			local row = Pets.ById[record.Id]
			if row and not run.Marks["Pet:" .. row.District] then
				mark(run, "Pet:" .. row.District)
			end
		end
		for _, key in { "Reach" .. data.Reach, "Home" .. data.Home.Tier, "Sprint" .. data.Sprint.Level, "Belt" .. data.Sprint.Treadmill } do
			if not run.Marks[key] then
				mark(run, key)
			end
		end
		if TutorialFlow.normalize(data.Tutorial).Done and not run.Marks.TutorialDone then
			mark(run, "TutorialDone")
		end
		local now = os.clock() - run.StartedAt
		if now >= nextSample then
			nextSample = now + 60
			note(run, string.format("cash %d, income %.1f per second, pets %d, eggs %d", math.floor(data.Cash), PetService.incomePerSecond(actor), petCount(actor), EggService.inventoryCount(actor)))
		end
		task.wait(GROWTH_SAMPLE_SECONDS)
	end
end

scripts.growth = function(actor: Actor, run: Run)
	local data = actor.Data :: Types.PlayerData
	local fresh = petCount(actor) == 0 and (data.Stats.eggs_hatched or 0) == 0 and data.Cash == 0
	note(run, "fresh profile: " .. tostring(fresh))
	respawn(actor, run)
	task.spawn(watch, actor, run)
	local blocked: { [string]: boolean } = {}
	local misses: { [string]: number } = {}
	local hopped = false
	while os.clock() - run.StartedAt < GROWTH_SECONDS do
		tidyPets(actor, run)
		shop(actor, run)
		local step = TutorialFlow.current(TutorialFlow.normalize(data.Tutorial))
		if not hopped and step and TutorialFlow.steps()[step].Event == "seat" then
			hopped = true
			hopInCar(actor, run)
		end
		local farm = farmDistrict(actor, blocked)
		local ok, reason = gatherTrip(actor, run, farm)
		if not ok and reason == "unreachable" then
			misses[farm] = (misses[farm] or 0) + 1
			if misses[farm] >= GROWTH_FAILED_TRIPS then
				blocked[farm] = true
				note(run, "the bot cannot reach " .. farm)
			end
		elseif ok then
			misses[farm] = 0
		end
		local target = trainTarget(actor, farmDistrict(actor, blocked), blocked)
		if target and data.Sprint.Level < target then
			trainSession(actor, run, target)
		end
	end
	mark(run, "End")
end

scripts.beach = function(actor: Actor, run: Run)
	respawn(actor, run)
	for trip = 1, MAX_TRIES do
		local ok, reason = gatherTrip(actor, run, Districts.Order[2])
		note(run, string.format("trip %d: %s", trip, if ok then "delivered" else tostring(reason)))
	end
end

scripts.drive = function(actor: Actor, run: Run)
	respawn(actor, run)
	for _, district in Districts.Order do
		local habitat = habitatOf(district)
		if habitat and district ~= Districts.Order[1] and Districts.ById[district].MinCarSpeed == 0 then
			driveToHabitat(actor, run, habitat)
			mark(run, "At:" .. district)
			driveTo(actor, run, plotGoal(actor), function(point: Vector3): boolean
				return EggService.onOwnPlot(actor, point)
			end)
			mark(run, "Home:" .. district)
		end
	end
end

-- The job bots (G11.1). Every task paid is logged with what the formula gives for the same par, seconds and streak.
-- A goal off the road (a shelter counter, a stray in a tree) has no car route, so the car aims at the nearest road deck.
local function roadNear(goal: Vector3): Vector3
	for radius = JOB_ROAD_STEP_STUDS, JOB_ROAD_SEARCH_STUDS, JOB_ROAD_STEP_STUDS do
		local best: Vector3? = nil
		for _, part in workspace:GetPartBoundsInRadius(goal, radius) do
			if CollectionService:HasTag(part, "RoadDeck") then
				local inside = part.CFrame:PointToObjectSpace(goal)
				local half = part.Size / 2
				local clamped = Vector3.new(math.clamp(inside.X, -half.X, half.X), half.Y, math.clamp(inside.Z, -half.Z, half.Z))
				local point = part.CFrame:PointToWorldSpace(clamped)
				if not best or flatDistance(point, goal) < flatDistance(best, goal) then
					best = point
				end
			end
		end
		if best then
			return best
		end
	end
	return goal
end

local function driving(actor: Actor, run: Run): any
	if VehicleService.isDriving(actor) then
		return VehicleService.carOf(actor)
	end
	return board(actor, run)
end

local function driveStay(actor: Actor, run: Run, goal: Vector3, within: number): boolean
	local car = driving(actor, run)
	if not car then
		return false
	end
	if flatDistance(car.Chassis.Position, goal) <= within then
		return true
	end
	local aim = roadNear(goal)
	local points: { Vector3 }? = nil
	-- Just after a glide the navmesh has not caught up with the car's new spot and every route from it fails for a moment.
	for try = 1, JOB_ROUTE_TRIES do
		points = carRoute(car.Chassis, goal, function(point: Vector3): boolean
			return flatDistance(point, goal) <= within
		end) or carRoute(car.Chassis, aim, function(point: Vector3): boolean
			return flatDistance(point, aim) <= within
		end)
		if points or try == JOB_ROUTE_TRIES then
			break
		end
		if try == 1 then
			-- The straight last stretch can leave the car in a yard off the car navmesh; it backs out onto the road first.
			local back = roadNear(car.Chassis.Position)
			if flatDistance(back, car.Chassis.Position) > JOB_ARRIVE_MARGIN_STUDS then
				note(run, "backing out onto the road")
				glide(actor, run, car, { car.Chassis.Position, back })
			end
		end
		task.wait(JOB_ROUTE_RETRY_SECONDS)
	end
	if not points then
		note(run, "no road there")
		return false
	end
	glide(actor, run, car, points)
	local left = flatDistance(car.Chassis.Position, goal)
	if left > within and left <= JOB_FINAL_STUDS then
		-- The car route ends where the navmesh does; the last stretch to a stand beside the road is driven straight.
		local from = car.Chassis.Position
		local toward = Vector3.new(goal.X - from.X, 0, goal.Z - from.Z).Unit
		glide(actor, run, car, { from, from + toward * (left - within / 2) })
		left = flatDistance(car.Chassis.Position, goal)
	end
	note(run, string.format("stopped %.1f studs from the goal", left))
	return left <= within
end

local function watchPay(actor: Actor, run: Run): () -> number
	local count = 0
	local connection = JobService.Paid:Connect(function(paid: Actor, jobId: string, cash: number)
		if paid ~= actor then
			return
		end
		local job = JobService.current(actor)
		if not job then
			return
		end
		local seconds = ClockService.now() - job.StartedAt
		local speed = if job.Par > 0 then Formulas.jobSpeedBonus(jobId, job.Par, seconds) else 0
		local expected = Formulas.jobPay(
			jobId,
			(actor.Data :: Types.PlayerData).Reach,
			speed,
			Formulas.jobStreakBonus(jobId, job.Streak),
			Formulas.roleJobBonus(RoleService.get(actor), jobId),
			EconomyService.multiplier(actor)
		)
		count += 1
		note(run, string.format("paid %s %d, formula %.1f (par %.1f, seconds %.2f, speed %.3f, streak %d)", jobId, cash, expected, job.Par, seconds, speed, job.Streak))
	end)
	table.insert(run.Cleanup, function()
		connection:Disconnect()
	end)
	return function(): number
		return count
	end
end

local function startJob(actor: Actor, run: Run, jobId: string): any
	JobService.quit(actor, true)
	local ok, reason = JobService.begin(actor, jobId)
	note(run, "start " .. jobId .. ": " .. reason)
	if not ok then
		error("the job did not start: " .. reason, 0)
	end
	return JobService.current(actor)
end

local function untilPaid(paid: () -> number, before: number): boolean
	return waitFor(function()
		return paid() > before
	end, JOB_PAY_WAIT_SECONDS)
end

-- Drives as near as the road allows; when the car stops out of reach, gets out and walks the rest, as a player would.
local function driveOrWalk(actor: Actor, run: Run, goal: Vector3, paid: () -> number, before: number)
	driveStay(actor, run, goal, JobRules.ArriveDriveStuds - JOB_ARRIVE_MARGIN_STUDS)
	if waitFor(function()
		return paid() > before
	end, JOB_SETTLE_SECONDS) then
		return
	end
	local _, root = humanoidOf(actor)
	note(run, string.format("parked %.1f studs away, on foot from here", flatDistance(root.Position, goal)))
	VehicleService.exit(actor)
	walk(actor, run, goal, JobRules.ArriveStuds - JOB_ARRIVE_MARGIN_STUDS, nil, JOB_WALK_SECONDS)
end

scripts.jobs_delivery = function(actor: Actor, run: Run)
	local paid = watchPay(actor, run)
	local job = startJob(actor, run, "delivery")
	driveStay(actor, run, job.Target, JobRules.ArriveDriveStuds - JOB_ARRIVE_MARGIN_STUDS)
	waitFor(function()
		return job.Phase == "deliver"
	end, JOB_PAY_WAIT_SECONDS)
	for delivery = 1, JOB_DELIVERIES do
		local before = paid()
		local door: Vector3 = job.Target
		note(run, string.format("delivery %d to %s at (%.0f, %.0f)", delivery, tostring(job.TargetId), door.X, door.Z))
		driveOrWalk(actor, run, door, paid, before)
		note(run, if untilPaid(paid, before) then "delivered" else "not paid")
	end
	JobService.quit(actor, true)
end

scripts.jobs_taxi = function(actor: Actor, run: Run)
	local paid = watchPay(actor, run)
	local job = startJob(actor, run, "taxi")
	driveStay(actor, run, job.Target, JobRules.ArriveDriveStuds - JOB_ARRIVE_MARGIN_STUDS)
	note(run, if waitFor(function()
		return job.Phase == "ride"
	end, JOB_PAY_WAIT_SECONDS) then "fare boarded at " .. tostring(job.From) else "fare did not board")
	local before = paid()
	driveStay(actor, run, job.Target, JobRules.ArriveDriveStuds - JOB_ARRIVE_MARGIN_STUDS)
	note(run, if untilPaid(paid, before) then "fare done" else "not paid")
	JobService.quit(actor, true)
end

local function ladderOf(id: string): BasePart?
	for _, holder in workspace:GetDescendants() do
		if holder.Name == id .. "Ladder" then
			local truss = holder:FindFirstChild("Ladder", true)
			if truss and truss:IsA("BasePart") then
				return truss
			end
		end
	end
	return nil
end

-- A roof stray is up a ladder: walk to its foot, then press into the truss toward the roof so the character climbs.
local function climb(actor: Actor, run: Run, id: string, at: Vector3)
	local truss = ladderOf(id)
	if not truss then
		note(run, "no ladder found")
		return
	end
	local humanoid, root = humanoidOf(actor)
	local out = Vector3.new(truss.Position.X - at.X, 0, truss.Position.Z - at.Z).Unit
	local foot = truss.Position + out * (truss.Size.X / 2 + JOB_LADDER_FOOT_STUDS)
	walk(actor, run, foot, JOB_LADDER_FOOT_STUDS, nil, JOB_WALK_SECONDS)
	local top = truss.Position.Y + truss.Size.Y / 2
	humanoid:MoveTo(truss.Position - out * (truss.Size.X / 2 + JOB_LADDER_FOOT_STUDS))
	local up = waitFor(function()
		return root.Position.Y >= top - humanoid.HipHeight
	end, JOB_CLIMB_SECONDS)
	note(run, string.format("climbed %s, at height %.1f of %.1f", if up then "up" else "short", root.Position.Y, top))
end

local function rescueOne(actor: Actor, run: Run, job: any, paid: () -> number, id: string, at: Vector3, challenge: string): boolean
	note(run, string.format("going for %s (%s) at (%.0f, %.0f, %.0f)", id, challenge, at.X, at.Y, at.Z))
	driveStay(actor, run, at, JOB_PARK_STUDS)
	VehicleService.exit(actor)
	if challenge == "roof" then
		climb(actor, run, id, at)
	end
	local humanoid = humanoidOf(actor)
	local walkSpeed = humanoid.WalkSpeed
	local reach = (if challenge == "tree" then JobRules.TreeReachStuds else JobRules.PickupStuds) - JOB_ARRIVE_MARGIN_STUDS
	if challenge == "skittish" then
		walk(actor, run, at, JobRules.Skittish.Studs + JOB_PARK_STUDS, nil, JOB_WALK_SECONDS)
		humanoid.WalkSpeed = JobRules.Skittish.MaxSpeed - JOB_ARRIVE_MARGIN_STUDS
	end
	walk(actor, run, at, reach, nil, JOB_WALK_SECONDS)
	humanoid.WalkSpeed = walkSpeed
	local ok, reason = JobService.pickStray(actor, id)
	note(run, string.format("pick %s (%s): %s", id, challenge, reason))
	if not ok then
		return false
	end
	local before = paid()
	driveOrWalk(actor, run, job.Target, paid, before)
	local done = untilPaid(paid, before)
	note(run, if done then "rescued " .. challenge else "not paid")
	return done
end

scripts.jobs_rescue = function(actor: Actor, run: Run)
	local paid = watchPay(actor, run)
	local job = startJob(actor, run, "rescue")
	-- Only `ActiveStrays` are out at once, so a kind not out yet comes up as others are rescued and new ones spawn.
	local done: { [string]: boolean } = {}
	for _ = 1, JOB_RESCUE_ATTEMPTS do
		local wanted: string?, any: string? = nil, nil
		for strayId, stray in JobService.strays() do
			-- A far stray in a district the player has not opened is out of reach by design (Phase 12 decision 5).
			local zone = ZoneService.zoneAt(stray.Position)
			local reachable = zone == nil or ZoneService.canEnter(actor, zone)
			if reachable and not stray.Carrier and not stray.ReturnAt then
				any = any or strayId
				if not done[stray.Challenge] and table.find(JOB_CHALLENGES, stray.Challenge) then
					wanted = strayId
				end
			end
		end
		local id = wanted or any
		if not id then
			break
		end
		local stray = JobService.strays()[id]
		if rescueOne(actor, run, job, paid, id, stray.Position, stray.Challenge) then
			done[stray.Challenge] = true
			mark(run, "Rescued:" .. stray.Challenge)
		end
		local all = true
		for _, challenge in JOB_CHALLENGES do
			all = all and done[challenge] == true
		end
		if all then
			break
		end
	end
	VehicleService.exit(actor)
	JobService.quit(actor, true)
end

scripts.jobs_patrol = function(actor: Actor, run: Run)
	local paid = watchPay(actor, run)
	local job = startJob(actor, run, "patrol")
	local loops = (actor.Data :: any).Stats.patrol_loops or 0
	local stops = #job.Loop
	for stop = 1, stops do
		local before = paid()
		driveStay(actor, run, job.Target, JobRules.ArriveDriveStuds - JOB_ARRIVE_MARGIN_STUDS)
		note(run, string.format("checkpoint %d of %d %s", stop, stops, if untilPaid(paid, before) then "paid" else "not paid"))
	end
	note(run, string.format("patrol_loops %d to %d", loops, (actor.Data :: any).Stats.patrol_loops or 0))
	VehicleService.exit(actor)
	JobService.quit(actor, true)
end

function BotService.names(): { string }
	local list = {}
	for name in scripts do
		table.insert(list, name)
	end
	table.sort(list)
	return list
end

function BotService.run(actor: Actor, name: string): Run
	local body = scripts[name]
	if not body then
		error("no bot named " .. name, 0)
	end
	if current and current.State == "running" then
		error("a bot is already running", 0)
	end
	local run: Run = { Name = name, State = "running", StartedAt = os.clock(), Marks = {}, Log = {}, Cleanup = {} }
	current = run
	task.spawn(function()
		local ok, why = pcall(body, actor, run)
		for _, cleanup in run.Cleanup do
			cleanup()
		end
		if ok then
			run.State = "done"
		else
			run.State = "failed"
			run.Error = tostring(why)
			note(run, "failed: " .. tostring(why))
		end
		Log.info(TAG, "%s %s", name, run.State)
	end)
	return run
end

function BotService.init()
	AdminService.register("runBot", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		if not actor.Player then
			error("a bot drives a real player", 0)
		end
		local run = BotService.run(actor, tostring(arguments.Name))
		return { Name = run.Name, State = run.State }
	end)
	AdminService.register("botStatus", function()
		return current
	end)
end

function BotService.start() end

function BotService.stop() end

return BotService

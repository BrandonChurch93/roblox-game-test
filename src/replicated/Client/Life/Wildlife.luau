--!strict
-- Gulls circling the shore, pigeons on downtown sidewalks that scatter from cars, boats on slow loops in the bay, the
-- blimp, and flags swaying in Workspace.GlobalWind.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local RoadLayout = require(Shared.RoadLayout)
local RoadPlan = require(Shared.RoadPlan) :: any
local Budgets = require(Shared.Config.Budgets) :: any
local Life = require(Shared.Config.Life) :: any
local World = require(Shared.Config.World) :: any
local LifeCommon = require(script.Parent.LifeCommon)

local Wildlife = {}

type Rigged = { Model: Model, Parts: { BasePart }, Offsets: { CFrame }, Joints: { string }, Hinges: { [string]: CFrame } }
type Gull = { Rig: Rigged, Circle: any, Angle: number, Turn: number, Speed: number, Radius: number, Y: number, Seed: number, Flapping: boolean, Until: number, Phase: number }
type Pigeon = {
	Rig: Rigged,
	Home: Vector3,
	Position: Vector3,
	Yaw: number,
	State: string,
	Since: number,
	From: Vector3,
	To: Vector3,
	Away: number,
	PeckHz: number,
	Seed: number,
	NextHop: number,
	HopFrom: Vector3?,
	HopTo: Vector3?,
	HopStart: number,
	Phase: number,
}
type Flock = { Index: number, Center: Vector3, Pigeons: { Pigeon } }
type Boat = { Model: Model, Route: number, S: number, Speed: number, Seed: number }
type Flag = { Part: BasePart, Rest: CFrame, Hinge: CFrame, Seed: number }

local GULLS = Life.Gulls
local PIGEONS = Life.Pigeons
local BOATS = Life.Boats
local BLIMP = Life.Blimp
local FLAGS = Life.Flags
local TAU = 2 * math.pi

local rng = Random.new()
local gulls: { Gull } = {}
local flocks: { [number]: Flock } = {}
local flockSpots: { Vector3 } = {}
local routes: { { Points: { Vector3 }, Along: { number }, Length: number } } = {}
local boats: { Boat } = {}
local blimp: Model? = nil
local flags: { [BasePart]: Flag } = {}
local connections: { RBXScriptConnection } = {}
local lastSync = 0
local frameParts: { BasePart } = {}
local frameCFrames: { CFrame } = {}

local function rigged(name: string, parent: Instance): Rigged?
	local template = LifeCommon.template(Life.Folder, name)
	if not (template and template:IsA("Model")) then
		return nil
	end
	local model = template:Clone()
	local parts: { BasePart } = {}
	local offsets: { CFrame } = {}
	local joints: { string } = {}
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			table.insert(parts, item)
			table.insert(offsets, item.CFrame)
			local joint = item:GetAttribute("Joint")
			table.insert(joints, if type(joint) == "string" then joint else "")
		end
	end
	local hinges: { [string]: CFrame } = {}
	for key, value in model:GetAttributes() do
		if typeof(value) == "CFrame" then
			hinges[key] = value
		end
	end
	model.Parent = parent
	return { Model = model, Parts = parts, Offsets = offsets, Joints = joints, Hinges = hinges }
end

local function pose(rig: Rigged, base: CFrame, turns: { [string]: CFrame })
	for index, part in rig.Parts do
		local joint = rig.Joints[index]
		local turn = turns[joint]
		local hinge = rig.Hinges[joint]
		local frame = if turn and hinge then base * hinge * turn * hinge:Inverse() * rig.Offsets[index] else base * rig.Offsets[index]
		table.insert(frameParts, part)
		table.insert(frameCFrames, frame)
	end
end

local function wings(angleDeg: number): { [string]: CFrame }
	local angle = math.rad(angleDeg)
	return { WingL = CFrame.Angles(0, 0, -angle), WingR = CFrame.Angles(0, 0, angle) }
end

local function yawOf(direction: Vector3): number
	return math.atan2(-direction.X, -direction.Z)
end

-- Gulls --------------------------------------------------------------------------------------------------------------

local function resyncGulls()
	local want = LifeCommon.count(Budgets.Gulls)
	local folder = LifeCommon.folder("Gulls")
	while #gulls > want do
		local gull = table.remove(gulls) :: Gull
		gull.Rig.Model:Destroy()
	end
	while #gulls < want do
		local rig = rigged(GULLS.Template, folder)
		if not rig then
			return
		end
		local circle = GULLS.Circles[#gulls % #GULLS.Circles + 1]
		table.insert(gulls, {
			Rig = rig,
			Circle = circle,
			Angle = rng:NextNumber(0, TAU),
			Turn = if rng:NextNumber() < 0.5 then 1 else -1,
			Speed = LifeCommon.range(rng, GULLS.SpeedStuds),
			Radius = circle.RadiusStuds + rng:NextNumber(-GULLS.RadiusJitterStuds, GULLS.RadiusJitterStuds),
			Y = circle.Y + rng:NextNumber(-GULLS.HeightJitterStuds, GULLS.HeightJitterStuds),
			Seed = rng:NextNumber(0, 100),
			Flapping = true,
			Until = 0,
			Phase = rng:NextNumber(0, TAU),
		})
	end
end

local function stepGull(gull: Gull, dt: number, now: number)
	gull.Angle += gull.Turn * gull.Speed / gull.Radius * dt
	local center = gull.Circle.Center
	local x = center[1] + math.cos(gull.Angle) * gull.Radius
	local z = center[2] + math.sin(gull.Angle) * gull.Radius
	local y = gull.Y + math.sin((now + gull.Seed) * TAU * GULLS.BobHz) * GULLS.BobStuds
	local tangent = Vector3.new(-math.sin(gull.Angle), 0, math.cos(gull.Angle)) * gull.Turn
	if now >= gull.Until then
		gull.Flapping = not gull.Flapping
		gull.Until = now + LifeCommon.range(rng, if gull.Flapping then GULLS.FlapSeconds else GULLS.GlideSeconds)
	end
	local flap = GULLS.GlideDeg
	if gull.Flapping then
		gull.Phase = (gull.Phase + dt * TAU * GULLS.FlapHz) % TAU
		flap = math.sin(gull.Phase) * GULLS.FlapDeg
	end
	local base = CFrame.new(x, y, z) * CFrame.Angles(0, yawOf(tangent), 0) * CFrame.Angles(0, 0, math.rad(GULLS.BankDeg) * gull.Turn)
	pose(gull.Rig, base, wings(flap))
end

-- Pigeons ------------------------------------------------------------------------------------------------------------

local function newPigeon(rig: Rigged, home: Vector3): Pigeon
	return {
		Rig = rig,
		Home = home,
		Position = home,
		Yaw = rng:NextNumber(0, TAU),
		State = "ground",
		Since = 0,
		From = home,
		To = home,
		Away = 0,
		PeckHz = LifeCommon.range(rng, PIGEONS.PeckHz),
		Seed = rng:NextNumber(0, 100),
		NextHop = os.clock() + LifeCommon.range(rng, PIGEONS.HopEverySeconds),
		HopFrom = nil,
		HopTo = nil,
		HopStart = 0,
		Phase = rng:NextNumber(0, TAU),
	}
end

local function spotNear(center: Vector3): Vector3
	local angle = rng:NextNumber(0, TAU)
	local reach = math.sqrt(rng:NextNumber()) * PIGEONS.FlockRadiusStuds
	return center + Vector3.new(math.cos(angle) * reach, 0, math.sin(angle) * reach)
end

local function resyncPigeons(camera: CFrame)
	local want = LifeCommon.count(Budgets.Pigeons)
	local ranked: { { Index: number, Distance: number } } = {}
	for index, spot in flockSpots do
		local distance = LifeCommon.flatDistance(spot, camera.Position)
		if distance <= PIGEONS.ShowStuds then
			table.insert(ranked, { Index = index, Distance = distance })
		end
	end
	table.sort(ranked, function(a, b)
		return a.Distance < b.Distance
	end)
	local keep: { [number]: number } = {}
	local left = want
	for _, entry in ranked do
		if left <= 0 then
			break
		end
		local count = math.min(PIGEONS.MaxPerFlock, left)
		keep[entry.Index] = count
		left -= count
	end
	local folder = LifeCommon.folder("Pigeons")
	for index, flock in flocks do
		if not keep[index] then
			for _, pigeon in flock.Pigeons do
				pigeon.Rig.Model:Destroy()
			end
			flocks[index] = nil
		end
	end
	for index, count in keep do
		local flock = flocks[index]
		if not flock then
			flock = { Index = index, Center = flockSpots[index], Pigeons = {} }
			flocks[index] = flock
		end
		local list = (flock :: Flock).Pigeons
		while #list > count do
			local pigeon = table.remove(list) :: Pigeon
			pigeon.Rig.Model:Destroy()
		end
		while #list < count do
			local rig = rigged(PIGEONS.Template, folder)
			if not rig then
				break
			end
			table.insert(list, newPigeon(rig, spotNear((flock :: Flock).Center)))
		end
	end
end

local function scatter(flock: Flock, threat: Vector3, now: number)
	for _, pigeon in flock.Pigeons do
		if pigeon.State ~= "ground" then
			continue
		end
		local away = Vector3.new(pigeon.Position.X - threat.X, 0, pigeon.Position.Z - threat.Z)
		if away.Magnitude < 1e-3 then
			away = Vector3.new(1, 0, 0)
		end
		local spread = math.rad(rng:NextNumber(-PIGEONS.FleeSpreadDeg, PIGEONS.FleeSpreadDeg))
		local direction = CFrame.Angles(0, spread, 0):VectorToWorldSpace(away.Unit)
		pigeon.State = "flee"
		pigeon.Since = now
		pigeon.From = pigeon.Position
		pigeon.To = pigeon.Position + direction * LifeCommon.range(rng, PIGEONS.FleeStuds) + Vector3.yAxis * LifeCommon.range(rng, PIGEONS.FleeHeightStuds)
		pigeon.Away = LifeCommon.range(rng, PIGEONS.AwaySeconds)
	end
end

local function threatOf(flock: Flock, obstacles: { LifeCommon.Obstacle }): Vector3?
	for _, obstacle in obstacles do
		local distance = LifeCommon.flatDistance(obstacle.Position, flock.Center)
		local speed = Vector3.new(obstacle.Velocity.X, 0, obstacle.Velocity.Z).Magnitude
		if obstacle.Vehicle and distance <= PIGEONS.ScatterStuds and speed >= PIGEONS.ScatterSpeedStuds then
			return obstacle.Position
		end
		if not obstacle.Vehicle and distance <= PIGEONS.FootStuds + PIGEONS.FlockRadiusStuds then
			return obstacle.Position
		end
	end
	return nil
end

local function stepPigeon(pigeon: Pigeon, dt: number, now: number)
	local turns: { [string]: CFrame }
	local since = now - pigeon.Since
	local flapping = false
	if pigeon.State == "flee" then
		local share = math.clamp(since / PIGEONS.FleeSeconds, 0, 1)
		local eased = 1 - (1 - share) ^ 2
		local before = pigeon.Position
		pigeon.Position = pigeon.From:Lerp(pigeon.To, eased)
		local moved = pigeon.Position - before
		if Vector3.new(moved.X, 0, moved.Z).Magnitude > 1e-3 then
			pigeon.Yaw = yawOf(moved)
		end
		flapping = true
		if share >= 1 then
			pigeon.State = "away"
			pigeon.Since = now
		end
	elseif pigeon.State == "away" then
		local angle = since * TAU / PIGEONS.AwayCircleSeconds + pigeon.Seed
		local center = pigeon.To
		pigeon.Position = center + Vector3.new(math.cos(angle) * PIGEONS.AwayCircleStuds, 0, math.sin(angle) * PIGEONS.AwayCircleStuds)
		pigeon.Yaw = yawOf(Vector3.new(-math.sin(angle), 0, math.cos(angle)))
		flapping = true
		if since >= pigeon.Away then
			pigeon.State = "land"
			pigeon.Since = now
			pigeon.From = pigeon.Position
		end
	elseif pigeon.State == "land" then
		local share = math.clamp(since / PIGEONS.LandSeconds, 0, 1)
		local mid = (pigeon.From + pigeon.Home) / 2 + Vector3.yAxis * PIGEONS.LandArcStuds
		local u = 1 - share
		local before = pigeon.Position
		pigeon.Position = pigeon.From * (u * u) + mid * (2 * u * share) + pigeon.Home * (share * share)
		local moved = pigeon.Position - before
		if Vector3.new(moved.X, 0, moved.Z).Magnitude > 1e-3 then
			pigeon.Yaw = yawOf(moved)
		end
		flapping = share < PIGEONS.LandFlapShare
		if share >= 1 then
			pigeon.State = "ground"
			pigeon.Position = pigeon.Home
			pigeon.NextHop = now + LifeCommon.range(rng, PIGEONS.HopEverySeconds)
		end
	end
	if flapping then
		pigeon.Phase = (pigeon.Phase + dt * TAU * PIGEONS.FlapHz) % TAU
		turns = wings(math.sin(pigeon.Phase) * PIGEONS.FlapDeg)
	else
		local sweep = math.rad(PIGEONS.FoldSweepDeg)
		turns = { WingL = CFrame.Angles(0, sweep, 0), WingR = CFrame.Angles(0, -sweep, 0) }
	end
	if pigeon.State == "ground" then
		local hopFrom, hopTo = pigeon.HopFrom, pigeon.HopTo
		if hopFrom and hopTo then
			local share = math.clamp((now - pigeon.HopStart) / PIGEONS.HopSeconds, 0, 1)
			pigeon.Position = hopFrom:Lerp(hopTo, share) + Vector3.yAxis * (math.sin(share * math.pi) * PIGEONS.HopLiftStuds)
			if share >= 1 then
				pigeon.HopFrom, pigeon.HopTo = nil, nil
				pigeon.Home = hopTo
				pigeon.Position = hopTo
			end
		elseif now >= pigeon.NextHop then
			local center = pigeon.Home
			local target = spotNear(center)
			local step = target - center
			if step.Magnitude > PIGEONS.HopStuds then
				target = center + step.Unit * PIGEONS.HopStuds
			end
			pigeon.HopFrom, pigeon.HopTo, pigeon.HopStart = center, target, now
			if (target - center).Magnitude > 1e-3 then
				pigeon.Yaw = yawOf(target - center)
			end
			pigeon.NextHop = now + LifeCommon.range(rng, PIGEONS.HopEverySeconds)
		end
		local peck = math.max(0, math.sin((now + pigeon.Seed) * TAU * pigeon.PeckHz)) ^ 4 * PIGEONS.PeckDeg
		turns.Head = CFrame.Angles(-math.rad(peck), 0, 0)
	end
	pose(pigeon.Rig, CFrame.new(pigeon.Position) * CFrame.Angles(0, pigeon.Yaw, 0), turns)
end

-- Boats --------------------------------------------------------------------------------------------------------------

local function catmull(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: number): Vector3
	local t2, t3 = t * t, t * t * t
	return 0.5 * ((2 * p1) + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2 + (3 * p1 - p0 - 3 * p2 + p3) * t3)
end

local function buildRoutes()
	for _, row in BOATS.Routes do
		local corners: { Vector3 } = {}
		for _, point in row.Points do
			table.insert(corners, Vector3.new(point[1], World.WaterY, point[2]))
		end
		local count = #corners
		local points: { Vector3 } = {}
		for index = 1, count do
			local p0, p1 = corners[(index - 2) % count + 1], corners[index]
			local p2, p3 = corners[index % count + 1], corners[(index + 1) % count + 1]
			local pieces = math.max(2, math.ceil((p2 - p1).Magnitude / BOATS.CurveStepStuds))
			for piece = 0, pieces - 1 do
				table.insert(points, catmull(p0, p1, p2, p3, piece / pieces))
			end
		end
		local along = { 0 }
		local total = 0
		for index = 1, #points do
			total += (points[index % #points + 1] - points[index]).Magnitude
			along[index + 1] = total
		end
		table.insert(routes, { Points = points, Along = along, Length = total })
	end
end

local function routeAt(route: { Points: { Vector3 }, Along: { number }, Length: number }, s: number): (Vector3, Vector3)
	local distance = s % route.Length
	local points, along = route.Points, route.Along
	local low, high = 1, #points
	while low < high do
		local mid = (low + high + 1) // 2
		if along[mid] <= distance then
			low = mid
		else
			high = mid - 1
		end
	end
	local a, b = points[low], points[low % #points + 1]
	local span = along[low + 1] - along[low]
	local share = if span > 0 then (distance - along[low]) / span else 0
	return a:Lerp(b, share), (b - a).Unit
end

local function resyncBoats()
	local want = LifeCommon.count(Budgets.Boats)
	local folder = LifeCommon.folder("Boats")
	while #boats > want do
		local boat = table.remove(boats) :: Boat
		boat.Model:Destroy()
	end
	while #boats < want and #routes > 0 do
		local index = #boats
		local name = BOATS.Templates[index % #BOATS.Templates + 1]
		local template = LifeCommon.template(Life.Folder, name)
		if not (template and template:IsA("Model")) then
			return
		end
		local model = template:Clone()
		model.Parent = folder
		local route = index % #routes + 1
		table.insert(boats, {
			Model = model,
			Route = route,
			S = rng:NextNumber(0, routes[route].Length),
			Speed = LifeCommon.range(rng, BOATS.SpeedStuds),
			Seed = rng:NextNumber(0, 100),
		})
	end
end

local function stepBoat(boat: Boat, dt: number, now: number, camera: CFrame)
	local route = routes[boat.Route]
	boat.S = (boat.S + boat.Speed * dt) % route.Length
	local position, forward = routeAt(route, boat.S)
	local shown = LifeCommon.flatDistance(position, camera.Position) <= BOATS.ShowStuds
	boat.Model.Parent = if shown then LifeCommon.folder("Boats") else nil
	if not shown then
		return
	end
	local phase = (now + boat.Seed) * TAU * BOATS.BobHz
	local base = CFrame.new(position + Vector3.yAxis * math.sin(phase) * BOATS.BobStuds)
		* CFrame.Angles(0, yawOf(forward), 0)
		* CFrame.Angles(math.rad(math.sin(phase * BOATS.PitchRate) * BOATS.PitchDeg), 0, math.rad(math.sin(phase * BOATS.RollRate) * BOATS.RollDeg))
	boat.Model:PivotTo(base)
end

-- Blimp and flags ----------------------------------------------------------------------------------------------------

local function stepBlimp()
	local model = blimp
	if not model then
		return
	end
	local now = workspace:GetServerTimeNow()
	local angle = now / BLIMP.LapSeconds * TAU
	local center = BLIMP.Center
	local position = Vector3.new(center[1] + math.cos(angle) * BLIMP.RadiusStuds, BLIMP.Y + math.sin(now * TAU * BLIMP.BobHz) * BLIMP.BobStuds, center[2] + math.sin(angle) * BLIMP.RadiusStuds)
	local tangent = Vector3.new(-math.sin(angle), 0, math.cos(angle))
	model:PivotTo(CFrame.new(position) * CFrame.Angles(0, yawOf(tangent), 0) * CFrame.Angles(math.rad(math.sin(now * TAU * BLIMP.BobHz * BLIMP.PitchRate) * BLIMP.PitchDeg), 0, 0))
end

local function addFlag(item: Instance)
	if not item:IsA("BasePart") or flags[item] then
		return
	end
	local hinge = item:GetAttribute("Hinge")
	flags[item] = {
		Part = item,
		Rest = item.CFrame,
		Hinge = CFrame.new(if typeof(hinge) == "Vector3" then hinge else Vector3.new(-item.Size.X / 2, 0, 0)),
		Seed = rng:NextNumber(0, 100),
	}
end

local function stepFlags(now: number, camera: CFrame)
	local wind = workspace.GlobalWind.Magnitude / FLAGS.WindFull
	for part, flag in flags do
		if not part.Parent then
			flags[part] = nil
			continue
		end
		if LifeCommon.flatDistance(flag.Rest.Position, camera.Position) > FLAGS.ShowStuds then
			continue
		end
		local sway = math.sin((now + flag.Seed) * TAU * FLAGS.SwayHz) * FLAGS.SwayDeg + math.sin((now + flag.Seed) * TAU * FLAGS.FlutterHz) * FLAGS.FlutterDeg
		local turn = CFrame.Angles(0, math.rad(sway * math.min(wind, FLAGS.WindMaxShare)), 0)
		table.insert(frameParts, part)
		table.insert(frameCFrames, flag.Rest * flag.Hinge * turn * flag.Hinge:Inverse())
	end
end

function Wildlife.setup()
	local levels = RoadLayout.levels(World)
	local ids: { string } = {}
	for _, row in RoadPlan.Roads do
		table.insert(ids, row.Id)
	end
	local decks = RoadLayout.decks(World, ids, RoadPlan.PointLimits)
	local curb = World.RoadBuild.CurbWidthStuds
	for _, row in PIGEONS.Flocks do
		for _, deck in decks do
			if deck.Id == row.Road and deck.Shape == "rect" then
				local x, z = RoadLayout.point(deck, row.T, row.Side * (deck.Half + curb + (World.SidewalkWidth - curb) / 2))
				table.insert(flockSpots, Vector3.new(x, levels.WalkTop, z))
				break
			end
		end
	end
	buildRoutes()
	local template = LifeCommon.template(Life.Folder, BLIMP.Template)
	if template and template:IsA("Model") then
		local model = template:Clone()
		model.Parent = LifeCommon.folder("Sky")
		blimp = model
	end
	for _, item in CollectionService:GetTagged(FLAGS.Tag) do
		addFlag(item)
	end
	table.insert(connections, CollectionService:GetInstanceAddedSignal(FLAGS.Tag):Connect(addFlag))
	table.insert(connections, CollectionService:GetInstanceRemovedSignal(FLAGS.Tag):Connect(function(item: Instance)
		flags[item :: BasePart] = nil
	end))
end

function Wildlife.step(dt: number, now: number)
	local camera = LifeCommon.camera()
	if now - lastSync >= Life.ResyncSeconds or lastSync == 0 then
		lastSync = now
		resyncGulls()
		resyncPigeons(camera)
		resyncBoats()
	end
	table.clear(frameParts)
	table.clear(frameCFrames)
	for _, gull in gulls do
		stepGull(gull, dt, now)
	end
	local obstacles = LifeCommon.obstacles()
	for _, flock in flocks do
		local threat = threatOf(flock, obstacles)
		if threat then
			scatter(flock, threat, now)
		end
		for _, pigeon in flock.Pigeons do
			stepPigeon(pigeon, dt, now)
		end
	end
	stepFlags(now, camera)
	if #frameParts > 0 then
		workspace:BulkMoveTo(frameParts, frameCFrames, Enum.BulkMoveMode.FireCFrameChanged)
	end
	for _, boat in boats do
		stepBoat(boat, dt, now, camera)
	end
	stepBlimp()
end

function Wildlife.stop()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	for _, gull in gulls do
		gull.Rig.Model:Destroy()
	end
	table.clear(gulls)
	for _, flock in flocks do
		for _, pigeon in flock.Pigeons do
			pigeon.Rig.Model:Destroy()
		end
	end
	table.clear(flocks)
	for _, boat in boats do
		boat.Model:Destroy()
	end
	table.clear(boats)
	if blimp then
		blimp:Destroy()
		blimp = nil
	end
	for part, flag in flags do
		if part.Parent then
			part.CFrame = flag.Rest
		end
	end
	table.clear(flags)
end

function Wildlife.report(): { [string]: any }
	local pigeons, scattered = 0, 0
	for _, flock in flocks do
		for _, pigeon in flock.Pigeons do
			pigeons += 1
			if pigeon.State ~= "ground" then
				scattered += 1
			end
		end
	end
	local flagCount = 0
	for _ in flags do
		flagCount += 1
	end
	return {
		Gulls = #gulls,
		GullsTarget = LifeCommon.count(Budgets.Gulls),
		Pigeons = pigeons,
		PigeonsTarget = LifeCommon.count(Budgets.Pigeons),
		Scattered = scattered,
		Flocks = #flockSpots,
		Boats = #boats,
		BoatsTarget = LifeCommon.count(Budgets.Boats),
		Blimp = if blimp then { blimp:GetPivot().Position.X, blimp:GetPivot().Position.Y, blimp:GetPivot().Position.Z } else nil,
		Flags = flagCount,
	}
end

return Wildlife

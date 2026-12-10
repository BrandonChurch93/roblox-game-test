--!strict
-- Client traffic on the lanes of the built roads, and parked cars along the curbs. Cars keep right, stop at every stop
-- bar, take one junction at a time, turn back before a ring road or a dead end, and brake for players and each other.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local RoadLayout = require(Shared.RoadLayout)
local RoadPlan = require(Shared.RoadPlan) :: any
local TrafficLanes = require(Shared.TrafficLanes)
local Budgets = require(Shared.Config.Budgets) :: any
local Life = require(Shared.Config.Life) :: any
local RaceLines = require(Shared.Config.RaceLines) :: any
local World = require(Shared.Config.World) :: any
local LifeCommon = require(script.Parent.LifeCommon)

local Traffic = {}

type Road = TrafficLanes.Road
type Node = TrafficLanes.Node
type Exit = TrafficLanes.Exit

type Path = {
	Points: { Vector2 },
	Along: { number },
	Length: number,
	-- Past this distance the path is a curve driven at CurveSpeed.
	CurveFrom: number?,
	CurveSpeed: number,
	Stop: boolean,
	Hold: string?,
	After: { Road: Road, Dir: number, T: number }?,
}

type Car = {
	Id: number,
	Part: BasePart,
	Length: number,
	Width: number,
	HalfY: number,
	Road: Road,
	Dir: number,
	T: number,
	Path: Path,
	S: number,
	Speed: number,
	Node: Node?,
	TurnBack: boolean,
	Waiting: boolean,
	WaitSince: number,
	Exit: Exit?,
	Held: string?,
	StillSince: number,
	YieldSince: number?,
	CrowdSince: number?,
	Position: Vector2,
	Forward: Vector2,
	Yaw: number,
	Fade: number,
	Leaving: boolean,
	Ghost: boolean,
	-- Leaving to give way to the player fades at once; any other leave holds solid while near and in view.
	ForPlayer: boolean,
	InView: boolean,
}

type Parked = { Spot: TrafficLanes.Spot, Part: BasePart, Fade: number, Leaving: boolean }

local CONFIG = Life.Traffic
local PARKED = Life.Parked
local NOSE = CFrame.Angles(0, math.rad(CONFIG.NoseYawDeg), 0)

local graph: TrafficLanes.Graph? = nil
local deckTop = 0
local spots: { TrafficLanes.Spot } = {}
local cars: { Car } = {}
local parked: { [TrafficLanes.Spot]: Parked } = {}
local holders: { [string]: Car } = {}
local rng = Random.new()
local nextId = 0
local lastSync = 0
local roadWeights: { number } = {}
local frameParts: { BasePart } = {}
local frameCFrames: { CFrame } = {}

local function pathOf(points: { Vector2 }): Path
	local along = { 0 }
	local total = 0
	for index = 2, #points do
		total += (points[index] - points[index - 1]).Magnitude
		along[index] = total
	end
	return { Points = points, Along = along, Length = total, CurveFrom = nil, CurveSpeed = CONFIG.CruiseStuds, Stop = false, Hold = nil, After = nil }
end

local function sample(path: Path, s: number): (Vector2, Vector2)
	local points, along = path.Points, path.Along
	local count = #points
	if count == 1 then
		return points[1], Vector2.new(0, -1)
	end
	local index = 1
	while index < count - 1 and along[index + 1] < s do
		index += 1
	end
	local a, b = points[index], points[index + 1]
	local span = along[index + 1] - along[index]
	local share = if span > 0 then math.clamp((s - along[index]) / span, 0, 1) else 1
	local direction = b - a
	return a:Lerp(b, share), if direction.Magnitude > 1e-6 then direction.Unit else Vector2.new(0, -1)
end

local function templateOf(name: string): BasePart?
	local found = LifeCommon.template(CONFIG.Folder, name)
	return if found and found:IsA("BasePart") then found else nil
end

local function newPart(rng2: Random, folder: Folder): (BasePart?, string)
	local name = CONFIG.Models[LifeCommon.pick(rng2, CONFIG.Weights)]
	local template = templateOf(name)
	if not template then
		return nil, name
	end
	local part: BasePart
	local tints = CONFIG.Tints
	if CONFIG.TintModels[name] and template:IsA("MeshPart") then
		-- The pack's cars share one texture atlas, so a MeshPart cannot be repainted; a file mesh's VertexColor tints it.
		-- Four in five blue cars read as one car repeated (loop pass 1, life 5).
		local tint = tints[rng2:NextInteger(1, #tints)]
		local shell = Instance.new("Part")
		shell.Name = template.Name
		shell.Size = template.Size
		shell.Anchored = true
		shell.CanCollide = template.CanCollide
		shell.CanQuery = template.CanQuery
		shell.CanTouch = false
		shell.CastShadow = template.CastShadow
		shell.Material = template.Material
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.FileMesh
		mesh.MeshId = template.MeshId
		mesh.TextureId = template.TextureID
		mesh.Scale = template.Size / template.MeshSize
		mesh.VertexColor = Vector3.new(tint[1], tint[2], tint[3])
		mesh.Parent = shell
		part = shell
	else
		part = template:Clone()
	end
	part.Transparency = 1
	part.Parent = folder
	return part, name
end

local function release(car: Car)
	local held = car.Held
	if held and holders[held] == car then
		holders[held] = nil
	end
	car.Held = nil
end

local function leave(car: Car, ghost: boolean, forPlayer: boolean?)
	if car.Leaving then
		return
	end
	car.Leaving = true
	car.Ghost = ghost
	car.ForPlayer = forPlayer == true
	release(car)
	if ghost then
		car.Part.CanCollide = false
	end
end

-- The stretch from where the car is to where it next stops or turns back.
local function planDrive(car: Car)
	local g = graph :: TrafficLanes.Graph
	local crossing, barT = TrafficLanes.ahead(g, car.Road, car.Dir, car.T)
	local here = TrafficLanes.lanePoint(g, car.Road, car.Dir, car.T)
	car.Node = if crossing then crossing.Node else nil
	car.TurnBack = crossing == nil
	car.Exit = nil
	if crossing or car.Road.TurnBar[car.Dir] then
		local stopT = (barT :: number) - car.Dir * (car.Length / 2 + CONFIG.StopClearStuds)
		if (stopT - car.T) * car.Dir < 0 then
			stopT = car.T
		end
		local path = pathOf({ here, TrafficLanes.lanePoint(g, car.Road, car.Dir, stopT) })
		path.Stop = true
		car.Path = path
		car.T = stopT
		return
	end
	local startT = TrafficLanes.uturnStart(car.Road, car.Dir)
	local points = { here }
	for _, point in TrafficLanes.uturn(g, car.Road, car.Dir, startT, CONFIG.CurveStepStuds) do
		table.insert(points, point)
	end
	local path = pathOf(points)
	path.CurveFrom = (points[2] - here).Magnitude
	path.CurveSpeed = CONFIG.UTurnStuds
	path.After = { Road = car.Road, Dir = -car.Dir, T = startT }
	car.Path = path
end

local function laneClear(at: Vector2, except: Car): boolean
	for _, other in cars do
		if other ~= except and not (other.Leaving and other.Fade > 0) and (other.Position - at).Magnitude < CONFIG.ExitClearStuds then
			return false
		end
	end
	return true
end

local function chooseExit(car: Car): Exit?
	local node = car.Node
	if not node then
		return nil
	end
	local exits = TrafficLanes.exits(node, car.Road, car.Dir)
	if #exits == 0 then
		return nil
	end
	local straight: Exit? = nil
	local turns: { Exit } = {}
	for _, exit in exits do
		if exit.Straight then
			straight = exit
		else
			table.insert(turns, exit)
		end
	end
	if straight and (#turns == 0 or rng:NextNumber() < CONFIG.StraightShare) then
		return straight
	end
	return turns[rng:NextInteger(1, #turns)]
end

-- After the wait at a stop bar: into the junction when it and the way out are free, or round the U-turn.
local function tryGo(car: Car, now: number)
	if now - car.WaitSince < CONFIG.StopSeconds then
		return
	end
	local g = graph :: TrafficLanes.Graph
	local here = car.Path.Points[#car.Path.Points]
	if car.TurnBack then
		local key = `{car.Road.Index}:{car.Dir}`
		if holders[key] then
			return
		end
		local startT = TrafficLanes.uturnStart(car.Road, car.Dir)
		local turn = TrafficLanes.uturn(g, car.Road, car.Dir, startT, CONFIG.CurveStepStuds)
		local points = { here }
		for _, point in turn do
			table.insert(points, point)
		end
		local path = pathOf(points)
		path.CurveFrom = (points[2] - here).Magnitude
		path.CurveSpeed = CONFIG.UTurnStuds
		path.Hold = key
		path.After = { Road = car.Road, Dir = -car.Dir, T = startT }
		holders[key] = car
		car.Held = key
		car.Path, car.S, car.Waiting = path, 0, false
		return
	end
	local node = car.Node :: Node
	if holders[node.Key] then
		return
	end
	car.Exit = car.Exit or chooseExit(car)
	local exit = car.Exit
	if not exit then
		leave(car, false)
		return
	end
	local through, endT = TrafficLanes.through(g, node, car.Road, car.Dir, exit, CONFIG.CurveStepStuds)
	if not laneClear(through[#through], car) then
		return
	end
	local points = { here }
	for _, point in through do
		table.insert(points, point)
	end
	local path = pathOf(points)
	if not exit.Straight then
		path.CurveFrom = (points[2] - here).Magnitude
		path.CurveSpeed = CONFIG.TurnStuds
	end
	path.Hold = node.Key
	path.After = { Road = exit.Road, Dir = exit.Dir, T = endT }
	holders[node.Key] = car
	car.Held = node.Key
	car.Path, car.S, car.Waiting = path, 0, false
end

local function finishPath(car: Car, now: number)
	local path = car.Path
	if path.Stop then
		if not car.Waiting then
			car.Waiting = true
			car.WaitSince = now
		end
		return
	end
	local after = path.After
	if after then
		release(car)
		car.Road, car.Dir, car.T = after.Road, after.Dir, after.T
	end
	car.S = 0
	planDrive(car)
end

-- How far ahead the nose may go before it must stop, for anything in its lane: other cars, players, players' cars.
local function clearAhead(car: Car, obstacles: { LifeCommon.Obstacle }): (number, boolean)
	local best = math.huge
	local byPlayer = false
	local forward = car.Forward
	local across = Vector2.new(-forward.Y, forward.X)
	for _, other in cars do
		-- A leaving car still drawn solid stays an obstacle, so no one drives through it while it waits to fade out of view.
		if other == car or ((other.Leaving or other.Ghost) and other.Fade > 0) then
			continue
		end
		local offset = other.Position - car.Position
		local ahead = offset:Dot(forward)
		if ahead > 0 and ahead < CONFIG.LookAheadStuds + car.Length then
			local side = math.abs(offset:Dot(across))
			if side < CONFIG.LaneCheckStuds + other.Width / 2 then
				best = math.min(best, ahead - (car.Length + other.Length) / 2 - CONFIG.FollowGapStuds)
			end
		end
	end
	for _, obstacle in obstacles do
		local offset = Vector2.new(obstacle.Position.X, obstacle.Position.Z) - car.Position
		local ahead = offset:Dot(forward)
		if ahead > -car.Length / 2 and ahead < CONFIG.PlayerLookStuds + car.Length / 2 then
			local side = math.abs(offset:Dot(across))
			if side < CONFIG.PlayerCheckStuds + obstacle.Radius then
				local room = ahead - car.Length / 2 - obstacle.Radius - CONFIG.PlayerGapStuds
				if room < best then
					best = room
					byPlayer = true
				end
			end
		end
	end
	return best, byPlayer
end

-- A player's car close behind or beside a car: the car is in its way, moving or not, as a car at cruise speed holds up a
-- racer behind it as long as a parked one does (H7).
local function blocking(car: Car, obstacles: { LifeCommon.Obstacle }): boolean
	local across = Vector2.new(-car.Forward.Y, car.Forward.X)
	for _, obstacle in obstacles do
		if not obstacle.Vehicle then
			continue
		end
		local offset = Vector2.new(obstacle.Position.X, obstacle.Position.Z) - car.Position
		local behind = -offset:Dot(car.Forward)
		if offset.Magnitude < CONFIG.YieldRadiusStuds + car.Length / 2 and behind > -car.Length / 2 then
			return true
		end
		if behind > 0 and behind < CONFIG.TailStuds + car.Length / 2 and math.abs(offset:Dot(across)) < CONFIG.PlayerCheckStuds + obstacle.Radius then
			return true
		end
	end
	return false
end

local function stepCar(car: Car, dt: number, now: number, obstacles: { LifeCommon.Obstacle })
	if car.Leaving then
		-- A car fading in plain view drew half see through with doubled outlines (loop pass 1, life 5): unless it gives way to the player, it waits until it is out of view.
		if car.ForPlayer or not car.InView then
			car.Fade = LifeCommon.fadeStep(car.Fade, 1, dt)
		end
		car.Speed = math.max(0, car.Speed - CONFIG.BrakeStuds * dt)
	else
		car.Fade = LifeCommon.fadeStep(car.Fade, 0, dt)
		if car.Waiting then
			car.Speed = 0
			tryGo(car, now)
		end
		if not car.Waiting then
			local path = car.Path
			local limit = CONFIG.CruiseStuds
			local curveFrom = path.CurveFrom
			if curveFrom then
				local toCurve = curveFrom - car.S
				limit = if toCurve <= 0 then path.CurveSpeed else math.min(limit, math.sqrt(path.CurveSpeed ^ 2 + 2 * CONFIG.BrakeStuds * toCurve))
			end
			if path.Stop then
				limit = math.min(limit, math.sqrt(2 * CONFIG.BrakeStuds * math.max(path.Length - car.S, 0)))
			end
			local room, byPlayer = clearAhead(car, obstacles)
			if room < math.huge then
				limit = math.min(limit, math.sqrt(2 * CONFIG.BrakeStuds * math.max(room, 0)))
			end
			car.Speed = math.min(car.Speed + CONFIG.AccelStuds * dt, limit)
			car.S = math.min(car.S + car.Speed * dt, path.Length)
			if car.S >= path.Length - 1e-3 then
				finishPath(car, now)
			end
			if byPlayer and car.Speed < CONFIG.StillStuds then
				car.YieldSince = car.YieldSince or now
			else
				car.YieldSince = nil
			end
		end
		if car.Speed > CONFIG.StillStuds then
			car.StillSince = now
		end
		if blocking(car, obstacles) then
			car.CrowdSince = car.CrowdSince or now
		else
			car.CrowdSince = nil
		end
		local yielded, crowded = car.YieldSince, car.CrowdSince
		if (crowded and now - crowded > CONFIG.YieldSeconds) or (yielded and now - yielded > CONFIG.YieldSeconds) then
			leave(car, true, true)
		elseif now - car.StillSince > CONFIG.StuckSeconds then
			leave(car, true)
		end
	end
	local position, forward = sample(car.Path, car.S)
	car.Position = position
	if not car.Waiting then
		car.Forward = forward
	end
	local want = math.atan2(-car.Forward.X, -car.Forward.Y)
	car.Yaw = LifeCommon.angleLerp(car.Yaw, want, 1 - math.exp(-CONFIG.YawSharpness * dt))
	car.Part.Transparency = car.Fade
end

local function openSpot(road: Road, dir: number): number?
	local stretches = TrafficLanes.open(road, dir, CONFIG.SpawnJunctionClearStuds)
	local total = 0
	for _, stretch in stretches do
		total += stretch[2] - stretch[1]
	end
	if total <= 0 then
		return nil
	end
	local roll = rng:NextNumber(0, total)
	for _, stretch in stretches do
		local span = stretch[2] - stretch[1]
		if roll <= span then
			return stretch[1] + roll
		end
		roll -= span
	end
	return nil
end

local function spawnCar(camera: CFrame, folder: Folder): Car?
	local g = graph :: TrafficLanes.Graph
	for _ = 1, CONFIG.SpawnTries do
		local road = g.Roads[LifeCommon.pick(rng, roadWeights)]
		local dir = if rng:NextNumber() < 0.5 then 1 else -1
		local t = openSpot(road, dir)
		if not t then
			continue
		end
		local at = TrafficLanes.lanePoint(g, road, dir, t)
		local position = Vector3.new(at.X, deckTop, at.Y)
		local distance = LifeCommon.flatDistance(position, camera.Position)
		if distance > CONFIG.SpawnMaxStuds or distance < Life.SpawnMinStuds or (distance < Life.SpawnInViewStuds and LifeCommon.inView(camera, position)) then
			continue
		end
		local crowded = false
		for _, other in cars do
			if (other.Position - at).Magnitude < CONFIG.SpawnGapStuds then
				crowded = true
				break
			end
		end
		if crowded then
			continue
		end
		local part = newPart(rng, folder)
		if not part then
			return nil
		end
		nextId += 1
		local heading = TrafficLanes.heading(road, dir)
		local car: Car = {
			Id = nextId,
			Part = part,
			Length = part.Size.Z,
			Width = part.Size.X,
			HalfY = part.Size.Y / 2,
			Road = road,
			Dir = dir,
			T = t,
			Path = pathOf({ at }),
			S = 0,
			Speed = CONFIG.CruiseStuds * CONFIG.SpawnSpeedShare,
			Node = nil,
			TurnBack = false,
			Waiting = false,
			WaitSince = 0,
			Exit = nil,
			Held = nil,
			StillSince = os.clock(),
			YieldSince = nil,
			CrowdSince = nil,
			Position = at,
			Forward = heading,
			Yaw = math.atan2(-heading.X, -heading.Y),
			Fade = 1,
			Leaving = false,
			Ghost = false,
			ForPlayer = false,
			InView = false,
		}
		planDrive(car)
		table.insert(cars, car)
		return car
	end
	return nil
end

local function parkedPart(spot: TrafficLanes.Spot, folder: Folder): BasePart?
	local seeded = Random.new(math.floor(spot.X * 7 + spot.Z * 13))
	local part = newPart(seeded, folder)
	if not part then
		return nil
	end
	local g = graph :: TrafficLanes.Graph
	local x, z = g.Layout.point(spot.Road.Deck, spot.T, spot.CurbOffset - spot.Side * part.Size.X / 2)
	part.CFrame = CFrame.new(x, deckTop + part.Size.Y / 2, z) * CFrame.Angles(0, spot.Yaw, 0) * NOSE
	return part
end

local function resyncParked(camera: CFrame)
	local folder = LifeCommon.folder("Parked")
	local want = LifeCommon.count(Budgets.ParkedCars)
	local ranked: { { Spot: TrafficLanes.Spot, Distance: number } } = {}
	for _, spot in spots do
		local distance = LifeCommon.flatDistance(Vector3.new(spot.X, 0, spot.Z), camera.Position)
		if distance <= PARKED.ShowStuds then
			table.insert(ranked, { Spot = spot, Distance = distance })
		end
	end
	table.sort(ranked, function(a, b)
		return a.Distance < b.Distance
	end)
	local keep: { [TrafficLanes.Spot]: boolean } = {}
	for index = 1, math.min(want, #ranked) do
		local spot = ranked[index].Spot
		keep[spot] = true
		local entry = parked[spot]
		if entry then
			entry.Leaving = false
		else
			local part = parkedPart(spot, folder)
			if part then
				parked[spot] = { Spot = spot, Part = part, Fade = 1, Leaving = false }
			end
		end
	end
	for spot, entry in parked do
		if not keep[spot] then
			entry.Leaving = true
		end
	end
end

function Traffic.setup()
	graph = TrafficLanes.build(World, RoadPlan, RoadLayout, CONFIG.Kinds, CONFIG.DeadEndClearStuds)
	deckTop = RoadLayout.levels(World).DeckTop
	local g = graph :: TrafficLanes.Graph
	table.clear(roadWeights)
	for _, road in g.Roads do
		table.insert(roadWeights, road.T1 - road.T0)
	end
	local taxis: { { number } } = {}
	for _, stand in World.JobPoints.Taxi.Stands do
		table.insert(taxis, stand.At)
	end
	local keepClear: { [string]: { { number } } } = {}
	for _, row in World.Roads do
		if row.KeepClear then
			keepClear[row.Id] = row.KeepClear
		end
	end
	local lines: { { { number } } } = {}
	for _, line in RaceLines do
		table.insert(lines, line)
	end
	spots = TrafficLanes.parking(g, PARKED, PARKED.Kinds, taxis, keepClear, lines)
end

function Traffic.step(dt: number, now: number)
	if not graph then
		return
	end
	local camera = LifeCommon.camera()
	local obstacles = LifeCommon.obstacles()
	local folder = LifeCommon.folder("Traffic")
	local want = LifeCommon.count(Budgets.Traffic)
	local alive = 0
	for _, car in cars do
		if not car.Leaving then
			alive += 1
		end
	end
	if alive < want then
		spawnCar(camera, folder)
	elseif alive > want then
		local farthest: Car? = nil
		local far = -1
		for _, car in cars do
			local distance = (car.Position - Vector2.new(camera.Position.X, camera.Position.Z)).Magnitude
			if not car.Leaving and distance > far then
				farthest, far = car, distance
			end
		end
		if farthest then
			leave(farthest, false)
		end
	end
	table.clear(frameParts)
	table.clear(frameCFrames)
	for index = #cars, 1, -1 do
		local car = cars[index]
		local at = Vector3.new(car.Position.X, deckTop, car.Position.Y)
		car.InView = LifeCommon.flatDistance(at, camera.Position) < Life.SpawnInViewStuds and LifeCommon.inView(camera, at)
		stepCar(car, dt, now, obstacles)
		local distance = (car.Position - Vector2.new(camera.Position.X, camera.Position.Z)).Magnitude
		if distance > CONFIG.DespawnStuds and not car.Leaving then
			leave(car, false)
			car.Fade = 1
		end
		if car.Leaving and car.Fade >= 1 then
			release(car)
			car.Part:Destroy()
			table.remove(cars, index)
			continue
		end
		table.insert(frameParts, car.Part)
		table.insert(frameCFrames, CFrame.new(car.Position.X, deckTop + car.HalfY, car.Position.Y) * CFrame.Angles(0, car.Yaw, 0) * NOSE)
	end
	if #frameParts > 0 then
		workspace:BulkMoveTo(frameParts, frameCFrames, Enum.BulkMoveMode.FireCFrameChanged)
	end

	if now - lastSync >= Life.ResyncSeconds then
		lastSync = now
		resyncParked(camera)
	end
	for spot, entry in parked do
		entry.Fade = LifeCommon.fadeStep(entry.Fade, if entry.Leaving then 1 else 0, dt)
		entry.Part.Transparency = entry.Fade
		if entry.Leaving and entry.Fade >= 1 then
			entry.Part:Destroy()
			parked[spot] = nil
		end
	end
end

function Traffic.stop()
	for _, car in cars do
		car.Part:Destroy()
	end
	table.clear(cars)
	table.clear(holders)
	for _, entry in parked do
		entry.Part:Destroy()
	end
	table.clear(parked)
end

function Traffic.graph(): TrafficLanes.Graph?
	return graph
end

-- For the test bus: every car's lane state.
function Traffic.report(): { [string]: any }
	local list = {}
	local waiting, moving = 0, 0
	for _, car in cars do
		if car.Leaving then
			continue
		end
		if car.Waiting then
			waiting += 1
		elseif car.Speed > CONFIG.StillStuds then
			moving += 1
		end
		local road = car.Road
		local across = if road.Axis == "x" then car.Position.Y - road.Mid else car.Position.X - road.Mid
		table.insert(list, {
			Id = car.Id,
			Road = road.Id,
			Dir = car.Dir,
			At = { math.round(car.Position.X * 10) / 10, math.round(car.Position.Y * 10) / 10 },
			Across = math.round(across * 10) / 10,
			RightSide = across * road.Right * car.Dir > 0,
			Speed = math.round(car.Speed * 10) / 10,
			Waiting = car.Waiting,
			Node = if car.Node then car.Node.Key else nil,
			Turning = car.Path.CurveFrom ~= nil and car.S >= (car.Path.CurveFrom :: number),
			Held = car.Held,
		})
	end
	local shown = 0
	for _, entry in parked do
		if not entry.Leaving then
			shown += 1
		end
	end
	return {
		Target = LifeCommon.count(Budgets.Traffic),
		Count = #list,
		Moving = moving,
		Waiting = waiting,
		Cars = list,
		ParkedTarget = LifeCommon.count(Budgets.ParkedCars),
		Parked = shown,
		Spots = #spots,
	}
end

return Traffic

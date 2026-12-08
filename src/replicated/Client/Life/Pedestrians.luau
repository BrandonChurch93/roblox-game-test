--!strict
-- Client pedestrians on the sidewalk loops and the pier, some walking a pet (addendum 01, section 11). They step aside
-- for players, walk round what stands on the sidewalk, and wave at a car that honks.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Formulas = require(Shared.Formulas)
local PetLook = require(Shared.PetLook)
local RoadLayout = require(Shared.RoadLayout)
local RoadPlan = require(Shared.RoadPlan) :: any
local Sidewalks = require(Shared.Sidewalks)
local Zones = require(Shared.Zones)
local Budgets = require(Shared.Config.Budgets) :: any
local Life = require(Shared.Config.Life) :: any
local PersonBuild = require(Shared.Config.PersonBuild) :: any
local PetBuild = require(Shared.Config.PetBuild) :: any
local Pets = require(Shared.Config.Pets) :: any
local Rarities = require(Shared.Config.Rarities) :: any
local VehicleLooks = require(Shared.Config.VehicleLooks) :: any
local World = require(Shared.Config.World) :: any
local Client = script.Parent.Parent
local PersonRig = require(Client:WaitForChild("UI"):WaitForChild("PersonRig"))
local LifeCommon = require(script.Parent.LifeCommon)

local Pedestrians = {}

type Pet = {
	Id: string,
	Model: Model,
	Position: Vector3,
	Velocity: Vector3,
	Yaw: number,
	StepPhase: number,
	Hover: boolean,
	Side: number,
	Seed: number,
}

type Walker = {
	Rig: PersonRig.Rig,
	Look: string,
	Walk: Sidewalks.Walk,
	S: number,
	Dir: number,
	Speed: number,
	Pace: number,
	Offset: number,
	Avoid: number,
	AvoidGoal: number,
	AvoidUntil: number,
	NextProbe: number,
	Phase: number,
	Seed: number,
	PauseUntil: number?,
	WaveSince: number?,
	WaveFrom: Vector3?,
	Position: Vector3,
	Forward: Vector3,
	Yaw: number,
	Fade: number,
	ShownFade: number,
	Leaving: boolean,
	Pet: Pet?,
	Frame: number,
	FarTime: number,
}

local CONFIG = Life.Pedestrians
local MOTION = PersonBuild.Motion
local FOLLOW = PetBuild.Follow
local PET_MOTION = PetBuild.Motion
local TAU = 2 * math.pi
local HORN = VehicleLooks.CarSignals.HornAt
local SIDEWALK_ROOM = World.SidewalkWidth - World.RoadBuild.CurbWidthStuds

local walks: { Sidewalks.Walk } = {}
local walkers: { Walker } = {}
local petPool: { [string]: { string } } = {}
local rng = Random.new()
local lastSync = 0
local frame = 0
local probeParams = RaycastParams.new()
probeParams.FilterType = Enum.RaycastFilterType.Exclude
local connections: { RBXScriptConnection } = {}
local hornWatch: { [Instance]: RBXScriptConnection } = {}
local otherPets: () -> number = function()
	return 0
end

local function rx(deg: number): CFrame
	return CFrame.Angles(math.rad(deg), 0, 0)
end

local function rz(deg: number): CFrame
	return CFrame.Angles(0, 0, math.rad(deg))
end

-- The pets a pedestrian in a zone may walk: its district's pets of the allowed rarities.
local function poolFor(zone: string?): { string }
	local key = zone or ""
	local cached = petPool[key]
	if cached then
		return cached
	end
	local list: { string } = {}
	local district = zone and Budgets.PedestrianPets.ByZone[zone]
	for _, id in (district and Pets.ByDistrict[district]) or {} do
		local pet = Pets.ById[id]
		local rarity = pet and Rarities.ById[pet.Rarity]
		if rarity and rarity.Order <= Budgets.PedestrianPets.MaxRarityOrder then
			table.insert(list, id)
		end
	end
	petPool[key] = list
	return list
end

local function lateralLimits(walk: Sidewalks.Walk): (number, number)
	if walk.Kind == "block" then
		local middle = (CONFIG.WalkInsetStuds[1] + CONFIG.WalkInsetStuds[2]) / 2
		return -(middle - 1), SIDEWALK_ROOM - middle - 1
	end
	local far = 0
	for _, offset in walk.Offsets do
		far = math.max(far, math.abs(offset))
	end
	return -far - CONFIG.StepAsideStuds, far + CONFIG.StepAsideStuds
end

-- The pet walks on the open side: the curb side of a block walk, the middle of the pier. Toward the shopfronts or the
-- pier rail it clips into the wall.
local function petSide(walker: Walker): number
	if walker.Walk.Kind == "line" then
		return -walker.Dir * (if walker.Offset > 0 then 1 else -1)
	end
	return -walker.Dir
end

local function makePet(walker: Walker): Pet?
	local pool = poolFor(walker.Walk.Zone)
	if #pool == 0 then
		return nil
	end
	local id = pool[rng:NextInteger(1, #pool)]
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local folder = assets and assets:FindFirstChild(PetBuild.Folder)
	local template = folder and folder:FindFirstChild(id)
	if not (template and template:IsA("Model")) then
		return nil
	end
	local model = template:Clone()
	PetLook.apply(model, CONFIG.Pet.Finish, CONFIG.Pet.Size)
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			item.Anchored = true
			item.CanCollide = false
			item.CanQuery = false
			item.CanTouch = false
		end
	end
	local swim = model:GetAttribute("Swim")
	local floats = model:GetAttribute("Hover") == true or swim == true or (swim == nil and PET_MOTION.Swim.Rigs[model:GetAttribute("Rig") :: string] == true)
	model.Name = id
	model:SetAttribute("Pedestrian", true)
	model:PivotTo(CFrame.new(walker.Position))
	model.Parent = LifeCommon.folder("PedestrianPets")
	return {
		Id = id,
		Model = model,
		Position = walker.Position,
		Velocity = Vector3.zero,
		Yaw = walker.Yaw,
		StepPhase = rng:NextNumber(),
		Hover = floats,
		Side = petSide(walker),
		Seed = rng:NextNumber(0, 100),
	}
end

local function dropPet(walker: Walker)
	local pet = walker.Pet
	if pet then
		pet.Model:Destroy()
		walker.Pet = nil
	end
end

local function makeWalker(walk: Sidewalks.Walk, s: number): Walker?
	local look = CONFIG.Looks[rng:NextInteger(1, #CONFIG.Looks)]
	local rig = PersonRig.new(look, LifeCommon.folder("Pedestrians"))
	if not rig then
		return nil
	end
	for _, part in rig.Model:GetDescendants() do
		if part:IsA("BasePart") then
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
		end
	end
	PersonRig.setTransparency(rig, 1)
	local offset = if walk.Kind == "block" then rng:NextNumber(walk.Offsets[1], walk.Offsets[2]) else walk.Offsets[rng:NextInteger(1, #walk.Offsets)]
	local dir = if walk.Kind == "line" then (if offset > 0 then 1 else -1) else (if rng:NextNumber() < 0.5 then 1 else -1)
	local position, forward = Sidewalks.at(walk, s, offset)
	local pace = LifeCommon.range(rng, CONFIG.SpeedStuds)
	return {
		Rig = rig,
		Look = look,
		Walk = walk,
		S = s,
		Dir = dir,
		Speed = pace,
		Pace = pace,
		Offset = offset,
		Avoid = 0,
		AvoidGoal = 0,
		AvoidUntil = 0,
		NextProbe = 0,
		Phase = rng:NextNumber(0, TAU),
		Seed = rng:NextNumber(0, 1 / CONFIG.IdleLookHz),
		PauseUntil = nil,
		WaveSince = nil,
		WaveFrom = nil,
		Position = position,
		Forward = forward * dir,
		Yaw = math.atan2(-forward.X * dir, -forward.Z * dir),
		Fade = 1,
		ShownFade = 1,
		Leaving = false,
		Pet = nil,
		Frame = rng:NextInteger(0, CONFIG.FarPoseEvery),
		FarTime = 0,
	}
end

local function petCount(): number
	local count = 0
	for _, walker in walkers do
		if walker.Pet then
			count += 1
		end
	end
	return count
end

local function shownCount(): number
	local count = 0
	for _, walker in walkers do
		if not walker.Leaving then
			count += 1
		end
	end
	return count
end

-- The walks near the camera share the budget by their length, each up to what its length holds.
local function resync(camera: CFrame)
	local want = LifeCommon.count(Budgets.Pedestrians)
	local near: { { Walk: Sidewalks.Walk, Distance: number } } = {}
	for _, walk in walks do
		table.insert(near, { Walk = walk, Distance = Sidewalks.distance(walk, camera.Position) })
	end
	table.sort(near, function(a, b)
		return a.Distance < b.Distance
	end)
	local chosen: { Sidewalks.Walk } = {}
	local room = 0
	for index, entry in near do
		if entry.Distance <= CONFIG.ShowStuds or index <= 2 or room < want then
			table.insert(chosen, entry.Walk)
			room += math.floor(entry.Walk.Length / CONFIG.SpacingStuds)
			if entry.Distance > CONFIG.ShowStuds and room >= want then
				break
			end
		end
	end
	local length = 0
	for _, walk in chosen do
		length += walk.Length
	end
	local wanted: { [Sidewalks.Walk]: number } = {}
	local given = 0
	for _, walk in chosen do
		local share = math.min(math.floor(walk.Length / CONFIG.SpacingStuds), math.floor(want * walk.Length / math.max(length, 1)))
		wanted[walk] = share
		given += share
	end
	local index = 1
	while given < want and #chosen > 0 and index <= #chosen * 4 do
		local walk = chosen[(index - 1) % #chosen + 1]
		if wanted[walk] < math.floor(walk.Length / CONFIG.SpacingStuds) then
			wanted[walk] += 1
			given += 1
		end
		index += 1
	end

	local have: { [Sidewalks.Walk]: { Walker } } = {}
	for _, walker in walkers do
		if not walker.Leaving then
			local list = have[walker.Walk] or {}
			table.insert(list, walker)
			have[walker.Walk] = list
		end
	end
	for walk, list in have do
		local extra = #list - (wanted[walk] or 0)
		if extra > 0 then
			table.sort(list, function(a, b)
				return LifeCommon.flatDistance(a.Position, camera.Position) > LifeCommon.flatDistance(b.Position, camera.Position)
			end)
			for i = 1, extra do
				list[i].Leaving = true
			end
		end
	end
	for _, walk in chosen do
		local missing = (wanted[walk] or 0) - #(have[walk] or {})
		for _ = 1, missing do
			local s = rng:NextNumber(0, walk.Length)
			for _ = 1, CONFIG.SpawnTries do
				local at = Sidewalks.at(walk, s, 0)
				local distance = LifeCommon.flatDistance(at, camera.Position)
				if distance >= Life.SpawnInViewStuds or not LifeCommon.inView(camera, at) then
					break
				end
				s = rng:NextNumber(0, walk.Length)
			end
			local walker = makeWalker(walk, s)
			if walker then
				table.insert(walkers, walker)
			end
		end
	end

	local withPets = Formulas.pedestriansWithPets(shownCount())
	local pets = 0
	for _, walker in walkers do
		if walker.Leaving then
			dropPet(walker)
		elseif walker.Pet then
			pets += 1
		end
	end
	if pets > withPets then
		for _, walker in walkers do
			if pets <= withPets then
				break
			end
			if walker.Pet and not LifeCommon.inView(camera, walker.Position) then
				dropPet(walker)
				pets -= 1
			end
		end
		for _, walker in walkers do
			if pets <= withPets then
				break
			end
			if walker.Pet then
				dropPet(walker)
				pets -= 1
			end
		end
	end
	if pets < withPets then
		local order = table.clone(walkers)
		table.sort(order, function(a, b)
			return a.Fade > b.Fade
		end)
		for _, walker in order do
			if pets >= withPets or otherPets() + pets >= Budgets.PetsRenderedMax then
				break
			end
			if not walker.Leaving and not walker.Pet then
				walker.Pet = makePet(walker)
				if walker.Pet then
					pets += 1
				end
			end
		end
	end
end

local function blocked(origin: Vector3, ahead: Vector3): boolean
	local hit = workspace:Spherecast(origin, CONFIG.ProbeRadiusStuds, ahead, probeParams)
	return hit ~= nil and hit.Normal.Y < CONFIG.GroundNormalY
end

local function probe(walker: Walker, now: number)
	walker.NextProbe = now + CONFIG.ProbeEverySeconds
	local origin = walker.Position + Vector3.yAxis * CONFIG.ProbeLiftStuds
	local ahead = walker.Forward * CONFIG.ProbeAheadStuds
	if not blocked(origin, ahead) then
		if now > walker.AvoidUntil then
			walker.AvoidGoal = 0
		end
		return
	end
	local across = Vector3.new(-walker.Forward.Z, 0, walker.Forward.X)
	local low, high = lateralLimits(walker.Walk)
	local step = CONFIG.ProbeRadiusStuds * 2 + CONFIG.ProbeStepGapStuds
	local best: number? = nil
	for _, sign in { 1, -1 } do
		local shifted = walker.Offset + walker.Avoid + sign * step * walker.Dir
		if shifted < low or shifted > high then
			continue
		end
		local side = origin + across * sign * step
		if not blocked(side, ahead) then
			best = sign * step * walker.Dir
			break
		end
	end
	if best then
		walker.AvoidGoal = walker.Avoid + best
		walker.AvoidUntil = now + CONFIG.ProbeAheadStuds / math.max(walker.Pace, 1) + CONFIG.AvoidHoldSeconds
	else
		walker.Speed = 0
	end
end

local function playerAhead(walker: Walker, obstacles: { LifeCommon.Obstacle }): (number?, number)
	local nearest: number? = nil
	local sideOf = 0
	local across = Vector3.new(-walker.Forward.Z, 0, walker.Forward.X)
	for _, obstacle in obstacles do
		local offset = obstacle.Position - walker.Position
		local flat = Vector3.new(offset.X, 0, offset.Z)
		local ahead = flat:Dot(walker.Forward)
		local side = flat:Dot(across)
		if ahead > -1 and ahead < CONFIG.StepAsideLookStuds and math.abs(side) < CONFIG.StepAsideStuds + obstacle.Radius then
			if not nearest or ahead < nearest then
				nearest = ahead
				sideOf = side
			end
		end
	end
	return nearest, sideOf
end

local function poses(walker: Walker, now: number, dt: number): { [string]: CFrame }
	local out: { [string]: CFrame } = {}
	local waveSince = walker.WaveSince
	if waveSince then
		local wave = MOTION.Wave
		local since = now - waveSince
		out.ArmR = rz(wave.ArmUpDeg + math.sin(since * TAU * wave.WaveHz) * wave.WaveDeg)
		out.Head = rz(-wave.HeadTiltDeg)
		return out
	end
	if walker.Speed > CONFIG.MovingStuds then
		walker.Phase = PersonRig.walk(out, walker.Phase, dt, walker.Speed, false)
		return out
	end
	local idle = MOTION.Idle
	out.Hips = CFrame.new(0, (math.sin(now * TAU * idle.BreatheHz) * 0.5 + 0.5) * idle.BreatheStuds, 0)
	out.Head = CFrame.Angles(0, math.rad(math.sin((now + walker.Seed) * TAU * CONFIG.IdleLookHz) * CONFIG.IdleLookDeg), 0)
	out.ArmL = rz(-idle.ArmOutDeg)
	out.ArmR = rz(idle.ArmOutDeg)
	return out
end

local function stepPet(walker: Walker, pet: Pet, now: number, dt: number)
	local across = Vector3.new(-walker.Forward.Z, 0, walker.Forward.X)
	local target = walker.Position - walker.Forward * CONFIG.Pet.BehindStuds + across * CONFIG.Pet.SideStuds * pet.Side
	if (target - pet.Position).Magnitude > FOLLOW.SnapStuds then
		pet.Position = target
		pet.Velocity = Vector3.zero
	end
	local spring = FOLLOW.Spring
	local omega = TAU * spring.Hz
	local stepSeconds = math.min(dt, PET_MOTION.SpringStepMaxSeconds)
	local flatTarget = Vector3.new(target.X, pet.Position.Y, target.Z)
	local accel = (flatTarget - pet.Position) * omega * omega - pet.Velocity * 2 * spring.Damping * omega
	local velocity = pet.Velocity + accel * stepSeconds
	local flatSpeed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
	if flatSpeed > FOLLOW.MaxSpeed then
		velocity *= FOLLOW.MaxSpeed / flatSpeed
	end
	pet.Velocity = Vector3.new(velocity.X, 0, velocity.Z)
	local position = pet.Position + pet.Velocity * stepSeconds
	local speed = pet.Velocity.Magnitude
	local moving = speed > FOLLOW.MoveSpeedMin
	local lift = 0
	if pet.Hover then
		lift = FOLLOW.HoverLiftStuds + math.sin((now + pet.Seed) * TAU * PET_MOTION.HoverHz) * PET_MOTION.HoverStuds
	elseif moving then
		pet.StepPhase = (pet.StepPhase + dt * FOLLOW.StepHz * math.min(speed / FOLLOW.StepFullSpeed, 1)) % 1
		lift = FOLLOW.StepStuds * math.abs(math.sin(math.pi * pet.StepPhase))
	end
	pet.Position = Vector3.new(position.X, walker.Position.Y, position.Z)
	local wantYaw = if moving then math.atan2(-pet.Velocity.X, -pet.Velocity.Z) else walker.Yaw
	pet.Yaw = LifeCommon.angleLerp(pet.Yaw, wantYaw, 1 - math.exp(-FOLLOW.TurnSharpness * dt))
	local lean = if moving then -math.rad(FOLLOW.LeanDeg) * math.min(speed / FOLLOW.StepFullSpeed, 1) else 0
	pet.Model:PivotTo(CFrame.new(pet.Position + Vector3.yAxis * lift) * CFrame.Angles(0, pet.Yaw, 0) * CFrame.Angles(lean, 0, 0))
end

local function stepWalker(walker: Walker, dt: number, now: number, camera: CFrame, obstacles: { LifeCommon.Obstacle })
	local walk = walker.Walk
	walker.Fade = LifeCommon.fadeStep(walker.Fade, if walker.Leaving then 1 else 0, dt)
	local waveSince = walker.WaveSince
	if waveSince and now - waveSince > CONFIG.WaveSeconds then
		walker.WaveSince = nil
		walker.WaveFrom = nil
	end
	local goal = walker.Pace
	local pauseUntil = walker.PauseUntil
	if pauseUntil then
		goal = 0
		if now >= pauseUntil then
			walker.PauseUntil = nil
			walker.Dir = -walker.Dir
		end
	end
	if walker.WaveSince then
		goal = 0
	end
	local ahead, side = playerAhead(walker, obstacles)
	if ahead then
		local low, high = lateralLimits(walk)
		local away = if side > 0 then -1 else 1
		local shift = away * CONFIG.StepAsideStuds * walker.Dir
		if walker.Offset + shift < low or walker.Offset + shift > high then
			shift = -shift
		end
		walker.AvoidGoal = shift
		walker.AvoidUntil = now + 1
		if ahead < CONFIG.StopForStuds then
			goal = 0
		end
	elseif now >= walker.NextProbe and walker.Fade < 1 and LifeCommon.flatDistance(walker.Position, camera.Position) < CONFIG.PoseStuds then
		probe(walker, now)
	elseif now > walker.AvoidUntil then
		walker.AvoidGoal = 0
	end
	walker.Avoid += (walker.AvoidGoal - walker.Avoid) * (1 - math.exp(-CONFIG.AvoidSharpness * dt))
	walker.Speed += (goal - walker.Speed) * (1 - math.exp(-6 * dt))
	walker.S += walker.Dir * walker.Speed * dt
	if not walk.Closed and not walker.PauseUntil and ((walker.Dir > 0 and walker.S >= walk.Length) or (walker.Dir < 0 and walker.S <= 0)) then
		walker.S = math.clamp(walker.S, 0, walk.Length)
		walker.PauseUntil = now + LifeCommon.range(rng, CONFIG.EndPauseSeconds)
	end
	local position, forward = Sidewalks.at(walk, walker.S, walker.Offset + walker.Avoid)
	walker.Position = position
	walker.Forward = forward * walker.Dir
	local wantYaw = math.atan2(-walker.Forward.X, -walker.Forward.Z)
	local waveFrom = walker.WaveFrom
	if waveFrom then
		local toward = waveFrom - position
		wantYaw = math.atan2(-toward.X, -toward.Z)
	end
	walker.Yaw = LifeCommon.angleLerp(walker.Yaw, wantYaw, 1 - math.exp(-8 * dt))

	local far = LifeCommon.flatDistance(position, camera.Position) > CONFIG.PoseStuds
	walker.FarTime += dt
	walker.Frame += 1
	if far and walker.Frame % CONFIG.FarPoseEvery ~= 0 and walker.Fade <= 0 then
		return
	end
	local poseDt = walker.FarTime
	walker.FarTime = 0
	local base = CFrame.new(position) * CFrame.Angles(0, walker.Yaw, 0)
	PersonRig.apply(walker.Rig, base, poses(walker, now, poseDt), 1 - math.exp(-PersonBuild.PoseSharpness * poseDt))
	if walker.Fade ~= walker.ShownFade then
		walker.ShownFade = walker.Fade
		PersonRig.setTransparency(walker.Rig, walker.Fade)
	end
	local pet = walker.Pet
	if pet then
		stepPet(walker, pet, now, poseDt)
	end
end

local function onHonk(model: Instance)
	local at = if model:IsA("Model") then model:GetPivot().Position else nil
	if not at then
		return
	end
	local now = os.clock()
	for _, walker in walkers do
		if not walker.Leaving and LifeCommon.flatDistance(walker.Position, at) <= CONFIG.HonkWaveStuds then
			walker.WaveSince = now
			walker.WaveFrom = at
		end
	end
end

local function watchHorn(model: Instance)
	if hornWatch[model] then
		return
	end
	hornWatch[model] = model:GetAttributeChangedSignal(HORN):Connect(function()
		onHonk(model)
	end)
end

function Pedestrians.setup(countOtherPets: () -> number)
	otherPets = countOtherPets
	walks = Sidewalks.build(World, RoadPlan, RoadLayout, CONFIG, Zones)
	local tag = LifeCommon.vehicleTag()
	for _, model in CollectionService:GetTagged(tag) do
		watchHorn(model)
	end
	table.insert(connections, CollectionService:GetInstanceAddedSignal(tag):Connect(watchHorn))
	table.insert(connections, CollectionService:GetInstanceRemovedSignal(tag):Connect(function(model: Instance)
		local connection = hornWatch[model]
		if connection then
			connection:Disconnect()
			hornWatch[model] = nil
		end
	end))
end

function Pedestrians.setProbeExclude(list: { Instance })
	probeParams.FilterDescendantsInstances = list
end

function Pedestrians.step(dt: number, now: number)
	if #walks == 0 then
		return
	end
	frame += 1
	local camera = LifeCommon.camera()
	if now - lastSync >= Life.ResyncSeconds then
		lastSync = now
		resync(camera)
	end
	local obstacles = LifeCommon.obstacles()
	for index = #walkers, 1, -1 do
		local walker = walkers[index]
		stepWalker(walker, dt, now, camera, obstacles)
		if walker.Leaving and walker.Fade >= 1 then
			dropPet(walker)
			walker.Rig.Model:Destroy()
			table.remove(walkers, index)
		end
	end
end

function Pedestrians.stop()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	for _, connection in hornWatch do
		connection:Disconnect()
	end
	table.clear(hornWatch)
	for _, walker in walkers do
		dropPet(walker)
		walker.Rig.Model:Destroy()
	end
	table.clear(walkers)
end

function Pedestrians.walks(): { Sidewalks.Walk }
	return walks
end

function Pedestrians.report(): { [string]: any }
	local list = {}
	for _, walker in walkers do
		if walker.Leaving then
			continue
		end
		local pet = walker.Pet
		local petRarity = if pet then Pets.ById[pet.Id].Rarity else nil
		table.insert(list, {
			Look = walker.Look,
			Walk = walker.Walk.Index,
			Zone = walker.Walk.Zone,
			At = { math.round(walker.Position.X * 10) / 10, math.round(walker.Position.Y * 100) / 100, math.round(walker.Position.Z * 10) / 10 },
			Pet = if pet then pet.Id else nil,
			PetRarityOrder = if petRarity then Rarities.ById[petRarity].Order else nil,
			PetDistrictOk = if pet then table.find(poolFor(walker.Walk.Zone), pet.Id) ~= nil else nil,
			Waving = walker.WaveSince ~= nil,
			Speed = math.round(walker.Speed * 10) / 10,
		})
	end
	return {
		Target = LifeCommon.count(Budgets.Pedestrians),
		Count = #list,
		WithPets = petCount(),
		WantPets = Formulas.pedestriansWithPets(#list),
		OtherPets = otherPets(),
		Walkers = list,
		Walks = #walks,
	}
end

return Pedestrians

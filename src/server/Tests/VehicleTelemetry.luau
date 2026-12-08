--!strict
-- The telemetry table (11-ARCHITECTURE.md section 10). A server owned car drives the test track through VehicleSim,
-- the code a driver's client steps, with scripted inputs; each test reads position and velocity every step.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local VehicleSim = require(Shared.VehicleSim)
local Balance = require(Shared.Config.Balance) :: any
local Physics = require(Shared.Config.VehiclePhysics) :: any
local Vehicles = require(Shared.Config.Vehicles) :: any
local World = require(Shared.Config.World) :: any

local VehicleTelemetry = {}

export type Result = { Test: string, Vehicle: string, Pass: boolean, Measured: { [string]: any } }
type Sim = VehicleSim.Sim
type Input = VehicleSim.Input
type Control = (t: number, dt: number) -> Input?

local TRACK = Physics.TestTrack
local TELE = Physics.Telemetry
local LANES = TRACK.Lanes
local ORIGIN = Vector3.new(TRACK.Origin[1], TRACK.Origin[2], TRACK.Origin[3])
local AHEAD = -Vector3.zAxis
local FULL: Input = { Throttle = 1, Steer = 0, Handbrake = false, Nitro = false }
local UPRIGHT = math.cos(math.rad(TELE.JumpUprightDeg))

VehicleTelemetry.Tests = { "launch", "top", "brake", "straight", "slalom", "turn", "jump", "curb", "rest", "recover" }

local function trackModel(): Instance
	local live = workspace:FindFirstChild(Physics.Folders.TestTrack)
	if live then
		return live
	end
	local source = ServerStorage:FindFirstChild(Physics.Folders.TestTrack)
	assert(source, "VehicleTelemetry: build the test track first (BuildTestTrack)")
	local clone = source:Clone()
	clone.Parent = workspace
	return clone
end

function VehicleTelemetry.clear()
	local live = workspace:FindFirstChild(Physics.Folders.TestTrack)
	if live then
		live:Destroy()
	end
end

local function lanePoint(lane: number, along: number): Vector3
	return ORIGIN + Vector3.new(lane, 0, -along)
end

local function spawnCar(id: string, ground: Vector3, look: Vector3, upsideDown: boolean?, parent: Instance?): Sim
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local library = assets and assets:FindFirstChild(Physics.Folders.Library)
	local source = library and library:FindFirstChild(id)
	assert(source and source:IsA("Model"), "VehicleTelemetry: no car model " .. id)
	local model = source:Clone()
	model.Name = "Telemetry_" .. id
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = false
			part.CollisionGroup = Physics.CollisionGroups.Vehicles
		end
	end
	local chassis = model.PrimaryPart :: BasePart
	local height = (chassis:GetAttribute("WheelRadius") :: number) + chassis.Size.Y / 2 + Physics.Server.SpawnLiftStuds
	local position = ground + Vector3.yAxis * height
	local frame = CFrame.lookAt(position, position + look)
	if upsideDown then
		frame = (frame + Vector3.yAxis * (chassis:GetAttribute("Height") :: number)) * CFrame.Angles(0, 0, math.pi)
	end
	model:PivotTo(frame)
	model.Parent = parent or trackModel()
	chassis:SetNetworkOwner(nil)
	return VehicleSim.new(model)
end

local function run(sim: Sim, control: Control, maxSeconds: number): number
	local thread = coroutine.running()
	local t = 0
	local connection: RBXScriptConnection
	connection = RunService.PreSimulation:Connect(function(dt: number)
		t += dt
		local input = if t <= maxSeconds then control(t, dt) else nil
		if not input then
			connection:Disconnect()
			task.spawn(thread, t)
			return
		end
		VehicleSim.step(sim, input, dt)
	end)
	return coroutine.yield()
end

local function settle(sim: Sim)
	run(sim, function()
		return VehicleSim.Idle
	end, TELE.SettleSeconds)
end

local function forward(sim: Sim): number
	return sim.Chassis.AssemblyLinearVelocity:Dot(sim.Chassis.CFrame.LookVector)
end

local function flatSpeed(sim: Sim): number
	return VehicleSim.speed(sim)
end

local function finish(sim: Sim)
	sim.Model:Destroy()
end

-- A path is a list of points on the deck; the follower steers at a point ahead of the nearest one.
type Path = { Points: { Vector3 }, Length: number }

local function makePath(points: { Vector3 }): Path
	local dense: { Vector3 } = {}
	local step: number = TELE.PathStepStuds
	for index = 1, #points - 1 do
		local a, b = points[index], points[index + 1]
		local count = math.max(1, math.ceil((b - a).Magnitude / step))
		for k = 0, count - 1 do
			table.insert(dense, a:Lerp(b, k / count))
		end
	end
	table.insert(dense, points[#points])
	return { Points = dense, Length = (#dense - 1) * step }
end

local function nearest(path: Path, position: Vector3, from: number): (number, number)
	local best, bestDistance = from, math.huge
	local flat = Vector3.new(position.X, 0, position.Z)
	for index = math.max(1, from - 20), math.min(#path.Points, from + 60) do
		local point = path.Points[index]
		local distance = (Vector3.new(point.X, 0, point.Z) - flat).Magnitude
		if distance < bestDistance then
			best, bestDistance = index, distance
		end
	end
	return best, bestDistance
end

-- Where the car will be once its steering has answered: its pose `PursuitLagSeconds` ahead at the present speed and turn rate.
-- Steering from there keeps a fast car from swinging past a weaving path.
local function predicted(sim: Sim): CFrame
	local frame = sim.Chassis.CFrame
	local velocity = sim.Chassis.AssemblyLinearVelocity
	local flat = Vector3.new(velocity.X, 0, velocity.Z)
	local lag: number = TELE.PursuitLagSeconds
	local turn = sim.Chassis.AssemblyAngularVelocity.Y * lag
	local position = frame.Position + CFrame.Angles(0, turn / 2, 0):VectorToWorldSpace(flat) * lag
	return CFrame.new(position) * CFrame.Angles(0, turn, 0) * frame.Rotation
end

-- Pure pursuit: the arc through the target point gives a curvature, and the car's own steering limit turns that into input.
local function steerAt(sim: Sim, from: CFrame, target: Vector3): number
	local relative = from:PointToObjectSpace(target)
	local distance = Vector3.new(relative.X, 0, relative.Z).Magnitude
	if distance <= 0 then
		return 0
	end
	local curvature = 2 * relative.X / (distance * distance)
	local wheelAngle = math.atan(curvature * sim.Wheelbase)
	return math.clamp(wheelAngle / VehicleSim.steerLimit(sim, forward(sim)) * TELE.PursuitGain, -1, 1)
end

type Follow = { Index: number, Ahead: number, Deviation: number, Done: boolean, MaxTurn: number }

local function follower(sim: Sim, path: Path, speed: number, onStep: ((sim: Sim) -> ())?, lookAhead: number?): (Control, Follow)
	local state: Follow = { Index = 1, Ahead = 1, Deviation = 0, Done = false, MaxTurn = 0 }
	local top: number = sim.Stats.TopSpeed
	local control: Control = function()
		local position = sim.Chassis.Position
		local index, distance = nearest(path, position, state.Index)
		state.Index = index
		state.Deviation = math.max(state.Deviation, distance)
		local look = sim.Chassis.CFrame.LookVector
		local flat = Vector3.new(look.X, 0, look.Z)
		if flat.Magnitude > 0 then
			state.MaxTurn = math.max(state.MaxTurn, math.deg(math.acos(math.clamp(flat.Unit:Dot(AHEAD), -1, 1))))
		end
		if onStep then
			onStep(sim)
		end
		if index >= #path.Points - 1 then
			state.Done = true
			return nil
		end
		local from = predicted(sim)
		state.Ahead = nearest(path, from.Position, math.max(state.Ahead, index))
		local ahead = math.max(lookAhead or TELE.PursuitLookAheadStuds, flatSpeed(sim) * TELE.PursuitLookAheadSeconds)
		local targetIndex = math.min(#path.Points, state.Ahead + math.ceil(ahead / TELE.PathStepStuds))
		local throttle = math.clamp(speed / top + TELE.SpeedHoldGain * (speed - forward(sim)) / top, -1, 1)
		return { Throttle = throttle, Steer = steerAt(sim, from, path.Points[targetIndex]), Handbrake = false, Nitro = false }
	end
	return control, state
end

local function runUp(stats: any, speed: number): number
	local accel = stats.TopSpeed / stats.AccelSeconds
	return speed * speed / (2 * accel) + TELE.RunUpStuds
end

local function toSpeed(sim: Sim, share: number): boolean
	local top: number = sim.Stats.TopSpeed
	local reached = false
	run(sim, function()
		if forward(sim) >= share * top then
			reached = true
			return nil
		end
		return FULL
	end, sim.Stats.AccelSeconds * 3)
	return reached
end

local tests: { [string]: (id: string, stats: any) -> (boolean, { [string]: any }) } = {}

function tests.launch(id, stats)
	local sim = spawnCar(id, lanePoint(LANES.Straight, TRACK.StartStuds), AHEAD)
	settle(sim)
	local reached: number? = nil
	run(sim, function(t)
		if forward(sim) >= TELE.LaunchShare * stats.TopSpeed then
			reached = t
			return nil
		end
		return FULL
	end, stats.AccelSeconds * 3)
	finish(sim)
	local limit = stats.AccelSeconds * (1 + TELE.LaunchTimeSlack)
	return reached ~= nil and (reached :: number) <= limit, { Seconds = reached, Limit = limit }
end

function tests.top(id, stats)
	local sim = spawnCar(id, lanePoint(LANES.Straight, TRACK.StartStuds), AHEAD)
	settle(sim)
	local total = stats.AccelSeconds + TELE.TopSettleSeconds
	local sum, count = 0, 0
	run(sim, function(t)
		if t >= total - TELE.TopMeasureSeconds then
			sum += forward(sim)
			count += 1
		end
		return FULL
	end, total)
	local average = sum / math.max(count, 1)
	local error = math.abs(average - stats.TopSpeed) / stats.TopSpeed
	local measured: { [string]: any } = { Average = average, Error = error }
	local pass = error <= TELE.TopSpeedShare
	if stats.NitroSeconds > 0 then
		local boostSum, boostCount = 0, 0
		local seconds: number = stats.NitroSeconds
		run(sim, function(t)
			if sim.Nitro <= 0 and t > 0.05 then
				return nil
			end
			if t >= seconds - TELE.BoostMeasureSeconds then
				boostSum += forward(sim)
				boostCount += 1
			end
			return { Throttle = 1, Steer = 0, Handbrake = false, Nitro = true }
		end, seconds + 1)
		local boosted = stats.TopSpeed * (1 + Vehicles.NitroSpeedBonus)
		local boostAverage = boostSum / math.max(boostCount, 1)
		local boostError = math.abs(boostAverage - boosted) / boosted
		measured.Boosted = boostAverage
		measured.BoostError = boostError
		pass = pass and boostError <= TELE.TopSpeedShare
	end
	finish(sim)
	return pass, measured
end

function tests.brake(id, stats)
	local sim = spawnCar(id, lanePoint(LANES.Straight, TRACK.StartStuds), AHEAD)
	settle(sim)
	local reached = toSpeed(sim, 1 - TELE.TopSpeedShare / 3)
	local from = forward(sim)
	local stopped: number? = nil
	run(sim, function(t)
		if forward(sim) < TELE.BrakeStopSpeed then
			stopped = t
			return nil
		end
		return { Throttle = -1, Steer = 0, Handbrake = false, Nitro = false }
	end, Balance.VehicleBrakeSecondsMax * 2)
	finish(sim)
	return reached and stopped ~= nil and (stopped :: number) <= Balance.VehicleBrakeSecondsMax, { From = from, Seconds = stopped, Limit = Balance.VehicleBrakeSecondsMax }
end

function tests.straight(id, stats)
	local sim = spawnCar(id, lanePoint(LANES.Straight, TRACK.StartStuds), AHEAD)
	settle(sim)
	local reached = toSpeed(sim, 1 - TELE.TopSpeedShare / 3)
	local start = sim.Chassis.Position
	local look = sim.Chassis.CFrame.LookVector
	local line = Vector3.new(look.X, 0, look.Z).Unit
	local side = Vector3.new(-line.Z, 0, line.X)
	local drift = 0
	local travelled = 0
	run(sim, function()
		local offset = sim.Chassis.Position - start
		travelled = offset:Dot(line)
		drift = math.max(drift, math.abs(offset:Dot(side)))
		if travelled >= TELE.StraightStuds then
			return nil
		end
		return FULL
	end, TELE.MaxRunSeconds)
	finish(sim)
	return reached and travelled >= TELE.StraightStuds and drift < TELE.StraightDriftStuds, { Drift = drift, Studs = travelled }
end

function tests.slalom(id, stats)
	local lane = LANES.Slalom
	local spacing = TRACK.ConeSpacingStuds
	local first = TRACK.SlalomAtStuds
	local sim = spawnCar(id, lanePoint(lane, TRACK.StartStuds), AHEAD)
	settle(sim)
	-- The weave is sized to the car: its half width and half a cone clear of each cone, plus a margin.
	local clear = TRACK.ConeStuds[1] / 2 + sim.Model:GetExtentsSize().X / 2
	local offset = clear + TRACK.SlalomMarginStuds
	local points = { lanePoint(lane, TRACK.StartStuds), lanePoint(lane, first - spacing / 2) }
	local span = spacing * TRACK.ConeCount
	local count = math.ceil(span / TELE.PathStepStuds)
	for k = 1, count do
		local d = -spacing / 2 + span * k / count
		table.insert(points, lanePoint(lane, first + d) + Vector3.new(offset * math.cos(math.pi * d / spacing), 0, 0))
	end
	table.insert(points, lanePoint(lane, first + span - spacing / 2 + TELE.ExitRunStuds))
	local center = ORIGIN.X + lane
	local passed = 0
	local nextCone = 0
	local smallest = math.huge
	local control, state = follower(sim, makePath(points), stats.TopSpeed * TELE.SlalomSpeedShare, function()
		if nextCone >= TRACK.ConeCount then
			return
		end
		local coneZ = ORIGIN.Z - first - nextCone * spacing
		local position = sim.Chassis.Position
		if position.Z <= coneZ then
			local side = if nextCone % 2 == 0 then 1 else -1
			local offset = (position.X - center) * side
			smallest = math.min(smallest, offset)
			if offset >= clear then
				passed += 1
			end
			nextCone += 1
		end
	end)
	run(sim, control, TELE.MaxRunSeconds)
	finish(sim)
	local pass = state.Done and passed == TRACK.ConeCount and state.MaxTurn < TELE.SlalomMaxTurnDeg
	return pass, { Cones = passed, Weave = offset, SmallestClear = smallest - clear, MaxTurnDeg = state.MaxTurn, Deviation = state.Deviation, Done = state.Done }
end

function tests.turn(id, stats)
	local lane = LANES.Corner
	local radius = TRACK.CornerRadiusStuds
	local approach = TRACK.CornerApproachStuds
	local points = { lanePoint(lane, TRACK.StartStuds), lanePoint(lane, approach) }
	local segments = math.ceil(math.pi / 2 * radius / TELE.PathStepStuds)
	for k = 1, segments do
		local a = math.pi / 2 * k / segments
		table.insert(points, lanePoint(lane, approach + radius * math.sin(a)) + Vector3.new(radius - radius * math.cos(a), 0, 0))
	end
	table.insert(points, lanePoint(lane, approach + radius) + Vector3.new(radius + TRACK.CornerExitStuds, 0, 0))
	local sim = spawnCar(id, points[1], AHEAD)
	settle(sim)
	local control, state = follower(sim, makePath(points), stats.TopSpeed * TELE.TurnSpeedShare)
	run(sim, control, TELE.MaxRunSeconds)
	finish(sim)
	local limit = World.LaneWidth * TELE.TurnLaneShare / 2
	return state.Done and state.Deviation <= limit, { Deviation = state.Deviation, Limit = limit, Done = state.Done }
end

local function crossing(id: string, stats: any, lane: number, at: number, share: number): (boolean, { [string]: any })
	local speed = stats.TopSpeed * share
	local from = math.max(TRACK.StartStuds, at - runUp(stats, speed))
	local points = { lanePoint(lane, from), lanePoint(lane, at + TELE.ExitRunStuds + speed * TELE.ExitRunSeconds) }
	local sim = spawnCar(id, points[1], AHEAD)
	settle(sim)
	local lip = ORIGIN.Z - at - TRACK.RampLengthStuds * math.cos(math.rad(TRACK.RampAngleDeg))
	local left: { [string]: boolean } = {}
	local airborne = false
	local landedAt: number? = nil
	local landedUp: number? = nil
	local lipSpeed: number? = nil
	local keptSpeed: number? = nil
	local lowestUp = 1
	local clock = 0
	local control, state = follower(sim, makePath(points), speed, function()
		local up = sim.Chassis.CFrame.UpVector.Y
		lowestUp = math.min(lowestUp, up)
		if not airborne then
			local count = 0
			for _, wheel in sim.Wheels do
				if not wheel.Grounded and wheel.Point.WorldPosition.Z < lip then
					left[wheel.Key] = true
				end
				if left[wheel.Key] then
					count += 1
				end
			end
			if count == #sim.Wheels then
				airborne = true
				lipSpeed = flatSpeed(sim)
			end
		elseif not landedAt and sim.Grounded == #sim.Wheels then
			landedAt = clock
		end
		if landedAt and not landedUp and clock - landedAt >= TELE.JumpLandSeconds then
			landedUp = up
			keptSpeed = flatSpeed(sim) / math.max(lipSpeed or 0, Physics.Drive.RestSpeed)
		end
	end)
	run(sim, function(t, dt)
		clock = t
		return control(t, dt)
	end, TELE.MaxRunSeconds)
	local flips = sim.Flips
	finish(sim)
	return state.Done and flips == 0, { Airborne = airborne, LandedUp = landedUp, KeptSpeed = keptSpeed, LowestUp = lowestUp, Flips = flips, Done = state.Done }
end

function tests.jump(id, stats)
	local passes = 0
	local worst = 1
	local lowestKept = math.huge
	for _ = 1, TELE.JumpRuns do
		local ok, measured = crossing(id, stats, LANES.Ramp, TRACK.RampAtStuds, TELE.JumpSpeedShare)
		local landed = measured.LandedUp
		if ok and measured.Airborne and landed ~= nil and landed >= UPRIGHT then
			passes += 1
		end
		worst = math.min(worst, landed or -1)
		lowestKept = math.min(lowestKept, measured.KeptSpeed or 0)
	end
	return passes == TELE.JumpRuns, { Passes = passes, Runs = TELE.JumpRuns, WorstUp = worst, LowestKeptSpeed = lowestKept }
end

function tests.curb(id, stats)
	local passes = 0
	local lowest = 1
	for _ = 1, TELE.CurbRuns do
		local ok, measured = crossing(id, stats, LANES.Curb, TRACK.CurbAtStuds, TELE.CurbSpeedShare)
		if ok and measured.LowestUp > Physics.Recovery.FlipUpDot then
			passes += 1
		end
		lowest = math.min(lowest, measured.LowestUp)
	end
	return passes == TELE.CurbRuns, { Passes = passes, Runs = TELE.CurbRuns, LowestUp = lowest }
end

function tests.rest(id, _stats)
	local sim = spawnCar(id, lanePoint(LANES.Straight, TRACK.StartStuds), AHEAD)
	settle(sim)
	local start = sim.Chassis.Position
	local moved, spin = 0, 0
	run(sim, function()
		moved = math.max(moved, (sim.Chassis.Position - start).Magnitude)
		spin = math.max(spin, sim.Chassis.AssemblyAngularVelocity.Magnitude)
		return VehicleSim.Idle
	end, TELE.RestSeconds)
	finish(sim)
	return moved < TELE.RestMoveStuds, { Moved = moved, MaxSpin = spin }
end

function tests.recover(id, _stats)
	local sim = spawnCar(id, lanePoint(LANES.Straight, TRACK.StartStuds), AHEAD, true)
	local upright: number? = nil
	local limit = Balance.VehicleAutoFlipSeconds + TELE.RecoverSlackSeconds
	run(sim, function(t)
		if sim.Chassis.CFrame.UpVector.Y >= UPRIGHT and sim.Grounded >= Physics.Drive.MinGroundedWheels then
			upright = t
			return nil
		end
		return VehicleSim.Idle
	end, limit * 2)
	local flips = sim.Flips
	finish(sim)
	return upright ~= nil and (upright :: number) <= limit, { Seconds = upright, Limit = limit, Flips = flips }
end

export type DriveReport = {
	Done: boolean,
	Seconds: number,
	Deviation: number,
	MaxStep: number,
	StepAt: Vector3?,
	MinUp: number,
	Touched: { [string]: number },
	Final: Vector3,
}

-- Drives a car along points in the world, not on the test track (GA9.2), then brakes to a stop. After the car settles,
-- each physics step reads the ride height over the surface under the chassis and its change since the step before,
-- how upright the car stands, and every part of `watch` inside the car's box from `DriveClearStuds` above the ground up.
function VehicleTelemetry.drive(id: string, points: { Vector3 }, speed: number, watch: Instance?, parent: Instance): DriveReport
	local heading = points[2] - points[1]
	local sim = spawnCar(id, points[1], Vector3.new(heading.X, 0, heading.Z).Unit, false, parent)
	local model = sim.Model
	local chassis = sim.Chassis
	settle(sim)
	local down = RaycastParams.new()
	down.FilterType = Enum.RaycastFilterType.Exclude
	down.FilterDescendantsInstances = { model }
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Include
	overlap.FilterDescendantsInstances = if watch then { watch } else {}
	local report: DriveReport = { Done = false, Seconds = 0, Deviation = 0, MaxStep = 0, StepAt = nil, MinUp = 1, Touched = {}, Final = chassis.Position }
	local last: number? = nil
	local clear: number = TELE.DriveClearStuds
	-- Bounding boxes catch the tilted ramp the car drives on, so each candidate is confirmed against this box's real shape.
	local probe = Instance.new("Part")
	probe.Anchored = true
	probe.CanCollide = false
	probe.CanQuery = false
	probe.CanTouch = false
	probe.Transparency = 1
	probe.Parent = parent
	local exact = OverlapParams.new()
	exact.FilterType = Enum.RaycastFilterType.Include
	local function sample()
		local hit = workspace:Raycast(chassis.Position, -Vector3.yAxis * TELE.DriveProbeStuds, down)
		if hit then
			local height = chassis.Position.Y - hit.Position.Y
			if last and math.abs(height - last) > report.MaxStep then
				report.MaxStep = math.abs(height - last)
				report.StepAt = chassis.Position
			end
			last = height
		end
		report.MinUp = math.min(report.MinUp, chassis.CFrame.UpVector.Y)
		if watch then
			local frame, size = model:GetBoundingBox()
			local box = frame * CFrame.new(0, clear / 2, 0)
			local boxSize = size - Vector3.new(0, clear, 0)
			local candidates = workspace:GetPartBoundsInBox(box, boxSize, overlap)
			if #candidates > 0 then
				probe.Size = boxSize
				probe.CFrame = box
				exact.FilterDescendantsInstances = candidates
				for _, part in workspace:GetPartsInPart(probe, exact) do
					report.Touched[part.Name] = (report.Touched[part.Name] or 0) + 1
				end
			end
		end
	end
	local path = makePath(points)
	local control, follow = follower(sim, path, speed, sample, TELE.DriveLookAheadStuds)
	report.Seconds = run(sim, control, path.Length / speed * TELE.DriveTimeShare + TELE.SettleSeconds)
	report.Done = follow.Done
	report.Deviation = follow.Deviation
	run(sim, function()
		sample()
		return if forward(sim) > TELE.DriveStopSpeed then { Throttle = -1, Steer = 0, Handbrake = false, Nitro = false } else nil
	end, TELE.SettleSeconds * 4)
	report.Final = chassis.Position
	probe:Destroy()
	finish(sim)
	return report
end

function VehicleTelemetry.run(id: string, test: string): Result
	local stats = Vehicles.ById[id]
	assert(stats, "VehicleTelemetry: no vehicle " .. tostring(id))
	local fn = tests[test]
	assert(fn, "VehicleTelemetry: no test " .. tostring(test))
	local ok, pass, measured = pcall(fn, id, stats)
	if not ok then
		return { Test = test, Vehicle = id, Pass = false, Measured = { Error = tostring(pass) } }
	end
	return { Test = test, Vehicle = id, Pass = pass, Measured = measured }
end

return VehicleTelemetry

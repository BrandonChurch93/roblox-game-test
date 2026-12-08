--!strict
-- The arcade car. One step runs before physics on whoever owns the chassis: the driver's client, or the server
-- for an empty car and for the telemetry tests, so both drive through the same code.
local Config = script.Parent:WaitForChild("Config")
local Balance = require(Config.Balance) :: any
local Looks = require(Config.VehicleLooks) :: any
local Physics = require(Config.VehiclePhysics) :: any
local Vehicles = require(Config.Vehicles) :: any

local VehicleSim = {}

export type Input = { Throttle: number, Steer: number, Handbrake: boolean, Nitro: boolean }
export type Wheel = {
	Key: string,
	Point: Attachment,
	Spring: VectorForce,
	Front: boolean,
	Grounded: boolean,
	Distance: number,
}
export type Sim = {
	Id: string,
	Model: Model,
	Chassis: BasePart,
	Stats: any,
	Wheels: { Wheel },
	Radius: number,
	Wheelbase: number,
	Params: RaycastParams,
	Nitro: number,
	Boosting: boolean,
	Steer: number,
	Grounded: number,
	UpsideFor: number,
	Flips: number,
	SpeedFactor: number,
	GripFactor: number,
	RechargeSeconds: number,
	Forward: number,
	Rest: number,
	SlideExit: number,
	Airborne: boolean,
	Flown: number,
	LandHold: number,
}

local SUSPENSION = Physics.Suspension
local DRIVE = Physics.Drive
local GRIP = Physics.Grip
local STEER = Physics.Steer
local AIR = Physics.Air
local GROUND = Physics.Ground
local RECOVERY = Physics.Recovery
local OMEGA = 2 * math.pi * SUSPENSION.SpringHz
local TINY = 1e-4

VehicleSim.Idle = table.freeze({ Throttle = 0, Steer = 0, Handbrake = false, Nitro = false }) :: Input

local function approach(value: number, target: number, step: number): number
	if value < target then
		return math.min(value + step, target)
	end
	return math.max(value - step, target)
end

local function blend(rate: number, dt: number): number
	return 1 - math.exp(-rate * dt)
end

local function deadzone(value: number): number
	return if math.abs(value) < DRIVE.InputDeadzone then 0 else math.clamp(value, -1, 1)
end

function VehicleSim.params(model: Model): RaycastParams
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { model }
	params.CollisionGroup = Physics.CollisionGroups.Vehicles
	params.IgnoreWater = true
	return params
end

function VehicleSim.new(model: Model): Sim
	local id = model:GetAttribute("VehicleId")
	assert(type(id) == "string", "VehicleSim: the model has no VehicleId")
	local stats = Vehicles.ById[id]
	assert(stats, "VehicleSim: no vehicle " .. id)
	local chassis = model.PrimaryPart
	assert(chassis, "VehicleSim: the model has no chassis")
	local wheels: { Wheel } = {}
	for _, key in Looks.WheelKeys do
		local point = chassis:FindFirstChild(string.format(Looks.Parts.WheelAttachment, key))
		local spring = chassis:FindFirstChild(string.format(Looks.Parts.Spring, key))
		assert(point and point:IsA("Attachment"), "VehicleSim: missing wheel attachment " .. key)
		assert(spring and spring:IsA("VectorForce"), "VehicleSim: missing spring " .. key)
		table.insert(wheels, {
			Key = key,
			Point = point,
			Spring = spring,
			Front = string.sub(key, 1, 1) == "F",
			Grounded = false,
			Distance = 0,
		})
	end
	return {
		Id = id,
		Model = model,
		Chassis = chassis,
		Stats = stats,
		Wheels = wheels,
		Radius = chassis:GetAttribute("WheelRadius") :: number,
		Wheelbase = chassis:GetAttribute("Wheelbase") :: number,
		Params = VehicleSim.params(model),
		Nitro = stats.NitroSeconds,
		Boosting = false,
		Steer = 0,
		Grounded = 0,
		UpsideFor = 0,
		Flips = 0,
		SpeedFactor = 1,
		GripFactor = 1,
		RechargeSeconds = Vehicles.NitroRechargeSeconds,
		Forward = 0,
		Rest = 0,
		SlideExit = 0,
		Airborne = false,
		Flown = 0,
		LandHold = 0,
	}
end

function VehicleSim.restLength(sim: Sim): number
	return sim.Radius + workspace.Gravity / (OMEGA * OMEGA)
end

function VehicleSim.release(sim: Sim)
	for _, wheel in sim.Wheels do
		wheel.Spring.Force = Vector3.zero
		wheel.Grounded = false
	end
	sim.Boosting = false
end

-- Puts the car back on its wheels where it lies, facing the way it faced.
function VehicleSim.flip(sim: Sim)
	local chassis = sim.Chassis
	local look = chassis.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < TINY then
		flat = Vector3.new(-chassis.CFrame.UpVector.X, 0, -chassis.CFrame.UpVector.Z)
	end
	if flat.Magnitude < TINY then
		flat = -Vector3.zAxis
	end
	local position = chassis.Position + Vector3.yAxis * RECOVERY.FlipLiftStuds
	chassis.AssemblyLinearVelocity = Vector3.zero
	chassis.AssemblyAngularVelocity = Vector3.zero
	sim.Model:PivotTo(CFrame.lookAt(position, position + flat.Unit))
	sim.UpsideFor = 0
	sim.Flips += 1
end

local function suspend(sim: Sim, up: Vector3): number
	local chassis = sim.Chassis
	local mass = chassis.AssemblyMass
	local quarter = mass / 4
	local stiffness = quarter * OMEGA * OMEGA
	local damping = 2 * SUSPENSION.DampingRatio * quarter * OMEGA
	local length = VehicleSim.restLength(sim)
	local reach = length + SUSPENSION.DroopStuds
	local most = SUSPENSION.MaxForceG * quarter * workspace.Gravity
	local grounded = 0
	local total = Vector3.zero
	for _, wheel in sim.Wheels do
		local origin = wheel.Point.WorldPosition
		local hit = workspace:Raycast(origin, -up * reach, sim.Params)
		local force = Vector3.zero
		if hit then
			grounded += 1
			wheel.Grounded = true
			wheel.Distance = hit.Distance
			local compression = length - hit.Distance
			if compression > 0 then
				local along = chassis:GetVelocityAtPosition(origin):Dot(up)
				force = up * math.clamp(stiffness * compression - damping * along, 0, most)
			end
		else
			wheel.Grounded = false
			wheel.Distance = reach
		end
		wheel.Spring.Force = force
		total += force
	end
	-- With some wheels off the ground the springs only lift: the grounded ones alone would flip a car off a ramp lip nose first.
	-- The centre of mass sits over the middle of the four wheel points, so an even share adds no torque.
	if grounded > 0 and grounded < #sim.Wheels then
		local share = total / #sim.Wheels
		for _, wheel in sim.Wheels do
			wheel.Spring.Force = share
		end
	end
	sim.Grounded = grounded
	return grounded
end

local function nitro(sim: Sim, input: Input, dt: number): boolean
	local seconds: number = sim.Stats.NitroSeconds
	local boosting = seconds > 0 and input.Nitro and sim.Nitro > 0 and deadzone(input.Throttle) > 0
	if boosting then
		sim.Nitro = math.max(sim.Nitro - dt, 0)
	else
		sim.Nitro = math.min(sim.Nitro + dt * seconds / sim.RechargeSeconds, seconds)
	end
	sim.Boosting = boosting
	return boosting
end

local function forwardSpeed(sim: Sim, input: Input, vf: number, top: number, accel: number, dt: number): number
	local base: number = sim.Stats.TopSpeed * sim.SpeedFactor
	local brake = base / DRIVE.BrakeSeconds * dt
	local coast = base / DRIVE.CoastSeconds * dt
	if input.Handbrake then
		return approach(vf, 0, base / DRIVE.HandbrakeSeconds * dt)
	end
	local throttle = deadzone(input.Throttle)
	if throttle > 0 then
		if vf < -DRIVE.ReverseStartSpeed then
			return approach(vf, 0, brake)
		end
		local target = top * throttle
		return approach(vf, target, if vf < target then accel * dt else coast)
	elseif throttle < 0 then
		if vf > DRIVE.ReverseStartSpeed then
			return approach(vf, 0, brake)
		end
		return approach(vf, base * DRIVE.ReverseShare * throttle, accel * dt)
	end
	return approach(vf, 0, coast)
end

function VehicleSim.steerLimit(sim: Sim, forwardSpeed: number): number
	local share = math.clamp(math.abs(forwardSpeed) / sim.Stats.TopSpeed, 0, 1)
	return math.rad(STEER.MinDeg + (STEER.MaxDeg - STEER.MinDeg) * (1 - share ^ STEER.FalloffPower))
end

local function level(up: Vector3): Vector3
	local axis = up:Cross(Vector3.yAxis)
	if axis.Magnitude <= TINY then
		return Vector3.zero
	end
	return axis.Unit * math.acos(math.clamp(up.Y, -1, 1)) * AIR.UprightRate
end

local function drive(sim: Sim, input: Input, cframe: CFrame, boosting: boolean, dt: number)
	local chassis = sim.Chassis
	local stats = sim.Stats
	local up, ahead, right = cframe.UpVector, cframe.LookVector, cframe.RightVector
	local velocity = chassis.AssemblyLinearVelocity
	local spin = chassis.AssemblyAngularVelocity
	local top: number = stats.TopSpeed * sim.SpeedFactor
	local accel = top / stats.AccelSeconds
	if boosting then
		top *= 1 + Vehicles.NitroSpeedBonus
		accel *= DRIVE.NitroAccelFactor
	end

	local along = velocity:Dot(ahead)
	if sim.Airborne then
		sim.Airborne = false
		sim.LandHold = DRIVE.LandHoldSeconds
	end
	if sim.LandHold > 0 then
		-- A hard landing lost a quarter of the speed (48 mph off a ramp, 36 just after): the fall read as braking along the tilted heading and the chassis scraped the road before the springs caught it. For a moment the tires keep the speed the car flew at.
		sim.LandHold = math.max(sim.LandHold - dt, 0)
		if math.abs(sim.Flown) > math.abs(along) then
			along = sim.Flown
		end
	end
	local vf = forwardSpeed(sim, input, along, top, accel, dt)
	if sim.LandHold > 0 then
		sim.Flown = vf
	end
	local vu = velocity:Dot(up)
	local grip = (GRIP.BaseRate + GRIP.PerHandling * stats.Handling) * sim.GripFactor
	if input.Handbrake then
		grip *= GRIP.HandbrakeShare
	end
	local slide = velocity:Dot(right)
	local vr = slide * math.exp(-grip * dt)
	-- Arcade grip: just after a handbrake slide, with the throttle held, part of the sideways speed the tires take away comes back as forward speed, so the slide ends in a pull away instead of a near stop.
	-- Only then: in ordinary weaving the same gain made fast cars overshoot (the Gull GT hit the slalom cones).
	if input.Handbrake then
		sim.SlideExit = GRIP.RedirectSeconds
	else
		sim.SlideExit = math.max(sim.SlideExit - dt, 0)
		if sim.SlideExit > 0 and deadzone(input.Throttle) > 0 and vf > 0 and vf < top then
			vf = math.min(vf + (math.abs(slide) - math.abs(vr)) * GRIP.RedirectShare, top)
		end
	end

	sim.Steer += (deadzone(input.Steer) - sim.Steer) * blend(STEER.ReturnRate, dt)
	local most = VehicleSim.steerLimit(sim, vf)
	local yawTarget = -vf / sim.Wheelbase * math.tan(sim.Steer * most)
	if input.Handbrake then
		yawTarget *= STEER.HandbrakeYawBoost
	elseif sim.SlideExit > 0 and math.abs(vf) > TINY then
		-- Just after a slide the nose turns toward where the car is going, so a short counter steer leaves it in its lane.
		yawTarget -= math.atan2(vr, math.abs(vf)) * GRIP.ExitAlignRate
	end
	yawTarget = math.clamp(yawTarget, -STEER.MaxYawRate, STEER.MaxYawRate)
	local yaw = spin:Dot(up)
	local response = STEER.YawResponseBase + STEER.YawResponsePerHandling * stats.Handling
	yaw += (yawTarget - yaw) * blend(response, dt)
	local tilt = (spin - up * spin:Dot(up)) * math.exp(-GROUND.TiltDamping * dt)
	if sim.Grounded < #sim.Wheels then
		tilt += (level(up) - tilt) * blend(AIR.UprightResponse, dt)
	end

	if deadzone(input.Throttle) == 0 and not input.Handbrake and math.abs(vf) < DRIVE.RestSpeed and math.abs(vr) < DRIVE.RestSpeed then
		vf, vr, yaw = 0, 0, 0
		sim.Rest += dt
	else
		sim.Rest = 0
	end
	sim.Forward = vf
	-- Gravity along the road is cancelled ahead of the physics step: tires hold a car on a slope, and hills never change its speed.
	local gravity = workspace.Gravity * dt
	chassis.AssemblyLinearVelocity = ahead * (vf + gravity * ahead.Y) + right * (vr + gravity * right.Y) + up * vu
	chassis.AssemblyAngularVelocity = up * yaw + tilt
end

local function air(sim: Sim, up: Vector3, dt: number)
	local chassis = sim.Chassis
	local spin = chassis.AssemblyAngularVelocity
	local yaw = spin.Y * math.exp(-AIR.AngularDamping * dt)
	local tilt = Vector3.new(spin.X, 0, spin.Z)
	tilt += (level(up) - tilt) * blend(AIR.UprightResponse, dt)
	chassis.AssemblyAngularVelocity = tilt + Vector3.yAxis * yaw
	sim.Forward = chassis.AssemblyLinearVelocity:Dot(chassis.CFrame.LookVector)
	sim.Rest = 0
	sim.Airborne = true
	local look = chassis.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude > TINY then
		local velocity = chassis.AssemblyLinearVelocity
		sim.Flown = Vector3.new(velocity.X, 0, velocity.Z):Dot(flat.Unit)
	end
end

function VehicleSim.step(sim: Sim, input: Input, dt: number)
	local chassis = sim.Chassis
	if chassis.Anchored or dt <= 0 then
		return
	end
	local cframe = chassis.CFrame
	local up = cframe.UpVector
	local boosting = nitro(sim, input, dt)
	if suspend(sim, up) >= DRIVE.MinGroundedWheels and up.Y > RECOVERY.FlipUpDot then
		drive(sim, input, cframe, boosting, dt)
	else
		air(sim, up, dt)
	end
	if up.Y < RECOVERY.FlipUpDot then
		sim.UpsideFor += dt
		if sim.UpsideFor >= Balance.VehicleAutoFlipSeconds then
			VehicleSim.flip(sim)
		end
	else
		sim.UpsideFor = 0
	end
end

function VehicleSim.speed(sim: Sim): number
	local velocity = sim.Chassis.AssemblyLinearVelocity
	return Vector3.new(velocity.X, 0, velocity.Z).Magnitude
end

return VehicleSim

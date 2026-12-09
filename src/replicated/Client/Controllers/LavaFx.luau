--!strict
-- Lava pools (World.Lava): a touch throws the local character up and out with a puff, and the glow breathes near the camera.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local World = require(Shared.Config.World) :: any
local ClientTestBus = require(script.Parent.ClientTestBus)
local UI = script.Parent.Parent:WaitForChild("UI")
local Vfx = require(UI:WaitForChild("Vfx") :: any)
local Sfx = require(UI:WaitForChild("Sfx") :: any)

local LavaFx = {}

local LAVA = World.Lava
local PULSE = Color3.fromHex(LAVA.PulseHex)

type Pool = { base: Color3, phase: number, touched: RBXScriptConnection }

local pools: { [BasePart]: Pool } = {}
local connections: { RBXScriptConnection } = {}
local nextBounce = 0
local elapsed, stepElapsed = 0, 0
local bounces = 0
local lastBounce: { [string]: any }? = nil

local function bounce(part: BasePart, hit: BasePart)
	local character = Players.LocalPlayer.Character
	if not character or not hit:IsDescendantOf(character) then
		return
	end
	local now = os.clock()
	if now < nextBounce then
		return
	end
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Sit then
		return
	end
	nextBounce = now + LAVA.CooldownSeconds
	local flat = Vector3.new(root.Position.X - part.Position.X, 0, root.Position.Z - part.Position.Z)
	local out = if flat.Magnitude > LAVA.CenterStuds then flat.Unit else -Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z).Unit
	humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
	root.AssemblyLinearVelocity = out * LAVA.OutSpeed + Vector3.new(0, LAVA.UpSpeed, 0)
	-- Air control slowed a plain velocity kick to a few studs a hop; the push holds until the player is clear of the edge.
	local radius = math.max(part.Size.Y, part.Size.Z) / 2
	local travel = math.max(radius - flat.Magnitude, 0) + LAVA.ClearStuds
	local attachment = root:FindFirstChild("RootAttachment") :: Attachment?
	if attachment then
		local push = Instance.new("LinearVelocity")
		push.Name = "LavaPush"
		push.Attachment0 = attachment
		push.RelativeTo = Enum.ActuatorRelativeTo.World
		push.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
		push.PrimaryTangentAxis = Vector3.xAxis
		push.SecondaryTangentAxis = Vector3.zAxis
		push.PlaneVelocity = Vector2.new(out.X, out.Z) * LAVA.OutSpeed
		push.ForceLimitsEnabled = false
		push.Parent = root
		task.delay(math.min(travel / LAVA.OutSpeed, 2 * LAVA.UpSpeed / workspace.Gravity), function()
			push:Destroy()
		end)
	end
	Vfx.puff(root.Position - Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2, 0), LAVA.PuffAmount)
	Sfx.play(LAVA.Sound, root)
	bounces += 1
	lastBounce = { Pool = part:GetAttribute("Pool"), At = root.Position, Out = out, Clock = now }
end

local function addPool(instance: Instance)
	if not instance:IsA("BasePart") or pools[instance] then
		return
	end
	local part = instance :: BasePart
	local index = part:GetAttribute("Pool")
	pools[part] = {
		base = part.Color,
		phase = (if type(index) == "number" then index else 0) * LAVA.PhaseStepSeconds,
		touched = part.Touched:Connect(function(hit: BasePart)
			bounce(part, hit)
		end),
	}
end

local function removePool(instance: Instance)
	local pool = pools[instance :: BasePart]
	if pool then
		pool.touched:Disconnect()
		pools[instance :: BasePart] = nil
	end
end

local function stepPulse(eye: Vector3)
	for part, pool in pools do
		if (part.Position - eye).Magnitude <= LAVA.RangeStuds then
			local wave = (1 - math.cos((elapsed + pool.phase) / LAVA.PulseSeconds * 2 * math.pi)) / 2
			part.Color = pool.base:Lerp(PULSE, wave * LAVA.PulseShare)
		end
	end
end

function LavaFx.init()
	ClientTestBus.register("lava", function()
		local count = 0
		for _ in pools do
			count += 1
		end
		return { Pools = count, Bounces = bounces, Last = lastBounce }
	end)
end

function LavaFx.start()
	for _, instance in CollectionService:GetTagged(LAVA.Tag) do
		addPool(instance)
	end
	table.insert(connections, CollectionService:GetInstanceAddedSignal(LAVA.Tag):Connect(addPool))
	table.insert(connections, CollectionService:GetInstanceRemovedSignal(LAVA.Tag):Connect(removePool))
	table.insert(connections, RunService.Heartbeat:Connect(function(dt: number)
		elapsed += dt
		stepElapsed += dt
		if stepElapsed < LAVA.StepSeconds then
			return
		end
		stepElapsed = 0
		local camera = workspace.CurrentCamera
		if camera then
			stepPulse(camera.CFrame.Position)
		end
	end))
end

function LavaFx.stop()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	for part in pools do
		removePool(part)
	end
end

return LavaFx

--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local SkyRail = require(Shared.SkyRail)
local Balance = require(Shared.Config.Balance) :: any
local World = require(Shared.Config.World) :: any

local SkyRideController = {}

local RIDE = World.SkyRide
local SECONDS: number = Balance.SkyLaunchSeconds
local BIND = "SkyRide"

local rails: { [string]: SkyRail.Rail } = {}
local connections: { RBXScriptConnection } = {}
local characterConnection: RBXScriptConnection? = nil
local saved: { Zoom: number, Humanoid: Humanoid }? = nil

local function railOf(kind: string): SkyRail.Rail
	local rail = rails[kind]
	if not rail then
		rail = SkyRail.ride(World, kind)
		rails[kind] = rail
	end
	return rail
end

-- The server moves riders in steps as it replicates; the rider's own view follows the same curve every frame.
local function follow(character: Model)
	local kind = character:GetAttribute(RIDE.RideAttribute)
	local startedAt = character:GetAttribute(RIDE.StartAttribute)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if type(kind) ~= "string" or type(startedAt) ~= "number" or not humanoid or not root or not root:IsA("BasePart") then
		return
	end
	local elapsed = math.min(workspace:GetServerTimeNow() - startedAt, SECONDS)
	local rail = railOf(kind)
	local seat = humanoid.SeatPart
	local car = seat and seat.Parent
	if car and car:IsA("Model") and car.PrimaryPart and car.PrimaryPart.Anchored then
		local chassis = car.PrimaryPart
		local lift = (chassis:GetAttribute("WheelRadius") :: number? or 0) + chassis.Size.Y / 2
		car:PivotTo(SkyRail.frame(World, rail, elapsed, SECONDS, lift))
	elseif not seat and root.Anchored then
		local lift = humanoid.HipHeight + root.Size.Y / 2 + RIDE.FootLiftStuds
		character:PivotTo(SkyRail.frame(World, rail, elapsed, SECONDS, lift, true))
	end
end

local function begin(character: Model)
	local player = Players.LocalPlayer
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if saved or not humanoid then
		return
	end
	saved = { Zoom = player.CameraMinZoomDistance, Humanoid = humanoid }
	player.CameraMinZoomDistance = math.max(player.CameraMinZoomDistance, math.min(RIDE.CameraZoomStuds, player.CameraMaxZoomDistance))
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
	RunService:BindToRenderStep(BIND, Enum.RenderPriority.Camera.Value - 1, function()
		follow(character)
	end)
end

local function finish()
	local player = Players.LocalPlayer
	RunService:UnbindFromRenderStep(BIND)
	if saved then
		player.CameraMinZoomDistance = saved.Zoom
		saved.Humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
		saved = nil
	end
end

local function watch(character: Model)
	finish()
	if characterConnection then
		characterConnection:Disconnect()
	end
	characterConnection = character:GetAttributeChangedSignal(RIDE.RideAttribute):Connect(function()
		if character:GetAttribute(RIDE.RideAttribute) then
			begin(character)
		else
			finish()
		end
	end)
	if character:GetAttribute(RIDE.RideAttribute) then
		begin(character)
	end
end

function SkyRideController.init() end

function SkyRideController.start()
	local player = Players.LocalPlayer
	table.insert(connections, player.CharacterAdded:Connect(watch))
	if player.Character then
		watch(player.Character)
	end
end

function SkyRideController.stop()
	finish()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	if characterConnection then
		characterConnection:Disconnect()
		characterConnection = nil
	end
end

return SkyRideController

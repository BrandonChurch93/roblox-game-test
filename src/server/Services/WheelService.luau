--!strict
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local World = require(Shared.Config.World) :: any

local WheelService = {}

local ROTOR_TAG = "WheelRotor"
local GONDOLA_TAG = "WheelGondola"

type Running = { Made: { Instance }, Parts: { BasePart } }

local running: { [Instance]: Running } = {}
local tagConnections: { RBXScriptConnection } = {}

local function attachment(parent: Instance?, name: string): Attachment?
	local found = parent and parent:FindFirstChild(name)
	return if found and found:IsA("Attachment") then found else nil
end

-- BuildCity leaves the wheel anchored and welded. Here the rotor turns on a motor around the axle and each gondola hangs from its pin, held upright.
function WheelService.release(rotor: Instance): boolean
	if running[rotor] or not rotor:IsA("Model") then
		return false
	end
	local hub = rotor.PrimaryPart
	local axle = rotor.Parent and rotor.Parent:FindFirstChild("Axle")
	local axleDrive, hubDrive = attachment(axle, "Drive"), attachment(hub, "Drive")
	if not hub or not axleDrive or not hubDrive then
		return false
	end
	local made: { Instance } = {}
	local motor = Instance.new("HingeConstraint")
	motor.Name = "Drive"
	motor.ActuatorType = Enum.ActuatorType.Motor
	motor.AngularVelocity = 2 * math.pi / World.Wheel.PeriodSeconds
	motor.MotorMaxTorque = math.huge
	motor.MotorMaxAcceleration = World.Wheel.AccelerationRadPerSec2
	motor.Attachment0 = axleDrive
	motor.Attachment1 = hubDrive
	motor.Parent = hub
	table.insert(made, motor)

	local roots: { BasePart } = { hub }
	local rootOf: { [Instance]: BasePart } = {}
	for _, cabin in rotor:GetChildren() do
		if not cabin:HasTag(GONDOLA_TAG) or not cabin:IsA("Model") then
			continue
		end
		local floor = cabin.PrimaryPart
		local pinName = cabin:GetAttribute("Pin")
		local pin = if type(pinName) == "string" then rotor:FindFirstChild(pinName) else nil
		local pinPoint, hang = attachment(pin, "Pin"), cabin:FindFirstChild("Hang", true)
		local upright = attachment(floor, "Upright")
		if not floor or not pinPoint or not hang or not hang:IsA("Attachment") or not upright then
			continue
		end
		local hinge = Instance.new("HingeConstraint")
		hinge.Name = "Hang"
		hinge.Attachment0 = pinPoint
		hinge.Attachment1 = hang
		hinge.Parent = floor
		local align = Instance.new("AlignOrientation")
		align.Name = "Upright"
		align.Mode = Enum.OrientationAlignmentMode.OneAttachment
		align.Attachment0 = upright
		align.CFrame = floor.CFrame.Rotation
		align.RigidityEnabled = true
		align.Parent = floor
		table.insert(made, hinge)
		table.insert(made, align)
		table.insert(roots, floor)
		rootOf[cabin] = floor
	end

	local parts: { BasePart } = {}
	for _, item in rotor:GetDescendants() do
		if item:IsA("BasePart") then
			local cabin = item:FindFirstAncestorWhichIsA("Model")
			local root = if cabin and rootOf[cabin] then rootOf[cabin] else hub
			item.Massless = item ~= root
			item.Anchored = false
			table.insert(parts, item)
		end
	end
	-- The server keeps the wheel, so every rider sees the same turn.
	for _, root in roots do
		pcall(function()
			root:SetNetworkOwner(nil)
		end)
	end
	running[rotor] = { Made = made, Parts = parts }
	return true
end

function WheelService.hold(rotor: Instance)
	local state = running[rotor]
	if not state then
		return
	end
	running[rotor] = nil
	for _, item in state.Made do
		item:Destroy()
	end
	for _, part in state.Parts do
		if part.Parent then
			part.Anchored = true
		end
	end
end

function WheelService.init() end

function WheelService.start()
	for _, rotor in CollectionService:GetTagged(ROTOR_TAG) do
		WheelService.release(rotor)
	end
	table.insert(tagConnections, CollectionService:GetInstanceAddedSignal(ROTOR_TAG):Connect(function(rotor: Instance)
		WheelService.release(rotor)
	end))
	table.insert(tagConnections, CollectionService:GetInstanceRemovedSignal(ROTOR_TAG):Connect(function(rotor: Instance)
		running[rotor] = nil
	end))
end

function WheelService.stop()
	for _, connection in tagConnections do
		connection:Disconnect()
	end
	table.clear(tagConnections)
	for rotor in running do
		WheelService.hold(rotor)
	end
end

return WheelService

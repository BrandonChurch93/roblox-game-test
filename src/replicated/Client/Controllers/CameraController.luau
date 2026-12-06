--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local World = require(Shared.Config.World) :: any

local CameraController = {}

local ARRIVED: string = World.Runtime.ArrivedAttribute
local VIEW = World.Runtime.ArrivalCamera

local connections: { RBXScriptConnection } = {}
local characterConnection: RBXScriptConnection? = nil

function CameraController.lookBehind(root: BasePart)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local frame = root.CFrame
	local flat = Vector3.new(frame.LookVector.X, 0, frame.LookVector.Z)
	if flat.Magnitude < 1e-3 then
		return
	end
	flat = flat.Unit
	local eye = root.Position - flat * VIEW.BackStuds + Vector3.yAxis * VIEW.UpStuds
	camera.CFrame = CFrame.lookAt(eye, root.Position + flat * VIEW.AheadStuds)
end

local function watch(character: Model)
	if characterConnection then
		characterConnection:Disconnect()
	end
	characterConnection = character:GetAttributeChangedSignal(ARRIVED):Connect(function()
		local root = character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			CameraController.lookBehind(root)
		end
	end)
end

function CameraController.init() end

function CameraController.start()
	local player = Players.LocalPlayer
	table.insert(connections, player.CharacterAdded:Connect(watch))
	local character = player.Character
	if character then
		watch(character)
		if character:GetAttribute(ARRIVED) then
			local root = character:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				CameraController.lookBehind(root)
			end
		end
	end
end

function CameraController.stop()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	if characterConnection then
		characterConnection:Disconnect()
		characterConnection = nil
	end
end

return CameraController

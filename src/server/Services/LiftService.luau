--!strict
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local World = require(Shared.Config.World) :: any

local LiftService = {}

local PAD_TAG = "LiftPad"
local ARRIVAL_TAG = "LiftArrival"

local connections: { [Instance]: RBXScriptConnection } = {}
local tagConnections: { RBXScriptConnection } = {}
local lastLift: { [Player]: number } = {}

function LiftService.arrival(id: string): BasePart?
	for _, point in CollectionService:GetTagged(ARRIVAL_TAG) do
		if point:IsA("BasePart") and point:GetAttribute("Id") == id then
			return point
		end
	end
	return nil
end

function LiftService.carry(player: Player, id: string): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or humanoid.Health <= 0 or humanoid.SeatPart then
		return false
	end
	local now = os.clock()
	if now - (lastLift[player] or -math.huge) < World.Lifts.CooldownSeconds then
		return false
	end
	local target = LiftService.arrival(id)
	if not target then
		return false
	end
	lastLift[player] = now
	character:PivotTo(target.CFrame + Vector3.yAxis * World.Lifts.LiftStuds)
	return true
end

local function hook(pad: Instance)
	if not pad:IsA("BasePart") or connections[pad] then
		return
	end
	connections[pad] = pad.Touched:Connect(function(hit: BasePart)
		local player = Players:GetPlayerFromCharacter(hit.Parent)
		local to = pad:GetAttribute("To")
		if player and type(to) == "string" then
			LiftService.carry(player, to)
		end
	end)
end

local function unhook(pad: Instance)
	local connection = connections[pad]
	if connection then
		connection:Disconnect()
		connections[pad] = nil
	end
end

function LiftService.init() end

function LiftService.start()
	for _, pad in CollectionService:GetTagged(PAD_TAG) do
		hook(pad)
	end
	table.insert(tagConnections, CollectionService:GetInstanceAddedSignal(PAD_TAG):Connect(hook))
	table.insert(tagConnections, CollectionService:GetInstanceRemovedSignal(PAD_TAG):Connect(unhook))
	table.insert(tagConnections, Players.PlayerRemoving:Connect(function(player: Player)
		lastLift[player] = nil
	end))
end

function LiftService.stop()
	for _, connection in tagConnections do
		connection:Disconnect()
	end
	table.clear(tagConnections)
	for pad in connections do
		unhook(pad)
	end
end

return LiftService

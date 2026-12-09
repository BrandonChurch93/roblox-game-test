--!strict
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Net = require(Shared.Net)
local Types = require(Shared.Types)
local World = require(Shared.Config.World) :: any
local ActorService = require(script.Parent.ActorService)
local AntiExploit = require(script.Parent.AntiExploit)
local EconomyService = require(script.Parent.EconomyService)
local EggService = require(script.Parent.EggService)
local ShowcaseService = require(script.Parent.ShowcaseService)

type Actor = Types.Actor

local LiftService = {}

local PAD_TAG = "LiftPad"
local ARRIVAL_TAG = "LiftArrival"
local CALL_TAGS = { "ServicePoint", "LiftCall" }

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

function LiftService.callPoint(id: string): BasePart?
	for _, tag in CALL_TAGS do
		for _, point in CollectionService:GetTagged(tag) do
			if point:IsA("BasePart") and point:GetAttribute("Id") == id then
				return point
			end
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
	AntiExploit.pivot(character, target.CFrame + Vector3.yAxis * World.Lifts.LiftStuds)
	return true
end

-- A carrier or a hot egg carrier on a pass holders' roof would be out of everyone's reach.
function LiftService.ride(actor: Actor, rideId: string): (boolean, string)
	local ride = World.Lifts.Rides[rideId]
	local player = actor.Player
	if not ride or not player then
		return false, Net.Reason.NotFound
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local from = LiftService.callPoint(ride.From)
	if not root or not root:IsA("BasePart") or not from then
		return false, Net.Reason.NotReady
	end
	if (root.Position - from.Position).Magnitude > World.Lifts.CallStuds then
		return false, Net.Reason.TooFar
	end
	if ride.Pass and not EconomyService.hasPass(actor, ride.Pass) then
		Net.fire("Notice", player, "Lift.VipOnly")
		return false, Net.Reason.NotAllowed
	end
	if ShowcaseService.isCarrier(actor) or EggService.isHotCarrier(actor) then
		Net.fire("Notice", player, "Lift.Carrying")
		return false, Net.Reason.NotAllowed
	end
	if not LiftService.carry(player, ride.To) then
		return false, Net.Reason.Busy
	end
	return true, Net.Reason.Ok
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
	Net.on("RideLift", function(player: Player, rideId: string)
		local actor = ActorService.get(player)
		if not actor or not actor.Data then
			return false, Net.Reason.NotReady
		end
		return LiftService.ride(actor, rideId)
	end)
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

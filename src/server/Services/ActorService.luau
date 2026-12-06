--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Signal = require(Shared.Signal)
local Types = require(Shared.Types)

local ActorService = {}

export type Actor = Types.Actor

local FIRST_SIMULATED_ID = -1

local byUserId: { [number]: Actor } = {}
local simulatedPositions: { [number]: Vector3 } = {}
local nextSimulatedId = FIRST_SIMULATED_ID

ActorService.Added = Signal.new() :: Signal.Signal<Actor>
ActorService.Removing = Signal.new() :: Signal.Signal<Actor>

local function playerPosition(self: Actor): Vector3?
	local player = self.Player
	local character = player and player.Character
	local root = character and character.PrimaryPart
	return if root then root.Position else nil
end

local function simulatedPosition(self: Actor): Vector3?
	return simulatedPositions[self.UserId]
end

function ActorService.init() end

function ActorService.start() end

function ActorService.addPlayer(player: Player, profile: any): Actor
	local actor: Actor = {
		UserId = player.UserId,
		Name = player.Name,
		Player = player,
		Simulated = false,
		Data = profile.Data,
		Profile = profile,
		getPosition = playerPosition,
	}
	byUserId[actor.UserId] = actor
	ActorService.Added:Fire(actor)
	return actor
end

function ActorService.addSimulated(name: string, profile: any, position: Vector3): Actor
	local userId = nextSimulatedId
	nextSimulatedId -= 1
	local actor: Actor = {
		UserId = userId,
		Name = name,
		Player = nil,
		Simulated = true,
		Data = profile.Data,
		Profile = profile,
		getPosition = simulatedPosition,
	}
	simulatedPositions[userId] = position
	byUserId[userId] = actor
	ActorService.Added:Fire(actor)
	return actor
end

function ActorService.nextSimulatedId(): number
	return nextSimulatedId
end

function ActorService.remove(actor: Actor)
	if byUserId[actor.UserId] ~= actor then
		return
	end
	ActorService.Removing:Fire(actor)
	byUserId[actor.UserId] = nil
	simulatedPositions[actor.UserId] = nil
end

function ActorService.setSimulatedPosition(actor: Actor, position: Vector3)
	if actor.Simulated then
		simulatedPositions[actor.UserId] = position
	end
end

function ActorService.get(player: Player): Actor?
	return byUserId[player.UserId]
end

function ActorService.byUserId(userId: number): Actor?
	return byUserId[userId]
end

function ActorService.byName(name: string): Actor?
	for _, actor in byUserId do
		if actor.Name == name then
			return actor
		end
	end
	return nil
end

function ActorService.all(): { Actor }
	local list = {}
	for _, actor in byUserId do
		table.insert(list, actor)
	end
	table.sort(list, function(a, b)
		return a.UserId < b.UserId
	end)
	return list
end

function ActorService.firstPlayer(): Actor?
	for _, player in Players:GetPlayers() do
		local actor = byUserId[player.UserId]
		if actor then
			return actor
		end
	end
	return nil
end

function ActorService.isActive(actor: Actor): boolean
	return byUserId[actor.UserId] == actor
end

return ActorService

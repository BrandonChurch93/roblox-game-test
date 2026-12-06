--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Net = require(Shared.Net)
local Types = require(Shared.Types)
local ActorService = require(script.Parent.ActorService)

local StateService = {}

type Actor = Types.Actor
export type Path = string | { string | number }

local SESSION_ROOT = "Session"
local HIDDEN_PREFIX = { "Purchases", "ReceiptIds" }

local sessions: { [number]: { [string]: any } } = {}
local privateQueues: { [number]: { any } } = {}
local privateSequences: { [number]: number } = {}
local waitingForData: { [Player]: boolean } = {}
local booted: { [Player]: boolean } = {}

local publicState: { [string]: { [string]: any } } = {}
local publicQueue: { any } = {}
local publicSequence = 0

local worldState: { [string]: any } = {}
local worldQueue: { any } = {}
local worldSequence = 0

local heartbeat: RBXScriptConnection? = nil

local function normalize(path: Path): { string | number }
	if type(path) == "string" then
		return string.split(path, ".")
	end
	return path
end

local function read(root: any, path: { string | number }, first: number): any
	local node = root
	for index = first, #path do
		if type(node) ~= "table" then
			return nil
		end
		node = node[path[index]]
	end
	return node
end

local function write(root: any, path: { string | number }, first: number, value: any)
	local node = root
	for index = first, #path - 1 do
		local nextNode = node[path[index]]
		if type(nextNode) ~= "table" then
			nextNode = {}
			node[path[index]] = nextNode
		end
		node = nextNode
	end
	node[path[#path]] = value
end

local function isHidden(path: { string | number }): boolean
	for index, part in HIDDEN_PREFIX do
		if path[index] ~= part then
			return false
		end
	end
	return true
end

local function sessionOf(actor: Actor): { [string]: any }
	local session = sessions[actor.UserId]
	if not session then
		session = {}
		sessions[actor.UserId] = session
	end
	return session
end

local function publicKey(actor: Actor): string
	return tostring(actor.UserId)
end

local function privateSnapshot(actor: Actor): { [string]: any }
	local copy = table.clone(actor.Data :: any)
	local purchases = table.clone(copy.Purchases)
	purchases.ReceiptIds = nil
	copy.Purchases = purchases
	copy[SESSION_ROOT] = sessionOf(actor)
	return copy
end

local function sendSnapshot(actor: Actor)
	local player = actor.Player
	if not player then
		return
	end
	local sequence = privateSequences[actor.UserId] or 0
	privateSequences[actor.UserId] = sequence
	privateQueues[actor.UserId] = {}
	Net.fire("StateSnapshot", player, {
		UserId = actor.UserId,
		Private = privateSnapshot(actor),
		Sequence = sequence,
		Public = publicState,
		PublicSequence = publicSequence,
		World = worldState,
		WorldSequence = worldSequence,
	})
end

local function flush()
	for userId, queue in privateQueues do
		if #queue > 0 then
			local actor = ActorService.byUserId(userId)
			local player = actor and actor.Player
			privateQueues[userId] = {}
			if player then
				local sequence = privateSequences[userId] + 1
				privateSequences[userId] = sequence
				Net.fire("StatePatch", player, sequence, queue)
			end
		end
	end
	if #publicQueue > 0 then
		local queue = publicQueue
		publicQueue = {}
		publicSequence += 1
		Net.fireAll("PublicPatch", publicSequence, queue)
	end
	if #worldQueue > 0 then
		local queue = worldQueue
		worldQueue = {}
		worldSequence += 1
		Net.fireAll("WorldPatch", worldSequence, queue)
	end
end

function StateService.init() end

function StateService.start()
	ActorService.Added:Connect(function(actor: Actor)
		sessionOf(actor)
		local key = publicKey(actor)
		local entry = publicState[key] or {}
		entry.Name = actor.Name
		entry.Simulated = actor.Simulated
		publicState[key] = entry
		table.insert(publicQueue, { U = key, P = {}, V = entry })
		local player = actor.Player
		if player and waitingForData[player] then
			waitingForData[player] = nil
			sendSnapshot(actor)
		end
	end)

	ActorService.Removing:Connect(function(actor: Actor)
		local key = publicKey(actor)
		publicState[key] = nil
		table.insert(publicQueue, { U = key, Gone = true })
		sessions[actor.UserId] = nil
		privateQueues[actor.UserId] = nil
		privateSequences[actor.UserId] = nil
		if actor.Player then
			waitingForData[actor.Player] = nil
		end
	end)

	Net.on("StateReady", function(player: Player)
		local actor = ActorService.get(player)
		if actor then
			sendSnapshot(actor)
		else
			waitingForData[player] = true
		end
	end)

	Net.on("ClientBooted", function(player: Player)
		booted[player] = true
	end)

	game:GetService("Players").PlayerRemoving:Connect(function(player: Player)
		waitingForData[player] = nil
		booted[player] = nil
	end)

	heartbeat = RunService.Heartbeat:Connect(flush)
end

function StateService.stop()
	if heartbeat then
		heartbeat:Disconnect()
		heartbeat = nil
	end
end

function StateService.get(actor: Actor, path: Path): any
	local parts = normalize(path)
	if parts[1] == SESSION_ROOT then
		return read(sessionOf(actor), parts, 2)
	end
	return read(actor.Data, parts, 1)
end

function StateService.set(actor: Actor, path: Path, value: any)
	local parts = normalize(path)
	if #parts == 0 then
		error("StateService.set needs a path", 2)
	end
	if parts[1] == SESSION_ROOT then
		if #parts == 1 then
			error("StateService.set cannot replace the Session root", 2)
		end
		write(sessionOf(actor), parts, 2, value)
	else
		write(actor.Data, parts, 1, value)
	end
	local queue = privateQueues[actor.UserId]
	if queue and not isHidden(parts) then
		table.insert(queue, { P = parts, V = value })
	end
end

function StateService.increment(actor: Actor, path: Path, delta: number): number
	local value = (StateService.get(actor, path) or 0) + delta
	StateService.set(actor, path, value)
	return value
end

function StateService.touch(actor: Actor, path: Path)
	StateService.set(actor, path, StateService.get(actor, path))
end

function StateService.getPublic(actor: Actor, path: Path?): any
	local entry = publicState[publicKey(actor)]
	if not entry or not path then
		return entry
	end
	return read(entry, normalize(path), 1)
end

function StateService.setPublic(actor: Actor, path: Path, value: any)
	local parts = normalize(path)
	local key = publicKey(actor)
	local entry = publicState[key]
	if not entry then
		entry = {}
		publicState[key] = entry
	end
	if #parts == 0 then
		error("StateService.setPublic needs a path", 2)
	end
	write(entry, parts, 1, value)
	table.insert(publicQueue, { U = key, P = parts, V = value })
end

function StateService.getWorld(path: Path): any
	return read(worldState, normalize(path), 1)
end

function StateService.setWorld(path: Path, value: any)
	local parts = normalize(path)
	if #parts == 0 then
		error("StateService.setWorld needs a path", 2)
	end
	write(worldState, parts, 1, value)
	table.insert(worldQueue, { P = parts, V = value })
end

function StateService.snapshot(actor: Actor): { [string]: any }
	return privateSnapshot(actor)
end

function StateService.isReplicating(actor: Actor): boolean
	return privateQueues[actor.UserId] ~= nil
end

function StateService.isBooted(actor: Actor): boolean
	return actor.Player ~= nil and booted[actor.Player] == true
end

function StateService.flushNow()
	flush()
end

return StateService

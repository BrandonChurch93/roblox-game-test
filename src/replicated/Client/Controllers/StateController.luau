--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Net = require(Shared.Net)
local Signal = require(Shared.Signal)

local StateController = {}

export type Path = string | { string | number }
type Parts = { string | number }
type Observer = { root: "Private" | "World", path: Parts, callback: (value: any) -> (), active: boolean }
type Batch = { sequence: number, patches: { any } }

local privateState: { [string]: any } = {}
local publicState: { [string]: { [string]: any } } = {}
local worldState: { [string]: any } = {}

local ready = false
local connected = false
local waiting: { thread } = {}
local sequences = { Private = 0, Public = 0, World = 0 }
local buffered: { Private: { Batch }, Public: { Batch }, World: { Batch } } = { Private = {}, Public = {}, World = {} }
local observers: { Observer } = {}

StateController.PublicChanged = Signal.new() :: Signal.Signal<string, Parts?>
StateController.Ready = Signal.new()

local function normalize(path: Path): Parts
	if type(path) == "string" then
		if path == "" then
			return {}
		end
		return string.split(path, ".")
	end
	return path
end

local function read(root: any, path: Parts): any
	local node = root
	for _, part in path do
		if type(node) ~= "table" then
			return nil
		end
		node = node[part]
	end
	return node
end

local function write(root: any, path: Parts, value: any)
	local node = root
	for index = 1, #path - 1 do
		local nextNode = node[path[index]]
		if type(nextNode) ~= "table" then
			nextNode = {}
			node[path[index]] = nextNode
		end
		node = nextNode
	end
	node[path[#path]] = value
end

local function related(a: Parts, b: Parts): boolean
	for index = 1, math.min(#a, #b) do
		if tostring(a[index]) ~= tostring(b[index]) then
			return false
		end
	end
	return true
end

local function notify(root: "Private" | "World", state: any, patches: { any })
	local due: { Observer } = {}
	for _, observer in observers do
		if observer.active and observer.root == root then
			for _, patch in patches do
				if related(observer.path, patch.P) then
					table.insert(due, observer)
					break
				end
			end
		end
	end
	for _, observer in due do
		if observer.active then
			task.spawn(observer.callback, read(state, observer.path))
		end
	end
end

local function applyPrivate(patches: { any })
	for _, patch in patches do
		write(privateState, patch.P, patch.V)
	end
	notify("Private", privateState, patches)
end

local function applyWorld(patches: { any })
	for _, patch in patches do
		write(worldState, patch.P, patch.V)
	end
	notify("World", worldState, patches)
end

local function applyPublic(patches: { any })
	for _, patch in patches do
		local key: string = patch.U
		if patch.Gone then
			publicState[key] = nil
			StateController.PublicChanged:Fire(key, nil)
		elseif #patch.P == 0 then
			publicState[key] = patch.V
			StateController.PublicChanged:Fire(key, patch.P)
		else
			local entry = publicState[key]
			if not entry then
				entry = {}
				publicState[key] = entry
			end
			write(entry, patch.P, patch.V)
			StateController.PublicChanged:Fire(key, patch.P)
		end
	end
end

local APPLY = { Private = applyPrivate, Public = applyPublic, World = applyWorld }

local function receive(channel: "Private" | "Public" | "World", sequence: number, patches: { any })
	if not ready then
		table.insert(buffered[channel], { sequence = sequence, patches = patches })
		return
	end
	if sequence > sequences[channel] then
		sequences[channel] = sequence
		APPLY[channel](patches)
	end
end

local function onSnapshot(snapshot: any)
	privateState = snapshot.Private
	publicState = snapshot.Public
	worldState = snapshot.World
	sequences.Private = snapshot.Sequence
	sequences.Public = snapshot.PublicSequence
	sequences.World = snapshot.WorldSequence
	local first = not ready
	ready = true
	for channel, batches in buffered do
		table.sort(batches, function(a, b)
			return a.sequence < b.sequence
		end)
		for _, batch in batches do
			receive(channel :: any, batch.sequence, batch.patches)
		end
		table.clear(batches)
	end
	if first then
		for _, thread in waiting do
			task.spawn(thread)
		end
		table.clear(waiting)
		StateController.Ready:Fire()
	end
end

function StateController.connect()
	if not connected then
		connected = true
		Net.listen("StateSnapshot", onSnapshot)
		Net.listen("StatePatch", function(sequence: number, patches: { any })
			receive("Private", sequence, patches)
		end)
		Net.listen("PublicPatch", function(sequence: number, patches: { any })
			receive("Public", sequence, patches)
		end)
		Net.listen("WorldPatch", function(sequence: number, patches: { any })
			receive("World", sequence, patches)
		end)
		Net.send("StateReady")
	end
	if not ready then
		table.insert(waiting, coroutine.running())
		coroutine.yield()
	end
end

function StateController.isReady(): boolean
	return ready
end

function StateController.get(path: Path): any
	return read(privateState, normalize(path))
end

function StateController.getWorld(path: Path): any
	return read(worldState, normalize(path))
end

function StateController.getPublic(userId: number | string, path: Path?): any
	local entry = publicState[tostring(userId)]
	if not entry or not path then
		return entry
	end
	return read(entry, normalize(path))
end

function StateController.allPublic(): { [string]: { [string]: any } }
	return publicState
end

function StateController.localKey(): string
	return tostring(Players.LocalPlayer.UserId)
end

local function observe(root: "Private" | "World", path: Path, callback: (value: any) -> ()): () -> ()
	local observer: Observer = { root = root, path = normalize(path), callback = callback, active = true }
	table.insert(observers, observer)
	return function()
		observer.active = false
		local index = table.find(observers, observer)
		if index then
			table.remove(observers, index)
		end
	end
end

function StateController.observe(path: Path, callback: (value: any) -> ()): () -> ()
	return observe("Private", path, callback)
end

function StateController.observeWorld(path: Path, callback: (value: any) -> ()): () -> ()
	return observe("World", path, callback)
end

function StateController.serverNow(): number
	local clock = worldState.Clock
	return workspace:GetServerTimeNow() + (if clock then clock.Offset else 0)
end

function StateController.init() end

function StateController.start() end

return StateController

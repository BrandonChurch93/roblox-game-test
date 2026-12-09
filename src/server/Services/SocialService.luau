--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Log = require(Shared.Log)
local Signal = require(Shared.Signal)
local Types = require(Shared.Types)
local Game = require(Shared.Config.Game) :: any
local ActorService = require(script.Parent.ActorService)
local StateService = require(script.Parent.StateService)

local SocialService = {}

type Actor = Types.Actor

local TAG = "SocialService"
local FRIENDS_PATH = { "Session", "FriendsHere" }
local GROUP_PATH = { "Session", "InGroup" }

SocialService.FriendsChanged = Signal.new() :: Signal.Signal<Actor, number>
SocialService.GroupChanged = Signal.new() :: Signal.Signal<Actor, boolean>

-- Both directions of a pair, asked once a session: the answer is a web call, and a friendship made mid session is rare.
local known: { [number]: { [number]: boolean } } = {}
local groupOf: { [number]: boolean } = {}

local function pairSet(userId: number): { [number]: boolean }
	local set = known[userId]
	if not set then
		set = {}
		known[userId] = set
	end
	return set
end

local function record(a: number, b: number, friends: boolean)
	pairSet(a)[b] = friends
	pairSet(b)[a] = friends
end

function SocialService.areFriends(a: Actor, b: Actor): boolean
	if a.UserId == b.UserId then
		return false
	end
	local answer = pairSet(a.UserId)[b.UserId]
	if answer ~= nil then
		return answer
	end
	local player = a.Player
	if not player or not b.Player then
		return false
	end
	local ok, result = pcall(function()
		return player:IsFriendsWithAsync(b.UserId)
	end)
	if not ok then
		Log.warn(TAG, "Friend check failed: %s", tostring(result))
		return false
	end
	record(a.UserId, b.UserId, result == true)
	return result == true
end

function SocialService.friendsHere(actor: Actor): number
	local count = 0
	for _, other in ActorService.all() do
		if other ~= actor and pairSet(actor.UserId)[other.UserId] == true then
			count += 1
		end
	end
	return count
end

local function publish(actor: Actor)
	local count = SocialService.friendsHere(actor)
	if StateService.get(actor, FRIENDS_PATH) ~= count then
		StateService.set(actor, FRIENDS_PATH, count)
		SocialService.FriendsChanged:Fire(actor, count)
	end
end

local function publishAll()
	for _, actor in ActorService.all() do
		publish(actor)
	end
end

-- Test hook: simulated actors have no Roblox friends, so a test pairs them by hand.
function SocialService.setFriends(a: Actor, b: Actor, friends: boolean)
	record(a.UserId, b.UserId, friends)
	publishAll()
end

function SocialService.inGroup(actor: Actor): boolean
	return groupOf[actor.UserId] == true
end

function SocialService.setInGroup(actor: Actor, value: boolean)
	groupOf[actor.UserId] = value
	StateService.set(actor, GROUP_PATH, value)
	SocialService.GroupChanged:Fire(actor, value)
end

local function checkGroup(actor: Actor)
	local player = actor.Player
	if not player or Game.GroupId == 0 then
		return
	end
	local ok, result = pcall(function()
		return player:IsInGroupAsync(Game.GroupId)
	end)
	if not ok then
		Log.warn(TAG, "Group check failed: %s", tostring(result))
		return
	end
	if ActorService.isActive(actor) then
		SocialService.setInGroup(actor, result == true)
	end
end

local function onAdded(actor: Actor)
	task.spawn(checkGroup, actor)
	for _, other in ActorService.all() do
		if other ~= actor then
			task.spawn(function()
				SocialService.areFriends(actor, other)
				publish(actor)
				publish(other)
			end)
		end
	end
	publish(actor)
end

function SocialService.init() end

function SocialService.start()
	ActorService.Added:Connect(onAdded)
	ActorService.Removing:Connect(function(actor: Actor)
		groupOf[actor.UserId] = nil
		known[actor.UserId] = nil
		for _, set in known do
			set[actor.UserId] = nil
		end
		task.defer(publishAll)
	end)
end

return SocialService

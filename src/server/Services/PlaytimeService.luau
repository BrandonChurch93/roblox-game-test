--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Signal = require(Shared.Signal)
local Types = require(Shared.Types)
local Balance = require(Shared.Config.Balance) :: any
local ActorService = require(script.Parent.ActorService)
local PetService = require(script.Parent.PetService)
local SocialService = require(script.Parent.SocialService)
local StateService = require(script.Parent.StateService)
local StatsService = require(script.Parent.StatsService)

local PlaytimeService = {}

type Actor = Types.Actor
type Clocks = { played: number, friend: number, showcase: number }

local SECONDS_PER_MINUTE = 60
local SESSION_PATH = { "Session", "PlaySeconds" }

local clocks: { [Actor]: Clocks } = {}

function PlaytimeService.hasShowcasedPet(actor: Actor): boolean
	local data = actor.Data :: Types.PlayerData?
	if not data then
		return false
	end
	for uid, record in data.Pets do
		if record.Slot and record.Slot.Kind == "showcase" and not PetService.isAway(actor, uid) then
			return true
		end
	end
	return false
end

function PlaytimeService.sessionSeconds(actor: Actor): number
	return StateService.get(actor, SESSION_PATH) or 0
end

local function minutes(clock: Clocks, key: string, seconds: number): number
	local total = (clock :: any)[key] + seconds
	local whole = math.floor(total / SECONDS_PER_MINUTE)
	;(clock :: any)[key] = total - whole * SECONDS_PER_MINUTE
	return whole
end

PlaytimeService.BoostEnded = Signal.new() :: Signal.Signal<Actor, string>

-- A personal boost or potion runs on time played, never while the player is away.
local function countDownBoosts(actor: Actor, seconds: number)
	local ended = {}
	for kind, left in (actor.Data :: Types.PlayerData).Boosts do
		local remaining = left - seconds
		StateService.set(actor, { "Boosts", kind }, if remaining > 0 then remaining else nil)
		if remaining <= 0 then
			table.insert(ended, kind)
		end
	end
	for _, kind in ended do
		PlaytimeService.BoostEnded:Fire(actor, kind)
	end
end

-- Each clock keeps its part minute, so a minute counts only once it is whole under its own condition.
function PlaytimeService.accrue(actor: Actor, seconds: number)
	if not actor.Data or seconds <= 0 then
		return
	end
	countDownBoosts(actor, seconds)
	local clock = clocks[actor]
	if not clock then
		clock = { played = 0, friend = 0, showcase = 0 }
		clocks[actor] = clock
	end
	StateService.increment(actor, { "PlaytimeSeconds" }, seconds)
	StateService.increment(actor, SESSION_PATH, seconds)
	local played = minutes(clock, "played", seconds)
	if played > 0 then
		StatsService.add(actor, "minutes_played", played)
	end
	if SocialService.friendsHere(actor) > 0 then
		local friend = minutes(clock, "friend", seconds)
		if friend > 0 then
			StatsService.add(actor, "friend_minutes", friend)
		end
	end
	if PlaytimeService.hasShowcasedPet(actor) then
		local showcase = minutes(clock, "showcase", seconds)
		if showcase > 0 then
			StatsService.add(actor, "showcase_minutes", showcase)
		end
	end
end

function PlaytimeService.init() end

function PlaytimeService.start()
	ActorService.Removing:Connect(function(actor: Actor)
		clocks[actor] = nil
	end)
	-- Counted in real seconds, never from the game clock: a clock advanced for a test must not age a new player.
	local owed = 0
	RunService.Heartbeat:Connect(function(dt: number)
		owed += dt
		if owed < Balance.PlaytimeTickSeconds then
			return
		end
		local seconds = owed
		owed = 0
		for _, actor in ActorService.all() do
			if actor.Data and not actor.Simulated then
				PlaytimeService.accrue(actor, seconds)
			end
		end
	end)
end

return PlaytimeService

--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Formulas = require(Shared.Formulas)
local Net = require(Shared.Net)
local Signal = require(Shared.Signal)
local Types = require(Shared.Types)
local Balance = require(Shared.Config.Balance) :: any
local Sprint = require(Shared.Config.Sprint) :: any
local ActorService = require(script.Parent.ActorService)
local AdminService = require(script.Parent.AdminService)
local ClockService = require(script.Parent.ClockService)
local EggService = require(script.Parent.EggService)
local StateService = require(script.Parent.StateService)

local SprintService = {}

type Actor = Types.Actor

local STUN_PATH = { "Session", "StunnedUntil" }
local LEVEL_PATH = { "Sprint", "Level" }
local XP_PATH = { "Sprint", "Xp" }

SprintService.LevelChanged = Signal.new() :: Signal.Signal<Actor, number>

local hooks: { [number]: RBXScriptConnection } = {}
local connections: { RBXScriptConnection } = {}

function SprintService.isStunned(actor: Actor): boolean
	local untilTime = StateService.get(actor, STUN_PATH)
	return type(untilTime) == "number" and untilTime > ClockService.now()
end

function SprintService.walkSpeed(actor: Actor): number
	if SprintService.isStunned(actor) then
		return 0
	end
	local speed = Formulas.walkSpeed((actor.Data :: Types.PlayerData).Sprint.Level)
	if #EggService.carried(actor) > 0 then
		speed *= Balance.CarryEggSpeedFactor
	end
	return speed
end

function SprintService.refresh(actor: Actor)
	local player = actor.Player
	local character = player and player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = SprintService.walkSpeed(actor)
	end
end

function SprintService.stun(actor: Actor, seconds: number)
	local untilTime = ClockService.now() + seconds
	StateService.set(actor, STUN_PATH, untilTime)
	SprintService.refresh(actor)
	task.delay(seconds, function()
		if ActorService.isActive(actor) and not SprintService.isStunned(actor) then
			SprintService.refresh(actor)
		end
	end)
end

function SprintService.addXp(actor: Actor, amount: number): number
	local sprint = (actor.Data :: Types.PlayerData).Sprint
	local level = sprint.Level
	if amount <= 0 or level >= Sprint.MaxLevel then
		return level
	end
	local xp = sprint.Xp + amount
	while level < Sprint.MaxLevel and xp >= Formulas.sprintXpToNext(level) do
		xp -= Formulas.sprintXpToNext(level)
		level += 1
	end
	if level >= Sprint.MaxLevel then
		xp = 0
	end
	StateService.set(actor, XP_PATH, xp)
	if level ~= sprint.Level then
		StateService.set(actor, LEVEL_PATH, level)
		SprintService.refresh(actor)
		if actor.Player then
			Net.fire("Notice", actor.Player, "Sprint.LevelUp", { level = level })
		end
		SprintService.LevelChanged:Fire(actor, level)
	end
	return level
end

function SprintService.getaway(actor: Actor): number
	local xp = Formulas.getawayXp((actor.Data :: Types.PlayerData).Sprint.Treadmill)
	SprintService.addXp(actor, xp)
	return xp
end

local function hook(actor: Actor)
	local player = actor.Player
	if not player then
		return
	end
	hooks[actor.UserId] = player.CharacterAdded:Connect(function(character: Model)
		character:WaitForChild("Humanoid")
		SprintService.refresh(actor)
	end)
	if player.Character then
		SprintService.refresh(actor)
	end
end

function SprintService.init()
	AdminService.register("sprint", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		if type(arguments.Xp) == "number" then
			SprintService.addXp(actor, arguments.Xp)
		end
		local sprint = (actor.Data :: Types.PlayerData).Sprint
		return { Level = sprint.Level, Xp = sprint.Xp, Treadmill = sprint.Treadmill, WalkSpeed = SprintService.walkSpeed(actor) }
	end)
end

function SprintService.start()
	table.insert(connections, ActorService.Added:Connect(hook))
	for _, actor in ActorService.all() do
		hook(actor)
	end
	table.insert(connections, ActorService.Removing:Connect(function(actor: Actor)
		local found = hooks[actor.UserId]
		if found then
			found:Disconnect()
			hooks[actor.UserId] = nil
		end
	end))
	table.insert(connections, EggService.CarryChanged:Connect(function(actor: Actor)
		SprintService.refresh(actor)
	end))
	table.insert(connections, EggService.Getaway:Connect(function(actor: Actor)
		SprintService.getaway(actor)
	end))
end

function SprintService.stop()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	for _, found in hooks do
		found:Disconnect()
	end
	table.clear(hooks)
end

return SprintService

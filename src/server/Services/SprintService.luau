--!strict
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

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
local EconomyService = require(script.Parent.EconomyService)
local EggService = require(script.Parent.EggService)
local StateService = require(script.Parent.StateService)
local StatsService = require(script.Parent.StatsService)

local SprintService = {}

type Actor = Types.Actor
type Runner = { Actor: Actor, Bay: BasePart, Index: number, Owed: number, NextTick: number }

local STUN_PATH = { "Session", "StunnedUntil" }
local CARRYING_PATH = { "Session", "Carrying" }
local LEVEL_PATH = { "Sprint", "Level" }
local XP_PATH = { "Sprint", "Xp" }
local TREADMILL_PATH = { "Sprint", "Treadmill" }
local TRAINING_PUBLIC = { "Training" }
local BAY_TAG = "TreadmillBay"
local SERVICE_TAG = "ServicePoint"
local GYM_DESK = "gym_desk"

SprintService.LevelChanged = Signal.new() :: Signal.Signal<Actor, number>

local hooks: { [number]: RBXScriptConnection } = {}
local connections: { RBXScriptConnection } = {}
local runners: { [number]: Runner } = {}
local trainLoop: RBXScriptConnection? = nil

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
	if StateService.get(actor, CARRYING_PATH) ~= nil then
		speed *= Balance.CarryPetSpeedFactor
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

-- Levels from XP are earned by training or getaways and count as sprint_levels; a Sprint Shake must set Level without this.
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
		StatsService.add(actor, "sprint_levels", level - sprint.Level)
		StateService.set(actor, LEVEL_PATH, level)
		SprintService.refresh(actor)
		if actor.Player then
			Net.fire("Notice", actor.Player, "Sprint.LevelUp", { level = level })
		end
		SprintService.LevelChanged:Fire(actor, level)
	end
	return level
end

-- Bought levels (Sprint Shake, Starter Pack) are not trained, so they never count as sprint_levels.
function SprintService.addLevels(actor: Actor, levels: number): number
	local sprint = (actor.Data :: Types.PlayerData).Sprint
	local level = math.min(Sprint.MaxLevel, sprint.Level + math.max(0, math.floor(levels)))
	if level == sprint.Level then
		return 0
	end
	local gained = level - sprint.Level
	StateService.set(actor, LEVEL_PATH, level)
	if level >= Sprint.MaxLevel then
		StateService.set(actor, XP_PATH, 0)
	end
	SprintService.refresh(actor)
	SprintService.LevelChanged:Fire(actor, level)
	return gained
end

function SprintService.getaway(actor: Actor): number
	local xp = Formulas.getawayXp((actor.Data :: Types.PlayerData).Sprint.Treadmill)
	SprintService.addXp(actor, xp)
	return xp
end

function SprintService.levelShare(level: number, xp: number): number
	if level >= Sprint.MaxLevel then
		return 1
	end
	return math.clamp(xp / Formulas.sprintXpToNext(level), 0, 1)
end

local function rootOf(actor: Actor): (BasePart?, Humanoid?)
	local player = actor.Player
	local character = player and player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if root and root:IsA("BasePart") and humanoid then
		return root, humanoid
	end
	return nil, nil
end

local function bayAt(index: number): BasePart?
	for _, part in CollectionService:GetTagged(BAY_TAG) do
		if part:IsA("BasePart") and part:GetAttribute("Index") == index then
			return part
		end
	end
	return nil
end

-- The root stands over the deck: inside its footprint plus a margin, and within a body height above it.
local function standsOn(actor: Actor, bay: BasePart): boolean
	local root, humanoid = rootOf(actor)
	if not root or not humanoid or humanoid.SeatPart ~= nil then
		return false
	end
	local offset = bay.CFrame:PointToObjectSpace(root.Position)
	local margin: number = Sprint.TrainMarginStuds
	return math.abs(offset.X) <= bay.Size.X / 2 + margin
		and math.abs(offset.Z) <= bay.Size.Z / 2 + margin
		and offset.Y >= 0
		and offset.Y <= bay.Size.Y / 2 + Sprint.TrainHeightStuds
end

local function publishTraining(runner: Runner?, actor: Actor)
	if not runner then
		StateService.setPublic(actor, TRAINING_PUBLIC, nil)
		return
	end
	local sprint = (actor.Data :: Types.PlayerData).Sprint
	StateService.setPublic(actor, TRAINING_PUBLIC, { Bay = runner.Index, Level = sprint.Level, Share = SprintService.levelShare(sprint.Level, sprint.Xp) })
end

function SprintService.isTraining(actor: Actor): boolean
	return runners[actor.UserId] ~= nil
end

function SprintService.stopTraining(actor: Actor)
	local runner = runners[actor.UserId]
	if not runner then
		return
	end
	runners[actor.UserId] = nil
	if ActorService.isActive(actor) then
		local whole = math.floor(runner.Owed)
		if whole > 0 then
			SprintService.addXp(actor, whole)
		end
		publishTraining(nil, actor)
	end
	if next(runners) == nil and trainLoop then
		trainLoop:Disconnect()
		trainLoop = nil
	end
end

local function trainStep(dt: number)
	local now = ClockService.now()
	for _, runner in runners do
		local actor = runner.Actor
		if not ActorService.isActive(actor) or SprintService.isStunned(actor) or not standsOn(actor, runner.Bay) then
			SprintService.stopTraining(actor)
		else
			local sprint = (actor.Data :: Types.PlayerData).Sprint
			runner.Owed += dt * Formulas.treadmillXpPerSecond(sprint.Treadmill)
			if now >= runner.NextTick then
				runner.NextTick = now + Sprint.TrainTickSeconds
				local whole = math.floor(runner.Owed)
				if whole > 0 then
					runner.Owed -= whole
					SprintService.addXp(actor, whole)
				end
				publishTraining(runner, actor)
			end
		end
	end
end

function SprintService.train(actor: Actor, index: number): (boolean, string)
	local current = runners[actor.UserId]
	if current and current.Index == index then
		return true, Net.Reason.Ok
	end
	local bay = bayAt(index)
	if not bay then
		return false, Net.Reason.NotFound
	end
	for _, other in runners do
		if other.Index == index and other.Actor ~= actor then
			return false, Net.Reason.Busy
		end
	end
	if SprintService.isStunned(actor) then
		return false, Net.Reason.NotAllowed
	end
	if not standsOn(actor, bay) then
		return false, Net.Reason.TooFar
	end
	if current then
		SprintService.stopTraining(actor)
	end
	local runner: Runner = { Actor = actor, Bay = bay, Index = index, Owed = 0, NextTick = ClockService.now() + Sprint.TrainTickSeconds }
	runners[actor.UserId] = runner
	publishTraining(runner, actor)
	if not trainLoop then
		trainLoop = RunService.Heartbeat:Connect(trainStep)
	end
	return true, Net.Reason.Ok
end

local function nearDesk(actor: Actor): boolean
	local root = rootOf(actor)
	if not root then
		return false
	end
	for _, point in CollectionService:GetTagged(SERVICE_TAG) do
		if point:IsA("BasePart") and point:GetAttribute("Id") == GYM_DESK then
			return (point.Position - root.Position).Magnitude <= Sprint.DeskRangeStuds
		end
	end
	return false
end

-- Tiers are bought in order, one at a time: the request names the tier so a double tap never buys two.
function SprintService.buyTreadmill(actor: Actor, tier: number): (boolean, string)
	local owned = (actor.Data :: Types.PlayerData).Sprint.Treadmill
	local row = Sprint.Treadmills[tier]
	if not row or tier ~= owned + 1 then
		return false, Net.Reason.NotAllowed
	end
	if not nearDesk(actor) then
		return false, Net.Reason.TooFar
	end
	if not EconomyService.spend(actor, "Cash", row.Price, EconomyService.Kind.Gameplay, `treadmill_{tier}`) then
		return false, Net.Reason.CannotAfford
	end
	StateService.set(actor, TREADMILL_PATH, tier)
	if actor.Player then
		Net.fire("Notice", actor.Player, "Sprint.Bought", { belt = row.Name })
	end
	return true, Net.Reason.Ok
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
		return { Level = sprint.Level, Xp = sprint.Xp, Treadmill = sprint.Treadmill, WalkSpeed = SprintService.walkSpeed(actor), Training = SprintService.isTraining(actor) }
	end)
	AdminService.register("setTreadmill", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		local tier = math.clamp(math.floor(tonumber(arguments.Amount) or 1), 1, #Sprint.Treadmills)
		StateService.set(actor, TREADMILL_PATH, tier)
		return { Treadmill = tier }
	end)
end

function SprintService.start()
	table.insert(connections, ActorService.Added:Connect(hook))
	for _, actor in ActorService.all() do
		hook(actor)
	end
	local function on(name: string, handler: (actor: Actor, ...any) -> (boolean, any))
		Net.on(name, function(player: Player, ...: any)
			local actor = ActorService.get(player)
			if not actor or not actor.Data then
				return false, Net.Reason.NotReady
			end
			return handler(actor, ...)
		end)
	end
	on("Treadmill", function(actor: Actor, index: number?)
		if index == nil then
			SprintService.stopTraining(actor)
			return true, Net.Reason.Ok
		end
		return SprintService.train(actor, index)
	end)
	on("BuyTreadmill", SprintService.buyTreadmill)
	table.insert(connections, ActorService.Removing:Connect(function(actor: Actor)
		SprintService.stopTraining(actor)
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
	if trainLoop then
		trainLoop:Disconnect()
		trainLoop = nil
	end
	table.clear(runners)
end

return SprintService

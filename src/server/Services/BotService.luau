--!strict
local PathfindingService = game:GetService("PathfindingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Log = require(Shared.Log)
local Types = require(Shared.Types)
local Balance = require(Shared.Config.Balance) :: any
local Eggs = require(Shared.Config.Eggs) :: any
local World = require(Shared.Config.World) :: any
local AdminService = require(script.Parent.AdminService)
local EggService = require(script.Parent.EggService)
local PetService = require(script.Parent.PetService)
local PlotService = require(script.Parent.PlotService)

local BotService = {}

type Actor = Types.Actor
type Run = {
	Name: string,
	State: "running" | "done" | "failed",
	StartedAt: number,
	Marks: { [string]: number },
	Log: { string },
	Error: string?,
}

local TAG = "BotService"
local ARRIVE_STUDS = 3
local STEP_TIMEOUT_SECONDS = 4
local WALK_TIMEOUT_SECONDS = 60
local WAIT_TIMEOUT_SECONDS = 60
local MAX_TRIES = 3
local AGENT = { AgentRadius = 2, AgentHeight = 5, AgentCanJump = true, WaypointSpacing = 6 }

local current: Run? = nil
local scripts: { [string]: (Actor, Run) -> () } = {}

local function note(run: Run, text: string)
	table.insert(run.Log, string.format("%6.2f %s", os.clock() - run.StartedAt, text))
end

local function mark(run: Run, name: string)
	run.Marks[name] = os.clock() - run.StartedAt
	note(run, "mark " .. name)
end

local function humanoidOf(actor: Actor): (Humanoid, BasePart)
	local character = actor.Player and actor.Player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not (humanoid and root and root:IsA("BasePart")) then
		error("no character", 0)
	end
	return humanoid, root
end

local function flatDistance(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function stepTo(humanoid: Humanoid, root: BasePart, point: Vector3, jump: boolean)
	humanoid:MoveTo(point)
	if jump then
		humanoid.Jump = true
	end
	local started = os.clock()
	while flatDistance(root.Position, point) > ARRIVE_STUDS and os.clock() - started < STEP_TIMEOUT_SECONDS do
		task.wait()
	end
end

local function walk(actor: Actor, run: Run, goal: Vector3, within: number, stop: (() -> boolean)?): boolean
	local humanoid, root = humanoidOf(actor)
	local started = os.clock()
	while os.clock() - started < WALK_TIMEOUT_SECONDS do
		if flatDistance(root.Position, goal) <= within then
			return true
		end
		if stop and stop() then
			return false
		end
		local path = PathfindingService:CreatePath(AGENT)
		local ok = pcall(function()
			path:ComputeAsync(root.Position, goal)
		end)
		if ok and path.Status == Enum.PathStatus.Success then
			for _, point in path:GetWaypoints() do
				if flatDistance(root.Position, goal) <= within or (stop and stop()) then
					break
				end
				stepTo(humanoid, root, point.Position, point.Action == Enum.PathWaypointAction.Jump)
			end
		else
			note(run, "no path, walking straight")
			stepTo(humanoid, root, goal, true)
		end
	end
	return flatDistance(root.Position, goal) <= within
end

local function waitFor(check: () -> boolean): boolean
	local started = os.clock()
	while os.clock() - started < WAIT_TIMEOUT_SECONDS do
		if check() then
			return true
		end
		task.wait()
	end
	return false
end

local function nestPoint(row: any): Vector3
	return Vector3.new(row.Point[1], row.Point[2], row.Point[3])
end

local function nearestNest(position: Vector3, district: string): any
	local best, bestDistance = nil, math.huge
	for _, row in EggService.nests() do
		local egg = row.EggId and Eggs.ById[row.EggId]
		if row.District == district and egg and not EggService.isContested(row.EggId) then
			local distance = flatDistance(nestPoint(row), position)
			if distance < bestDistance then
				best, bestDistance = row, distance
			end
		end
	end
	return best
end

local function grabEgg(actor: Actor, run: Run, district: string): boolean
	local _, root = humanoidOf(actor)
	local row = nearestNest(root.Position, district)
	if not row then
		note(run, "no nest with an egg")
		return false
	end
	note(run, "walking to nest " .. row.Key)
	if not walk(actor, run, nestPoint(row), Balance.NestGrabRangeStuds - 1) then
		note(run, "could not reach " .. row.Key)
		return false
	end
	local ok, reason = EggService.beginHold(actor, row.Key)
	if not ok then
		note(run, "hold refused: " .. reason)
		return false
	end
	task.wait(Balance.NestGrabHoldSeconds)
	ok, reason = EggService.grab(actor, row.Key)
	note(run, "grab " .. row.Key .. ": " .. (if ok then "ok" else reason))
	return ok
end

local function plotGoal(actor: Actor): Vector3
	local index = PlotService.plotOf(actor)
	local frame = index and PlotService.spawnFrame(index)
	if not frame then
		error("no plot", 0)
	end
	return frame.Position
end

local function respawn(actor: Actor, run: Run)
	local player = actor.Player :: Player
	player:LoadCharacter()
	local arrived = waitFor(function()
		local character = player.Character
		return character ~= nil and character:GetAttribute(World.Runtime.ArrivedAttribute) ~= nil
	end)
	if not arrived then
		error("the character did not arrive home", 0)
	end
	run.StartedAt = os.clock()
	note(run, "spawned at home")
end

local function petCount(actor: Actor): number
	local count = 0
	for _ in (actor.Data :: Types.PlayerData).Pets do
		count += 1
	end
	return count
end

local function inventoryChanged(actor: Actor, before: number): () -> boolean
	return function()
		return EggService.inventoryCount(actor) ~= before or #EggService.carried(actor) == 0
	end
end

scripts.firstLoop = function(actor: Actor, run: Run)
	local fresh = petCount(actor) == 0 and ((actor.Data :: Types.PlayerData).Stats.eggs_hatched or 0) == 0
	note(run, "fresh profile: " .. tostring(fresh))
	respawn(actor, run)
	local district = World.Habitats[1].District
	local home = false
	for try = 1, MAX_TRIES do
		if grabEgg(actor, run, district) then
			if not run.Marks.EggInHand then
				mark(run, "EggInHand")
			end
			local lost = inventoryChanged(actor, EggService.inventoryCount(actor))
			walk(actor, run, plotGoal(actor), ARRIVE_STUDS, lost)
			local _, root = humanoidOf(actor)
			if EggService.onOwnPlot(actor, root.Position) then
				home = true
				break
			end
			note(run, "egg lost on the way, try " .. try)
		end
	end
	if not home then
		error("no egg reached home", 0)
	end
	mark(run, "Home")
	if not waitFor(function()
		return #EggService.carried(actor) == 0
	end) then
		error("the egg was not delivered", 0)
	end
	mark(run, "Delivered")
	if not waitFor(function()
		return PetService.incomePerSecond(actor) > 0
	end) then
		error("no pet started earning", 0)
	end
	mark(run, "FirstPetEarning")
	note(run, string.format("pets %d, income %.2f per second", petCount(actor), PetService.incomePerSecond(actor)))
end

function BotService.run(actor: Actor, name: string): Run
	local body = scripts[name]
	if not body then
		error("no bot named " .. name, 0)
	end
	if current and current.State == "running" then
		error("a bot is already running", 0)
	end
	local run: Run = { Name = name, State = "running", StartedAt = os.clock(), Marks = {}, Log = {} }
	current = run
	task.spawn(function()
		local ok, why = pcall(body, actor, run)
		if ok then
			run.State = "done"
		else
			run.State = "failed"
			run.Error = tostring(why)
			note(run, "failed: " .. tostring(why))
		end
		Log.info(TAG, "%s %s", name, run.State)
	end)
	return run
end

function BotService.init()
	AdminService.register("runBot", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		if not actor.Player then
			error("a bot drives a real player", 0)
		end
		local run = BotService.run(actor, tostring(arguments.Name))
		return { Name = run.Name, State = run.State }
	end)
	AdminService.register("botStatus", function()
		return current
	end)
end

function BotService.start() end

function BotService.stop() end

return BotService

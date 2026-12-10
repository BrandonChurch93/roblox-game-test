--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Log = require(Shared.Log)
local Net = require(Shared.Net)
local Types = require(Shared.Types)
local Game = require(Shared.Config.Game) :: any
local Theme = require(Shared.Config.Theme) :: any
local ActorService = require(script.Parent.ActorService)
local AnalyticsHub = require(script.Parent.AnalyticsHub)
local AntiExploit = require(script.Parent.AntiExploit)
local ClockService = require(script.Parent.ClockService)
local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)
local PolicyFlags = require(script.Parent.PolicyFlags)
local StateService = require(script.Parent.StateService)
local ZoneService = require(script.Parent.ZoneService)

local AdminService = {}

type Actor = Types.Actor
export type Arguments = { [string]: any }
export type Command = (arguments: Arguments, caller: Actor?) -> any
type Entry = { run: Command, remote: boolean }

local TAG = "AdminService"
local TEST_BUS_NAME = "TestBus"
local SIMULATED_SPAWN = Vector3.new(table.unpack(Game.Testing.SimulatedSpawn))
local SIM_BODIES = Game.Testing.SimBodies

local commands: { [string]: Entry } = {}
local testBus: BindableFunction? = nil

local function deepCopy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, child in value do
		copy[key] = deepCopy(child)
	end
	return copy
end

-- studio stands in for RunService:IsStudio(), so a test can ask as a live server would.
function AdminService.isAdmin(player: { UserId: number }, studio: boolean?): boolean
	local inStudio = if studio == nil then RunService:IsStudio() else studio
	return inStudio or table.find(Game.AdminUserIds, player.UserId) ~= nil
end

function AdminService.register(name: string, run: Command, remote: boolean?)
	if commands[name] then
		error("AdminService: command " .. name .. " is registered twice", 2)
	end
	commands[name] = { run = run, remote = remote == true }
end

function AdminService.target(arguments: Arguments, caller: Actor?): Actor
	local reference = arguments.Target
	local actor: Actor? = nil
	if type(reference) == "number" then
		actor = ActorService.byUserId(reference)
	elseif type(reference) == "string" then
		actor = ActorService.byName(reference)
	else
		actor = caller or ActorService.firstPlayer()
	end
	if not actor then
		error("no such player: " .. tostring(reference), 0)
	end
	return actor
end

function AdminService.run(name: string, arguments: Arguments?, caller: Actor?): (boolean, any)
	local entry = commands[name]
	if not entry then
		return false, "no command named " .. tostring(name)
	end
	local results = table.pack(xpcall(entry.run, debug.traceback, arguments or {}, caller))
	if not results[1] then
		return false, tostring(results[2])
	end
	return true, results[2]
end

local function vector(value: any): Vector3
	if typeof(value) == "Vector3" then
		return value
	end
	if type(value) == "table" and type(value[1]) == "number" and type(value[2]) == "number" and type(value[3]) == "number" then
		return Vector3.new(value[1], value[2], value[3])
	end
	error("a position is three numbers", 0)
end

local function amountOf(arguments: Arguments): number
	local amount = arguments.Amount
	if type(amount) ~= "number" or amount ~= amount or amount < 0 then
		error("Amount must be a number at or above zero", 0)
	end
	return amount
end

-- A stand-in body for a simulated player, test only: the client treats it as that player's character, so the alert arrow, the carrier glow and the carried pet can be seen and captured.
local function addSimBody(actor: Types.Actor)
	local folder = workspace:FindFirstChild(SIM_BODIES)
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = SIM_BODIES
		folder.Parent = workspace
	end
	-- A blank description has black body colors, which the world never shows.
	local look = Game.Testing.SimLook
	local description = Instance.new("HumanoidDescription")
	description.HeadColor = Color3.fromHex(Theme.Color[look.Head])
	description.TorsoColor = Color3.fromHex(Theme.Color[look.Torso])
	description.LeftArmColor = Color3.fromHex(Theme.Color[look.Arms])
	description.RightArmColor = Color3.fromHex(Theme.Color[look.Arms])
	description.LeftLegColor = Color3.fromHex(Theme.Color[look.Legs])
	description.RightLegColor = Color3.fromHex(Theme.Color[look.Legs])
	local body = Players:CreateHumanoidModelFromDescription(description, Enum.HumanoidRigType.R15)
	body.Name = tostring(actor.UserId)
	for _, item in body:GetDescendants() do
		if item:IsA("BasePart") then
			item.Anchored = item.Name == "HumanoidRootPart"
			item.CanCollide = false
		end
	end
	local humanoid = body:FindFirstChildWhichIsA("Humanoid")
	local root = body:FindFirstChild("HumanoidRootPart")
	local standHeight = (if humanoid then humanoid.HipHeight else 0) + (if root and root:IsA("BasePart") then root.Size.Y / 2 else 0)
	if humanoid then
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
	local probe = RaycastParams.new()
	probe.FilterType = Enum.RaycastFilterType.Exclude
	probe.FilterDescendantsInstances = { folder }
	-- The actor position is wherever a test put it; the anchored body stands its feet on the ground under it, not its root.
	local function place(at: Vector3)
		local depth = Game.Testing.SimGroundProbeStuds
		local hit = workspace:Raycast(at + Vector3.new(0, depth / 2, 0), Vector3.new(0, -depth, 0), probe)
		local y = if hit then hit.Position.Y + standHeight else at.Y
		body:PivotTo(body:GetPivot().Rotation + Vector3.new(at.X, y, at.Z))
	end
	local last = actor:getPosition() :: Vector3
	place(last)
	body.Parent = folder
	local follow: RBXScriptConnection
	follow = RunService.Heartbeat:Connect(function()
		local at = actor:getPosition()
		if not body.Parent or not at then
			follow:Disconnect()
			return
		end
		if (last - at).Magnitude > 0.01 then
			last = at
			place(at)
		end
	end)
end

local function registerFirstCommands()
	AdminService.register("ping", function()
		return { Pong = true, Time = ClockService.now(), Players = #Players:GetPlayers(), Actors = #ActorService.all() }
	end)

	AdminService.register("runTests", function(arguments)
		local Runner = require(Shared.Tests.Runner)
		local folders = { Shared.Tests, ServerScriptService.Source.Tests }
		if arguments and type(arguments.Only) == "string" then
			local picked = {}
			for _, module in Runner.collect(folders) do
				if module.Name == arguments.Only then
					table.insert(picked, module)
				end
			end
			return Runner.run(picked)
		end
		return Runner.runAll(folders)
	end, true)

	-- The step 9 soak runs inside the game, where the services' state lives; required on first use, after every service has loaded.
	AdminService.register("soak", function(arguments)
		local SoakRun = require(ServerScriptService.Source.Tests.SoakRun) :: any
		local action = arguments and arguments.Action
		if action == "start" then
			return SoakRun.start()
		elseif action == "stop" then
			return SoakRun.stop()
		end
		return SoakRun.report()
	end)

	AdminService.register("listActors", function()
		local list = {}
		for _, actor in ActorService.all() do
			table.insert(list, { UserId = actor.UserId, Name = actor.Name, Simulated = actor.Simulated })
		end
		return list
	end)

	AdminService.register("getState", function(arguments: Arguments, caller: Actor?)
		local actor = AdminService.target(arguments, caller)
		if arguments.Path == nil then
			return deepCopy(StateService.snapshot(actor))
		end
		return deepCopy(StateService.get(actor, arguments.Path))
	end)

	AdminService.register("getPublic", function(arguments: Arguments, caller: Actor?)
		return deepCopy(StateService.getPublic(AdminService.target(arguments, caller)))
	end)

	AdminService.register("getWorld", function(arguments: Arguments)
		return deepCopy(StateService.getWorld(arguments.Path or {}))
	end)

	AdminService.register("giveCash", function(arguments: Arguments, caller: Actor?)
		local actor = AdminService.target(arguments, caller)
		EconomyService.add(actor, "Cash", amountOf(arguments), EconomyService.Kind.Admin)
		return EconomyService.balance(actor, "Cash")
	end, true)

	AdminService.register("giveGems", function(arguments: Arguments, caller: Actor?)
		local actor = AdminService.target(arguments, caller)
		EconomyService.add(actor, "Gems", amountOf(arguments), EconomyService.Kind.Admin)
		return EconomyService.balance(actor, "Gems")
	end, true)

	AdminService.register("giveTokens", function(arguments: Arguments, caller: Actor?)
		local actor = AdminService.target(arguments, caller)
		local currency = if arguments.Id == "festival" then "FestivalTokens" else "BossTokens"
		EconomyService.add(actor, currency :: any, amountOf(arguments), EconomyService.Kind.Admin)
		return EconomyService.balance(actor, currency :: any)
	end, true)

	AdminService.register("advanceTime", function(arguments: Arguments)
		ClockService.advance(amountOf(arguments))
		return { Now = ClockService.now(), ClockTime = ClockService.clockTime(), Night = ClockService.isNight() }
	end, true)

	AdminService.register("clock", function()
		return {
			Now = ClockService.now(),
			ClockTime = ClockService.clockTime(),
			Night = ClockService.isNight(),
			SecondsUntilChange = ClockService.secondsUntilChange(),
			DayKey = ClockService.dayKey(),
		}
	end)

	AdminService.register("teleport", function(arguments: Arguments, caller: Actor?)
		local actor = AdminService.target(arguments, caller)
		local position = vector(arguments.Position)
		local player = actor.Player
		if not player then
			ActorService.setSimulatedPosition(actor, position)
		else
			local ok, why = pcall(function()
				player:RequestStreamAroundAsync(position)
			end)
			if not ok then
				Log.info(TAG, "Stream request before a teleport failed: %s", tostring(why))
			end
			local character = player.Character
			if not character then
				error("the player has no character", 0)
			end
			AntiExploit.pivot(character, CFrame.new(position))
		end
		ZoneService.refresh(actor)
		return { Zone = ZoneService.zoneOf(actor) }
	end)

	AdminService.register("antiExploit", function(arguments: Arguments, caller: Actor?)
		local actor = AdminService.target(arguments, caller)
		if not actor.Player then
			return { Speed = 0, Teleport = 0 }
		end
		if arguments.Reset then
			AntiExploit.reset(actor.Player)
		end
		return AntiExploit.counts(actor.Player)
	end)

	AdminService.register("analytics", function(arguments: Arguments)
		local prefix = if type(arguments.Name) == "string" then arguments.Name else ""
		local list = {}
		for _, entry in AnalyticsHub.recent() do
			if string.sub(entry.Name, 1, #prefix) == prefix then
				table.insert(list, { Kind = entry.Kind, Name = entry.Name, Value = entry.Value, Detail = entry.Detail })
			end
		end
		return { Entries = list, Counts = AnalyticsHub.counts() }
	end)

	AdminService.register("dataRoundTrip", function(arguments: Arguments, caller: Actor?)
		if arguments.Target == nil then
			return DataService.roundTrip()
		end
		local actor = AdminService.target(arguments, caller)
		local data = actor.Data :: Types.PlayerData?
		if not data then
			error("the player has no data", 0)
		end
		return DataService.roundTrip(data)
	end)

	AdminService.register("dataLoadFailure", function(arguments: Arguments)
		return DataService.loadFailureTest(arguments.Throws == true)
	end)

	AdminService.register("dataMigration", function()
		return DataService.migrationTest()
	end)

	AdminService.register("saveStats", function(arguments: Arguments, caller: Actor?)
		return DataService.saveStats(AdminService.target(arguments, caller))
	end)

	AdminService.register("simulatePlayer", function(arguments: Arguments)
		local name = if type(arguments.Name) == "string" then arguments.Name else "Sim"
		local position = if arguments.Position then vector(arguments.Position) else SIMULATED_SPAWN
		local actor = DataService.openSimulated(name, position)
		if not actor then
			error("the simulated player's data did not load", 0)
		end
		ZoneService.refresh(actor)
		if arguments.Body then
			addSimBody(actor)
		end
		return { UserId = actor.UserId, Name = actor.Name, Zone = ZoneService.zoneOf(actor) }
	end)

	AdminService.register("removeSimulated", function(arguments: Arguments)
		local actor = AdminService.target(arguments, nil)
		if not actor.Simulated then
			error("not a simulated player", 0)
		end
		local folder = workspace:FindFirstChild(SIM_BODIES)
		local body = folder and folder:FindFirstChild(tostring(actor.UserId))
		if body then
			body:Destroy()
		end
		DataService.release(actor)
		return true
	end)

	AdminService.register("setPolicy", function(arguments: Arguments, caller: Actor?)
		local actor = AdminService.target(arguments, caller)
		PolicyFlags.setForTest(actor, arguments.Flags or {})
		return PolicyFlags.get(actor)
	end)

	AdminService.register("netCounters", function(arguments: Arguments, caller: Actor?)
		local actor = AdminService.target(arguments, caller)
		if not actor.Player then
			return { Dropped = {}, Rejected = {} }
		end
		return Net.counters(actor.Player)
	end)

	AdminService.register("economyLog", function()
		return EconomyService.log()
	end)
end

function AdminService.init()
	registerFirstCommands()
end

-- The AdminAction handler. A caller stands in for the player's actor in tests; studio as in isAdmin.
function AdminService.handle(player: any, name: string, arguments: Arguments?, studio: boolean?, caller: Actor?): (boolean, any)
	if not AdminService.isAdmin(player, studio) then
		Log.warn(TAG, "%s is not an admin and asked for %s", tostring(player.Name), tostring(name))
		return false, Net.Reason.NotAllowed
	end
	local entry = commands[name]
	if not entry or not entry.remote then
		return false, Net.Reason.NotFound
	end
	local actor = caller or ActorService.get(player)
	if not actor then
		return false, Net.Reason.NotReady
	end
	Log.info(TAG, "%s ran %s", tostring(player.Name), name)
	local ok, result = AdminService.run(name, arguments, actor)
	if not ok then
		Log.warn(TAG, "%s failed for %s: %s", name, tostring(player.Name), tostring(result))
		return false, Net.Reason.Failed
	end
	return true, result
end

function AdminService.start()
	Net.on("AdminAction", function(player: Player, name: string, arguments: Arguments?)
		return AdminService.handle(player, name, arguments)
	end)

	if RunService:IsStudio() then
		local bus = Instance.new("BindableFunction")
		bus.Name = TEST_BUS_NAME
		bus.OnInvoke = function(name: string, arguments: Arguments?)
			local ok, result = AdminService.run(name, arguments, nil)
			if ok then
				return { ok = true, result = result }
			end
			return { ok = false, error = result }
		end
		bus.Parent = ServerStorage
		testBus = bus
	end
end

function AdminService.stop()
	if testBus then
		testBus:Destroy()
		testBus = nil
	end
end

return AdminService

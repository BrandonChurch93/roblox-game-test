--!strict
-- The soak of 14-BUILD-ORDER.md Phase 16 step 9 and Addendum 01 A16.1. Studio only: required from execute_luau on the
-- Server datamodel during Play. start() fills the server to Game.MaxPlayers with simulated players who hold pets, staffs
-- one simulated holder of each call role who answers every call, takes a simulated player out and lets a new one in by
-- turns so a resident moves onto the freed plot and off it again, keeps the test player's bot busy, and samples.
local LogService = game:GetService("LogService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local Stats = game:GetService("Stats")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Types = require(Shared.Types)
local Callouts = require(Shared.Config.Callouts) :: any
local Game = require(Shared.Config.Game) :: any
local Pets = require(Shared.Config.Pets) :: any
local World = require(Shared.Config.World) :: any
local Services = script.Parent.Parent:WaitForChild("Services")
local ActorService = require(Services.ActorService)
local AnalyticsHub = require(Services.AnalyticsHub)
local BotService = require(Services.BotService)
local CalloutService = require(Services.CalloutService)
local JobService = require(Services.JobService)
local PetService = require(Services.PetService)
local ResidentService = require(Services.ResidentService)
local RoleService = require(Services.RoleService)
local ShowcaseService = require(Services.ShowcaseService)
local ZoneService = require(Services.ZoneService)

type Actor = Types.Actor

local SoakRun = {}

-- Tooling settings, not game numbers.
local STEP_SECONDS = 0.5
local ROTATE_SECONDS = 120
local FREE_SECONDS = 60
local SAMPLE_SECONDS = 10
local BOT_GAP_SECONDS = 4
local PETS_EACH = 10
local FOLLOWERS_EACH = 2
local MAIN_DISTRICTS = { green = true, boardwalk = true, harbor = true, downtown = true }
-- The short runs first: the growth run takes most of half an hour on its own.
local BOTS = { "jobs_delivery", "jobs_taxi", "jobs_rescue", "jobs_patrol", "drive", "beach", "growth" }
-- Lines the engine or Studio writes, never ours.
local NOT_OURS = { "Assistant plugin", "ConfigService", "Roblox API services unavailable" }

type Sample = { [string]: any }
type State = {
	Running: boolean,
	StartedAt: number,
	Sims: { Actor },
	Holders: { [string]: Actor },
	NextSim: number,
	Rotations: number,
	ResidentMoves: number,
	Spraying: boolean,
	Answers: { [string]: { Started: number, Staffed: number, Done: number, Missed: number } },
	Seen: { [any]: boolean },
	Bots: { { Name: string, State: string, Seconds: number, Error: string? } },
	Samples: { Sample },
	Window: { Sum: number, Count: number, Max: number },
	Messages: { string },
	Zones: { [string]: number },
	Connections: { RBXScriptConnection },
	Threads: { thread },
}

local state: State? = nil
local petIds: { string } = {}

local function bus(name: string, arguments: { [string]: any }?): any
	local result = (ServerStorage:WaitForChild("TestBus") :: BindableFunction):Invoke(name, arguments or {})
	if not result.ok then
		error(name .. ": " .. tostring(result.error), 0)
	end
	return result.result
end

local function toVector(row: { number }?): Vector3?
	return if row then Vector3.new(row[1], row[2], row[3]) else nil
end

local function now(): number
	return os.clock()
end

local function addSim(s: State, holderRole: string?): Actor
	s.NextSim += 1
	local made = bus("simulatePlayer", { Name = "Soak" .. s.NextSim, Body = true })
	local actor = ActorService.byUserId(made.UserId) :: Actor
	local placed = { showcase = 0, interior = 0 }
	local loose = {}
	for i = 1, PETS_EACH do
		local id = petIds[(s.NextSim * PETS_EACH + i) % #petIds + 1]
		local uid = bus("givePet", { Target = actor.UserId, Id = id }).Uid
		local done = false
		for _, kind in { "showcase", "interior" } do
			if not done and placed[kind] < PetService.slotCount(actor, kind :: any) then
				placed[kind] += 1
				done = PetService.place(actor, uid, kind :: any, placed[kind])
			end
		end
		if not done then
			table.insert(loose, uid)
		end
	end
	if #loose > 0 then
		bus("setFollowers", { Target = actor.UserId, Uids = { table.unpack(loose, 1, math.min(#loose, FOLLOWERS_EACH)) } })
	end
	if holderRole then
		RoleService.switch(actor, holderRole, true)
	end
	table.insert(s.Sims, actor)
	return actor
end

local function residents(): number
	local count = 0
	for index = 1, #World.Plots do
		if ResidentService.at(index) ~= nil then
			count += 1
		end
	end
	return count
end

local function answer(s: State)
	local list = CalloutService.calls().Calls
	local fire = false
	for kind, row in list do
		local holder = s.Holders[kind]
		if not holder or not ActorService.isActive(holder) then
			continue
		end
		if kind == "fire" then
			fire = true
			local at = toVector(row.Anchor)
			if at then
				ActorService.setSimulatedPosition(holder, at)
				CalloutService.spray(holder, true)
				s.Spraying = true
			end
		elseif kind == "sneak" and row.Phase ~= "caught" then
			local at = toVector(row.Root)
			if at then
				ActorService.setSimulatedPosition(holder, at)
				ShowcaseService.bonk(holder)
			end
		elseif kind == "lost_pet" then
			if row.Phase == "search" or row.Phase == "found" then
				local at = toVector(row.Root)
				if at then
					ActorService.setSimulatedPosition(holder, at)
				end
				if row.Phase == "found" then
					JobService.pickStray(holder, "lost_pet")
				end
			elseif row.Phase == "carry" and row.Carrier == holder.UserId then
				local gate = toVector(row.Gate)
				if gate then
					ActorService.setSimulatedPosition(holder, gate)
				end
			end
		end
	end
	if not fire and s.Spraying and s.Holders.fire then
		CalloutService.spray(s.Holders.fire, false)
		s.Spraying = false
	end
end

-- How each call ended, from the analytics ring (call started, done, missed; the started line says whether it was staffed).
local function tallyCalls(s: State)
	for _, entry in AnalyticsHub.recent() do
		if s.Seen[entry] then
			continue
		end
		s.Seen[entry] = true
		local fields = entry.Detail and entry.Detail.Fields
		local kind = fields and fields[1]
		local tally = kind and s.Answers[kind]
		if not tally then
			continue
		end
		if entry.Name == "call_started" then
			tally.Started += 1
			if fields[2] == "holder" then
				tally.Staffed += 1
			end
		elseif entry.Name == "call_done" then
			tally.Done += 1
		elseif entry.Name == "call_missed" then
			tally.Missed += 1
		end
	end
end

local function sample(s: State)
	local runtime = workspace:FindFirstChild(World.Runtime.Root)
	local calls = runtime and runtime:FindFirstChild("Calls")
	local window = s.Window
	table.insert(s.Samples, {
		T = math.floor(now() - s.StartedAt),
		HeartbeatMean = if window.Count > 0 then window.Sum / window.Count else 0,
		HeartbeatMax = window.Max,
		MemoryMb = Stats:GetTotalMemoryUsageMb(),
		Instances = Stats.InstanceCount,
		Runtime = if runtime then #runtime:GetDescendants() else 0,
		Calls = if calls then #calls:GetChildren() else 0,
		SendKbps = Stats.DataSendKbps,
		Actors = #ActorService.all(),
		Residents = residents(),
	})
	s.Window = { Sum = 0, Count = 0, Max = 0 }
end

local function loop(s: State, seconds: number, body: () -> ())
	table.insert(s.Threads, task.spawn(function()
		while s.Running do
			local ok, why = pcall(body)
			if not ok then
				table.insert(s.Messages, "soak driver: " .. tostring(why))
			end
			task.wait(seconds)
		end
	end))
end

function SoakRun.start(): { [string]: any }
	if state and state.Running then
		error("a soak is already running", 0)
	end
	table.clear(petIds)
	for id, row in Pets.ById do
		if MAIN_DISTRICTS[row.District] then
			table.insert(petIds, id)
		end
	end
	table.sort(petIds)
	local s: State = {
		Running = true,
		StartedAt = now(),
		Sims = {},
		Holders = {},
		NextSim = 0,
		Rotations = 0,
		ResidentMoves = 0,
		Spraying = false,
		Answers = {},
		Seen = setmetatable({}, { __mode = "k" }) :: any,
		Bots = {},
		Samples = {},
		Window = { Sum = 0, Count = 0, Max = 0 },
		Messages = {},
		Zones = {},
		Connections = {},
		Threads = {},
	}
	state = s
	table.insert(s.Connections, LogService.MessageOut:Connect(function(message: string, kind: Enum.MessageType)
		if kind ~= Enum.MessageType.MessageError and kind ~= Enum.MessageType.MessageWarning then
			return
		end
		for _, pattern in NOT_OURS do
			if string.find(message, pattern, 1, true) then
				return
			end
		end
		table.insert(s.Messages, message)
	end))
	table.insert(s.Connections, RunService.Heartbeat:Connect(function()
		local ms = Stats.HeartbeatTimeMs
		local window = s.Window
		window.Sum += ms
		window.Count += 1
		window.Max = math.max(window.Max, ms)
	end))
	local player = ActorService.firstPlayer()
	table.insert(s.Connections, ZoneService.Changed:Connect(function(actor: Actor, zone: string)
		if player and actor == player and not s.Zones[zone] then
			s.Zones[zone] = math.floor(now() - s.StartedAt)
		end
	end))
	for _, kind in Callouts.Order do
		s.Answers[kind] = { Started = 0, Staffed = 0, Done = 0, Missed = 0 }
		s.Holders[kind] = addSim(s, Callouts.Kinds[kind].Role)
	end
	while #ActorService.all() < Game.MaxPlayers do
		addSim(s, nil)
	end
	for _, entry in AnalyticsHub.recent() do
		s.Seen[entry] = true
	end
	loop(s, STEP_SECONDS, function()
		answer(s)
		tallyCalls(s)
	end)
	loop(s, SAMPLE_SECONDS, function()
		sample(s)
	end)
	loop(s, ROTATE_SECONDS, function()
		if now() - s.StartedAt < ROTATE_SECONDS then
			return
		end
		local holders = {}
		for _, holder in s.Holders do
			holders[holder] = true
		end
		for index, actor in s.Sims do
			if not holders[actor] then
				table.remove(s.Sims, index)
				local before = residents()
				bus("removeSimulated", { Target = actor.UserId })
				task.wait(FREE_SECONDS)
				if residents() > before then
					s.ResidentMoves += 1
				end
				if s.Running then
					addSim(s, nil)
				end
				s.Rotations += 1
				break
			end
		end
	end)
	if player and player.Player then
		local turn = 0
		loop(s, BOT_GAP_SECONDS, function()
			turn += 1
			local name = BOTS[(turn - 1) % #BOTS + 1]
			local started = now()
			local run = BotService.run(player :: Actor, name)
			while run.State == "running" and s.Running do
				task.wait(1)
			end
			table.insert(s.Bots, { Name = name, State = run.State, Seconds = math.floor(now() - started), Error = run.Error })
		end)
	end
	return { Sims = #s.Sims, Actors = #ActorService.all(), Pets = #petIds }
end

function SoakRun.report(): { [string]: any }
	local s = state
	if not s then
		return {}
	end
	return {
		Running = s.Running,
		Seconds = math.floor(now() - s.StartedAt),
		Actors = #ActorService.all(),
		Rotations = s.Rotations,
		ResidentMoves = s.ResidentMoves,
		Samples = s.Samples,
		Messages = s.Messages,
		Bots = s.Bots,
		Zones = s.Zones,
		Calls = s.Answers,
		Kinds = CalloutService.calls().Kinds,
	}
end

function SoakRun.stop(): { [string]: any }
	local s = state
	if not s then
		return {}
	end
	s.Running = false
	for _, connection in s.Connections do
		connection:Disconnect()
	end
	if s.Spraying and s.Holders.fire then
		CalloutService.spray(s.Holders.fire, false)
	end
	local report = SoakRun.report()
	for _, actor in s.Sims do
		if ActorService.isActive(actor) then
			pcall(bus, "removeSimulated", { Target = actor.UserId })
		end
	end
	return report
end

return SoakRun

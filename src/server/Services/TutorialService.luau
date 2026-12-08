--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local TutorialFlow = require(Shared.TutorialFlow)
local Types = require(Shared.Types)
local Balance = require(Shared.Config.Balance) :: any
local Eggs = require(Shared.Config.Eggs) :: any
local Tutorial = require(Shared.Config.Tutorial) :: any
local ActorService = require(script.Parent.ActorService)
local AdminService = require(script.Parent.AdminService)
local AnalyticsHub = require(script.Parent.AnalyticsHub)
local EggService = require(script.Parent.EggService)
local HomeService = require(script.Parent.HomeService)
local IncubatorService = require(script.Parent.IncubatorService)
local SprintService = require(script.Parent.SprintService)
local StateService = require(script.Parent.StateService)
local VehicleService = require(script.Parent.VehicleService)

local TutorialService = {}

type Actor = Types.Actor

local PATH = "Tutorial"
local DISTRICT_EVENT = "deliver:"

local connections: { any } = {}
local skipTimers: { [Actor]: { Step: number, Thread: thread } } = {}

local function facts(actor: Actor): TutorialFlow.Facts
	local data = actor.Data :: Types.PlayerData
	local stats = data.Stats :: any
	return {
		Hatched = (stats.eggs_hatched or 0) > 0,
		Driving = VehicleService.isDriving(actor),
		SprintReady = data.Sprint.Level >= Balance.TutorialSprintLevel,
		HomeUpgraded = data.Home.Tier >= Tutorial.HomeUpgradedTier,
	}
end

local function cancelSkip(actor: Actor)
	local timer = skipTimers[actor]
	if timer then
		skipTimers[actor] = nil
		if coroutine.status(timer.Thread) == "suspended" then
			task.cancel(timer.Thread)
		end
	end
end

function TutorialService.state(actor: Actor): TutorialFlow.State
	return TutorialFlow.normalize((actor.Data :: Types.PlayerData).Tutorial)
end

local function write(actor: Actor, state: TutorialFlow.State)
	StateService.set(actor, PATH, { Step = state.Step, Done = state.Done, Count = state.Count })
end

-- Runs one event through the steps. Funnel events are logged here and only here, once per step, in order.
function TutorialService.handle(actor: Actor, event: string?, amount: number?)
	if not ActorService.isActive(actor) then
		return
	end
	local before = TutorialService.state(actor)
	if before.Done then
		cancelSkip(actor)
		return
	end
	local after, completed = TutorialFlow.advance(before, event, amount, facts(actor))
	if after.Step ~= before.Step or after.Count ~= before.Count or after.Done ~= before.Done then
		write(actor, after)
		local steps = TutorialFlow.steps()
		for _, number in completed do
			AnalyticsHub.onboarding(actor, number, steps[number].Id)
		end
	end
	TutorialService.armSkip(actor, after)
end

-- The timer lives in the session: a rejoin starts the wait again, which only ever makes the guide more patient.
function TutorialService.armSkip(actor: Actor, state: TutorialFlow.State)
	local seconds = TutorialFlow.skipSeconds(state)
	local timer = skipTimers[actor]
	if timer and seconds and timer.Step == state.Step then
		return
	end
	cancelSkip(actor)
	if not seconds then
		return
	end
	local step = state.Step
	skipTimers[actor] = {
		Step = step,
		Thread = task.delay(seconds, function()
			local current = skipTimers[actor]
			if current and current.Step == step then
				skipTimers[actor] = nil
				TutorialService.handle(actor, Tutorial.SkipEvent)
			end
		end),
	}
end

function TutorialService.init()
	AdminService.register("tutorial", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		if arguments.Reset then
			write(actor, TutorialFlow.normalize(nil))
			cancelSkip(actor)
		elseif arguments.Skip then
			TutorialService.handle(actor, Tutorial.SkipEvent)
		elseif type(arguments.Step) == "number" then
			local state = TutorialFlow.normalize({ Step = arguments.Step, Count = arguments.Count, Done = arguments.Done })
			write(actor, state)
			TutorialService.handle(actor, nil)
		end
		local state = TutorialService.state(actor)
		local funnel = {}
		for _, entry in AnalyticsHub.recent() do
			if entry.Kind == "Onboarding" and entry.UserId == actor.UserId then
				table.insert(funnel, entry.Value .. ":" .. entry.Name)
			end
		end
		return {
			Step = state.Step,
			Done = state.Done,
			Count = state.Count,
			Current = TutorialFlow.current(state),
			Funnel = funnel,
			SkipArmed = skipTimers[actor] ~= nil,
		}
	end)
end

function TutorialService.start()
	table.insert(connections, ActorService.Added:Connect(function(actor: Actor)
		TutorialService.handle(actor, nil)
	end))
	for _, actor in ActorService.all() do
		TutorialService.handle(actor, nil)
	end
	table.insert(connections, EggService.Grabbed:Connect(function(actor: Actor)
		TutorialService.handle(actor, "grab")
	end))
	table.insert(connections, EggService.Delivered:Connect(function(actor: Actor, list: { string })
		TutorialService.handle(actor, "deliver", #list)
		local byDistrict: { [string]: number } = {}
		for _, eggId in list do
			local row = Eggs.ById[eggId]
			if row then
				byDistrict[row.District] = (byDistrict[row.District] or 0) + 1
			end
		end
		for district, count in byDistrict do
			TutorialService.handle(actor, DISTRICT_EVENT .. district, count)
		end
	end))
	table.insert(connections, SprintService.LevelChanged:Connect(function(actor: Actor)
		TutorialService.handle(actor, nil)
	end))
	table.insert(connections, HomeService.Upgraded:Connect(function(actor: Actor)
		TutorialService.handle(actor, nil)
	end))
	table.insert(connections, ActorService.Removing:Connect(cancelSkip))
	table.insert(connections, IncubatorService.Hatched:Connect(function(actor: Actor)
		TutorialService.handle(actor, "hatch")
	end))
	table.insert(connections, VehicleService.Entered:Connect(function(actor: Actor)
		TutorialService.handle(actor, "seat")
	end))
end

function TutorialService.stop()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	for actor in skipTimers do
		cancelSkip(actor)
	end
end

return TutorialService

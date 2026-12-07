--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local TutorialFlow = require(Shared.TutorialFlow)
local Types = require(Shared.Types)
local ActorService = require(script.Parent.ActorService)
local AdminService = require(script.Parent.AdminService)
local AnalyticsHub = require(script.Parent.AnalyticsHub)
local EggService = require(script.Parent.EggService)
local IncubatorService = require(script.Parent.IncubatorService)
local StateService = require(script.Parent.StateService)
local VehicleService = require(script.Parent.VehicleService)

local TutorialService = {}

type Actor = Types.Actor

local PATH = "Tutorial"

local connections: { any } = {}

local function facts(actor: Actor): TutorialFlow.Facts
	local stats = (actor.Data :: Types.PlayerData).Stats :: any
	return {
		Hatched = (stats.eggs_hatched or 0) > 0,
		Driving = VehicleService.isDriving(actor),
	}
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
		return
	end
	local after, completed = TutorialFlow.advance(before, event, amount, facts(actor))
	if after.Step == before.Step and after.Count == before.Count and after.Done == before.Done then
		return
	end
	write(actor, after)
	local steps = TutorialFlow.steps()
	for _, number in completed do
		AnalyticsHub.onboarding(actor, number, steps[number].Id)
	end
end

function TutorialService.init()
	AdminService.register("tutorial", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		if arguments.Reset then
			write(actor, TutorialFlow.normalize(nil))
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
		return { Step = state.Step, Done = state.Done, Count = state.Count, Current = TutorialFlow.current(state), Funnel = funnel }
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
	end))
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
end

return TutorialService

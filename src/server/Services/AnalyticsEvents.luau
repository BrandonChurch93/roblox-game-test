--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Types = require(Shared.Types)
local Districts = require(Shared.Config.Districts) :: any
local Eggs = require(Shared.Config.Eggs) :: any
local Game = require(Shared.Config.Game) :: any
local Pets = require(Shared.Config.Pets) :: any
local Vehicles = require(Shared.Config.Vehicles) :: any
local ActorService = require(script.Parent.ActorService)
local AnalyticsHub = require(script.Parent.AnalyticsHub)
local DataService = require(script.Parent.DataService)
local EggService = require(script.Parent.EggService)
local GuardianService = require(script.Parent.GuardianService)
local IncubatorService = require(script.Parent.IncubatorService)
local JobService = require(script.Parent.JobService)
local RaceService = require(script.Parent.RaceService)
local RankService = require(script.Parent.RankService)
local ShowcaseService = require(script.Parent.ShowcaseService)
local VehicleService = require(script.Parent.VehicleService)
local ZoneService = require(script.Parent.ZoneService)

local AnalyticsEvents = {}

type Actor = Types.Actor

local EVENTS = Game.Analytics.Events
local BUCKETS: { number } = Game.Analytics.SessionBucketsMinutes
local PROGRESSION = Game.Analytics.Progression

local joinedAt: { [number]: number } = {}
local reached: { [number]: { [string]: boolean } } = {}
local starting: { Cars: { [string]: boolean }, Districts: number }? = nil

-- "0-5", "5-15", ... "120+": the bucket a session of this many minutes falls in.
function AnalyticsEvents.sessionBucket(minutes: number): string
	local low = 0
	for _, edge in BUCKETS do
		if minutes < edge then
			return `{low}-{edge}`
		end
		low = edge
	end
	return `{low}+`
end

local function startingData(): { Cars: { [string]: boolean }, Districts: number }
	if not starting then
		local template = DataService.template()
		local cars = {}
		for id in template.Vehicles.Owned do
			cars[id] = true
		end
		local count = 0
		for _, open in template.UnlockedDistricts do
			if open then
				count += 1
			end
		end
		starting = { Cars = cars, Districts = count }
	end
	return starting :: { Cars: { [string]: boolean }, Districts: number }
end

local function milestone(actor: Actor, stepName: string)
	local step = table.find(PROGRESSION.Steps, stepName)
	if step then
		AnalyticsHub.milestone(actor, PROGRESSION.Funnel, step, stepName)
	end
end

local function boughtCars(data: Types.PlayerData): number
	local count = 0
	local start = startingData().Cars
	for id in data.Vehicles.Owned do
		local row = Vehicles.ById[id]
		if row and row.Source == "cash" and not start[id] then
			count += 1
		end
	end
	return count
end

local function openDistricts(data: Types.PlayerData): number
	local count = 0
	for _, open in data.UnlockedDistricts do
		if open then
			count += 1
		end
	end
	return count
end

local function onAdded(actor: Actor)
	if actor.Player then
		joinedAt[actor.UserId] = os.clock()
		reached[actor.UserId] = {}
	end
end

local function onRemoving(actor: Actor)
	local since = joinedAt[actor.UserId]
	joinedAt[actor.UserId] = nil
	reached[actor.UserId] = nil
	if since then
		local minutes = (os.clock() - since) / 60
		AnalyticsHub.custom(actor, EVENTS.SessionLength, math.floor(minutes), { AnalyticsEvents.sessionBucket(minutes) })
	end
end

function AnalyticsEvents.init() end

function AnalyticsEvents.start()
	for _, actor in ActorService.all() do
		onAdded(actor)
	end
	ActorService.Added:Connect(onAdded)
	ActorService.Removing:Connect(onRemoving)

	EggService.Grabbed:Connect(function(actor: Actor, eggId: string)
		local row = Eggs.ById[eggId]
		AnalyticsHub.custom(actor, EVENTS.EggGrabbed, nil, { if row then row.District else eggId, eggId })
	end)
	IncubatorService.Hatched:Connect(function(actor: Actor, hatch: any)
		local row = Pets.ById[hatch.Pet]
		AnalyticsHub.custom(actor, EVENTS.Hatch, nil, { if row then row.Rarity else hatch.Pet, hatch.Egg })
	end)
	GuardianService.Bonked:Connect(function(actor: Actor, district: string)
		AnalyticsHub.custom(actor, EVENTS.GuardianBonk, nil, { district })
	end)
	ShowcaseService.Snatched:Connect(function(actor: Actor, petId: string)
		AnalyticsHub.custom(actor, EVENTS.SnatchStarted, nil, { petId })
	end)
	ShowcaseService.Scored:Connect(function(actor: Actor, petId: string)
		AnalyticsHub.custom(actor, EVENTS.SnatchScored, nil, { petId })
	end)
	ShowcaseService.Saved:Connect(function(actor: Actor, petId: string)
		AnalyticsHub.custom(actor, EVENTS.BonkSaved, nil, { petId })
	end)
	JobService.Paid:Connect(function(actor: Actor, jobId: string, cash: number)
		AnalyticsHub.custom(actor, EVENTS.JobDone, cash, { jobId })
	end)
	RaceService.Finished:Connect(function(actor: Actor, courseId: string, _seconds: number, medal: string?)
		if medal then
			AnalyticsHub.custom(actor, EVENTS.RaceMedal, nil, { medal, courseId })
		end
	end)
	ZoneService.Changed:Connect(function(actor: Actor, zone: string)
		local seen = reached[actor.UserId]
		if seen and Districts.ById[zone] and not seen[zone] then
			seen[zone] = true
			AnalyticsHub.custom(actor, EVENTS.DistrictReached, nil, { zone })
		end
	end)

	VehicleService.Bought:Connect(function(actor: Actor)
		local data = actor.Data :: Types.PlayerData?
		if data and boughtCars(data) == 1 then
			milestone(actor, "first_car")
		end
	end)
	VehicleService.GateOpened:Connect(function(actor: Actor)
		local data = actor.Data :: Types.PlayerData?
		if data and openDistricts(data) == startingData().Districts + 1 then
			milestone(actor, "first_district")
		end
	end)
	RankService.RankedUp:Connect(function(actor: Actor, rank: number)
		if rank == 1 then
			milestone(actor, "first_rank")
		end
	end)
end

return AnalyticsEvents

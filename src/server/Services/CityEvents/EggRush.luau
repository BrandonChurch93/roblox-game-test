--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local CityEventRules = require(Shared.CityEventRules)
local EventProps = require(Shared.EventProps)
local Types = require(Shared.Types)
local Balance = require(Shared.Config.Balance) :: any
local Districts = require(Shared.Config.Districts) :: any
local Eggs = require(Shared.Config.Eggs) :: any
local Events = require(Shared.Config.Events) :: any
local World = require(Shared.Config.World) :: any
local Services = script.Parent.Parent
local EggService = require(Services.EggService)

local EggRush = {}

type Actor = Types.Actor
type Crate = { Spot: Vector3, DropAt: number, LandAt: number, From: Vector3, Key: string?, Opened: boolean }

local RUSH = Events.Play.EggRush

local function habitatOf(district: string): any
	for _, habitat in World.Habitats do
		if habitat.District == district then
			return habitat
		end
	end
	return nil
end

local function vector(v: Vector3): { number }
	return { v.X, v.Y, v.Z }
end

local function pick(ctx: any): string?
	local counts: { [string]: number } = {}
	local actors = ctx.actors()
	for _, actor in actors do
		for district, open in (actor.Data :: Types.PlayerData).UnlockedDistricts do
			if open and habitatOf(district) then
				counts[district] = (counts[district] or 0) + 1
			end
		end
	end
	return CityEventRules.furthest(Districts.Order, counts, #actors)
end

function EggRush.canRun(ctx: any): boolean
	return pick(ctx) ~= nil
end

function EggRush.prepare(ctx: any, run: any)
	local district = pick(ctx) :: string
	local habitat = habitatOf(district)
	local center = Vector3.new(habitat.Center[1], habitat.Y, habitat.Center[2])
	run.State = { District = district, Center = center, Inner = habitat.Radius, Crates = {} :: { Crate }, Connection = nil :: any, Opened = 0 }
	run.Marker = center
	run.Radius = habitat.Radius + Events.Play.Landing.RingStuds[2]
	run.Info = { District = district, Name = Districts.ById[district].Name }
end

function EggRush.start(ctx: any, run: any): boolean
	local state = run.State
	local spots = ctx.landing(state.Center, state.Inner, Events.Rewards.EggRushCrates)
	if #spots == 0 then
		return false
	end
	local random: Random = ctx.random()
	local angle = random:NextNumber(0, 2 * math.pi)
	local heading = Vector3.new(math.cos(angle), 0, math.sin(angle))
	local now = ctx.now()
	local rows = {}
	for _, spot in spots do
		local dropAt = math.max(CityEventRules.dropAt(state.Center, heading, now, spot), now)
		local from = CityEventRules.storkAt(state.Center, heading, now, dropAt)
		local crate: Crate = { Spot = spot, DropAt = dropAt, LandAt = dropAt + RUSH.FallSeconds, From = from, Key = nil, Opened = false }
		table.insert(state.Crates, crate)
		table.insert(rows, { To = vector(spot), From = vector(from), DropAt = crate.DropAt, LandAt = crate.LandAt })
	end
	run.Info.Center = vector(state.Center)
	run.Info.Heading = { heading.X, heading.Z }
	run.Info.StartedAt = now
	run.Info.StorkSeconds = CityEventRules.storkSeconds()
	run.Info.Crates = rows
	run.Info.Total = #spots
	run.Info.Opened = 0
	state.Connection = EggService.Grabbed:Connect(function(actor: Actor, eggId: string, key: string)
		for _, crate in state.Crates do
			if crate.Key == key and not crate.Opened then
				crate.Opened = true
				state.Opened += 1
				run.Info.Opened = state.Opened
				ctx.join(run, actor)
				local row = Eggs.ById[eggId]
				ctx.notify(actor, if row and row.Kind == "golden" then "Events.You.CrateGolden" else "Events.You.CrateOpened", { egg = if row then row.Name else eggId })
				if state.Opened >= #state.Crates then
					run.Done = true
				end
				ctx.publish()
				return
			end
		end
	end)
	return true
end

-- An admin crate falls straight down at the spot from the stork's height, now.
function EggRush.drop(ctx: any, run: any, spot: Vector3, _district: string)
	local state = run.State
	local now = ctx.now()
	local heading = Vector3.new(run.Info.Heading[1], 0, run.Info.Heading[2])
	local height = CityEventRules.storkAt(state.Center, heading, run.Info.StartedAt, now).Y
	local from = Vector3.new(spot.X, height, spot.Z)
	local crate: Crate = { Spot = spot, DropAt = now, LandAt = now + RUSH.FallSeconds, From = from, Key = nil, Opened = false }
	table.insert(state.Crates, crate)
	table.insert(run.Info.Crates, { To = vector(spot), From = vector(from), DropAt = crate.DropAt, LandAt = crate.LandAt })
	run.Info.Total = #state.Crates
end

function EggRush.step(ctx: any, run: any, now: number, _dt: number)
	local state = run.State
	local landed = false
	for _, crate in state.Crates do
		if not crate.Key and now >= crate.LandAt then
			local district = state.District
			crate.Key = EggService.addLoose(Districts.ById[district].Eggs.Day, crate.Spot, {
				District = district,
				Hold = Balance.CrateOpenHoldSeconds,
				Model = EventProps.crate(district, true),
			})
			landed = true
		end
	end
	if landed then
		ctx.publish()
	end
end

function EggRush.finish(_ctx: any, run: any, _outcome: string)
	local state = run.State
	if not state then
		return
	end
	if state.Connection then
		state.Connection:Disconnect()
		state.Connection = nil
	end
	for _, crate in state.Crates do
		if crate.Key and not crate.Opened then
			EggService.removeLoose(crate.Key)
		end
	end
	run.Result = { Key = "Events.Result.egg_rush", Values = { opened = state.Opened, total = #state.Crates, district = run.Info.Name } }
end

function EggRush.describe(_ctx: any, run: any): any
	if not run or run.Id ~= "egg_rush" or not run.State then
		return nil
	end
	local crates = {}
	for _, crate in run.State.Crates do
		table.insert(crates, { Key = crate.Key, Opened = crate.Opened, LandAt = crate.LandAt, Spot = vector(crate.Spot), Loose = crate.Key ~= nil and EggService.hasLoose(crate.Key) })
	end
	return { District = run.State.District, Crates = crates, Opened = run.State.Opened }
end

return EggRush

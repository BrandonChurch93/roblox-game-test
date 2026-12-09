--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Types = require(Shared.Types)
local Districts = require(Shared.Config.Districts) :: any
local Events = require(Shared.Config.Events) :: any
local World = require(Shared.Config.World) :: any
local Services = script.Parent.Parent
local EggService = require(Services.EggService)

local MeteorShower = {}

type Actor = Types.Actor
type Meteor = { District: string, Spot: Vector3, From: Vector3, FallAt: number, LandAt: number, Key: string?, Taken: boolean }

local LOOK = Events.Play.Meteors
local SECONDS_PER_MINUTE = 60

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

local function unlocked(ctx: any): { string }
	local seen: { [string]: boolean } = {}
	for _, actor in ctx.actors() do
		for district, open in (actor.Data :: Types.PlayerData).UnlockedDistricts do
			if open and habitatOf(district) and Districts.ById[district].Eggs.Meteor then
				seen[district] = true
			end
		end
	end
	local list = {}
	for _, district in Districts.Order do
		if seen[district] then
			table.insert(list, district)
		end
	end
	return list
end

function MeteorShower.canRun(ctx: any): boolean
	return #unlocked(ctx) > 0
end

function MeteorShower.prepare(_ctx: any, run: any)
	run.State = { Meteors = {} :: { Meteor }, Taken = 0, Connection = nil :: any }
	run.Info = {}
end

function MeteorShower.start(ctx: any, run: any): boolean
	local districts = unlocked(ctx)
	if #districts == 0 then
		return false
	end
	local random: Random = ctx.random()
	local now = ctx.now()
	local count = Events.Rewards.MeteorEggs
	local span = (run.EndsAt - run.StartsAt) * LOOK.LandShare
	local rows = {}
	for index = 1, count do
		local district = districts[random:NextInteger(1, #districts)]
		local habitat = habitatOf(district)
		local spot = ctx.landing(Vector3.new(habitat.Center[1], habitat.Y, habitat.Center[2]), habitat.Radius, 1)[1]
		if spot then
			local landAt = now + LOOK.FallSeconds + span * (index - 0.5) / count
			local angle = random:NextNumber(0, 2 * math.pi)
			local from = spot + Vector3.new(math.cos(angle) * LOOK.FromSideStuds, LOOK.FromHeightStuds, math.sin(angle) * LOOK.FromSideStuds)
			local meteor: Meteor = { District = district, Spot = spot, From = from, FallAt = landAt - LOOK.FallSeconds, LandAt = landAt, Key = nil, Taken = false }
			table.insert(run.State.Meteors, meteor)
			table.insert(rows, { District = district, To = vector(spot), From = vector(from), FallAt = meteor.FallAt, LandAt = landAt })
		end
	end
	if #run.State.Meteors == 0 then
		return false
	end
	run.Info.Meteors = rows
	run.Info.Total = #rows
	run.Info.Taken = 0
	run.State.Connection = EggService.Grabbed:Connect(function(actor: Actor, _eggId: string, key: string)
		for index, meteor in run.State.Meteors do
			if meteor.Key == key and not meteor.Taken then
				meteor.Taken = true
				run.State.Taken += 1
				run.Info.Taken = run.State.Taken
				run.Info.Meteors[index].Taken = true
				ctx.join(run, actor)
				ctx.publish()
				return
			end
		end
	end)
	return true
end

-- An admin meteor falls on the spot now, with the district's Meteor egg.
function MeteorShower.drop(ctx: any, run: any, spot: Vector3, district: string)
	local random: Random = ctx.random()
	local now = ctx.now()
	local angle = random:NextNumber(0, 2 * math.pi)
	local from = spot + Vector3.new(math.cos(angle) * LOOK.FromSideStuds, LOOK.FromHeightStuds, math.sin(angle) * LOOK.FromSideStuds)
	local meteor: Meteor = { District = district, Spot = spot, From = from, FallAt = now, LandAt = now + LOOK.FallSeconds, Key = nil, Taken = false }
	table.insert(run.State.Meteors, meteor)
	table.insert(run.Info.Meteors, { District = district, To = vector(spot), From = vector(from), FallAt = meteor.FallAt, LandAt = meteor.LandAt })
	run.Info.Total = #run.Info.Meteors
end

function MeteorShower.step(ctx: any, run: any, now: number, _dt: number)
	local landed = false
	for _, meteor in run.State.Meteors do
		if not meteor.Key and now >= meteor.LandAt then
			meteor.Key = EggService.addLoose(Districts.ById[meteor.District].Eggs.Meteor, meteor.Spot, nil)
			landed = true
		end
	end
	if landed then
		ctx.publish()
	end
end

function MeteorShower.finish(_ctx: any, run: any, _outcome: string)
	local state = run.State
	if not state then
		return
	end
	if state.Connection then
		state.Connection:Disconnect()
		state.Connection = nil
	end
	for _, meteor in state.Meteors do
		if meteor.Key and not meteor.Taken then
			EggService.removeLoose(meteor.Key)
		end
	end
	run.Result = { Key = "Events.Result.meteor_shower", Values = { taken = state.Taken, total = #state.Meteors } }
end

function MeteorShower.describe(_ctx: any, run: any): any
	if not run or run.Id ~= "meteor_shower" or not run.State then
		return nil
	end
	local list = {}
	for _, meteor in run.State.Meteors do
		table.insert(list, { District = meteor.District, Key = meteor.Key, Taken = meteor.Taken, LandAt = meteor.LandAt, Spot = vector(meteor.Spot) })
	end
	return { Meteors = list, Taken = run.State.Taken }
end

return MeteorShower

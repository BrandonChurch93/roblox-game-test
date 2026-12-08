--!strict
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Services = script.Parent.Parent:WaitForChild("Services")
local Runner = require(Shared.Tests.Runner)
local Types = require(Shared.Types)
local Formulas = require(Shared.Formulas)
local Net = require(Shared.Net)
local JobRules = require(Shared.Config.JobRules) :: any
local Jobs = require(Shared.Config.Jobs) :: any
local Pets = require(Shared.Config.Pets) :: any
local Roles = require(Shared.Config.Roles) :: any
local Vehicles = require(Shared.Config.Vehicles) :: any
local ClockService = require(Services.ClockService)
local DataService = require(Services.DataService)
local EconomyService = require(Services.EconomyService)
local JobService = require(Services.JobService)
local RoleService = require(Services.RoleService)
local StateService = require(Services.StateService)

local FAKE_USER_ID = -920000
local nextFake = FAKE_USER_ID
local PATROL = "patrol"
local JOB_PATH = { "Session", "Job" }

type Fake = Types.Actor & { moveTo: (Vector3) -> () }

local function fakeActor(at: Vector3?): Fake
	nextFake -= 1
	local position = at or Vector3.new(0, 10, 0)
	local actor = {
		UserId = nextFake,
		Name = "Fake" .. math.abs(nextFake),
		Player = nil,
		Simulated = true,
		Data = DataService.template(),
		Profile = nil,
		getPosition = function()
			return position
		end,
		moveTo = function(to: Vector3)
			position = to
		end,
	}
	return actor :: any
end

local function data(actor: Types.Actor): any
	return actor.Data :: any
end

local function servicePoint(id: string): Vector3?
	for _, part in CollectionService:GetTagged("ServicePoint") do
		if part:IsA("BasePart") and part:GetAttribute("Id") == id then
			return part.Position
		end
	end
	return nil
end

local function target(actor: Types.Actor): Vector3
	local job = StateService.get(actor, JOB_PATH)
	return Vector3.new(job.Target[1], job.Target[2], job.Target[3])
end

local function flat(a: Vector3, b: Vector3): number
	return Vector2.new(a.X - b.X, a.Z - b.Z).Magnitude
end

-- Auto-incubate moves a new egg straight into a free incubator, so an egg counts in either place.
local function eggsHeld(actor: Types.Actor, eggId: string): number
	local held = data(actor).Eggs[eggId]
	local count = if held then held.Free + held.Paid else 0
	for _, entry in data(actor).Incubators do
		if type(entry) == "table" and entry.EggId == eggId then
			count += 1
		end
	end
	return count
end

local function unlockAll(actor: Types.Actor)
	for _, part in CollectionService:GetTagged(JobRules.Tags.Door) do
		local zone = part:GetAttribute("Zone")
		if type(zone) == "string" then
			data(actor).UnlockedDistricts[zone] = true
		end
	end
end

return function(t: Runner.Context)
	t.describe("JobService start and quit", function()
		t.test("a job starts, blocks a role switch, and quitting clears it", function()
			local actor = fakeActor()
			local ok, reason = JobService.begin(actor, "delivery")
			t.expect(ok).equal(true)
			t.expect(reason).equal(Net.Reason.Ok)
			t.expect(JobService.inJob(actor)).truthy()
			t.expect(StateService.get(actor, JOB_PATH).Id).equal("delivery")
			local switched, why = RoleService.switch(actor, Roles.Order[2])
			t.expect(switched).equal(false)
			t.expect(why).equal(Net.Reason.Busy)
			t.expect(JobService.quit(actor)).equal(true)
			t.expect(StateService.get(actor, JOB_PATH)).equal(false)
			t.expect(JobService.inJob(actor)).falsy()
			t.expect((RoleService.switch(actor, Roles.Order[2], true))).equal(true)
		end)

		t.test("one job at a time, and an unknown job is refused", function()
			local actor = fakeActor()
			t.expect((JobService.begin(actor, "delivery"))).equal(true)
			local ok, reason = JobService.begin(actor, "rescue")
			t.expect(ok).equal(false)
			t.expect(reason).equal(Net.Reason.Busy)
			t.expect((JobService.begin(actor, "delivery"))).equal(true)
			JobService.quit(actor, true)
			ok, reason = JobService.begin(actor, "no_such_job")
			t.expect(ok).equal(false)
			t.expect(reason).equal(Net.Reason.NotFound)
		end)

		t.test("the patrol beat needs the Bay Patrol role, and a fare needs the seats", function()
			local actor = fakeActor()
			local ok, reason = JobService.begin(actor, PATROL)
			t.expect(ok).equal(false)
			t.expect(reason).equal(Net.Reason.NotAllowed)
			RoleService.switch(actor, PATROL, true)
			unlockAll(actor)
			t.expect((JobService.begin(actor, PATROL))).equal(true)
			local job = StateService.get(actor, JOB_PATH)
			t.expect(job.Index).equal(1)
			t.expect(job.Count).equal(Jobs.patrol.Checkpoints)
			JobService.quit(actor, true)

			local small: string? = nil
			for id, row in Vehicles.ById do
				if row.Seats < Jobs.taxi.MinSeats then
					small = id
					break
				end
			end
			t.expect(small ~= nil).truthy()
			local rider = fakeActor()
			data(rider).Vehicles.Active = small
			ok, reason = JobService.begin(rider, "taxi")
			t.expect(ok).equal(false)
			t.expect(reason).equal(Net.Reason.NotAllowed)
		end)
	end)

	t.describe("ZipDrop Delivery", function()
		t.test("away from the board the first stop is the board, then a door", function()
			local depot = servicePoint(JobRules.Depot)
			t.expect(depot ~= nil).truthy()
			local actor = fakeActor((depot :: Vector3) + Vector3.new(JobRules.MinTargetStuds, 0, 0))
			unlockAll(actor)
			JobService.begin(actor, "delivery")
			t.expect(StateService.get(actor, JOB_PATH).Phase).equal("depot")
			actor.moveTo(depot :: Vector3)
			JobService.check(actor, depot :: Vector3)
			local job = StateService.get(actor, JOB_PATH)
			t.expect(job.Phase).equal("deliver")
			t.expect(job.Par).near(Jobs.delivery.ParSecondsPer100Studs * flat(depot :: Vector3, target(actor)) / 100, 0.01)
			JobService.quit(actor, true)
		end)

		t.test("a delivery pays the formula, counts the stats and the streak, and offers the next door", function()
			local depot = servicePoint(JobRules.Depot) :: Vector3
			local actor = fakeActor(depot)
			unlockAll(actor)
			JobService.begin(actor, "delivery")
			for round = 1, 2 do
				local job = StateService.get(actor, JOB_PATH)
				t.expect(job.Phase).equal("deliver")
				t.expect(job.Streak).equal(round - 1)
				local door = target(actor)
				local before = data(actor).Cash
				local seconds = ClockService.now() - job.StartedAt
				local expected = Formulas.jobPay(
					"delivery",
					data(actor).Reach,
					Formulas.jobSpeedBonus("delivery", job.Par, seconds),
					Formulas.jobStreakBonus("delivery", round - 1),
					0,
					EconomyService.multiplier(actor)
				)
				actor.moveTo(door)
				JobService.check(actor, door)
				t.expect(math.abs(data(actor).Cash - before - expected) <= 1).truthy()
				t.expect(data(actor).Stats.deliveries).equal(round)
				t.expect(data(actor).Stats.jobs_done).equal(round)
				local after = StateService.get(actor, JOB_PATH)
				t.expect(after.Streak).equal(round)
				t.expect(after.TargetId ~= job.TargetId).truthy()
			end
			JobService.quit(actor, true)
		end)

		t.test("speed and streak bonuses stop at their caps", function()
			local job = Jobs.delivery
			t.expect(Formulas.jobSpeedBonus("delivery", 100, 0)).near(job.SpeedBonusMax)
			t.expect(Formulas.jobSpeedBonus("delivery", 100, 200)).equal(0)
			t.expect(Formulas.jobStreakBonus("delivery", 1000)).near(job.StreakBonusMax)
			t.expect(Formulas.jobStreakBonus("rescue", 5)).equal(0)
		end)
	end)

	t.describe("Paws Rescue", function()
		t.test("the city keeps its strays, each with a challenge and a plain look", function()
			local count = 0
			for _, stray in JobService.strays() do
				count += 1
				t.expect(stray.Challenge ~= nil).truthy()
				t.expect(JobRules.StrayLookRarities[Pets.ById[stray.Look].Rarity]).truthy()
			end
			t.expect(count).equal(Jobs.rescue.ActiveStrays)
		end)

		t.test("a stray is picked up only on the job, in reach, with empty hands", function()
			local id, stray = next(JobService.strays())
			t.expect(id ~= nil).truthy()
			local actor = fakeActor((stray :: any).Position + Vector3.new(JobRules.PickupStuds * 3, 0, JobRules.PickupStuds * 3))
			local ok, reason = JobService.pickStray(actor, id :: string)
			t.expect(ok).equal(false)
			t.expect(reason).equal(Net.Reason.NotAllowed)
			JobService.begin(actor, "rescue")
			t.expect(StateService.get(actor, JOB_PATH).Phase).equal("find")
			ok, reason = JobService.pickStray(actor, id :: string)
			t.expect(ok).equal(false)
			t.expect(reason).equal(Net.Reason.TooFar)
			actor.moveTo((stray :: any).Position)
			ok = JobService.pickStray(actor, id :: string)
			t.expect(ok).equal(true)
			t.expect((stray :: any).Carrier).equal(actor.UserId)
			t.expect(StateService.get(actor, JOB_PATH).Phase).equal("carry")
			local other: string? = nil
			for otherId in JobService.strays() do
				if otherId ~= id then
					other = otherId
				end
			end
			ok, reason = JobService.pickStray(actor, other :: string)
			t.expect(ok).equal(false)
			t.expect(reason).equal(Net.Reason.Busy)
			JobService.quit(actor, true)
			t.expect((stray :: any).Carrier).equal(nil)
		end)

		t.test("carrying a stray to the shelter pays cash and gems, retires it, and gives an egg on the count", function()
			local shelter = servicePoint(JobRules.Shelter)
			t.expect(shelter ~= nil).truthy()
			local id, stray = next(JobService.strays())
			local actor = fakeActor((stray :: any).Position)
			data(actor).Stats.rescues = Jobs.rescue.FreeEggEvery - 1
			JobService.begin(actor, "rescue")
			t.expect((JobService.pickStray(actor, id :: string))).equal(true)
			local cash, gems = data(actor).Cash, data(actor).Gems
			local expected = Formulas.jobPay("rescue", data(actor).Reach, 0, 0, 0, EconomyService.multiplier(actor))
			local district = Formulas.districtByOrder(data(actor).Reach)
			local eggs = eggsHeld(actor, district.Eggs.Day)
			actor.moveTo(shelter :: Vector3)
			JobService.check(actor, shelter :: Vector3)
			t.expect(math.abs(data(actor).Cash - cash - expected) <= 1).truthy()
			local count = 0
			for _ in JobService.strays() do
				count += 1
			end
			local job = StateService.get(actor, JOB_PATH)
			local function summary(gemsWon: any, rescues: any, eggCount: any, retired: any, strayCount: any, phase: any, streak: any): string
				return string.format("gems %s rescues %s eggs %s retired %s strays %s phase %s streak %s", tostring(gemsWon), tostring(rescues), tostring(eggCount), tostring(retired), tostring(strayCount), tostring(phase), tostring(streak))
			end
			t.expect(summary(
				data(actor).Gems - gems,
				data(actor).Stats.rescues,
				eggsHeld(actor, district.Eggs.Day),
				JobService.strays()[id :: string] == nil,
				count,
				job.Phase,
				job.Streak
			)).equal(summary(Jobs.rescue.GemReward, Jobs.rescue.FreeEggEvery, eggs + 1, true, Jobs.rescue.ActiveStrays, "find", 1))
			JobService.quit(actor, true)
		end)
	end)
end

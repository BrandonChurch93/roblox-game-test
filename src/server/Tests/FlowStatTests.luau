--!strict
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Services = script.Parent.Parent:WaitForChild("Services")
local Runner = require(Shared.Tests.Runner)
local Types = require(Shared.Types)
local PlotFrame = require(Shared.PlotFrame)
local Callouts = require(Shared.Config.Callouts) :: any
local Jobs = require(Shared.Config.Jobs) :: any
local Showcase = require(Shared.Config.Showcase) :: any
local World = require(Shared.Config.World) :: any
local ActorService = require(Services.ActorService)
local AdminService = require(Services.AdminService)
local CalloutService = require(Services.CalloutService)
local CityEventService = require(Services.CityEventService)
local ClockService = require(Services.ClockService)
local DataService = require(Services.DataService)
local JobService = require(Services.JobService)
local PlotService = require(Services.PlotService)
local ResidentService = require(Services.ResidentService)
local RoleService = require(Services.RoleService)
local ShowcaseService = require(Services.ShowcaseService)
local StateService = require(Services.StateService)
local StatsService = require(Services.StatsService)
local VehicleService = require(Services.VehicleService)

local JOB_PATH = { "Session", "Job" }
local WAIT_STEP = 0.1
local PROTECTION_PAST_SECONDS = 1e7
local HOSE_STAND_STUDS = 7
local SIDE_STEP_STUDS = 3
local NUDGE_STUDS = 10
local GATE_HOLD_KEY = "flow_stat_tests"
local RACCOON = "raccoon_raid"
local KINDS = Callouts.Kinds

local function waitFor(seconds: number, done: () -> boolean): boolean
	local start = os.clock()
	while os.clock() - start < seconds do
		if done() then
			return true
		end
		task.wait(WAIT_STEP)
	end
	return done()
end

local function stat(actor: Types.Actor, id: string): number
	return StatsService.value(actor, id)
end

local function counts(actor: Types.Actor, ids: { string }): { number }
	local list = {}
	for _, id in ids do
		table.insert(list, stat(actor, id))
	end
	return list
end

local function simulated(name: string, at: Vector3?): Types.Actor
	local actor = DataService.openSimulated(name, at or Vector3.new(0, 10, 0))
	assert(actor, "the simulated player did not open")
	StateService.set(actor :: any, { "PlaytimeSeconds" }, PROTECTION_PAST_SECONDS)
	return actor :: Types.Actor
end

local function place(actor: Types.Actor, at: Vector3)
	ActorService.setSimulatedPosition(actor, at)
end

local function vector(list: any): Vector3
	return Vector3.new(list[1], list[2], list[3])
end

local function homePoint(actor: Types.Actor): Vector3
	local index = PlotService.plotOf(actor)
	assert(index, "the simulated player has no plot")
	local plot = World.Plots[index]
	local x, z = PlotFrame.toWorld(plot, 0, plot.Depth / 4)
	return Vector3.new(x, SIDE_STEP_STUDS, z)
end

-- Any resident stand this snatcher may take now; the residents lock and unlock their gates on their own.
local function openStand(snatcher: Types.Actor, except: number?): (number?, number?)
	ClockService.advance(Showcase.Rules.ReturnedPetSafeSeconds + 1)
	local seen = {}
	for plot = 1, #World.Plots do
		if plot ~= except and not PlotService.ownerOf(plot) then
			for slot = 1, ShowcaseService.standCount(plot) do
				local at = ShowcaseService.standPosition(plot, slot)
				if at then
					place(snatcher, at)
					local reason, key = ShowcaseService.check(snatcher, plot, slot)
					if reason == nil then
						return plot, slot
					end
					-- A gate this suite held earlier locks when it lets go; hold it again, as `carry` does, rather than wait out the cycle.
					if key == "Showcase.Refused.locked" and ResidentService.holdGate(plot, GATE_HOLD_KEY) then
						if ShowcaseService.check(snatcher, plot, slot) == nil then
							return plot, slot
						end
						ResidentService.releaseGate(plot, GATE_HOLD_KEY)
					end
					table.insert(seen, `{plot}/{slot} {key or reason}`)
				end
			end
		end
	end
	error("no stand may be snatched: " .. table.concat(seen, ", "), 0)
end

-- Jumping the clock through the hold can carry a resident's gate into its locked part of the cycle, which cancels the
-- snatch; the gate is held open until the pet is in hand.
local function carry(snatcher: Types.Actor, plot: number, slot: number): boolean
	local held = ResidentService.holdGate(plot, GATE_HOLD_KEY)
	local begun, seconds = ShowcaseService.beginSnatch(snatcher, plot, slot)
	if not begun then
		if held then
			ResidentService.releaseGate(plot, GATE_HOLD_KEY)
		end
		error(`the snatch at {plot}/{slot} did not begin: {seconds}`, 0)
	end
	ClockService.advance(seconds + WAIT_STEP)
	local carrying = waitFor(3, function()
		return ShowcaseService.isCarrier(snatcher)
	end)
	if held then
		ResidentService.releaseGate(plot, GATE_HOLD_KEY)
	end
	if not carrying then
		local locked = ShowcaseService.isLocked(plot)
		local pet = ShowcaseService.petAt(plot, slot) ~= nil
		error(`no carry from {plot}/{slot}: gate held {held}, locked {locked}, pet on the stand {pet}`, 0)
	end
	return carrying
end

local function hitFirst(bonker: Types.Actor, at: Vector3, kind: string): boolean
	for _, target in ShowcaseService.bonkTargets(bonker, at, math.huge) do
		if target.Kind == kind then
			target.hit(bonker)
			return true
		end
	end
	return false
end

local function drive(actor: Types.Actor): any
	local car = VehicleService.carOf(actor) or VehicleService.spawnHome(actor)
	assert(car, "no car for the player")
	local character = (actor.Player :: Player).Character :: Model
	local width = (car.Chassis:GetAttribute("Width") :: number?) or 0
	character:PivotTo(car.Chassis.CFrame * CFrame.new(-(width / 2 + SIDE_STEP_STUDS), SIDE_STEP_STUDS, 0))
	-- An exit just before can still throw the driver out a moment after they sit: driving must hold for a second.
	local since: number? = nil
	assert(waitFor(8, function()
		if not VehicleService.isDriving(actor) then
			since = nil
			character:PivotTo(car.Chassis.CFrame * CFrame.new(-(width / 2 + SIDE_STEP_STUDS), SIDE_STEP_STUDS, 0))
			VehicleService.enter(actor)
			return false
		end
		since = since or os.clock()
		return os.clock() - (since :: number) >= 1
	end), "the player is not driving")
	return car
end

local function jobTarget(actor: Types.Actor): Vector3
	return vector(StateService.get(actor, JOB_PATH).Target)
end

local function realPlayer(): Types.Actor
	local actor = ActorService.firstPlayer()
	assert(actor and actor.Player and actor.Player.Character, "these tests drive the real player in Play")
	return actor :: Types.Actor
end

return function(t: Runner.Context)
	t.describe("Flow stats", function()
		t.test("taxi_fares and jobs_done count a fare at its drop off, not at the pickup or on foot", function()
			local actor = realPlayer()
			local role = RoleService.get(actor)
			JobService.quit(actor, true)
			VehicleService.exit(actor)
			local ids = { "taxi_fares", "jobs_done" }
			local before = counts(actor, ids)
			t.expect((JobService.begin(actor, "taxi"))).equal(true)
			local pickup = jobTarget(actor)
			JobService.check(actor, pickup, 0)
			t.expect(StateService.get(actor, JOB_PATH).Phase).equal("pickup")
			drive(actor)
			JobService.check(actor, pickup, 0)
			t.expect(StateService.get(actor, JOB_PATH).Phase).equal("ride")
			t.expect(counts(actor, ids)).deepEqual(before)
			JobService.check(actor, jobTarget(actor), 0)
			t.expect(counts(actor, ids)).deepEqual({ before[1] + 1, before[2] + 1 })
			JobService.quit(actor, true)
			VehicleService.exit(actor)
			RoleService.switch(actor, role, true)
		end)

		t.test("patrol_loops and jobs_done count once at the end of a full loop, not at each checkpoint", function()
			local actor = realPlayer()
			local role = RoleService.get(actor)
			JobService.quit(actor, true)
			RoleService.switch(actor, "patrol", true)
			drive(actor)
			local ids = { "patrol_loops", "jobs_done" }
			local before = counts(actor, ids)
			t.expect((JobService.begin(actor, "patrol"))).equal(true)
			for stop = 1, Jobs.patrol.Checkpoints do
				t.expect(counts(actor, ids)).deepEqual(before)
				t.expect(StateService.get(actor, JOB_PATH).Index).equal(stop)
				JobService.check(actor, jobTarget(actor), 0)
			end
			t.expect(counts(actor, ids)).deepEqual({ before[1] + 1, before[2] + 1 })
			JobService.quit(actor, true)
			VehicleService.exit(actor)
			RoleService.switch(actor, role, true)
		end)

		t.test("studs_driven counts the server's measure of a driven car, not a walk", function()
			local actor = realPlayer()
			JobService.quit(actor, true)
			local car = drive(actor)
			-- A jump inside the first short check window reads as speeding: let one window pass first.
			task.wait(1)
			local before = stat(actor, "studs_driven")
			local from = car.Chassis.Position
			car.Model:PivotTo(car.Model:GetPivot() * CFrame.new(0, 0, -NUDGE_STUDS))
			local counted = waitFor(3, function()
				return stat(actor, "studs_driven") - before >= NUDGE_STUDS * 0.9
			end)
			if not counted then
				error(string.format("counted %.2f for a move of %.2f, driving %s, model %s", stat(actor, "studs_driven") - before, (car.Chassis.Position - from).Magnitude, tostring(VehicleService.isDriving(actor)), car.Model:GetFullName()), 0)
			end
			VehicleService.exit(actor)
			task.wait(1)
			local walked = stat(actor, "studs_driven")
			local character = (actor.Player :: Player).Character :: Model
			character:PivotTo(character:GetPivot() * CFrame.new(NUDGE_STUDS * 3, 0, 0))
			task.wait(2)
			t.expect(stat(actor, "studs_driven")).equal(walked)
		end)

		t.test("snatches counts a pet scored at the snatcher's own gate, not a carry that is bonked away", function()
			local snatcher = simulated("FlowSnatcher")
			local bonker = simulated("FlowBonker")
			local plot, slot = openStand(snatcher)
			t.expect(plot ~= nil).truthy()
			t.expect(carry(snatcher, plot :: number, slot :: number)).truthy()
			place(bonker, snatcher:getPosition() :: Vector3)
			t.expect(counts(bonker, { "pets_saved" })).deepEqual({ 0 })
			t.expect(hitFirst(bonker, snatcher:getPosition() :: Vector3, "pet_carrier")).truthy()
			t.expect(ShowcaseService.isCarrier(snatcher)).falsy()
			t.expect(counts(snatcher, { "snatches", "pets_saved" })).deepEqual({ 0, 0 })
			t.expect(counts(bonker, { "pets_saved" })).deepEqual({ 1 })
			t.expect(hitFirst(bonker, snatcher:getPosition() :: Vector3, "pet_carrier")).falsy()
			t.expect(counts(bonker, { "pets_saved" })).deepEqual({ 1 })

			ClockService.advance(Showcase.Rules.SnatchCooldownSeconds + Showcase.Rules.ReturnedPetSafeSeconds + 1)
			local again, againSlot = openStand(snatcher)
			t.expect(again ~= nil).truthy()
			t.expect(carry(snatcher, again :: number, againSlot :: number)).truthy()
			place(snatcher, homePoint(snatcher))
			t.expect(waitFor(3, function()
				return stat(snatcher, "snatches") == 1
			end)).truthy()
			t.expect(ShowcaseService.isCarrier(snatcher)).falsy()
			t.expect(counts(bonker, { "snatches" })).deepEqual({ 0 })
			DataService.release(snatcher)
			DataService.release(bonker)
		end)

		t.test("a fire put out pays its firefighter fires_out and calls_done; a citizen's hose is refused and counts nothing", function()
			CalloutService.endAll()
			local fighter = simulated("FlowFighter")
			local citizen = simulated("FlowCitizen")
			RoleService.switch(fighter, KINDS.fire.Role, true)
			local target = CalloutService.pickTarget("fire")
			t.expect(target ~= nil).truthy()
			local started, why = CalloutService.startCall("fire", target)
			if not started then
				error("no fire call: " .. tostring(why), 0)
			end
			local near = vector(CalloutService.calls().Calls.fire.Anchor) + Vector3.new(HOSE_STAND_STUDS, 0, 0)
			place(fighter, near)
			place(citizen, near)
			local ids = { "fires_out", "calls_done" }
			t.expect((CalloutService.spray(citizen, true))).equal(false)
			t.expect((CalloutService.spray(fighter, true))).equal(true)
			t.expect(counts(fighter, ids)).deepEqual({ 0, 0 })
			t.expect(waitFor(KINDS.fire.FlameSeconds * 10, function()
				return stat(fighter, "fires_out") == 1
			end)).truthy()
			t.expect(counts(fighter, ids)).deepEqual({ 1, 1 })
			t.expect(counts(citizen, ids)).deepEqual({ 0, 0 })
			CalloutService.endAll()
			DataService.release(fighter)
			DataService.release(citizen)
		end)

		t.test("lost_pets_found and calls_done count at the resident's gate, not at the pickup, and never for a citizen", function()
			CalloutService.endAll()
			local rescuer = simulated("FlowRescuer")
			local citizen = simulated("FlowWalker")
			RoleService.switch(rescuer, KINDS.lost_pet.Role, true)
			local target = CalloutService.pickTarget("lost_pet")
			t.expect(target ~= nil).truthy()
			local started, why = CalloutService.startCall("lost_pet", target)
			if not started then
				error("no lost pet call: " .. tostring(why), 0)
			end
			local view = CalloutService.calls().Calls.lost_pet
			local spot, gate = vector(view.Root), vector(view.Gate)
			place(citizen, spot)
			task.wait(1)
			t.expect(CalloutService.calls().Calls.lost_pet.Phase).equal("search")
			place(rescuer, spot)
			t.expect(waitFor(3, function()
				return CalloutService.calls().Calls.lost_pet.Phase == "found"
			end)).truthy()
			t.expect((JobService.pickStray(citizen, "lost_pet"))).equal(false)
			t.expect((JobService.pickStray(rescuer, "lost_pet"))).equal(true)
			local ids = { "lost_pets_found", "calls_done" }
			t.expect(counts(rescuer, ids)).deepEqual({ 0, 0 })
			place(rescuer, gate)
			t.expect(waitFor(3, function()
				return stat(rescuer, "lost_pets_found") == 1
			end)).truthy()
			t.expect(counts(rescuer, ids)).deepEqual({ 1, 1 })
			t.expect(counts(citizen, ids)).deepEqual({ 0, 0 })
			CalloutService.endAll()
			DataService.release(rescuer)
			DataService.release(citizen)
		end)

		t.test("pets_saved counts a bonked raccoon holding a pet and each pet freed from the stash, not an empty raccoon or a stash bonk short of free", function()
			CalloutService.endAll()
			local emptyBonker = simulated("FlowEmptyBonker")
			local bonker = simulated("FlowRaccoonBonker")
			local patrol = simulated("FlowStashPatrol")
			RoleService.switch(patrol, "patrol", true)
			local stash: BasePart? = nil
			for _, part in CollectionService:GetTagged("RaccoonStash") do
				if part:IsA("BasePart") then
					stash = part
				end
			end
			t.expect(stash ~= nil).truthy()
			local stashAt = (stash :: BasePart).Position
			local function raccoons(): { any }
				return CityEventService.info().Modules[RACCOON].Raccoons
			end
			local function bonkRaccoon(by: Types.Actor, raccoon: any): boolean
				for _, target in ShowcaseService.bonkTargets(by, vector(raccoon.At), 0.01) do
					if target.Kind == "raccoon" and target.Key == tostring(raccoon.Id) then
						target.hit(by)
						return true
					end
				end
				return false
			end
			local emptyDone, holderDone, stashDone = false, false, false
			-- Each raid sends one raccoon per plot it may take from, and the residents lock their gates on their own: a raid may be too small for every case.
			for _ = 1, 3 do
				CityEventService.endCurrent()
				local started, why = CityEventService.force(RACCOON, 0)
				if not started then
					error("no raccoon raid: " .. tostring(why), 0)
				end
				t.expect(waitFor(10, function()
					local run = CityEventService.current() :: any
					if not run or run.Phase ~= "running" then
						return false
					end
					for _, raccoon in raccoons() do
						if not raccoon.Route then
							return false
						end
					end
					return true
				end)).truthy()
				if not emptyDone then
					local spawned = waitFor(10, function()
						for _, raccoon in raccoons() do
							if raccoon.At and not raccoon.Taken then
								return true
							end
						end
						return false
					end)
					local listed = if spawned then raccoons() else {}
					for _, raccoon in listed do
						if raccoon.At and not raccoon.Taken then
							t.expect(bonkRaccoon(emptyBonker, raccoon)).truthy()
							t.expect(stat(emptyBonker, "pets_saved")).equal(0)
							emptyDone = true
							break
						end
					end
				end
				local ok, result = AdminService.run("eventAction", { Event = RACCOON, Action = "grab" })
				assert(ok, tostring(result))
				local holding: { any } = {}
				for _, raccoon in raccoons() do
					if raccoon.Taken and raccoon.At then
						table.insert(holding, raccoon)
					end
				end
				if not holderDone and #holding > 0 then
					t.expect(stat(bonker, "pets_saved")).equal(0)
					t.expect(bonkRaccoon(bonker, table.remove(holding, 1))).truthy()
					t.expect(stat(bonker, "pets_saved")).equal(1)
					holderDone = true
				end
				if not stashDone and #holding > 0 then
					ok, result = AdminService.run("eventAction", { Event = RACCOON, Action = "escape" })
					assert(ok, tostring(result))
					local held = 0
					for _ in CityEventService.info().Modules[RACCOON].Holds do
						held += 1
					end
					t.expect(held >= #holding).truthy()
					place(patrol, stashAt)
					for bonk = 1, Showcase.Rules.RaccoonBonksToFreeStash do
						t.expect(stat(patrol, "pets_saved")).equal(0)
						t.expect(hitFirst(patrol, stashAt, "raccoon_stash")).truthy()
						if bonk < Showcase.Rules.RaccoonBonksToFreeStash then
							t.expect(stat(patrol, "pets_saved")).equal(0)
						end
					end
					t.expect(stat(patrol, "pets_saved")).equal(held)
					stashDone = true
				end
				CityEventService.endCurrent()
				if emptyDone and holderDone and stashDone then
					break
				end
			end
			t.expect({ emptyDone, holderDone, stashDone }).deepEqual({ true, true, true })
			t.expect(stat(bonker, "pets_saved")).equal(1)
			DataService.release(emptyBonker)
			DataService.release(bonker)
			DataService.release(patrol)
		end)
	end)
end

--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Formulas = require(Shared.Formulas)
local Runner = require(Shared.Tests.Runner)
local Types = require(Shared.Types)
local Balance = require(Shared.Config.Balance) :: any
local Sprint = require(Shared.Config.Sprint) :: any
local GuardianBuild = require(Shared.Config.GuardianBuild) :: any
local Services = script.Parent.Parent.Services
local ActorService = require(Services.ActorService)
local ClockService = require(Services.ClockService)
local DataService = require(Services.DataService)
local EggService = require(Services.EggService)
local GuardianService = require(Services.GuardianService)
local SprintService = require(Services.SprintService)
local StateService = require(Services.StateService)

local DISTRICT = "green"
local RADIUS = 50
local CENTER = Vector3.new(0, 900, 40000)
local DT = 1 / Balance.GuardianTickHz
local CARRY_PATH = { "Session", "Carry" }

local function carrier(offset: Vector3): Types.Actor
	return ActorService.addSimulated("GuardianFake", { Data = DataService.template() }, CENTER + offset)
end

local function carry(actor: Types.Actor)
	StateService.set(actor, CARRY_PATH, { "green_egg" })
end

local function fresh(): any
	return GuardianService.testGuardian(DISTRICT, CENTER, RADIUS)
end

return function(t: Runner.Context)
	t.describe("Guardian rules", function()
		t.test("without an egg nothing chases, a carrier inside is chased", function()
			local g = fresh()
			local actor = carrier(Vector3.new(20, 0, 0))
			GuardianService.testStep(g, { actor }, DT)
			t.expect(g.State).equal("alert")
			t.expect(g.Target).equal(nil)
			carry(actor)
			GuardianService.testStep(g, { actor }, DT)
			t.expect(g.State).equal("chase")
			t.expect(g.Target).equal(actor.UserId)
			ActorService.remove(actor)
		end)

		t.test("an egg of another district is not chased", function()
			local g = fresh()
			local actor = carrier(Vector3.new(20, 0, 0))
			StateService.set(actor, CARRY_PATH, { "boardwalk_egg" })
			GuardianService.testStep(g, { actor }, DT)
			t.expect(g.State).equal("alert")
			ActorService.remove(actor)
		end)

		t.test("a touch bonks: the egg leaves the hands, the carrier is stunned, then immune for its time", function()
			local g = fresh()
			local actor = carrier(Vector3.new(Balance.GuardianTouchStuds - 1, 0, 0))
			carry(actor)
			GuardianService.testStep(g, { actor }, DT)
			t.expect(g.State).equal("chase")
			GuardianService.testStep(g, { actor }, DT)
			t.expect(g.State).equal("celebrate")
			t.expect(#EggService.carried(actor)).equal(0)
			t.expect(SprintService.isStunned(actor)).equal(true)
			t.expect(SprintService.walkSpeed(actor)).equal(0)
			t.expect(GuardianService.isImmune(actor)).equal(true)
			local immuneUntil = StateService.get(actor, { "Session", "ImmuneUntil" })
			t.expect(immuneUntil - ClockService.now()).near(Balance.GuardianBonkImmunitySeconds, 0.1)
			local stunUntil = StateService.get(actor, { "Session", "StunnedUntil" })
			t.expect(stunUntil - ClockService.now()).near(Balance.GuardianBonkStunSeconds, 0.1)

			g.State = "idle"
			g.RestUntil = 0
			carry(actor)
			GuardianService.testStep(g, { actor }, DT)
			t.expect(g.State).equal("alert")
			ClockService.advance(Balance.GuardianBonkImmunitySeconds + 0.1)
			t.expect(GuardianService.isImmune(actor)).equal(false)
			t.expect(SprintService.isStunned(actor)).equal(false)
			GuardianService.testStep(g, { actor }, DT)
			t.expect(g.State).equal("chase")
			EggService.dropCarried(actor)
			ActorService.remove(actor)
		end)

		t.test("her reach counts: a carrier at her beak is bonked, one as far behind her is not", function()
			local reach = GuardianBuild.Guardians[GuardianBuild.ByDistrict[DISTRICT]].ReachStuds
			local far = reach + Balance.GuardianTouchStuds - 1
			local g = fresh()
			g.Facing = 0
			g.State = "chase"
			g.ChaseStart = os.clock()
			g.NextLunge = math.huge
			local ahead = carrier(Vector3.new(0, 0, -far))
			carry(ahead)
			g.Target = ahead.UserId
			t.expect(GuardianService.testTouches(g, ahead)).equal(true)
			ActorService.setSimulatedPosition(ahead, CENTER + Vector3.new(0, 0, far))
			t.expect(GuardianService.testTouches(g, ahead)).equal(false)
			EggService.dropCarried(ahead)
			ActorService.remove(ahead)
		end)

		t.test("the leash ends a chase and the guardian rests before the next one", function()
			local g = fresh()
			local actor = carrier(Vector3.new(30, 0, 0))
			carry(actor)
			GuardianService.testStep(g, { actor }, DT)
			t.expect(g.State).equal("chase")
			ActorService.setSimulatedPosition(actor, CENTER + Vector3.new(RADIUS + Balance.GuardianLeashStuds - 1, 0, 0))
			GuardianService.testStep(g, { actor }, DT)
			t.expect(g.State).equal("chase")
			ActorService.setSimulatedPosition(actor, CENTER + Vector3.new(RADIUS + Balance.GuardianLeashStuds + 1, 0, 0))
			GuardianService.testStep(g, { actor }, DT)
			t.expect(g.State).equal("return")
			t.expect(g.Target).equal(nil)
			t.expect(g.RestUntil - os.clock()).near(Balance.GuardianChaseRestSeconds, 0.1)
			ActorService.setSimulatedPosition(actor, CENTER + Vector3.new(30, 0, 0))
			GuardianService.testStep(g, { actor }, DT)
			t.expect(g.State == "chase").equal(false)
			g.RestUntil = 0
			GuardianService.testStep(g, { actor }, DT)
			t.expect(g.State).equal("chase")
			EggService.dropCarried(actor)
			ActorService.remove(actor)
		end)

		t.test("a chase ends after its time", function()
			local g = fresh()
			local actor = carrier(Vector3.new(40, 0, 0))
			carry(actor)
			GuardianService.testStep(g, { actor }, DT)
			t.expect(g.State).equal("chase")
			g.ChaseStart = os.clock() - Balance.GuardianChaseSeconds + 1
			GuardianService.testStep(g, { actor }, DT)
			t.expect(g.State).equal("chase")
			g.ChaseStart = os.clock() - Balance.GuardianChaseSeconds - 0.1
			GuardianService.testStep(g, { actor }, DT)
			t.expect(g.State).equal("return")
			EggService.dropCarried(actor)
			ActorService.remove(actor)
		end)

		t.test("a guardian runs at its district speed", function()
			local g = fresh()
			local actor = carrier(Vector3.new(40, 0, 0))
			carry(actor)
			GuardianService.testStep(g, { actor }, DT)
			local before = g.Position
			GuardianService.testStep(g, { actor }, 1)
			t.expect((g.Position - before).Magnitude).near(g.Speed, 0.01)
			EggService.dropCarried(actor)
			ActorService.remove(actor)
		end)
	end)

	t.describe("Sprint XP", function()
		t.test("a getaway gives seconds of the treadmill rate", function()
			local actor = carrier(Vector3.zero)
			local data = actor.Data :: Types.PlayerData
			local xp = SprintService.getaway(actor)
			t.expect(xp).near(Balance.GetawayXpSeconds * Sprint.Treadmills[1].XpPerSecond)
			t.expect(data.Sprint.Xp).near(xp)
			data.Sprint.Xp = 0
			data.Sprint.Treadmill = 3
			t.expect(SprintService.getaway(actor)).near(Balance.GetawayXpSeconds * Sprint.Treadmills[3].XpPerSecond)
			ActorService.remove(actor)
		end)

		t.test("the Getaway signal from EggService adds the XP", function()
			local actor = carrier(Vector3.zero)
			EggService.Getaway:Fire(actor, DISTRICT)
			task.wait()
			t.expect((actor.Data :: Types.PlayerData).Sprint.Xp).near(Formulas.getawayXp(1))
			ActorService.remove(actor)
		end)

		t.test("XP over the next level carries over and raises walk speed", function()
			local actor = carrier(Vector3.zero)
			local data = actor.Data :: Types.PlayerData
			local extra = 7
			local level = SprintService.addXp(actor, Formulas.sprintXpToNext(0) + Formulas.sprintXpToNext(1) + extra)
			t.expect(level).equal(2)
			t.expect(data.Sprint.Level).equal(2)
			t.expect(data.Sprint.Xp).near(extra)
			t.expect(SprintService.walkSpeed(actor)).near(Formulas.walkSpeed(2))
			ActorService.remove(actor)
		end)

		t.test("Sprint stops at its max level", function()
			local actor = carrier(Vector3.zero)
			local data = actor.Data :: Types.PlayerData
			data.Sprint.Level = Sprint.MaxLevel - 1
			t.expect(SprintService.addXp(actor, Formulas.sprintXpToNext(Sprint.MaxLevel - 1) * 10)).equal(Sprint.MaxLevel)
			t.expect(data.Sprint.Xp).equal(0)
			t.expect(SprintService.addXp(actor, 100)).equal(Sprint.MaxLevel)
			t.expect(data.Sprint.Xp).equal(0)
			ActorService.remove(actor)
		end)
	end)
end

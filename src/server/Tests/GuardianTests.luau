--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Formulas = require(Shared.Formulas)
local Runner = require(Shared.Tests.Runner)
local Types = require(Shared.Types)
local Balance = require(Shared.Config.Balance) :: any
local Sprint = require(Shared.Config.Sprint) :: any
local GuardianBuild = require(Shared.Config.GuardianBuild) :: any
local Audio = require(Shared.Config.Audio) :: any
local Districts = require(Shared.Config.Districts) :: any
local Eggs = require(Shared.Config.Eggs) :: any
local GuardianSpecs = require(Shared.GuardianSpecs)
local RunService = game:GetService("RunService")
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
-- The lunge test's runner is a little slower than the guardian, and turns this long after the windup shows.
local RUNNER_SPEED_SHARE = 0.85
local REACTION_SECONDS = 0.25
local LUNGE_START_MARGIN_STUDS = 1.5

local function eggOf(district: string): string
	for id, row in Eggs.ById do
		if row.District == district then
			return id
		end
	end
	error("no egg for " .. district)
end

-- Runs one lunge in real time, since the windup and lunge are timed by the clock. Returns whether the runner was bonked and how long the windup lasted.
local function runLunge(district: string, sidestep: boolean): (boolean, number)
	local g = GuardianService.testGuardian(district, CENTER, RADIUS * 2)
	local spec = GuardianSpecs.resolve(GuardianBuild, g.Kind) :: any
	local start = spec.ReachStuds + Balance.GuardianTouchStuds + LUNGE_START_MARGIN_STUDS
	local actor = ActorService.addSimulated("GuardianLunge", { Data = DataService.template() }, CENTER + Vector3.new(0, 0, -start))
	StateService.set(actor, CARRY_PATH, { eggOf(district) })
	g.Facing = 0
	g.State = "chase"
	g.Target = actor.UserId
	g.ChaseStart = os.clock()
	g.NextLunge = os.clock()
	local speed = g.Speed * RUNNER_SPEED_SHARE
	local position = CENTER + Vector3.new(0, 0, -start)
	local windupAt, lungeAt = nil, nil
	local bonked = false
	local last = os.clock()
	while true do
		local now = os.clock()
		local dt = now - last
		last = now
		local turned = sidestep and windupAt ~= nil and now - windupAt >= REACTION_SECONDS
		position += (if turned then Vector3.xAxis else -Vector3.zAxis) * speed * dt
		ActorService.setSimulatedPosition(actor, position)
		GuardianService.testStep(g, { actor }, dt)
		if g.State == "windup" and not windupAt then
			windupAt = os.clock()
		elseif g.State == "lunge" and not lungeAt then
			lungeAt = os.clock()
		elseif g.State == "celebrate" then
			bonked = true
			break
		elseif g.State == "chase" and lungeAt then
			break
		end
		if now - g.ChaseStart > 3 then
			break
		end
		RunService.Heartbeat:Wait()
	end
	EggService.dropCarried(actor)
	ActorService.remove(actor)
	return bonked, if windupAt and lungeAt then lungeAt - windupAt else 0
end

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
			local reach = (GuardianSpecs.resolve(GuardianBuild, GuardianBuild.ByDistrict[DISTRICT]) :: any).ReachStuds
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

	t.describe("Guardian specs", function()
		t.test("every district and escort resolves to a spec with a known call and a reach", function()
			for _, kind in GuardianSpecs.kinds(GuardianBuild) do
				local spec = GuardianSpecs.resolve(GuardianBuild, kind) :: any
				t.expect(spec ~= nil).equal(true)
				t.expect(Audio.Tracks[spec.Call] ~= nil).equal(true)
				t.expect(Audio.Tracks[spec.Lunge] ~= nil).equal(true)
				t.expect(spec.ReachStuds > 0).equal(true)
			end
			for district in Districts.ById do
				t.expect(GuardianBuild.ByDistrict[district] ~= nil).equal(true)
			end
		end)

		t.test("the first post holds the district's guardian and an escort fills the others", function()
			for district, kind in GuardianBuild.ByDistrict do
				t.expect(GuardianSpecs.kindFor(GuardianBuild, district, 1)).equal(kind)
				local escort = GuardianBuild.Escorts[district]
				t.expect(GuardianSpecs.kindFor(GuardianBuild, district, 2)).equal(escort or kind)
			end
		end)

		t.test("a variant is its base scaled, raised, and grown around a grown joint's pivot", function()
			for kind, row in GuardianBuild.Guardians do
				if row.Base then
					local base = GuardianSpecs.resolve(GuardianBuild, row.Base) :: any
					local spec = GuardianSpecs.resolve(GuardianBuild, kind) :: any
					local raise = row.RaiseStuds or 0
					local grows = row.JointScales or {}
					local function plainY(name: string): number
						return base.Joints[name].Pivot[2] * row.Scale + raise
					end
					local function grownAncestor(name: string?): string?
						while name do
							if grows[name] then
								return name
							end
							name = base.Joints[name].Parent
						end
						return nil
					end
					t.expect(#spec.Pieces).equal(#base.Pieces + #(row.AddPieces or {}))
					for offset, piece in row.AddPieces or {} do
						t.expect(spec.Pieces[#base.Pieces + offset]).equal(piece)
					end
					for name, joint in base.Joints do
						local expected = plainY(name)
						local ancestor = grownAncestor(joint.Parent)
						if ancestor then
							local pivotY = plainY(ancestor)
							expected = pivotY + (expected - pivotY) * grows[ancestor]
						end
						t.expect(spec.Joints[name].Pivot[2]).near(expected, 1e-6)
					end
					for index, piece in base.Pieces do
						local ancestor = grownAncestor(piece.Joint)
						local grow = if ancestor then grows[ancestor] else 1
						t.expect(spec.Pieces[index].Size[1]).near(piece.Size[1] * row.Scale * grow, 1e-6)
					end
					t.expect(spec.Motion.Idle.BobStuds).near(base.Motion.Idle.BobStuds * row.Scale, 1e-6)
					t.expect(spec.Name).equal(row.Name)
					t.expect(spec.JointScales).equal(nil)
				end
			end
		end)

		t.test("a guardian with no base that sets a raise is its own row lifted", function()
			for kind, row in GuardianBuild.Guardians do
				if not row.Base and row.RaiseStuds then
					local spec = GuardianSpecs.resolve(GuardianBuild, kind) :: any
					for name, joint in row.Joints do
						t.expect(spec.Joints[name].Pivot[2]).near(joint.Pivot[2] + row.RaiseStuds, 1e-6)
					end
					for index, piece in row.Pieces do
						local at = piece.At or piece.From
						local got = spec.Pieces[index].At or spec.Pieces[index].From
						t.expect(got[2]).near(at[2] + row.RaiseStuds, 1e-6)
						t.expect(spec.Pieces[index].Size[1]).near(piece.Size[1], 1e-6)
					end
					t.expect(spec.RaiseStuds).equal(nil)
					t.expect(spec.Colors.Body).equal(row.Colors.Body)
				end
			end
		end)
	end)

	t.describe("Guardian lunge", function()
		t.test("from the lunge order up, the windup holds for its time, a straight run is bonked and a sidestep dodges", function()
			for district, row in Districts.ById do
				if row.Order >= Balance.GuardianLungeFromDistrictOrder then
					local straight, windup = runLunge(district, false)
					t.expect(windup).near(Balance.GuardianLungeWindupSeconds, 0.1)
					t.expect(straight).equal(true)
					local dodged = runLunge(district, true)
					t.expect(dodged).equal(false)
				end
			end
		end)

		t.test("below the lunge order a guardian never winds up", function()
			local g = fresh()
			t.expect(g.Lunges).equal(false)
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

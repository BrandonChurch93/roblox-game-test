--!strict
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Services = script.Parent.Parent:WaitForChild("Services")
local Runner = require(Shared.Tests.Runner)
local Types = require(Shared.Types)
local Formulas = require(Shared.Formulas)
local Net = require(Shared.Net)
local Budgets = require(Shared.Config.Budgets) :: any
local Callouts = require(Shared.Config.Callouts) :: any
local Districts = require(Shared.Config.Districts) :: any
local Game = require(Shared.Config.Game) :: any
local Pets = require(Shared.Config.Pets) :: any
local PersonBuild = require(Shared.Config.PersonBuild) :: any
local Vfx = require(Shared.Config.Vfx) :: any
local World = require(Shared.Config.World) :: any
local CalloutService = require(Services.CalloutService)
local DataService = require(Services.DataService)
local RoleService = require(Services.RoleService)
local ShowcaseService = require(Services.ShowcaseService)

local FAKE_USER_ID = -930000
local nextFake = FAKE_USER_ID
local KINDS = Callouts.Kinds
local FIRE = KINDS.fire

local function fakeActor(at: Vector3?): Types.Actor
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
	}
	return actor :: any
end

local function runtimeCalls(): Instance?
	local runtime = workspace:FindFirstChild(World.Runtime.Root)
	return runtime and runtime:FindFirstChild("Calls")
end

local function firePoint(): (string?, Vector3?)
	for _, part in CollectionService:GetTagged("FirePoint") do
		local id = part:GetAttribute("Id")
		if part:IsA("BasePart") and type(id) == "string" then
			return id, part.Position
		end
	end
	return nil, nil
end

return function(t: Runner.Context)
	t.describe("Call pay", function()
		t.test("a call at par with no streak pays the base, times the multiplier", function()
			for _, kind in Callouts.Order do
				local base = Formulas.callBase(kind, 1)
				t.expect(base > 0).truthy()
				t.expect(Formulas.callSpeedBonus(kind, KINDS[kind].ParSeconds)).equal(0)
				t.expect(Formulas.callPay(kind, 1, 0, 0, 2)).equal(base * 2)
			end
		end)

		t.test("the speed bonus is full at zero seconds and never negative past par", function()
			t.expect(Formulas.callSpeedBonus("fire", 0)).equal(Callouts.SpeedBonusMax)
			t.expect(Formulas.callSpeedBonus("fire", FIRE.ParSeconds * 3)).equal(0)
			local half = Formulas.callSpeedBonus("fire", FIRE.ParSeconds / 2)
			t.expect(math.abs(half - Callouts.SpeedBonusMax / 2) < 1e-9).truthy()
		end)

		t.test("the streak bonus grows by its step and stops at its cap", function()
			t.expect(Formulas.callStreakBonus(0)).equal(0)
			t.expect(math.abs(Formulas.callStreakBonus(1) - Callouts.StreakBonusEach) < 1e-9).truthy()
			t.expect(Formulas.callStreakBonus(10000)).equal(Callouts.StreakBonusMax)
		end)

		t.test("a helper earns the helper share of the base", function()
			local base = Formulas.callBase("sneak", 2)
			t.expect(math.abs(Formulas.callHelperPay("sneak", 2, 1) - base * Callouts.HelperPayShare) < 1e-9).truthy()
		end)

		t.test("the ambient gap grows from solo to a full server, and on duty is its own range", function()
			local solo = Formulas.calloutGapRange(1, false)
			local full = Formulas.calloutGapRange(Game.MaxPlayers, false)
			t.expect(solo[1]).equal(Callouts.AmbientGapSoloSeconds[1])
			t.expect(full[2]).equal(Callouts.AmbientGapFullSeconds[2])
			local duty = Formulas.calloutGapRange(1, true)
			t.expect(duty[1]).equal(Callouts.OnDutyGapSeconds[1])
			t.expect(duty[2]).equal(Callouts.OnDutyGapSeconds[2])
		end)
	end)

	t.describe("CalloutService fire", function()
		t.test("the hose is refused with its reason when no fire runs and for another role", function()
			CalloutService.endAll()
			local actor = fakeActor()
			local ok, reason = CalloutService.spray(actor, true)
			t.expect(ok).equal(false)
			t.expect(reason).equal(Net.Reason.NotAllowed)
			RoleService.switch(actor, FIRE.Role, true)
			ok, reason = CalloutService.spray(actor, true)
			t.expect(ok).equal(false)
			t.expect(reason).equal(Net.Reason.TooFar)
		end)

		t.test("a forced fire at a point publishes its flames, and ending it leaves nothing behind", function()
			CalloutService.endAll()
			local id = firePoint()
			t.expect(id).truthy()
			local ok, why = CalloutService.startCall("fire", { Kind = "fire", PointId = id } :: any)
			t.expect(ok).equal(true)
			t.expect(why).equal(nil)
			local row = CalloutService.calls().Calls.fire
			t.expect(row).truthy()
			local count = 0
			for _, heat in row.Heat do
				count += 1
				t.expect(heat).equal(1)
			end
			t.expect(count >= FIRE.Flames[1] and count <= FIRE.Flames[2]).truthy()
			local again = CalloutService.startCall("fire", { Kind = "fire", PointId = id } :: any)
			t.expect(again).equal(false)
			CalloutService.endAll()
			t.expect(CalloutService.running("fire")).equal(false)
			local folder = runtimeCalls()
			t.expect(folder == nil or #folder:GetChildren() == 0).truthy()
		end)

		t.test("a Firefighter in range may spray, and stopping is always allowed", function()
			CalloutService.endAll()
			local id, at = firePoint()
			CalloutService.startCall("fire", { Kind = "fire", PointId = id } :: any)
			local actor = fakeActor(at)
			RoleService.switch(actor, FIRE.Role, true)
			local ok, reason = CalloutService.spray(actor, true)
			t.expect(ok).equal(true)
			t.expect(reason).equal(Net.Reason.Ok)
			t.expect((CalloutService.spray(actor, false))).equal(true)
			CalloutService.endAll()
		end)

		t.test("every fire prop is in the library, stands on its pivot, and a full fire set fits the budget", function()
			local assets = ReplicatedStorage:FindFirstChild("Assets")
			local props = assets and assets:FindFirstChild(World.FireProps.Folder)
			local vfx = assets and assets:FindFirstChild(Vfx.Folder)
			local flame = vfx and vfx:FindFirstChild("CallFlame")
			t.expect(props).truthy()
			t.expect(flame).truthy()
			local flameParts = 0
			for _, child in (flame :: Instance):GetDescendants() do
				if child:IsA("BasePart") then
					flameParts += 1
				end
			end
			t.expect(flameParts).equal(#Vfx.CallFire.FlameLayers * #Vfx.CallFire.FlameBlobs)
			-- Each flame's view, the view's anchor and splash point, and the server's root for each flame.
			local setWithoutProp = FIRE.Flames[2] * (flameParts + 1) + 2
			for _, name in FIRE.Props do
				local model = (props :: Instance):FindFirstChild(name)
				t.expect(model and model:IsA("Model")).truthy()
				local parts = 0
				for _, child in (model :: Model):GetDescendants() do
					if child:IsA("BasePart") then
						parts += 1
					end
				end
				local box, size = (model :: Model):GetBoundingBox()
				t.expect(math.abs((model :: Model):GetPivot().Position.Y) < 1e-3).truthy()
				t.expect(math.abs(box.Position.Y - size.Y / 2) < 0.05).truthy()
				t.expect((model :: Model):FindFirstChild("FlameSeat", true)).truthy()
				t.expect(setWithoutProp + parts <= Budgets.Calls.FireSetPartsMax).truthy()
			end
		end)

		t.test("a forced fire with a prop seats its first flame on the prop", function()
			CalloutService.endAll()
			local id = firePoint()
			CalloutService.startCall("fire", { Kind = "fire", PointId = id } :: any)
			local folder = runtimeCalls()
			local model = folder and folder:FindFirstChild("Fire")
			local prop = model and model:FindFirstChild("Prop")
			t.expect(prop).truthy()
			local seat = prop and prop:FindFirstChild("FlameSeat", true) :: Attachment?
			local first: BasePart? = nil
			for _, child in (model :: Instance):GetChildren() do
				if child:IsA("BasePart") and child:GetAttribute("Index") == 1 then
					first = child
				end
			end
			t.expect(seat and first and (seat.WorldPosition - (first :: BasePart).Position).Magnitude < 1e-3).truthy()
			CalloutService.endAll()
		end)

		t.test("every fire pick names a resident's plot or a fire point", function()
			for _ = 1, 50 do
				local target = CalloutService.pickTarget("fire")
				if target then
					t.expect(target.Plot ~= nil or target.PointId ~= nil).truthy()
				end
			end
		end)
	end)

	t.describe("CalloutService lost pet", function()
		t.test("over 100 picks the pet is inside its circle, on a good spot, with a main island look", function()
			local LOST = KINDS.lost_pet
			local mainDistricts: { [string]: boolean } = {}
			for order = 1, LOST.LookMaxDistrictOrder do
				mainDistricts[Pets.ByDistrict[Districts.Order[order]][1]] = true
			end
			local started = 0
			for _ = 1, 100 do
				CalloutService.endAll()
				local target = CalloutService.pickTarget("lost_pet")
				if target and target.Spot then
					local spot = target.Spot :: any
					t.expect((CalloutService.startCall("lost_pet", target))).equal(true)
					local row = CalloutService.calls().Calls.lost_pet
					t.expect(row).truthy()
					local circle = row.Circle
					local offset = Vector2.new(spot.Position.X - circle[1], spot.Position.Z - circle[2]).Magnitude
					t.expect(offset <= circle[3]).truthy()
					t.expect(offset <= LOST.SearchOffsetStuds + 1e-6).truthy()
					t.expect(table.find(Callouts.MainIslandZones, spot.Zone) ~= nil).truthy()
					t.expect(Vector2.new(spot.Position.X - row.Gate[1], spot.Position.Z - row.Gate[3]).Magnitude >= LOST.MinStudsFromHome).truthy()
					t.expect(mainDistricts[row.Look]).equal(true)
					t.expect(row.Spot).equal(nil)
					started += 1
				end
			end
			CalloutService.endAll()
			t.expect(started >= 100).truthy()
		end)
	end)

	t.describe("The Sneak", function()
		t.test("the Sneak's look is in the person library, carries no props and fits its budget with its root", function()
			local assets = ReplicatedStorage:FindFirstChild("Assets")
			local people = assets and assets:FindFirstChild(PersonBuild.Folder)
			local model = people and people:FindFirstChild(PersonBuild.SneakLook)
			t.expect(model and model:IsA("Model")).truthy()
			local parts = 0
			for _, child in (model :: Model):GetDescendants() do
				if child:IsA("BasePart") then
					parts += 1
					t.expect(child:GetAttribute("Prop")).equal(nil)
				end
			end
			-- The template's own root is dropped on the client and the server's root takes its place.
			t.expect(parts <= Budgets.Calls.SneakPartsMax).truthy()
			t.expect((model :: Model):GetAttribute("Parts")).equal(parts - 1)
		end)

		t.test("a caught Sneak counts sneaks_caught and pets_saved once; calls_done only for its role", function()
			local function sneakTarget(): any
				for _, target in ShowcaseService.bonkTargets(fakeActor(), Vector3.zero, math.huge) do
					if target.Kind == "sneak" then
						return target
					end
				end
				return nil
			end
			local function stats(actor: Types.Actor): { number }
				local counts = (actor.Data :: any).Stats
				return { counts.sneaks_caught or 0, counts.pets_saved or 0, counts.calls_done or 0 }
			end
			for _, role in { "citizen", KINDS.sneak.Role } do
				CalloutService.endAll()
				local started, why = CalloutService.startCall("sneak")
				if not started then
					error("no Sneak call: " .. tostring(why), 0)
				end
				local target = sneakTarget()
				t.expect(target ~= nil).truthy()
				local bonker = fakeActor(target.Position)
				;(bonker.Data :: any).Role = role
				t.expect(stats(bonker)).deepEqual({ 0, 0, 0 })
				local swung, result = ShowcaseService.bonk(bonker)
				t.expect({ swung, result.Hit }).deepEqual({ true, "sneak" })
				local holder = role == KINDS.sneak.Role
				t.expect(stats(bonker)).deepEqual({ 1, 1, if holder then 1 else 0 })
				t.expect(sneakTarget()).equal(nil)
				t.expect(stats(bonker)).deepEqual({ 1, 1, if holder then 1 else 0 })
			end
			CalloutService.endAll()
		end)

		t.test("the Time Out bench has a seat point for every bench seat", function()
			local bench = CollectionService:GetTagged("TimeOutBench")[1]
			t.expect(bench).truthy()
			for seat = 1, KINDS.sneak.BenchSeats do
				local point = (bench :: Instance):FindFirstChild(`Seat{seat}`, true)
				t.expect(point and point:IsA("Attachment")).truthy()
			end
		end)
	end)
end

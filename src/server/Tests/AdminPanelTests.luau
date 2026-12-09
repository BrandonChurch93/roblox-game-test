--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Services = script.Parent.Parent:WaitForChild("Services")
local Net = require(Shared.Net)
local Runner = require(Shared.Tests.Runner)
local Types = require(Shared.Types)
local Admin = require(Shared.Config.Admin) :: any
local Monetization = require(Shared.Config.Monetization) :: any
local AdminService = require(Services.AdminService)
local ClockService = require(Services.ClockService)
local DataService = require(Services.DataService)
local EconomyService = require(Services.EconomyService)
local StateService = require(Services.StateService)

local FAKE_USER_ID = -960000
local nextFake = FAKE_USER_ID
local PARTY = "party_cash"

local function fakeActor(): Types.Actor
	nextFake -= 1
	local actor: Types.Actor = {
		UserId = nextFake,
		Name = "AdminFake" .. math.abs(nextFake),
		Player = nil,
		Simulated = true,
		Data = DataService.template(),
		Profile = nil,
		getPosition = function()
			return nil
		end,
	}
	return actor
end

local function product(id: string): any
	for _, row in Monetization.Products do
		if row.Id == id then
			return row
		end
	end
	return nil
end

return function(t: Runner.Context)
	t.describe("Admin panel", function()
		t.test("a player who is not an admin is refused and nothing changes", function()
			local actor = fakeActor()
			local before = (actor.Data :: Types.PlayerData).Cash
			local ok, reason = AdminService.handle({ UserId = actor.UserId, Name = actor.Name }, "panel_give_cash", { Amount = 1 }, false, actor)
			t.expect(ok).falsy()
			t.expect(reason).equal(Net.Reason.NotAllowed)
			t.expect((actor.Data :: Types.PlayerData).Cash).equal(before)
		end)

		t.test("an admin runs a panel action, and a command the panel does not offer is refused", function()
			local actor = fakeActor()
			local caller = { UserId = actor.UserId, Name = actor.Name }
			local before = (actor.Data :: Types.PlayerData).Cash
			local ok = AdminService.handle(caller, "panel_give_cash", { Amount = 1 }, true, actor)
			t.expect(ok).truthy()
			t.expect((actor.Data :: Types.PlayerData).Cash).equal(before + 1)
			local refused, reason = AdminService.handle(caller, "dataLoadFailure", {}, true, actor)
			t.expect(refused).falsy()
			t.expect(reason).equal(Net.Reason.NotFound)
		end)

		t.test("every action in Config/Admin that the server runs is registered", function()
			for _, group in Admin.Groups do
				for _, action in group.Actions do
					if not action.Client then
						local ok, result = AdminService.run("panel_" .. action.Id, { Id = "not_a_choice" }, nil)
						t.expect(ok == true or not string.find(tostring(result), "no command named", 1, true)).truthy()
					end
				end
			end
		end)

		t.test("sprint levels add exactly the levels asked for", function()
			local actor = fakeActor()
			local start = (actor.Data :: Types.PlayerData).Sprint.Level
			local ok = AdminService.run("panel_give_sprint", { Amount = 2 }, actor)
			t.expect(ok).truthy()
			t.expect((actor.Data :: Types.PlayerData).Sprint.Level).equal(start + 2)
		end)

		t.test("setting the clock lands on the hour asked for", function()
			local from = ClockService.clockTime()
			local target = (math.floor(from) + 3) % 24
			ClockService.setClockTime(target)
			-- near is relative, so a target of hour 0 fails on any float drift. Compare hours around the dial.
			local off = math.abs((ClockService.clockTime() - target + 12) % 24 - 12)
			t.expect(off < 0.05).truthy()
		end)

		t.test("a server cash boost multiplies income for everyone while it runs", function()
			local actor = fakeActor()
			local running = StateService.getWorld({ "Boosts", PARTY }) == true
			local before = EconomyService.multiplier(actor)
			EconomyService.startServerBoost(PARTY, 1)
			t.expect(StateService.getWorld({ "Boosts", PARTY })).equal(true)
			if not running then
				t.expect(EconomyService.multiplier(actor)).near(before * product(PARTY).Payload.Multiplier)
				-- The suites after this one price things with the multiplier, so the boost must not outlive the test.
				StateService.setWorld({ "Boosts", PARTY }, nil)
				StateService.setWorld({ "BoostEnds", PARTY }, nil)
			end
		end)
	end)
end

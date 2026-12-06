--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Runner = require(Shared.Tests.Runner)
local Types = require(Shared.Types)
local Events = require(Shared.Config.Events) :: any
local Season = require(Shared.Config.Season) :: any
local Settings = require(Shared.Config.Settings) :: any
local Services = script.Parent.Parent.Services
local AnalyticsHub = require(Services.AnalyticsHub)
local ClockService = require(Services.ClockService)
local DataService = require(Services.DataService)
local EconomyService = require(Services.EconomyService)
local SettingsService = require(Services.SettingsService)
local StateService = require(Services.StateService)
local ZoneService = require(Services.ZoneService)

local FAKE_USER_ID = -900000
local nextFake = FAKE_USER_ID

local function fakeActor(): Types.Actor
	nextFake -= 1
	local position = Vector3.new(0, 10, 0)
	return {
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
end

return function(t: Runner.Context)
	t.describe("StateService", function()
		t.test("set and get by list path and by dotted path", function()
			local actor = fakeActor()
			StateService.set(actor, { "Home", "Tier" }, 3)
			t.expect(StateService.get(actor, "Home.Tier")).equal(3)
			StateService.set(actor, "Sprint.Level", 5)
			t.expect((actor.Data :: any).Sprint.Level).equal(5)
			t.expect(StateService.get(actor, { "Nothing", "Here" })).equal(nil)
		end)

		t.test("a list index is a number in a list path", function()
			local actor = fakeActor()
			StateService.set(actor, { "Incubators", 1 }, { EggId = "green_egg", Paid = false, StartedAt = 1, Duration = 8 })
			t.expect((actor.Data :: any).Incubators[1].EggId).equal("green_egg")
			t.expect(StateService.get(actor, { "Incubators", 1, "Duration" })).equal(8)
		end)

		t.test("set makes the tables on the way and nil removes a value", function()
			local actor = fakeActor()
			StateService.set(actor, { "Eggs", "green_egg", "Free" }, 2)
			t.expect((actor.Data :: any).Eggs.green_egg.Free).equal(2)
			StateService.set(actor, { "Eggs", "green_egg" }, nil)
			t.expect((actor.Data :: any).Eggs.green_egg).equal(nil)
		end)

		t.test("Session values live beside the saved data, never in it", function()
			local actor = fakeActor()
			StateService.set(actor, { "Session", "Zone" }, "loop")
			t.expect(StateService.get(actor, "Session.Zone")).equal("loop")
			t.expect((actor.Data :: any).Session).equal(nil)
			t.expect(StateService.snapshot(actor).Session.Zone).equal("loop")
		end)

		t.test("increment adds and returns the new value", function()
			local actor = fakeActor()
			t.expect(StateService.increment(actor, { "Stats", "eggs_hatched" }, 1)).equal(1)
			t.expect(StateService.increment(actor, { "Stats", "eggs_hatched" }, 2)).equal(3)
		end)

		t.test("the snapshot never carries receipt ids and leaves the data whole", function()
			local actor = fakeActor()
			local data = actor.Data :: any
			table.insert(data.Purchases.ReceiptIds, "receipt_x")
			local snapshot = StateService.snapshot(actor)
			t.expect(snapshot.Purchases.ReceiptIds).equal(nil)
			t.expect(snapshot.Purchases.StarterPack).equal(false)
			t.expect(#data.Purchases.ReceiptIds).equal(1)
		end)

		t.test("a path is required", function()
			local actor = fakeActor()
			t.expect(function()
				StateService.set(actor, {}, 1)
			end).throws()
			t.expect(function()
				StateService.set(actor, { "Session" }, {})
			end).throws()
		end)

		t.test("world state reads back", function()
			StateService.setWorld({ "TestProbe", "Value" }, 7)
			t.expect(StateService.getWorld("TestProbe.Value")).equal(7)
			StateService.setWorld({ "TestProbe" }, nil)
			t.expect(StateService.getWorld("TestProbe")).equal(nil)
		end)
	end)

	t.describe("EconomyService", function()
		t.test("adding cash raises the balance and the lifetime total", function()
			local actor = fakeActor()
			t.expect(EconomyService.add(actor, "Cash", 150, EconomyService.Kind.Gameplay, "test")).truthy()
			t.expect(EconomyService.balance(actor, "Cash")).equal(150)
			t.expect((actor.Data :: any).LifetimeCash).equal(150)
		end)

		t.test("spending needs the balance and never touches the lifetime total", function()
			local actor = fakeActor()
			EconomyService.add(actor, "Cash", 100, EconomyService.Kind.Gameplay)
			t.expect(EconomyService.spend(actor, "Cash", 150, EconomyService.Kind.Shop)).falsy()
			t.expect(EconomyService.balance(actor, "Cash")).equal(100)
			t.expect(EconomyService.spend(actor, "Cash", 60, EconomyService.Kind.Shop)).truthy()
			t.expect(EconomyService.balance(actor, "Cash")).equal(40)
			t.expect((actor.Data :: any).LifetimeCash).equal(100)
		end)

		t.test("bad amounts are refused", function()
			local actor = fakeActor()
			t.expect(EconomyService.spend(actor, "Cash", -5, EconomyService.Kind.Shop)).falsy()
			t.expect(EconomyService.spend(actor, "Cash", 0 / 0, EconomyService.Kind.Shop)).falsy()
			t.expect(EconomyService.canAfford(actor, "Cash", math.huge)).falsy()
			t.expect(EconomyService.balance(actor, "Cash")).equal(0)
		end)

		t.test("gems and both kinds of tokens have their own balance", function()
			local actor = fakeActor()
			EconomyService.add(actor, "Gems", 12, EconomyService.Kind.TimedReward)
			EconomyService.add(actor, "BossTokens", 5, EconomyService.Kind.Gameplay)
			EconomyService.add(actor, "FestivalTokens", 20, EconomyService.Kind.Gameplay)
			local data = actor.Data :: any
			t.expect(data.Gems).equal(12)
			t.expect(data.BossTokens).equal(5)
			t.expect(data.Seasons[Season.Id].Tokens).equal(20)
			t.expect(data.Seasons[Season.Id].Xp).equal(0)
			t.expect(data.Cash).equal(0)
			t.expect(EconomyService.spend(actor, "FestivalTokens", 15, EconomyService.Kind.Shop)).truthy()
			t.expect(EconomyService.balance(actor, "FestivalTokens")).equal(5)
		end)

		t.test("every change is written to the economy log and to analytics", function()
			local actor = fakeActor()
			local before = AnalyticsHub.counts().Economy or 0
			EconomyService.add(actor, "Cash", 75, EconomyService.Kind.Gameplay, "job_delivery")
			EconomyService.spend(actor, "Cash", 25, EconomyService.Kind.Shop, "treadmill_2")
			local log = EconomyService.log()
			local sink = log[#log]
			local source = log[#log - 1]
			t.expect(source).deepEqual({
				UserId = actor.UserId,
				Source = true,
				Currency = "Cash",
				Amount = 75,
				Balance = 75,
				Kind = EconomyService.Kind.Gameplay,
				Sku = "job_delivery",
			})
			t.expect(sink.Source).equal(false)
			t.expect(sink.Amount).equal(25)
			t.expect(sink.Balance).equal(50)
			t.expect((AnalyticsHub.counts().Economy or 0) - before).equal(2)
		end)
	end)

	t.describe("SettingsService", function()
		t.test("takes a value of the right type and range", function()
			local actor = fakeActor()
			t.expect(SettingsService.set(actor, "Music", 0.4)).truthy()
			t.expect(SettingsService.set(actor, "ReduceMotion", true)).truthy()
			t.expect(SettingsService.set(actor, "TradeRequests", Settings.TradeRequestModes[2])).truthy()
			t.expect(SettingsService.get(actor, "Music")).equal(0.4)
			t.expect(SettingsService.get(actor, "ReduceMotion")).equal(true)
		end)

		t.test("refuses wrong types, out of range values and unknown names", function()
			local actor = fakeActor()
			t.expect(SettingsService.set(actor, "Music", true)).falsy()
			t.expect(SettingsService.set(actor, "Music", 1.5)).falsy()
			t.expect(SettingsService.set(actor, "Music", -0.1)).falsy()
			t.expect(SettingsService.set(actor, "ReduceMotion", 1)).falsy()
			t.expect(SettingsService.set(actor, "TradeRequests", "nobody")).falsy()
			t.expect(SettingsService.set(actor, "TradeRequests", true)).falsy()
			t.expect(SettingsService.set(actor, "Cash", 1)).falsy()
			t.expect(SettingsService.get(actor, "Music")).equal(Settings.Defaults.Music)
			t.expect((actor.Data :: any).Cash).equal(0)
		end)
	end)

	t.describe("ZoneService", function()
		t.test("a district needs its unlock and other zones are open", function()
			local actor = fakeActor()
			t.expect(ZoneService.canEnter(actor, "green")).truthy()
			t.expect(ZoneService.canEnter(actor, "loop")).truthy()
			t.expect(ZoneService.canEnter(actor, "cloud")).falsy();
			(actor.Data :: any).UnlockedDistricts.cloud = true
			t.expect(ZoneService.canEnter(actor, "cloud")).truthy()
		end)

		t.test("refresh sets the zone and keeps it where no zone matches", function()
			local position = Vector3.new(300, 10, 0)
			local actor = fakeActor()
			actor.getPosition = function()
				return position
			end
			ZoneService.refresh(actor)
			t.expect(ZoneService.zoneOf(actor)).equal("loop")
			t.expect(StateService.get(actor, "Session.Zone")).equal("loop")
			position = Vector3.new(0, 10, -480)
			ZoneService.refresh(actor)
			t.expect(ZoneService.zoneOf(actor)).equal("loop")
			position = Vector3.new(0, 10, -700)
			ZoneService.refresh(actor)
			t.expect(ZoneService.zoneOf(actor)).equal("downtown")
		end)
	end)

	t.describe("ClockService", function()
		t.test("the clock reads between zero and a full day and agrees with day and night", function()
			local hour = ClockService.clockTime()
			t.expect(hour >= 0 and hour < 24).truthy()
			local daylight = hour >= Events.DayStartClock and hour < Events.NightStartClock
			t.expect(ClockService.isNight()).equal(not daylight)
		end)

		t.test("the next change is never further away than a full day phase", function()
			local seconds = ClockService.secondsUntilChange()
			local longest = math.max(Events.DayLengthMinutes, Events.NightLengthMinutes) * 60
			t.expect(seconds > 0 and seconds <= longest).truthy()
		end)

		t.test("the day key is a UTC date", function()
			t.expect(string.match(ClockService.dayKey(), "^%d%d%d%d%-%d%d%-%d%d$") ~= nil).truthy()
		end)
	end)
end

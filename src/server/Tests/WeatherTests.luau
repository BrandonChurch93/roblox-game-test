--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Services = script.Parent.Parent:WaitForChild("Services")
local Runner = require(Shared.Tests.Runner)
local Types = require(Shared.Types)
local WeatherRules = require(Shared.WeatherRules)
local Eggs = require(Shared.Config.Eggs) :: any
local Events = require(Shared.Config.Events) :: any
local Finishes = require(Shared.Config.Finishes) :: any
local DataService = require(Services.DataService)
local IncubatorService = require(Services.IncubatorService)
local PetService = require(Services.PetService)
local StateService = require(Services.StateService)
local WeatherService = require(Services.WeatherService)

local FAKE_USER_ID = -940000
local nextFake = FAKE_USER_ID
local SHOWCASE = "showcase"

local function fakeActor(): Types.Actor
	nextFake -= 1
	local actor: Types.Actor = {
		UserId = nextFake,
		Name = "WeatherFake" .. math.abs(nextFake),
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

local function record(petId: string, auras: { string }?): Types.PetRecord
	return {
		Id = petId,
		Finish = "Normal",
		Size = "Regular",
		Auras = auras or {},
		Favorite = false,
		Bonded = false,
		Paid = "none",
		Origin = "test",
		HatchedAt = 0,
		Slot = nil,
	}
end

local function showcased(actor: Types.Actor, auras: { string }?): string
	local uid = PetService.add(actor, record("green_duckling", auras)) :: string
	assert(PetService.place(actor, uid, SHOWCASE, 1))
	return uid
end

local function auraIds(): { string }
	local list = {}
	for _, row in Finishes.Auras do
		table.insert(list, row.Id)
	end
	return list
end

local function bonus(id: string): number
	for _, row in Finishes.Auras do
		if row.Id == id then
			return row.IncomeBonus
		end
	end
	return 0
end

local function always(): number
	return 0
end

local function never(): number
	return 1
end

return function(t: Runner.Context)
	t.describe("Weather rules", function()
		t.test("no weather starts when the roll is at or over the chance", function()
			t.expect(WeatherRules.choose(Events.Weather, false, Events.WeatherChance, Events.WeatherChance, 0)).equal(nil)
			t.expect(WeatherRules.choose(Events.Weather, true, 0, 0, 0)).equal(nil)
		end)

		t.test("a night only weather is never chosen by day, and can be by night", function()
			for step = 0, 99 do
				local row = WeatherRules.choose(Events.Weather, false, 1, 0, step / 100) :: any
				t.expect(row.NightOnly).equal(false)
			end
			local nightOnly = false
			for step = 0, 99 do
				local row = WeatherRules.choose(Events.Weather, true, 1, 0, step / 100) :: any
				nightOnly = nightOnly or row.NightOnly
			end
			t.expect(nightOnly).truthy()
		end)

		t.test("the pick follows the weights: each weather's share of an even sweep matches its weight", function()
			local steps = 10000
			for _, isNight in { false, true } do
				local allowed = WeatherRules.allowed(Events.Weather, isNight)
				local total = 0
				for _, row in allowed do
					total += row.Weight
				end
				local counts: { [string]: number } = {}
				for step = 0, steps - 1 do
					local row = WeatherRules.choose(Events.Weather, isNight, 1, 0, (step + 0.5) / steps) :: any
					counts[row.Id] = (counts[row.Id] or 0) + 1
				end
				for _, row in allowed do
					t.expect((counts[row.Id] or 0) / steps).near(row.Weight / total, 1e-3)
				end
			end
		end)

		t.test("an aura is added while there is room, and a held aura is not added twice", function()
			local list, replaced = WeatherRules.addAura({}, "misty", Finishes.Auras, Finishes.MaxAurasPerPet)
			t.expect(list).deepEqual({ "misty" })
			t.expect(replaced).equal(nil)
			local again = WeatherRules.addAura({ "misty" }, "misty", Finishes.Auras, Finishes.MaxAurasPerPet)
			t.expect(again).equal(nil)
		end)

		t.test("full, a new aura replaces the weakest held, the earliest among equals, and never passes the max", function()
			local max = Finishes.MaxAurasPerPet
			local ids = auraIds()
			t.expect(#ids > max).truthy()
			table.sort(ids, function(a, b)
				return bonus(a) > bonus(b)
			end)
			local held = {}
			for index = 1, max - 1 do
				table.insert(held, ids[index])
			end
			table.insert(held, ids[#ids])
			local fresh = ids[max]
			local list, replaced = WeatherRules.addAura(held, fresh, Finishes.Auras, max)
			local after = list :: { string }
			t.expect(replaced).equal(ids[#ids])
			t.expect(#after).equal(max)
			t.expect(table.find(after, fresh) ~= nil).truthy()
			for index = 1, max - 1 do
				t.expect(table.find(after, ids[index]) ~= nil).truthy()
			end
		end)

		t.test("two equal auras: the one held longest goes", function()
			local rows = { { Id = "a", IncomeBonus = 0.25 }, { Id = "b", IncomeBonus = 0.25 }, { Id = "c", IncomeBonus = 1 } }
			local list, replaced = WeatherRules.addAura({ "a", "b" }, "c", rows, 2)
			t.expect(replaced).equal("a")
			t.expect(list).deepEqual({ "b", "c" })
		end)

		t.test("due times run every period from the first, each once, across a clock jump", function()
			t.expect(WeatherRules.dueTimes(360, 360, 0, 359)).deepEqual({})
			t.expect(WeatherRules.dueTimes(360, 360, 0, 360)).deepEqual({ 360 })
			t.expect(WeatherRules.dueTimes(360, 360, 360, 719)).deepEqual({})
			t.expect(WeatherRules.dueTimes(360, 360, 100, 1500)).deepEqual({ 360, 720, 1080, 1440 })
			t.expect(WeatherRules.dueTimes(360, 360, 720, 1080)).deepEqual({ 1080 })
		end)
	end)

	t.describe("Weather service", function()
		t.test("forcing a weather publishes it with its lead in and length, and clearing it clears the sky", function()
			for _, row in Events.Weather do
				WeatherService.force(row.Id)
				local now = WeatherService.current() :: any
				t.expect(now.Id).equal(row.Id)
				t.expect(StateService.getWorld({ "Weather" })).equal(row.Id)
				t.expect(now.LeadInUntil - now.StartedAt).near(Events.WeatherLeadInSeconds)
				t.expect(now.EndsAt - now.StartedAt).near(row.Minutes * 60)
			end
			WeatherService.clear()
			t.expect(WeatherService.current()).equal(nil)
			t.expect(StateService.getWorld({ "Weather" })).equal(nil)
		end)

		t.test("the auras on offer are the weather's, and none for a weather without one", function()
			for _, row in Events.Weather do
				WeatherService.force(row.Id)
				local offered = WeatherService.activeAuras()
				if row.Aura ~= "" then
					t.expect(offered).deepEqual({ row.Aura })
				else
					t.expect(#offered).equal(0)
				end
			end
			WeatherService.clear()
			t.expect(#WeatherService.activeAuras()).equal(0)
		end)

		t.test("with the chance at one, a showcased pet gains the aura; at zero it does not", function()
			local actor = fakeActor()
			local uid = showcased(actor)
			t.expect(#WeatherService.auraStep({ actor }, "misty", 1, never)).equal(0)
			t.expect(#(PetService.get(actor, uid) :: any).Auras).equal(0)
			local gains = WeatherService.auraStep({ actor }, "misty", 1, always)
			t.expect(#gains).equal(1)
			t.expect((PetService.get(actor, uid) :: any).Auras).deepEqual({ "misty" })
		end)

		t.test("a pet off the showcase never gains an aura", function()
			local actor = fakeActor()
			local uid = PetService.add(actor, record("green_duckling")) :: string
			t.expect((PetService.get(actor, uid) :: any).Slot.Kind).equal("interior")
			t.expect(#WeatherService.auraStep({ actor }, "misty", 1, always)).equal(0)
			t.expect(#(PetService.get(actor, uid) :: any).Auras).equal(0)
		end)

		t.test("a pet never holds more than the max, and a new aura replaces the weakest", function()
			local actor = fakeActor()
			local uid = showcased(actor)
			local order = auraIds()
			table.sort(order, function(a, b)
				return bonus(a) < bonus(b)
			end)
			for _, id in order do
				WeatherService.auraStep({ actor }, id, 1, always)
				t.expect(#(PetService.get(actor, uid) :: any).Auras <= Finishes.MaxAurasPerPet).truthy()
			end
			local held = (PetService.get(actor, uid) :: any).Auras
			t.expect(#held).equal(Finishes.MaxAurasPerPet)
			for index = 1, Finishes.MaxAurasPerPet do
				t.expect(table.find(held, order[#order - index + 1]) ~= nil).truthy()
			end
		end)

		t.test("rain shortens a hatch by the rain bonus", function()
			local actor = fakeActor()
			local eggId = next(Eggs.ById) :: string
			WeatherService.clear()
			local dry = IncubatorService.duration(actor, eggId)
			WeatherService.force("rain")
			local wet = IncubatorService.duration(actor, eggId)
			WeatherService.clear()
			t.expect(wet).near(dry * (1 - Events.RainHatchSpeedBonus))
		end)
	end)
end

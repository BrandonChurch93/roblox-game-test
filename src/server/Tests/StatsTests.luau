--!strict
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Formulas = require(Shared.Formulas)
local Runner = require(Shared.Tests.Runner)
local Types = require(Shared.Types)
local Balance = require(Shared.Config.Balance) :: any
local Districts = require(Shared.Config.Districts) :: any
local Finishes = require(Shared.Config.Finishes) :: any
local Pets = require(Shared.Config.Pets) :: any
local Sprint = require(Shared.Config.Sprint) :: any
local Stats = require(Shared.Config.Stats) :: any
local Vehicles = require(Shared.Config.Vehicles) :: any
local World = require(Shared.Config.World) :: any
local Services = script.Parent.Parent:WaitForChild("Services")
local ActorService = require(Services.ActorService)
local CityEventService = require(Services.CityEventService)
local ClockService = require(Services.ClockService)
local DataService = require(Services.DataService)
local EggService = require(Services.EggService)
local IncubatorService = require(Services.IncubatorService)
local PetService = require(Services.PetService)
local PlaytimeService = require(Services.PlaytimeService)
local RaceService = require(Services.RaceService)
local SocialService = require(Services.SocialService)
local SprintService = require(Services.SprintService)
local StateService = require(Services.StateService)
local StatsService = require(Services.StatsService)
local VehicleService = require(Services.VehicleService)

local FAKE_USER_ID = -980000
local nextFake = FAKE_USER_ID
local SECONDS_PER_MINUTE = 60
local DAY_SECONDS = 86400
local WAIT_STEP = 0.1

type Fake = Types.Actor & { moveTo: (Vector3) -> () }

local function fakeActor(at: Vector3?): Fake
	nextFake -= 1
	local position = at or Vector3.new(0, 10, 0)
	local actor = {
		UserId = nextFake,
		Name = "StatFake" .. math.abs(nextFake),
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
	StateService.set(actor :: any, { "Settings", "AutoIncubate" }, false)
	return actor :: any
end

local function stat(actor: Types.Actor, id: string): number
	return StatsService.value(actor, id)
end

local function record(petId: string, slot: Types.PetSlot?): Types.PetRecord
	return {
		Id = petId,
		Finish = "Normal",
		Size = "Regular",
		Auras = {},
		Favorite = false,
		Bonded = false,
		Paid = "none",
		Origin = "test",
		HatchedAt = 0,
		Slot = slot,
	}
end

local function petOfRarity(rarity: string): string
	for id, row in Pets.ById do
		if row.Rarity == rarity and row.District == "green" then
			return id
		end
	end
	for id, row in Pets.ById do
		if row.Rarity == rarity then
			return id
		end
	end
	error("no pet of rarity " .. rarity, 0)
end

local function hatch(actor: Types.Actor, eggId: string, petId: string)
	StateService.set(actor, { "Eggs", eggId }, { Free = 1, Paid = 0 })
	assert(IncubatorService.incubate(actor, eggId), "incubate")
	local entry = table.clone((actor.Data :: any).Incubators[1])
	entry.StartedAt = ClockService.now() - entry.Duration - 1
	StateService.set(actor, { "Incubators", 1 }, entry)
	local ok = IncubatorService.reveal(actor, 1, { Pet = petId, Finish = "Normal", Size = "Regular", Paid = "none", Luck = 1, Bought = 0 })
	assert(ok, "reveal")
end

local function servicePoint(id: string): Vector3?
	for _, part in CollectionService:GetTagged("ServicePoint") do
		if part:IsA("BasePart") and part:GetAttribute("Id") == id then
			return part.Position
		end
	end
	return nil
end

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

local function simulated(name: string, at: Vector3): Types.Actor
	return DataService.openSimulated(name, at) :: Types.Actor
end

local function raceTo(actor: Types.Actor, routeId: string, seconds: number): string?
	local course = RaceService.courses()[routeId]
	local goAt = workspace:GetServerTimeNow()
	local begun, reason = RaceService.begin(actor, routeId, { CarId = Vehicles.StarterVehicle, GoAt = goAt } :: any)
	assert(begun, "begin " .. routeId .. " " .. tostring(reason) .. " " .. tostring(RaceService.refusalFor(actor, routeId)))
	assert(waitFor(2, function()
		local race = RaceService.current(actor)
		return race ~= nil and (race :: any).Phase == "racing"
	end), "racing")
	local tick = 0
	for _ = 1, 200 do
		local race = RaceService.current(actor) :: any
		if not race then
			break
		end
		local gate: any = nil
		for _, row in course.Gates do
			if row.Index == race.Run.Expected then
				gate = row
			end
		end
		local last = gate.Finish and race.Run.Lap >= race.Run.Laps
		tick += 0.01
		local at = if last then goAt + seconds else goAt + tick
		local center = gate.Frame.Position
		local reach = math.max(gate.Size.X, gate.Size.Y, gate.Size.Z) / 2 + 1
		-- Placed at the gate's mouth, not driven there: a straight jump between gates can cross a later gate and miss.
		race.Last = center - gate.Travel * reach
		race.LastAt = at
		RaceService.advance(actor, center + gate.Travel * reach, at)
	end
	if RaceService.current(actor) then
		RaceService.leave(actor, nil, true)
		error("the simulated run never finished " .. routeId, 0)
	end
	local row = (actor.Data :: any).Races[routeId]
	return if row and row.Medal ~= "" then row.Medal else nil
end

return function(t: Runner.Context)
	t.describe("Stats", function()
		t.test("every stat row has an id, a moment, and a count no other row shares", function()
			local seen: { [string]: boolean } = {}
			for _, row in Stats.List do
				t.expect(type(row.Id) == "string" and type(row.CountsWhen) == "string" and #row.CountsWhen > 0).truthy()
				t.expect(seen[row.Id]).equal(nil)
				seen[row.Id] = true
				t.expect(StatsService.isStat(row.Id)).equal(true)
			end
			t.expect(function()
				StatsService.add(fakeActor(), "not_a_stat")
			end).throws()
		end)

		t.test("a count fires Counted with the new value, and a zero or negative count does nothing", function()
			local actor = fakeActor()
			local heard: { any } = {}
			local connection = StatsService.Counted:Connect(function(who, id, value, delta)
				if who == actor then
					table.insert(heard, { id, value, delta })
				end
			end)
			StatsService.add(actor, "eggs_grabbed")
			StatsService.add(actor, "eggs_grabbed", 2)
			StatsService.add(actor, "eggs_grabbed", 0)
			StatsService.add(actor, "eggs_grabbed", -3)
			task.wait()
			connection:Disconnect()
			t.expect(stat(actor, "eggs_grabbed")).equal(3)
			t.expect(heard).deepEqual({ { "eggs_grabbed", 1, 1 }, { "eggs_grabbed", 3, 2 } })
		end)

		t.test("eggs_grabbed counts a nest grab and a Meteor egg, not a refused grab or a dropped egg picked up again", function()
			local list = {}
			for _, row in EggService.nests() do
				if row.District == "green" then
					table.insert(list, row)
				end
			end
			local row = list[7]
			local point = Vector3.new(row.Point[1], row.Point[2], row.Point[3])
			local set = Districts.ById.green.Eggs
			EggService.setNest(row.Key, set.Day)
			local actor = fakeActor(point + Vector3.new(0, 0, Balance.NestGrabRangeStuds + Balance.NestGrabRangeSlackStuds + 2))
			EggService.grab(actor, row.Key, true)
			t.expect(stat(actor, "eggs_grabbed")).equal(0)
			actor.moveTo(point + Vector3.new(0, 2, 2))
			t.expect((EggService.grab(actor, row.Key, true))).equal(true)
			t.expect(stat(actor, "eggs_grabbed")).equal(1)
			EggService.dropCarried(actor)
			EggService.setNest(row.Key, set.Golden)
			t.expect((EggService.grab(actor, row.Key, true))).equal(true)
			t.expect(stat(actor, "eggs_grabbed")).equal(2)
			local key = EggService.dropHot(actor) :: string
			t.expect(key ~= nil).truthy()
			local dropAt: Vector3? = nil
			for _, entry in EggService.drops() do
				if entry.Key == key then
					dropAt = Vector3.new(entry.Point[1], entry.Point[2], entry.Point[3])
				end
			end
			local other = fakeActor((dropAt or point) + Vector3.new(0, 2, 2))
			EggService.grab(other, key, true)
			t.expect(stat(other, "eggs_grabbed")).equal(0)
			EggService.dropCarried(other)
			EggService.returnDrop(key)
			local loose = EggService.addLoose(set.Meteor, point + Vector3.new(6, 0, 0))
			local meteorPicker = fakeActor(point + Vector3.new(6, 2, 2))
			t.expect((EggService.grab(meteorPicker, loose, true))).equal(true)
			t.expect(stat(meteorPicker, "eggs_grabbed")).equal(1)
			EggService.dropCarried(meteorPicker)
			EggService.removeLoose(loose)
			EggService.setNest(row.Key, if ClockService.isNight() then set.Night else set.Day)
		end)

		t.test("each hatch counts eggs_hatched, a night egg night_eggs_hatched, and rarity the Rare and Legendary counts", function()
			local actor = fakeActor()
			hatch(actor, "green_egg", petOfRarity("Common"))
			t.expect({
				stat(actor, "eggs_hatched"),
				stat(actor, "night_eggs_hatched"),
				stat(actor, "rare_plus_hatched"),
				stat(actor, "legendary_plus_hatched"),
			}).deepEqual({ 1, 0, 0, 0 })
			hatch(actor, "green_egg_night", petOfRarity("Common"))
			hatch(actor, "green_egg", petOfRarity("Rare"))
			hatch(actor, "green_egg", petOfRarity("Legendary"))
			t.expect({
				stat(actor, "eggs_hatched"),
				stat(actor, "night_eggs_hatched"),
				stat(actor, "rare_plus_hatched"),
				stat(actor, "legendary_plus_hatched"),
			}).deepEqual({ 4, 1, 2, 1 })
		end)

		t.test("pets_fused counts a fuse, not a refused one", function()
			local actor = fakeActor()
			local uids = {}
			for _ = 1, Finishes.FuseCount do
				table.insert(uids, PetService.add(actor, record("green_duckling")) :: string)
			end
			local short = table.clone(uids)
			table.remove(short)
			t.expect((PetService.fuse(actor, short))).equal(false)
			t.expect(stat(actor, "pets_fused")).equal(0)
			t.expect((PetService.fuse(actor, uids))).equal(true)
			t.expect(stat(actor, "pets_fused")).equal(1)
		end)

		t.test("index_new counts a new pet id, not one already in the Index", function()
			local actor = fakeActor()
			PetService.addToIndex(actor, "green_duckling")
			PetService.addToIndex(actor, "green_duckling")
			t.expect(stat(actor, "index_new")).equal(1)
		end)

		t.test("race_medals counts each run at Bronze pace or better and gold_medals a Gold run, repeats included", function()
			local routeId: string? = nil
			local template = DataService.template()
			for id, course in RaceService.courses() do
				if template.UnlockedDistricts[(course :: any).Route.Zone] and (course :: any).Route.Laps == 1 then
					routeId = id
					break
				end
			end
			t.expect(routeId ~= nil).truthy()
			local medals = Formulas.raceParSeconds(routeId :: string, Vehicles.StarterVehicle)
			local actor = simulated("StatRacer", Vector3.new(0, 10, 0))
			local ok, failure = pcall(function()
				t.expect(raceTo(actor, routeId :: string, medals.Bronze * 1.5)).equal(nil)
				t.expect({ stat(actor, "race_medals"), stat(actor, "gold_medals") }).deepEqual({ 0, 0 })
				task.wait(0.1)
				t.expect(raceTo(actor, routeId :: string, (medals.Silver + medals.Gold) / 2)).equal("Silver")
				t.expect({ stat(actor, "race_medals"), stat(actor, "gold_medals") }).deepEqual({ 1, 0 })
				task.wait(0.1)
				raceTo(actor, routeId :: string, medals.Gold * 0.9)
				raceTo(actor, routeId :: string, medals.Gold * 0.9)
				t.expect({ stat(actor, "race_medals"), stat(actor, "gold_medals") }).deepEqual({ 3, 2 })
			end)
			RaceService.leave(actor, nil, true)
			DataService.release(actor)
			if not ok then
				error(failure, 0)
			end
		end)

		t.test("sprint_levels counts levels gained from XP, not XP short of a level or a level set directly", function()
			local actor = fakeActor()
			SprintService.addXp(actor, Formulas.sprintXpToNext(0) - 1)
			t.expect(stat(actor, "sprint_levels")).equal(0)
			SprintService.addXp(actor, 1 + Formulas.sprintXpToNext(1))
			t.expect(stat(actor, "sprint_levels")).equal(2)
			StateService.set(actor, { "Sprint", "Level" }, Sprint.MaxLevel)
			SprintService.addXp(actor, 1000)
			t.expect(stat(actor, "sprint_levels")).equal(2)
		end)

		t.test("getaways counts leaving a habitat with an egg from it, not with another district's egg", function()
			local habitat = World.Habitats[1]
			local inside = Vector3.new(habitat.Center[1], 10, habitat.Center[2])
			local outside = Vector3.new(habitat.Center[1] + habitat.Radius + 40, 10, habitat.Center[2])
			local actor = simulated("StatRunner", inside)
			local ok, failure = pcall(function()
				local own = Districts.ById[habitat.District].Eggs.Day
				local foreign = Districts.ById[Districts.Order[2]].Eggs.Day
				StateService.set(actor, { "Session", "Carry" }, { foreign })
				task.wait(0.5)
				ActorService.setSimulatedPosition(actor, outside)
				task.wait(0.5)
				t.expect(stat(actor, "getaways")).equal(0)
				ActorService.setSimulatedPosition(actor, inside)
				StateService.set(actor, { "Session", "Carry" }, { own })
				task.wait(0.5)
				ActorService.setSimulatedPosition(actor, outside)
				t.expect(waitFor(2, function()
					return stat(actor, "getaways") == 1
				end)).equal(true)
			end)
			StateService.set(actor, { "Session", "Carry" }, nil)
			DataService.release(actor)
			if not ok then
				error(failure, 0)
			end
		end)

		t.test("auras_gained counts an aura on a showcased pet, not on a pet indoors", function()
			local actor = fakeActor()
			local indoor = PetService.add(actor, record("green_duckling")) :: string
			local shown = PetService.add(actor, record("green_duckling")) :: string
			t.expect((PetService.place(actor, shown, "showcase", 1))).truthy()
			local auraId = Finishes.Auras[1].Id
			PetService.addAura(actor, indoor, auraId)
			t.expect(stat(actor, "auras_gained")).equal(0)
			PetService.addAura(actor, shown, auraId)
			t.expect(stat(actor, "auras_gained")).equal(1)
		end)

		t.test("minutes_played counts each whole minute in game, and nothing for part of one", function()
			local actor = fakeActor()
			PlaytimeService.accrue(actor, SECONDS_PER_MINUTE - 1)
			t.expect(stat(actor, "minutes_played")).equal(0)
			PlaytimeService.accrue(actor, 1)
			t.expect(stat(actor, "minutes_played")).equal(1)
			PlaytimeService.accrue(actor, SECONDS_PER_MINUTE * 2.5)
			t.expect(stat(actor, "minutes_played")).equal(3)
			t.expect((actor.Data :: any).PlaytimeSeconds).equal(SECONDS_PER_MINUTE * 3.5)
		end)

		t.test("friend_minutes counts only minutes with a friend in the server", function()
			local actor = simulated("StatFriendA", Vector3.new(0, 10, 0))
			local friend = simulated("StatFriendB", Vector3.new(0, 10, 0))
			local ok, failure = pcall(function()
				PlaytimeService.accrue(actor, SECONDS_PER_MINUTE * 2)
				t.expect(stat(actor, "friend_minutes")).equal(0)
				SocialService.setFriends(actor, friend, true)
				PlaytimeService.accrue(actor, SECONDS_PER_MINUTE * 2)
				t.expect(stat(actor, "friend_minutes")).equal(2)
				SocialService.setFriends(actor, friend, false)
				PlaytimeService.accrue(actor, SECONDS_PER_MINUTE)
				t.expect(stat(actor, "friend_minutes")).equal(2)
				t.expect(stat(actor, "minutes_played")).equal(5)
			end)
			DataService.release(actor)
			DataService.release(friend)
			if not ok then
				error(failure, 0)
			end
		end)

		t.test("showcase_minutes counts only minutes with a pet on a stand that is not away", function()
			local actor = fakeActor()
			local uid = PetService.add(actor, record("green_duckling")) :: string
			PlaytimeService.accrue(actor, SECONDS_PER_MINUTE)
			t.expect(stat(actor, "showcase_minutes")).equal(0)
			PetService.place(actor, uid, "showcase", 1)
			PlaytimeService.accrue(actor, SECONDS_PER_MINUTE)
			t.expect(stat(actor, "showcase_minutes")).equal(1)
			PetService.setAway(actor, uid, true)
			PlaytimeService.accrue(actor, SECONDS_PER_MINUTE)
			t.expect(stat(actor, "showcase_minutes")).equal(1)
			PetService.setAway(actor, uid, false)
		end)

		t.test("days_played counts the first join of a UTC day, not a second join that day", function()
			local actor = fakeActor()
			t.expect(StatsService.joined(actor)).equal(true)
			t.expect(StatsService.joined(actor)).equal(false)
			t.expect(stat(actor, "days_played")).equal(1)
			StateService.set(actor, { "LastDayKey" }, os.date("!%Y-%m-%d", math.floor(ClockService.now()) - DAY_SECONDS))
			t.expect(StatsService.joined(actor)).equal(true)
			t.expect(stat(actor, "days_played")).equal(2)
			t.expect((actor.Data :: any).DaysPlayed).equal(2)
		end)

		t.test("districts_visited counts a district's first entry of the UTC day, not a repeat or a zone that is no district", function()
			local actor = fakeActor()
			StatsService.visit(actor, "green")
			StatsService.visit(actor, "green")
			StatsService.visit(actor, "boardwalk")
			StatsService.visit(actor, "trading_plaza")
			t.expect(stat(actor, "districts_visited")).equal(2)
			StateService.set(actor, { "Visits", "DayKey" }, "2000-01-01")
			StatsService.visit(actor, "green")
			t.expect(stat(actor, "districts_visited")).equal(3)
		end)

		t.test("events_joined counts a Meteor egg pickup once per event", function()
			CityEventService.endCurrent()
			task.wait(0.2)
			t.expect((CityEventService.force("meteor_shower", 0))).equal(true)
			local habitat = World.Habitats[1]
			local near = Vector3.new(habitat.Center[1], 10, habitat.Center[2])
			t.expect(waitFor(5, function()
				return (CityEventService.drop("meteor_shower", near, habitat.District))
			end)).equal(true)
			CityEventService.drop("meteor_shower", near, habitat.District)
			local keys: { string } = {}
			t.expect(waitFor(30, function()
				local run = CityEventService.current() :: any
				if not run or not run.State or not run.State.Meteors then
					return false
				end
				table.clear(keys)
				for _, meteor in run.State.Meteors do
					if meteor.Key and EggService.hasLoose(meteor.Key) then
						table.insert(keys, meteor.Key)
					end
				end
				return #keys >= 2
			end)).equal(true)
			local actor = fakeActor()
			for index = 1, 2 do
				local point: Vector3? = nil
				for _, entry in EggService.drops() do
					if entry.Key == keys[index] then
						point = Vector3.new(entry.Point[1], entry.Point[2], entry.Point[3])
					end
				end
				actor.moveTo((point :: Vector3) + Vector3.new(0, 2, 2))
				t.expect((EggService.grab(actor, keys[index], true))).equal(true)
				task.wait(0.1)
				EggService.dropCarried(actor)
			end
			t.expect(stat(actor, "events_joined")).equal(1)
			CityEventService.endCurrent()
		end)

		t.test("vehicles_bought counts a car bought with cash, not a car granted", function()
			local desk = servicePoint("dealership_desk")
			t.expect(desk ~= nil).truthy()
			local actor = fakeActor(desk)
			local bought: string? = nil
			for id, row in Vehicles.ById do
				if row.Source == "cash" and not (actor.Data :: any).Vehicles.Owned[id] then
					bought = id
					break
				end
			end
			StateService.set(actor, { "Cash" }, Vehicles.ById[bought :: string].Price)
			VehicleService.grant(actor, "festival_cruiser", true)
			t.expect(stat(actor, "vehicles_bought")).equal(0)
			t.expect((VehicleService.buy(actor, bought :: string))).equal(true)
			t.expect(stat(actor, "vehicles_bought")).equal(1)
		end)
	end)
end

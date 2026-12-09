--!strict
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Runner = require(Shared.Tests.Runner)
local Types = require(Shared.Types)
local Events = require(Shared.Config.Events) :: any
local Season = require(Shared.Config.Season) :: any
local Settings = require(Shared.Config.Settings) :: any
local Sprint = require(Shared.Config.Sprint) :: any
local Upgrades = require(Shared.Config.Upgrades) :: any
local Eggs = require(Shared.Config.Eggs) :: any
local Showcase = require(Shared.Config.Showcase) :: any
local Balance = require(Shared.Config.Balance) :: any
local HomeBuild = require(Shared.Config.HomeBuild) :: any
local HomePalette = require(Shared.Config.HomePalette) :: any
local Homes = require(Shared.Config.Homes) :: any
local Formulas = require(Shared.Formulas)
local IndexBook = require(Shared.IndexBook)
local HomeTrophies = require(Shared.HomeTrophies)
local Net = require(Shared.Net)
local Districts = require(Shared.Config.Districts) :: any
local Rewards = require(Shared.Config.Rewards) :: any
local Vehicles = require(Shared.Config.Vehicles) :: any
local World = require(Shared.Config.World) :: any
local VehicleLooks = require(Shared.Config.VehicleLooks) :: any
local VehicleCosmetics = require(Shared.Config.VehicleCosmetics) :: any
local VehiclePhysics = require(Shared.Config.VehiclePhysics) :: any
local VehicleTune = require(Shared.VehicleTune)
local Services = script.Parent.Parent.Services
local AnalyticsHub = require(Services.AnalyticsHub)
local ClockService = require(Services.ClockService)
local DataService = require(Services.DataService)
local EconomyService = require(Services.EconomyService)
local SettingsService = require(Services.SettingsService)
local SprintService = require(Services.SprintService)
local EggService = require(Services.EggService)
local HomeService = require(Services.HomeService)
local IncubatorService = require(Services.IncubatorService)
local PetService = require(Services.PetService)
local PolicyFlags = require(Services.PolicyFlags)
local RewardService = require(Services.RewardService)
local UpgradeService = require(Services.UpgradeService)
local VehicleService = require(Services.VehicleService)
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

	t.describe("SprintService", function()
		t.test("XP carries over level lines and stops at the top level", function()
			local actor = fakeActor()
			local first = Formulas.sprintXpToNext(0)
			local second = Formulas.sprintXpToNext(1)
			t.expect(SprintService.addXp(actor, first + second + 3)).equal(2)
			t.expect((actor.Data :: any).Sprint.Xp).equal(3)
			t.expect(SprintService.addXp(actor, Formulas.sprintTotalXpToLevel(Sprint.MaxLevel))).equal(Sprint.MaxLevel)
			t.expect((actor.Data :: any).Sprint.Xp).equal(0)
			t.expect(SprintService.addXp(actor, 50)).equal(Sprint.MaxLevel)
		end)

		t.test("the level share runs from empty to full and is full at the top", function()
			t.expect(SprintService.levelShare(0, 0)).equal(0)
			t.expect(SprintService.levelShare(3, Formulas.sprintXpToNext(3) / 2)).near(0.5)
			t.expect(SprintService.levelShare(3, Formulas.sprintXpToNext(3) * 2)).equal(1)
			t.expect(SprintService.levelShare(Sprint.MaxLevel, 0)).equal(1)
		end)

		t.test("a getaway pays the XP of the owned belt", function()
			local actor = fakeActor();
			(actor.Data :: any).Sprint.Treadmill = 2
			t.expect(SprintService.getaway(actor)).equal(Formulas.getawayXp(2))
		end)

		t.test("a belt is bought in order, at the desk, and a skipped tier costs nothing", function()
			local actor = fakeActor()
			EconomyService.add(actor, "Cash", Sprint.Treadmills[3].Price, EconomyService.Kind.Gameplay)
			local ok, reason = SprintService.buyTreadmill(actor, 3)
			t.expect(ok).equal(false)
			t.expect(reason).equal(Net.Reason.NotAllowed)
			ok, reason = SprintService.buyTreadmill(actor, 1)
			t.expect(reason).equal(Net.Reason.NotAllowed)
			ok, reason = SprintService.buyTreadmill(actor, 2)
			t.expect(reason).equal(Net.Reason.TooFar)
			t.expect(EconomyService.balance(actor, "Cash")).equal(Sprint.Treadmills[3].Price)
			t.expect((actor.Data :: any).Sprint.Treadmill).equal(1)
		end)

		t.test("training needs a real bay and a body standing on it", function()
			local actor = fakeActor()
			local ok, reason = SprintService.train(actor, Sprint.GymBays + 1)
			t.expect(ok).equal(false)
			t.expect(reason).equal(Net.Reason.NotFound)
			ok, reason = SprintService.train(actor, 1)
			t.expect(ok).equal(false)
			t.expect(reason).equal(Net.Reason.TooFar)
			t.expect(SprintService.isTraining(actor)).equal(false)
		end)
	end)

	t.describe("VehicleService purchases", function()
		local function dealerActor(): Types.Actor
			local actor = fakeActor()
			local desk: BasePart? = nil
			for _, point in CollectionService:GetTagged("ServicePoint") do
				if point:IsA("BasePart") and point:GetAttribute("Id") == "dealership_desk" then
					desk = point
				end
			end
			assert(desk, "dealership_desk is missing")
			local at = desk.Position
			actor.getPosition = function()
				return at
			end
			return actor
		end

		t.test("a new player owns the starter car in its own paint", function()
			local data = DataService.template()
			local look = data.Vehicles.Owned[Vehicles.StarterVehicle]
			t.expect(look ~= nil).equal(true)
			t.expect(look.Paint).equal(VehicleLooks.Cars[Vehicles.StarterVehicle].Paint)
		end)

		t.test("a role or premium car is granted once in its own paint and cannot be bought", function()
			local actor = dealerActor()
			for _, id in { Vehicles.RoleOrder[1], Vehicles.PremiumOrder[1] } do
				t.expect((VehicleService.buy(actor, id))).equal(false)
				t.expect(VehicleService.grant(actor, id)).equal(true)
				t.expect(VehicleService.owns(actor, id)).equal(true)
				t.expect((actor.Data :: any).Vehicles.Owned[id].Paint).equal(VehicleLooks.Cars[id].Paint)
				t.expect(VehicleService.grant(actor, id)).equal(false)
			end
			t.expect(VehicleService.grant(actor, "no_such_car")).equal(false)
		end)

		t.test("the exact price leaves the wallet and the car is owned once", function()
			local actor = dealerActor()
			local id = Vehicles.CashOrder[2]
			local price = Vehicles.ById[id].Price
			EconomyService.add(actor, "Cash", price, EconomyService.Kind.Gameplay)
			local before = EconomyService.balance(actor, "Cash")
			local ok, reason = VehicleService.buy(actor, id)
			t.expect(ok).equal(true)
			t.expect(reason).equal(Net.Reason.Ok)
			t.expect(before - EconomyService.balance(actor, "Cash")).equal(price)
			t.expect(VehicleService.owns(actor, id)).equal(true)
			t.expect((actor.Data :: any).Vehicles.Owned[id].Paint).equal(VehicleLooks.Cars[id].Paint)
			EconomyService.add(actor, "Cash", price, EconomyService.Kind.Gameplay)
			local held = EconomyService.balance(actor, "Cash")
			ok, reason = VehicleService.buy(actor, id)
			t.expect(ok).equal(false)
			t.expect(reason).equal(Net.Reason.NotAllowed)
			t.expect(EconomyService.balance(actor, "Cash")).equal(held)
		end)

		t.test("a car the wallet cannot cover is refused and nothing is taken", function()
			local actor = dealerActor()
			local id = Vehicles.CashOrder[#Vehicles.CashOrder]
			local held = EconomyService.balance(actor, "Cash")
			t.expect(held < Vehicles.ById[id].Price).equal(true)
			local ok, reason = VehicleService.buy(actor, id)
			t.expect(ok).equal(false)
			t.expect(reason).equal(Net.Reason.CannotAfford)
			t.expect(EconomyService.balance(actor, "Cash")).equal(held)
			t.expect(VehicleService.owns(actor, id)).equal(false)
		end)

		t.test("role and premium cars are never sold for cash, and the showroom must be near", function()
			local actor = dealerActor()
			EconomyService.add(actor, "Cash", Vehicles.ById[Vehicles.CashOrder[2]].Price, EconomyService.Kind.Gameplay)
			local _, reason = VehicleService.buy(actor, Vehicles.RoleOrder[1])
			t.expect(reason).equal(Net.Reason.NotAllowed)
			_, reason = VehicleService.buy(actor, Vehicles.PremiumOrder[1])
			t.expect(reason).equal(Net.Reason.NotAllowed)
			_, reason = VehicleService.buy(actor, "no_such_car")
			t.expect(reason).equal(Net.Reason.NotFound)
			local far = fakeActor()
			EconomyService.add(far, "Cash", Vehicles.ById[Vehicles.CashOrder[2]].Price, EconomyService.Kind.Gameplay)
			_, reason = VehicleService.buy(far, Vehicles.CashOrder[2])
			t.expect(reason).equal(Net.Reason.TooFar)
		end)
	end)

	t.describe("VehicleService active car", function()
		local function give(actor: Types.Actor, id: string)
			StateService.set(actor, { "Vehicles", "Owned", id }, DataService.defaultLook(id))
		end

		local function biggestTrunk(): string
			local best = Vehicles.CashOrder[1]
			for _, id in Vehicles.CashOrder do
				if Vehicles.ById[id].Trunk > Vehicles.ById[best].Trunk then
					best = id
				end
			end
			return best
		end

		t.test("an owned car becomes the active car; others are refused", function()
			local actor = fakeActor()
			local id = biggestTrunk()
			local _, reason = VehicleService.setActive(actor, id)
			t.expect(reason).equal(Net.Reason.NotAllowed)
			_, reason = VehicleService.setActive(actor, "no_such_car")
			t.expect(reason).equal(Net.Reason.NotFound)
			give(actor, id)
			local ok
			ok, reason = VehicleService.setActive(actor, id)
			t.expect(ok).equal(true)
			t.expect(reason).equal(Net.Reason.Ok)
			t.expect((actor.Data :: any).Vehicles.Active).equal(id)
			ok = VehicleService.setActive(actor, id)
			t.expect(ok).equal(true)
		end)

		t.test("nitro and the horn are refused to a player who is not driving", function()
			local actor = fakeActor()
			t.expect(VehicleService.boost(actor, true)).equal(false)
			t.expect(VehicleService.boost(actor, false)).equal(false)
			t.expect(VehicleService.honk(actor)).equal(false)
		end)

		t.test("a Speed Gate opened by a fast car stays open after a switch to a slower car", function()
			local actor = fakeActor()
			local district: string? = nil
			for _, id in Districts.Order do
				local row = Districts.ById[id]
				if row.MinCarSpeed > 0 and row.MinRank == 0 then
					district = id
					break
				end
			end
			assert(district, "a gate with no Rank is needed")
			local need = Districts.ById[district].MinCarSpeed
			local fast: string? = nil
			for _, id in Vehicles.CashOrder do
				if Vehicles.ById[id].TopSpeed >= need then
					fast = id
					break
				end
			end
			assert(fast, "a cash car at the gate's speed is needed")
			local unlocked = (actor.Data :: any).UnlockedDistricts
			t.expect(unlocked[district]).equal(nil)
			t.expect(#VehicleService.checkGates(actor)).equal(0)
			VehicleService.grant(actor, fast)
			t.expect(unlocked[district]).equal(true)
			t.expect(VehicleService.setActive(actor, fast)).equal(true)
			t.expect(VehicleService.setActive(actor, Vehicles.StarterVehicle)).equal(true)
			t.expect(unlocked[district]).equal(true)
			t.expect(#VehicleService.checkGates(actor)).equal(0)
		end)

		t.test("passenger seats cannot be touched, and a ride needs a player and another player's car", function()
			local owner = fakeActor()
			local rider = fakeActor()
			local id: string? = nil
			for _, candidate in Vehicles.CashOrder do
				if Vehicles.ById[candidate].Seats > 1 then
					id = candidate
					break
				end
			end
			assert(id, "a car with a passenger seat is needed")
			local car = VehicleService.spawn(owner, Vector3.new(0, World.GroundY, 0), -Vector3.zAxis, id)
			assert(car, "the car spawns")
			t.expect(#car.Passengers > 0).equal(true)
			for _, seat in car.Passengers do
				t.expect(seat.CanTouch).equal(false)
			end
			t.expect((VehicleService.ride(rider, owner.UserId))).equal(false)
			t.expect((VehicleService.ride(owner, owner.UserId))).equal(false)
			t.expect((VehicleService.ride(rider, rider.UserId))).equal(false)
			t.expect((VehicleService.exit(rider))).equal(false)
			VehicleService.despawn(owner)
			t.expect(VehicleService.carOf(owner)).equal(nil)
		end)

		t.test("a smaller trunk sells the overflow, the cheapest eggs first", function()
			local actor = fakeActor()
			local cheap, dear = nil :: string?, nil :: string?
			for eggId in Eggs.ById do
				local price = EggService.sellPrice(actor, eggId)
				if not cheap or price < EggService.sellPrice(actor, cheap :: string) then
					cheap = eggId
				end
				if not dear or price > EggService.sellPrice(actor, dear :: string) then
					dear = eggId
				end
			end
			assert(cheap and dear and cheap ~= dear, "two egg prices are needed")
			local big = biggestTrunk()
			local small = Vehicles.StarterVehicle
			local room: number = Vehicles.ById[small].Trunk
			give(actor, big)
			VehicleService.setActive(actor, big)
			local extra = Vehicles.ById[big].Trunk - room
			t.expect(extra > 0).equal(true)
			StateService.set(actor, { "Trunk" }, { [cheap :: string] = extra, [dear :: string] = room })
			local before = EconomyService.balance(actor, "Cash")
			local ok = VehicleService.setActive(actor, small)
			t.expect(ok).equal(true)
			t.expect(EggService.trunkCount(actor)).equal(room)
			t.expect((actor.Data :: any).Trunk[dear :: string]).equal(room)
			t.expect((actor.Data :: any).Trunk[cheap :: string]).equal(nil)
			t.expect(EconomyService.balance(actor, "Cash") - before).equal(extra * EggService.sellPrice(actor, cheap :: string))
		end)
	end)

	t.describe("VehicleService tune", function()
		local function shopActor(): Types.Actor
			local actor = fakeActor()
			local bay: BasePart? = nil
			for _, point in CollectionService:GetTagged("ServicePoint") do
				if point:IsA("BasePart") and point:GetAttribute("Id") == "tune_bay" then
					bay = point
				end
			end
			assert(bay, "tune_bay is missing")
			local at = bay.Position
			actor.getPosition = function()
				return at
			end
			return actor
		end

		local function paid(rows: { any }): any
			for _, row in rows do
				if row.GemPrice > 0 then
					return row
				end
			end
			error("no paid row")
		end

		-- Every visible trait of a tuned model, so two builds of one look compare equal or not.
		local function signature(model: Model): { string }
			local lines: { string } = {}
			for _, part in model:GetDescendants() do
				if part:IsA("BasePart") then
					table.insert(lines, `{part:GetFullName()}|{part.Color:ToHex()}|{part.Material.Name}|{part.Reflectance}|{part.Transparency}|{part.Size}`)
				elseif part:IsA("PointLight") then
					table.insert(lines, `{part:GetFullName()}|{part.Color:ToHex()}`)
				end
			end
			table.insert(lines, `Horn={model:GetAttribute(VehicleLooks.TuneAttributes.Horn)}`)
			table.insert(lines, `Trail={model:GetAttribute(VehicleLooks.TuneAttributes.Trail)}`)
			table.sort(lines)
			return lines
		end

		local function template(id: string): Model
			local library = ReplicatedStorage:WaitForChild("Assets"):WaitForChild(VehiclePhysics.Folders.Library)
			return (library:FindFirstChild(id) :: Model):Clone()
		end

		t.test("paint is free, a paid item needs gems first, and the shop must be near", function()
			local actor = shopActor()
			local car = Vehicles.StarterVehicle
			local ok, reason = VehicleService.tune(actor, car, "Paint", VehicleCosmetics.PaintColors[2].Name)
			t.expect(ok).equal(true)
			t.expect((actor.Data :: any).Vehicles.Owned[car].Paint).equal(VehicleCosmetics.PaintColors[2].Name)
			_, reason = VehicleService.tune(actor, car, "Paint", "Plaid")
			t.expect(reason).equal(Net.Reason.NotFound)
			local rim = paid(VehicleCosmetics.Rims)
			_, reason = VehicleService.tune(actor, car, "Rims", rim.Id)
			t.expect(reason).equal(Net.Reason.NotAllowed)
			_, reason = VehicleService.buyCosmetic(actor, car, "Rims", rim.Id)
			t.expect(reason).equal(Net.Reason.CannotAfford)
			EconomyService.add(actor, "Gems", rim.GemPrice, EconomyService.Kind.Gameplay)
			ok, reason = VehicleService.buyCosmetic(actor, car, "Rims", rim.Id)
			t.expect(ok).equal(true)
			t.expect(EconomyService.balance(actor, "Gems")).equal(0)
			t.expect((actor.Data :: any).Vehicles.Owned[car].Rims).equal(rim.Id)
			_, reason = VehicleService.buyCosmetic(actor, car, "Rims", rim.Id)
			t.expect(reason).equal(Net.Reason.NotAllowed)
			_, reason = VehicleService.tune(actor, "no_such_car", "Paint", VehicleCosmetics.PaintColors[1].Name)
			t.expect(reason).equal(Net.Reason.NotAllowed)
			local far = fakeActor()
			_, reason = VehicleService.tune(far, car, "Paint", VehicleCosmetics.PaintColors[3].Name)
			t.expect(reason).equal(Net.Reason.TooFar)
		end)

		t.test("a tuned car comes back the same after the data round trip", function()
			local actor = shopActor()
			local car = Vehicles.StarterVehicle
			local picks = {
				Finish = paid(VehicleCosmetics.PaintFinishes).Id,
				Rims = paid(VehicleCosmetics.Rims).Id,
				Underglow = paid(VehicleCosmetics.Underglow).Id,
				Horn = paid(VehicleCosmetics.Horns).Id,
				Trail = paid(VehicleCosmetics.NitroTrails).Id,
			}
			for slot, id in picks do
				StateService.set(actor, { "Cosmetics", VehicleService.TuneSlots[slot].Owned, id }, true)
				t.expect((VehicleService.tune(actor, car, slot, id))).equal(true)
			end
			t.expect((VehicleService.tune(actor, car, "Paint", VehicleCosmetics.PaintColors[5].Name))).equal(true)
			local look = (actor.Data :: any).Vehicles.Owned[car]
			local back = HttpService:JSONDecode(HttpService:JSONEncode(actor.Data)).Vehicles.Owned[car]
			for slot in picks do
				t.expect(back[slot]).equal(look[slot])
			end
			local before, after = template(car), template(car)
			VehicleTune.apply(before, car, look)
			VehicleTune.apply(after, car, back)
			local a, b = signature(before), signature(after)
			t.expect(#a).equal(#b)
			for index, line in a do
				t.expect(b[index]).equal(line)
			end
			local stock = template(car)
			VehicleTune.apply(stock, car, DataService.defaultLook(car))
			t.expect(#signature(stock) < #a).equal(true)
			before:Destroy()
			after:Destroy()
			stock:Destroy()
		end)
	end)

	t.describe("UpgradeService", function()
		local function allowed(): Types.Actor
			local actor = fakeActor()
			PolicyFlags.setForTest(actor, { PaidRandomRestricted = false })
			return actor
		end

		t.test("levels are bought one at a time and cost their price", function()
			local actor = allowed()
			local row = Upgrades.ById.backpack;
			(actor.Data :: any).Cash = 0
			EconomyService.add(actor, "Cash", row.Prices[1] + row.Prices[2], EconomyService.Kind.Gameplay)
			local ok, reason = UpgradeService.buy(actor, "backpack", 2)
			t.expect(ok).equal(false)
			t.expect(reason).equal(Net.Reason.NotAllowed)
			t.expect(UpgradeService.buy(actor, "backpack", 1)).equal(true)
			t.expect(UpgradeService.levelOf(actor, "backpack")).equal(1)
			t.expect(EconomyService.balance(actor, "Cash")).equal(row.Prices[2])
			t.expect(UpgradeService.buy(actor, "backpack", 1)).equal(false)
			t.expect(UpgradeService.buy(actor, "backpack", 2)).equal(true)
			t.expect(EconomyService.balance(actor, "Cash")).equal(0)
		end)

		t.test("short of cash, unknown ids and levels past the top are refused", function()
			local actor = allowed()
			local ok, reason = UpgradeService.buy(actor, "hatch_speed", 1)
			t.expect(ok).equal(false)
			t.expect(reason).equal(Net.Reason.CannotAfford)
			ok, reason = UpgradeService.buy(actor, "jetpack", 1)
			t.expect(reason).equal(Net.Reason.NotFound)
			local top = #Upgrades.ById.nest_radar.Values;
			(actor.Data :: any).Upgrades.nest_radar = top
			EconomyService.add(actor, "Cash", 1e15, EconomyService.Kind.Gameplay)
			ok, reason = UpgradeService.buy(actor, "nest_radar", top + 1)
			t.expect(reason).equal(Net.Reason.NotAllowed)
		end)

		t.test("a restricted player cannot buy the Lucky Charm and gets no luck from one", function()
			local actor = fakeActor()
			PolicyFlags.setForTest(actor, { PaidRandomRestricted = true })
			EconomyService.add(actor, "Cash", Upgrades.ById.lucky_charm.Prices[1], EconomyService.Kind.Gameplay)
			local ok, reason = UpgradeService.buy(actor, "lucky_charm", 1)
			t.expect(ok).equal(false)
			t.expect(reason).equal(Net.Reason.NotAllowed);
			(actor.Data :: any).Upgrades.lucky_charm = 3
			t.expect(UpgradeService.value(actor, "lucky_charm")).equal(0)
		end)

		t.test("each upgrade's value reads its level, and level 0 is the base rule", function()
			local actor = allowed()
			t.expect(UpgradeService.value(actor, "backpack")).equal(Balance.CarryCapacityBase)
			t.expect(UpgradeService.value(actor, "hatch_speed")).equal(0)
			t.expect(UpgradeService.value(actor, "lucky_charm")).equal(0)
			t.expect(UpgradeService.value(actor, "nest_radar")).equal(0)
			t.expect(UpgradeService.value(actor, "bonker")).equal(Showcase.Rules.BonkStunSeconds)
			t.expect(UpgradeService.value(actor, "gate_lock_time")).equal(Showcase.Rules.GateLockSeconds)
			t.expect(UpgradeService.value(actor, "gate_lock_cooldown")).equal(Showcase.Rules.GateLockCooldownSeconds)
			for _, id in Upgrades.Order do
				local values = Upgrades.ById[id].Values;
				(actor.Data :: any).Upgrades[id] = 2
				t.expect(UpgradeService.value(actor, id)).equal(values[2])
			end
		end)

		t.test("the Backpack carries more, Warm Lamps hatch sooner, the Lucky Charm adds luck", function()
			local actor = allowed()
			local data = actor.Data :: any
			local eggId = "green_egg"
			t.expect(Eggs.ById[eggId] ~= nil).truthy()
			local baseCarry = EggService.capacity(actor)
			local baseTime = IncubatorService.duration(actor, eggId)
			local baseLuck = IncubatorService.luck(actor)
			data.Upgrades.backpack = 1
			data.Upgrades.hatch_speed = 2
			data.Upgrades.lucky_charm = 4
			t.expect(baseCarry).equal(Balance.CarryCapacityBase)
			t.expect(EggService.capacity(actor)).equal(Upgrades.ById.backpack.Values[1])
			t.expect(IncubatorService.duration(actor, eggId)).near(baseTime * (1 - Upgrades.ById.hatch_speed.Values[2] / 100))
			t.expect(IncubatorService.luck(actor) > baseLuck).truthy()
		end)
	end)

	t.describe("HomeService", function()
		t.test("homes are bought in order, pay their price and grow the incubators", function()
			local actor = fakeActor()
			local data = actor.Data :: any
			local second = Homes.Tiers[2]
			data.Cash = 0
			EconomyService.add(actor, "Cash", second.Price, EconomyService.Kind.Gameplay)
			local ok, reason = HomeService.upgrade(actor, 3)
			t.expect(ok).equal(false)
			t.expect(reason).equal(Net.Reason.NotAllowed)
			t.expect(HomeService.upgrade(actor, 2)).equal(true)
			t.expect(data.Home.Tier).equal(2)
			t.expect(EconomyService.balance(actor, "Cash")).equal(0)
			t.expect(#data.Incubators).equal(IncubatorService.slotCount(actor))
			t.expect(HomeService.upgrade(actor, 2)).equal(false)
			ok, reason = HomeService.upgrade(actor, 3)
			t.expect(reason).equal(Net.Reason.CannotAfford)
			ok, reason = HomeService.upgrade(actor, #Homes.Tiers + 1)
			t.expect(reason).equal(Net.Reason.NotFound)
		end)

		t.test("a home above the player's rank is refused until the rank is reached", function()
			local actor = fakeActor()
			EconomyService.add(actor, "Cash", 1e15, EconomyService.Kind.Gameplay)
			local data = actor.Data :: any
			local gated: number? = nil
			for tier, row in Homes.Tiers do
				if row.MinRank > data.Rank then
					gated = tier
					break
				end
			end
			t.expect(gated ~= nil).truthy()
			local tier = gated :: number
			data.Home.Tier = tier - 1
			local ok, reason = HomeService.upgrade(actor, tier)
			t.expect(ok).equal(false)
			t.expect(reason).equal(Net.Reason.NotAllowed)
			data.Rank = Homes.Tiers[tier].MinRank
			t.expect(HomeService.upgrade(actor, tier)).equal(true)
		end)

		t.test("every slot a pet or egg holds still exists one tier up", function()
			for tier = 2, #Homes.Tiers do
				local before, after = Homes.Tiers[tier - 1], Homes.Tiers[tier]
				t.expect(after.InteriorSlots >= before.InteriorSlots).truthy()
				t.expect(after.ShowcaseSlots >= before.ShowcaseSlots).truthy()
				t.expect(after.Incubators >= before.Incubators).truthy()
			end
			local library = ServerStorage:FindFirstChild("Assets")
			library = library and library:FindFirstChild(HomeBuild.Folder)
			for tier, row in Homes.Tiers do
				local model = library and library:FindFirstChild(string.format(HomeBuild.ModelName, tier))
				if not model then
					continue
				end
				local counts: { [string]: number } = { Pad = 0, Stand = 0, Incubator = 0 }
				for _, item in model:GetDescendants() do
					if item:IsA("Model") and counts[item.Name] then
						counts[item.Name] += 1
					end
				end
				t.expect(counts.Pad >= row.InteriorSlots).truthy()
				t.expect(counts.Stand >= row.ShowcaseSlots).truthy()
				t.expect(counts.Incubator >= row.Incubators).truthy()
				t.expect(HomeTrophies.count(model)).equal(#IndexBook.pages())
			end
		end)

		t.test("the trophy wall shows each Index page as empty, started or complete", function()
			t.expect(HomeTrophies.state(0, 14)).equal("Empty")
			t.expect(HomeTrophies.state(1, 14)).equal("Started")
			t.expect(HomeTrophies.state(14, 14)).equal("Complete")
			t.expect(HomeTrophies.state(0, 0)).equal("Empty")
			local page = IndexBook.pages()[1]
			local seen: { [string]: boolean } = {}
			for _, id in page.Pets do
				seen[id] = true
			end
			t.expect(HomeTrophies.state(IndexBook.found(seen, page.Pets), #page.Pets)).equal("Complete")
			local wall = HomeTrophies.resident(4, 10, HomeBuild.Furniture.Trophy.ResidentCompletePerTier)
			t.expect(#wall).equal(10)
			t.expect(wall[2]).equal("Complete")
			t.expect(wall[3]).equal("Started")
			t.expect(wall[4]).equal("Empty")
			t.expect(HomeTrophies.resident(40, 3, 1)[3]).equal("Complete")
		end)

		t.test("an upgrade keeps each pet in its slot and the new home has that slot", function()
			local actor = fakeActor()
			local data = actor.Data :: any
			EconomyService.add(actor, "Cash", 1e15, EconomyService.Kind.Gameplay)
			data.Home.Tier = 1
			local last = { interior = PetService.slotCount(actor, "interior"), showcase = PetService.slotCount(actor, "showcase") }
			for kind, index in last do
				data.Pets[kind] = { Id = "green_duckling", Finish = "Normal", Size = "Regular", Auras = {}, Favorite = false, Bonded = false, Paid = "none", Origin = "test", HatchedAt = 0, Slot = { Kind = kind, Index = index } }
			end
			for tier = 2, #Homes.Tiers do
				data.Rank = Homes.Tiers[tier].MinRank
				t.expect(HomeService.upgrade(actor, tier)).equal(true)
				for kind, index in last do
					t.expect(data.Pets[kind].Slot.Kind).equal(kind)
					t.expect(data.Pets[kind].Slot.Index).equal(index)
					t.expect(PetService.occupant(actor, kind :: any, index)).equal(kind)
					t.expect(PetService.slotCount(actor, kind :: any) >= index).truthy()
				end
			end
		end)

		t.test("paint takes palette ids only", function()
			local actor = fakeActor()
			local data = actor.Data :: any
			local wall, trim = HomePalette.Walls[2].Id, HomePalette.Trims[3].Id
			t.expect(HomeService.setPaint(actor, wall, trim)).equal(true)
			t.expect(data.Home.Wall).equal(wall)
			t.expect(data.Home.Trim).equal(trim)
			local ok, reason = HomeService.setPaint(actor, "plaid", trim)
			t.expect(ok).equal(false)
			t.expect(reason).equal(Net.Reason.NotFound)
			t.expect(HomeService.setPaint(actor, wall, "glitter")).equal(false)
			t.expect(data.Home.Wall).equal(wall)
		end)

		t.test("decor is bought once with gems, then used; the pass theme is free with its pass", function()
			local actor = fakeActor()
			local data = actor.Data :: any
			local paid = Homes.DecorThemes[2]
			data.Gems = 0
			local ok, reason = HomeService.setDecor(actor, paid.Id)
			t.expect(reason).equal(Net.Reason.NotAllowed)
			ok, reason = HomeService.buyDecor(actor, paid.Id)
			t.expect(reason).equal(Net.Reason.CannotAfford)
			EconomyService.add(actor, "Gems", paid.GemPrice, EconomyService.Kind.Gameplay)
			t.expect(HomeService.buyDecor(actor, paid.Id)).equal(true)
			t.expect(EconomyService.balance(actor, "Gems")).equal(0)
			t.expect(data.Home.Decor).equal(paid.Id)
			ok, reason = HomeService.buyDecor(actor, paid.Id)
			t.expect(reason).equal(Net.Reason.NotAllowed)
			t.expect(HomeService.setDecor(actor, Homes.DecorThemes[1].Id)).equal(true)
			ok, reason = HomeService.buyDecor(actor, "disco")
			t.expect(reason).equal(Net.Reason.NotFound)
			local passTheme: any = nil
			for _, row in Homes.DecorThemes do
				if row.FreeWithPass then
					passTheme = row
				end
			end
			t.expect(passTheme ~= nil).truthy()
			t.expect(HomeService.owns(actor, passTheme.Id)).falsy()
			data.Purchases.GiftedPasses[passTheme.FreeWithPass] = true
			t.expect(HomeService.owns(actor, passTheme.Id)).truthy()
			t.expect(HomeService.setDecor(actor, passTheme.Id)).equal(true)
			ok, reason = HomeService.buyDecor(actor, passTheme.Id)
			t.expect(reason).equal(Net.Reason.NotAllowed)
		end)
	end)

	t.describe("RewardService", function()
		local function seenFirst(count: number): { [string]: boolean }
			local seen: { [string]: boolean } = {}
			local placed = 0
			for _, page in IndexBook.pages() do
				if page.Id == IndexBook.SPECIALS then
					continue
				end
				for _, id in page.Pets do
					if placed < count then
						seen[id] = true
						placed += 1
					end
				end
			end
			return seen
		end

		local function milestoneOf(kind: string): any
			for _, row in Rewards.IndexMilestones do
				if row.Reward.Kind == kind then
					return row
				end
			end
			return nil
		end

		t.test("an Index milestone is granted once, and only once it is reached", function()
			local actor = fakeActor()
			local data = actor.Data :: any
			local row = milestoneOf("gems")
			data.Gems = 0
			local ok, reason = RewardService.claimIndex(actor, row.Count)
			t.expect(ok).equal(false)
			t.expect(reason).equal(Net.Reason.NotAllowed)
			data.Index = seenFirst(row.Count)
			t.expect(IndexBook.districtFound(data.Index)).equal(row.Count)
			t.expect(RewardService.claimIndex(actor, row.Count)).equal(true)
			t.expect(EconomyService.balance(actor, "Gems")).equal(row.Reward.Value)
			ok, reason = RewardService.claimIndex(actor, row.Count)
			t.expect(reason).equal(Net.Reason.NotAllowed)
			t.expect(EconomyService.balance(actor, "Gems")).equal(row.Reward.Value)
			ok, reason = RewardService.claimIndex(actor, row.Count + 1)
			t.expect(reason).equal(Net.Reason.NotFound)
		end)

		t.test("specials do not count toward milestones", function()
			local seen: { [string]: boolean } = {}
			for _, id in (IndexBook.page(IndexBook.SPECIALS) :: IndexBook.Page).Pets do
				seen[id] = true
			end
			t.expect(IndexBook.districtFound(seen)).equal(0)
			t.expect(#IndexBook.pages()).equal(#Districts.Order + 1)
		end)

		t.test("claimed cash and luck milestones raise income and luck", function()
			local actor = fakeActor()
			local data = actor.Data :: any
			data.IndexClaimed = {}
			local cash, luck = milestoneOf("cash_bonus_percent"), milestoneOf("luck_bonus_percent")
			local baseMultiplier = EconomyService.multiplier(actor)
			local baseLuck = IncubatorService.luck(actor)
			data.Index = seenFirst(math.max(cash.Count, luck.Count))
			t.expect(RewardService.claimIndex(actor, cash.Count)).equal(true)
			t.expect(EconomyService.multiplier(actor)).near(baseMultiplier * (1 + cash.Reward.Value / 100))
			t.expect(RewardService.claimIndex(actor, luck.Count)).equal(true)
			t.expect(IncubatorService.luck(actor) > baseLuck).truthy()
		end)

		t.test("a pet milestone gives a bonded pet and waits while storage is full", function()
			local actor = fakeActor()
			local data = actor.Data :: any
			local row = milestoneOf("pet")
			data.Index = seenFirst(row.Count)
			data.PetStorageExtra = -PetService.storageCap(actor)
			data.Home.Tier = 1
			for index = 1, PetService.slotCount(actor, "interior") do
				data.Pets["fill" .. index] = { Id = "green_duckling", Finish = "Normal", Size = "Regular", Auras = {}, Favorite = false, Bonded = false, Paid = "none", Origin = "test", HatchedAt = 0, Slot = { Kind = "interior", Index = index } }
			end
			local ok, reason = RewardService.claimIndex(actor, row.Count)
			t.expect(ok).equal(false)
			t.expect(reason).equal(Net.Reason.Full)
			t.expect(data.IndexClaimed[IndexBook.key(row.Count)]).equal(nil)
			table.clear(data.Pets)
			data.PetStorageExtra = 0
			t.expect(RewardService.claimIndex(actor, row.Count)).equal(true)
			local given: any = nil
			for _, record in data.Pets do
				if record.Id == row.Reward.Value then
					given = record
				end
			end
			t.expect(given ~= nil).truthy()
			t.expect(given.Bonded).equal(true)
			t.expect(data.Index[row.Reward.Value]).equal(true)
		end)

		local WELCOME_PATH = { "Session", "WelcomeBack" }

		t.test("Welcome Back pays the away formula once, and only after the shortest absence", function()
			local actor = fakeActor()
			local data = actor.Data :: any
			data.SavedIncome = 120
			data.Home.Tier = 1
			data.Cash = 0
			t.expect(RewardService.offerWelcome(actor, Balance.WelcomeBackMinSeconds - 1)).equal(nil)
			local _, empty = RewardService.claimWelcome(actor)
			t.expect(empty).equal(Net.Reason.Empty)
			local away = Formulas.offlineSecondsCap(1, false) / 2
			local expected = math.floor(Formulas.offlineEarnings(120, away, 1, false))
			local offer = RewardService.offerWelcome(actor, away) :: any
			t.expect(offer.Cash).equal(expected)
			t.expect(offer.Capped).equal(false)
			t.expect(StateService.get(actor, WELCOME_PATH).Cash).equal(expected)
			t.expect(RewardService.claimWelcome(actor)).equal(true)
			t.expect(EconomyService.balance(actor, "Cash")).equal(expected)
			t.expect(StateService.get(actor, WELCOME_PATH)).equal(nil)
			local _, again = RewardService.claimWelcome(actor)
			t.expect(again).equal(Net.Reason.Empty)
			t.expect(EconomyService.balance(actor, "Cash")).equal(expected)
		end)

		t.test("Welcome Back stops at the home's limit, and a bigger home earns for longer", function()
			local actor = fakeActor()
			local data = actor.Data :: any
			data.SavedIncome = 50
			data.Home.Tier = 1
			local cap = Formulas.offlineSecondsCap(1, false)
			local offer = RewardService.offerWelcome(actor, cap * 3) :: any
			t.expect(offer.Capped).equal(true)
			t.expect(offer.CapSeconds).equal(cap)
			t.expect(offer.Cash).equal(math.floor(Formulas.offlineEarnings(50, cap, 1, false)))
			data.Home.Tier = #Homes.Tiers
			local bigger = RewardService.offerWelcome(actor, cap * 3) :: any
			t.expect(bigger.CapSeconds > cap).truthy()
			t.expect(bigger.Cash > offer.Cash).truthy()
		end)

		t.test("leaving with Welcome Back unclaimed still pays it and saves the income", function()
			local actor = DataService.openSimulated("WelcomeLeaver", Vector3.zero) :: Types.Actor
			local data = actor.Data :: any
			data.Cash = 0
			data.SavedIncome = 80
			data.Pets.welcome_pet = { Id = "green_duckling", Finish = "Normal", Size = "Regular", Auras = {}, Favorite = false, Bonded = false, Paid = "none", Origin = "test", HatchedAt = 0, Slot = { Kind = "interior", Index = 1 } }
			local offer = RewardService.offerWelcome(actor, Balance.WelcomeBackMinSeconds * 2) :: any
			DataService.release(actor)
			t.expect(data.Cash).equal(offer.Cash)
			t.expect(data.SavedIncome).near(PetService.incomePerSecond(actor))
			t.expect(data.SavedIncome > 0).truthy()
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

		t.test("every gate turns a player back to its outside, facing away, out of the district", function()
			for _, gate in World.Gates do
				local spot, facing = ZoneService.gateSpot(gate.District)
				if not spot or not facing then
					error(`{gate.District}: no return spot`, 0)
				end
				local angle = math.rad(gate.FacingDeg)
				local into = Vector3.new(math.sin(angle), 0, -math.cos(angle))
				local out = Vector3.new(spot.X - gate.Position[1], 0, spot.Z - gate.Position[2])
				if out:Dot(into) > -World.GateBuild.ReturnStuds + 1 or facing:Dot(into) > -0.99 then
					error(`{gate.District}: spot {spot} facing {facing} is not outside the gate`, 0)
				end
				t.expect(ZoneService.zoneAt(spot) ~= gate.District).truthy()
			end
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

--!strict
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Net = require(Shared.Net)
local Runner = require(Shared.Tests.Runner)
local Types = require(Shared.Types)
local Balance = require(Shared.Config.Balance) :: any
local Districts = require(Shared.Config.Districts) :: any
local Events = require(Shared.Config.Events) :: any
local Upgrades = require(Shared.Config.Upgrades) :: any
local World = require(Shared.Config.World) :: any
local Services = script.Parent.Parent.Services
local ClockService = require(Services.ClockService)
local DataService = require(Services.DataService)
local EconomyService = require(Services.EconomyService)
local EggService = require(Services.EggService)

local FAKE_USER_ID = -910000
local nextFake = FAKE_USER_ID
local DISTRICT = "green"

local function fakeActor(at: Vector3): (Types.Actor, (Vector3) -> ())
	nextFake -= 1
	local position = at
	local actor: Types.Actor = {
		UserId = nextFake,
		Name = "EggFake" .. math.abs(nextFake),
		Player = nil,
		Simulated = true,
		Data = DataService.template(),
		Profile = nil,
		getPosition = function()
			return position
		end,
	}
	return actor, function(moved: Vector3)
		position = moved
	end
end

local function greenNests(): { any }
	local list = {}
	for _, row in EggService.nests() do
		if row.District == DISTRICT then
			table.insert(list, row)
		end
	end
	return list
end

local function pointOf(row: any): Vector3
	return Vector3.new(row.Point[1], row.Point[2], row.Point[3])
end

local function clockEgg(): string
	local set = Districts.ById[DISTRICT].Eggs
	return if ClockService.isNight() then set.Night else set.Day
end

return function(t: Runner.Context)
	t.describe("EggService", function()
		t.test("every nest of the green habitat is known and starts with an egg", function()
			local list = greenNests()
			t.expect(#list).equal(World.Habitats[1].Nests)
			for _, row in list do
				t.expect(row.EggId ~= nil).truthy()
			end
		end)

		t.test("every egg point sits just above its nest base", function()
			for _, base in CollectionService:GetTagged("Nest") do
				local point = base:FindFirstChild("EggPoint") :: Attachment
				local offset = point.WorldPosition - (base :: BasePart).Position
				t.expect(Vector3.new(offset.X, 0, offset.Z).Magnitude < 0.01).truthy()
				t.expect(offset.Y > 0 and offset.Y < World.HabitatBuild.Nest.EggLiftStuds + 0.01).truthy()
			end
		end)

		t.test("capacity is the base until the backpack is bought, then its value", function()
			local actor = fakeActor(Vector3.zero)
			t.expect(EggService.capacity(actor)).equal(Balance.CarryCapacityBase)
			;(actor.Data :: any).Upgrades.backpack = 2
			t.expect(EggService.capacity(actor)).equal(Upgrades.ById.backpack.Values[2])
		end)

		t.test("the egg sell price is seconds of district income times the player multiplier", function()
			local actor = fakeActor(Vector3.zero)
			local base = Districts.ById[DISTRICT].BaseIncome
			t.expect(EggService.sellPrice(actor, "green_egg")).near(Balance.EggSellSecondsOfIncome * base * EconomyService.multiplier(actor))
			;(actor.Data :: any).Rank = 2
			t.expect(EggService.sellPrice(actor, "green_egg")).near(Balance.EggSellSecondsOfIncome * base * (1 + Balance.RankCashBonusPerRank * 2))
		end)

		t.test("a full inventory sells the extra egg for cash", function()
			local actor = fakeActor(Vector3.zero)
			;(actor.Data :: any).Eggs.green_egg = { Free = Balance.EggInventoryMax, Paid = 0 }
			local added, price = EggService.addToInventory(actor, "green_egg", false)
			t.expect(added).equal(false)
			t.expect(price).near(EggService.sellPrice(actor, "green_egg"))
			t.expect((actor.Data :: any).Cash).near(price)
			t.expect(EggService.inventoryCount(actor)).equal(Balance.EggInventoryMax)
		end)

		t.test("selling by hand takes free eggs only and pays per egg", function()
			local actor = fakeActor(Vector3.zero)
			;(actor.Data :: any).Eggs.green_egg = { Free = 2, Paid = 3 }
			local ok, result = EggService.sell(actor, "green_egg", 3)
			t.expect(ok).equal(false)
			t.expect(result).equal(Net.Reason.NotFound)
			ok, result = EggService.sell(actor, "green_egg", 2)
			t.expect(ok).equal(true)
			t.expect(result.Cash).near(2 * EggService.sellPrice(actor, "green_egg"))
			t.expect((actor.Data :: any).Eggs.green_egg.Free).equal(0)
			t.expect((actor.Data :: any).Eggs.green_egg.Paid).equal(3)
		end)

		t.test("a token egg costs its row's tokens and lands in the inventory as a free egg", function()
			for _, row in Events.Play.TokenShop.Eggs do
				local actor = fakeActor(Vector3.zero)
				-- With auto incubate on, the new egg goes straight from the inventory into an incubator.
				;(actor.Data :: any).Settings.AutoIncubate = false
				local price: number = Events.Rewards[row.Price]
				EconomyService.add(actor, row.Currency, price + 1, EconomyService.Kind.Admin)
				local ok, reason = EggService.buyTokenEgg(actor, row.Egg, true)
				t.expect(ok).equal(true)
				t.expect(reason).equal(Net.Reason.Ok)
				t.expect(EconomyService.balance(actor, row.Currency)).equal(1)
				t.expect((actor.Data :: any).Eggs[row.Egg].Free).equal(1)
				t.expect((actor.Data :: any).Eggs[row.Egg].Paid).equal(0)
				ok, reason = EggService.buyTokenEgg(actor, row.Egg, true)
				t.expect(ok).equal(false)
				t.expect(reason).equal(Net.Reason.CannotAfford)
				t.expect(EconomyService.balance(actor, row.Currency)).equal(1)
			end
		end)

		t.test("a token egg is refused for other eggs, away from the desk and with a full inventory, and spends nothing", function()
			local row = Events.Play.TokenShop.Eggs[1]
			local price: number = Events.Rewards[row.Price]
			local actor = fakeActor(Vector3.zero)
			EconomyService.add(actor, row.Currency, price, EconomyService.Kind.Admin)
			local ok, reason = EggService.buyTokenEgg(actor, "royal_egg", true)
			t.expect(reason).equal(Net.Reason.NotFound)
			local desk: BasePart? = nil
			for _, point in CollectionService:GetTagged("ServicePoint") do
				if point:GetAttribute("Id") == Events.Play.TokenShop.Point then
					desk = point :: BasePart
				end
			end
			t.expect(desk ~= nil).truthy()
			local far = fakeActor((desk :: BasePart).Position + Vector3.new(0, 0, Events.Play.TokenShop.RangeStuds + 2))
			EconomyService.add(far, row.Currency, price, EconomyService.Kind.Admin)
			ok, reason = EggService.buyTokenEgg(far, row.Egg)
			t.expect(reason).equal(Net.Reason.TooFar)
			t.expect(EconomyService.balance(far, row.Currency)).equal(price)
			local near = fakeActor((desk :: BasePart).Position + Vector3.new(0, 0, Events.Play.TokenShop.RangeStuds - 2))
			EconomyService.add(near, row.Currency, price, EconomyService.Kind.Admin)
			ok = EggService.buyTokenEgg(near, row.Egg)
			t.expect(ok).equal(true)
			;(actor.Data :: any).Eggs.green_egg = { Free = Balance.EggInventoryMax, Paid = 0 }
			ok, reason = EggService.buyTokenEgg(actor, row.Egg, true)
			t.expect(reason).equal(Net.Reason.Full)
			t.expect(EconomyService.balance(actor, row.Currency)).equal(price)
		end)

		t.test("a grab is refused out of range, without the hold, from an empty nest and over capacity", function()
			local list = greenNests()
			local first, second = list[1], list[2]
			EggService.setNest(first.Key, "green_egg")
			EggService.setNest(second.Key, "green_egg")
			local actor, move = fakeActor(pointOf(first) + Vector3.new(0, 0, Balance.NestGrabRangeStuds + Balance.NestGrabRangeSlackStuds + 1))
			local ok, reason = EggService.grab(actor, first.Key, true)
			t.expect(reason).equal(Net.Reason.TooFar)
			move(pointOf(first) + Vector3.new(0, 2, 2))
			ok, reason = EggService.grab(actor, first.Key)
			t.expect(reason).equal(Net.Reason.NotReady)
			EggService.beginHold(actor, first.Key)
			ok, reason = EggService.grab(actor, first.Key)
			t.expect(reason).equal(Net.Reason.NotReady)
			ok, reason = EggService.grab(actor, "green_999", true)
			t.expect(reason).equal(Net.Reason.NotFound)
			EggService.beginHold(actor, first.Key)
			task.wait(Balance.NestGrabHoldSeconds)
			ok, reason = EggService.grab(actor, first.Key)
			t.expect(ok).equal(true)
			t.expect(#EggService.carried(actor)).equal(1)
			t.expect((actor.Data :: any).Stats.eggs_grabbed).equal(1)
			ok, reason = EggService.grab(actor, first.Key, true)
			t.expect(reason).equal(Net.Reason.Empty)
			move(pointOf(second) + Vector3.new(0, 2, 2))
			ok, reason = EggService.grab(actor, second.Key, true)
			t.expect(reason).equal(Net.Reason.Full)
			EggService.dropCarried(actor)
			EggService.setNest(first.Key, clockEgg())
			EggService.setNest(second.Key, clockEgg())
		end)

		t.test("one Golden or Meteor egg at a time, and it makes the carrier hot", function()
			local list = greenNests()
			local first, second = list[1], list[2]
			local set = Districts.ById[DISTRICT].Eggs
			EggService.setNest(first.Key, set.Golden)
			EggService.setNest(second.Key, set.Meteor)
			local actor, move = fakeActor(pointOf(first) + Vector3.new(0, 2, 2))
			;(actor.Data :: any).Upgrades.backpack = 2
			local ok = EggService.grab(actor, first.Key, true)
			t.expect(ok).equal(true)
			t.expect(EggService.isHot(actor)).equal(true)
			move(pointOf(second) + Vector3.new(0, 2, 2))
			local _, reason = EggService.grab(actor, second.Key, true)
			t.expect(reason).equal(Net.Reason.NotAllowed)
			EggService.dropCarried(actor)
			t.expect(EggService.isHot(actor)).equal(false)
			EggService.setNest(first.Key, clockEgg())
			EggService.setNest(second.Key, clockEgg())
		end)

		t.test("an empty nest refills after the respawn time with the egg of the clock", function()
			local row = greenNests()[3]
			EggService.setNest(row.Key, nil)
			EggService.refill(row.Key)
			local function eggAt(): string?
				for _, entry in EggService.nests() do
					if entry.Key == row.Key then
						return entry.EggId
					end
				end
				return nil
			end
			t.expect(eggAt()).equal(nil)
			ClockService.advance(Balance.NestRespawnSeconds)
			t.expect(eggAt()).equal(clockEgg())
		end)

		t.test("a returned egg goes to an empty nest of its district", function()
			local list = greenNests()
			local row = list[4]
			EggService.setNest(row.Key, "green_egg")
			local actor = fakeActor(pointOf(row) + Vector3.new(0, 2, 2))
			t.expect(EggService.grab(actor, row.Key, true)).equal(true)
			t.expect(EggService.returnCarried(actor)).equal(1)
			t.expect(#EggService.carried(actor)).equal(0)
			local found = false
			for _, entry in EggService.nests() do
				if entry.Key == row.Key then
					found = entry.EggId == "green_egg"
				end
			end
			t.expect(found).equal(true)
			EggService.setNest(row.Key, clockEgg())
		end)

		t.test("a dropped Golden egg goes back to its nest over the plain egg that refilled it", function()
			local list = greenNests()
			local row = list[6]
			local golden = Districts.ById[DISTRICT].Eggs.Golden
			EggService.setNest(row.Key, golden)
			local actor = fakeActor(pointOf(row) + Vector3.new(0, 2, 2))
			t.expect(EggService.grab(actor, row.Key, true)).equal(true)
			local key = EggService.dropHot(actor)
			t.expect(key ~= nil).truthy()
			EggService.setNest(row.Key, clockEgg())
			EggService.returnDrop(key :: string)
			local back, dropLeft = false, false
			for _, entry in EggService.nests() do
				if entry.Key == row.Key then
					back = entry.EggId == golden
				end
			end
			for _, entry in EggService.drops() do
				if entry.Key == key then
					dropLeft = true
				end
			end
			t.expect(back).equal(true)
			t.expect(dropLeft).equal(false)
			EggService.setNest(row.Key, clockEgg())
		end)

		t.test("dawn leaves exactly one Golden nest in the habitat", function()
			if not Events.GoldenNestAtDawn then
				return
			end
			local list = greenNests()
			local golden = Districts.ById[DISTRICT].Eggs.Golden
			EggService.setNest(list[7].Key, golden)
			EggService.setNest(list[8].Key, golden)
			EggService.goldenAtDawn()
			local count = 0
			for _, entry in greenNests() do
				if entry.EggId == golden then
					count += 1
					EggService.setNest(entry.Key, clockEgg())
				end
			end
			t.expect(count).equal(1)
		end)

		t.test("delivery moves carried and trunk eggs into the inventory", function()
			local list = greenNests()
			local row = list[5]
			EggService.setNest(row.Key, "green_egg")
			local actor = fakeActor(pointOf(row) + Vector3.new(0, 2, 2))
			;(actor.Data :: any).Settings.AutoIncubate = false
			t.expect(EggService.grab(actor, row.Key, true)).equal(true)
			;(actor.Data :: any).Trunk = { green_egg_night = 2 }
			local result = EggService.deliver(actor)
			t.expect(result.Delivered).equal(3)
			t.expect(result.Sold).equal(0)
			t.expect((actor.Data :: any).Eggs.green_egg.Free).equal(1)
			t.expect((actor.Data :: any).Eggs.green_egg_night.Free).equal(2)
			t.expect(next((actor.Data :: any).Trunk)).equal(nil)
			t.expect(#EggService.carried(actor)).equal(0)
			EggService.setNest(row.Key, clockEgg())
		end)
	end)
end

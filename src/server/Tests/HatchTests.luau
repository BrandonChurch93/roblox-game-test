--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Formulas = require(Shared.Formulas)
local Fuse = require(Shared.Fuse)
local Runner = require(Shared.Tests.Runner)
local Types = require(Shared.Types)
local Balance = require(Shared.Config.Balance) :: any
local Districts = require(Shared.Config.Districts) :: any
local Eggs = require(Shared.Config.Eggs) :: any
local Finishes = require(Shared.Config.Finishes) :: any
local Events = require(Shared.Config.Events) :: any
local Homes = require(Shared.Config.Homes) :: any
local Monetization = require(Shared.Config.Monetization) :: any
local Pets = require(Shared.Config.Pets) :: any
local Upgrades = require(Shared.Config.Upgrades) :: any
local Services = script.Parent.Parent.Services
local ClockService = require(Services.ClockService)
local DataService = require(Services.DataService)
local EconomyService = require(Services.EconomyService)
local IncubatorService = require(Services.IncubatorService)
local PetService = require(Services.PetService)
local PolicyFlags = require(Services.PolicyFlags)
local StateService = require(Services.StateService)

local FAKE_USER_ID = -920000
local nextFake = FAKE_USER_ID

local function fakeActor(restricted: boolean?): Types.Actor
	nextFake -= 1
	local actor: Types.Actor = {
		UserId = nextFake,
		Name = "HatchFake" .. math.abs(nextFake),
		Player = nil,
		Simulated = true,
		Data = DataService.template(),
		Profile = nil,
		getPosition = function()
			return nil
		end,
	}
	PolicyFlags.setForTest(actor, { PaidRandomRestricted = restricted == true })
	StateService.set(actor, { "Settings", "AutoIncubate" }, false)
	return actor
end

local function data(actor: Types.Actor): any
	return actor.Data :: any
end

local function giveEggs(actor: Types.Actor, eggId: string, free: number, paid: number)
	StateService.set(actor, { "Eggs", eggId }, { Free = free, Paid = paid })
end

local function record(petId: string): Types.PetRecord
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
		Slot = nil,
	}
end

local function finishNow(actor: Types.Actor, index: number)
	local entry = table.clone(data(actor).Incubators[index])
	entry.StartedAt = ClockService.now() - entry.Duration - 1
	StateService.set(actor, { "Incubators", index }, entry)
end

return function(t: Runner.Context)
	t.describe("Incubators", function()
		t.test("the incubator count is the tier's, plus the pass, plus membership", function()
			local actor = fakeActor()
			local base = Homes.Tiers[1].Incubators
			t.expect(IncubatorService.slotCount(actor)).equal(base)
			data(actor).Purchases.GiftedPasses.incubators = true
			t.expect(IncubatorService.slotCount(actor)).equal(base + Balance.PassExtraIncubators)
			StateService.set(actor, { "Session", "Member" }, true)
			t.expect(IncubatorService.slotCount(actor)).equal(base + Balance.PassExtraIncubators + Monetization.Subscription.ExtraIncubators)
			IncubatorService.ensureSlots(actor)
			t.expect(#data(actor).Incubators).equal(IncubatorService.slotCount(actor))
		end)

		t.test("hatch time multiplies Warm Lamps, Fast Hatch and rain", function()
			local actor = fakeActor()
			local base = Eggs.ById.green_egg.HatchSeconds
			t.expect(IncubatorService.duration(actor, "green_egg")).near(base)
			data(actor).Upgrades.hatch_speed = 2
			local lamps = 1 - Upgrades.ById.hatch_speed.Values[2] / 100
			t.expect(IncubatorService.duration(actor, "green_egg")).near(base * lamps)
			data(actor).Purchases.GiftedPasses.fast_hatch = true
			t.expect(IncubatorService.duration(actor, "green_egg")).near(base * lamps * Balance.FastHatchFactor)
			local weather = StateService.getWorld({ "Weather" })
			StateService.setWorld({ "Weather" }, "rain")
			local rainy = IncubatorService.duration(actor, "green_egg")
			StateService.setWorld({ "Weather" }, weather)
			t.expect(rainy).near(base * lamps * Balance.FastHatchFactor * (1 - Events.RainHatchSpeedBonus))
		end)

		t.test("the very first egg hatches at once and the next one takes its time", function()
			local actor = fakeActor()
			giveEggs(actor, "green_egg", 2, 0)
			t.expect(IncubatorService.incubate(actor, "green_egg")).truthy()
			t.expect(IncubatorService.incubate(actor, "green_egg")).truthy()
			t.expect(data(actor).Incubators[1].Duration).equal(0)
			t.expect(data(actor).Incubators[2].Duration).near(IncubatorService.duration(actor, "green_egg"))
			t.expect(data(actor).Eggs.green_egg.Free).equal(0)
		end)

		t.test("incubating needs the egg and a free incubator", function()
			local actor = fakeActor()
			local ok, reason = IncubatorService.incubate(actor, "green_egg")
			t.expect(ok).equal(false)
			t.expect(reason).equal("not_found")
			giveEggs(actor, "green_egg", 3, 0)
			IncubatorService.incubate(actor, "green_egg")
			IncubatorService.incubate(actor, "green_egg")
			ok, reason = IncubatorService.incubate(actor, "green_egg")
			t.expect(ok).equal(false)
			t.expect(reason).equal("full")
		end)

		t.test("auto incubate puts contested and premium eggs first, then the higher district", function()
			local actor = fakeActor()
			data(actor).Stats.eggs_hatched = 1
			giveEggs(actor, "green_egg", 2, 0)
			giveEggs(actor, "boardwalk_egg", 1, 0)
			giveEggs(actor, "green_egg_golden", 1, 0)
			t.expect(IncubatorService.autoOrder(actor)[1]).equal("green_egg_golden")
			t.expect(IncubatorService.autoOrder(actor)[2]).equal("boardwalk_egg")
			StateService.set(actor, { "Settings", "AutoIncubate" }, true)
			IncubatorService.autoFill(actor)
			t.expect(data(actor).Incubators[1].EggId).equal("green_egg_golden")
			t.expect(data(actor).Incubators[2].EggId).equal("boardwalk_egg")
			t.expect(data(actor).Eggs.green_egg.Free).equal(2)
		end)

		t.test("a restricted player's eggs bought with Robux wait", function()
			local actor = fakeActor(true)
			giveEggs(actor, "royal_egg", 0, 2)
			t.expect(#IncubatorService.autoOrder(actor)).equal(0)
			local ok = IncubatorService.incubate(actor, "royal_egg")
			t.expect(ok).equal(false)
			PolicyFlags.setForTest(actor, { PaidRandomRestricted = false })
			t.expect(IncubatorService.incubate(actor, "royal_egg")).truthy()
			t.expect(data(actor).Incubators[1].Paid).equal(true)
			finishNow(actor, 1)
			PolicyFlags.setForTest(actor, { PaidRandomRestricted = true })
			local revealed, reason = IncubatorService.reveal(actor, 1)
			t.expect(revealed).equal(false)
			t.expect(reason).equal("not_allowed")
		end)

		t.test("the Paid mark is egg for a Robux egg, luck with bought luck, none otherwise", function()
			local actor = fakeActor()
			t.expect(IncubatorService.roll(actor, "green_egg", true).Paid).equal("egg")
			t.expect(IncubatorService.roll(actor, "green_egg", false).Paid).equal("none")
			data(actor).Rank = 1
			t.expect(IncubatorService.roll(actor, "green_egg", false).Paid).equal("luck")
			PolicyFlags.setForTest(actor, { PaidRandomRestricted = true })
			local roll = IncubatorService.roll(actor, "green_egg", false)
			t.expect(roll.Paid).equal("none")
			t.expect(roll.Bought).equal(0)
		end)

		t.test("luck adds the charm, rank and pass to bought luck", function()
			local actor = fakeActor()
			data(actor).Upgrades.lucky_charm = 3
			data(actor).Rank = 2
			data(actor).Purchases.GiftedPasses.lucky_hatcher = true
			local total, bought = IncubatorService.luck(actor)
			local want = Formulas.luck({ charmPercent = Upgrades.ById.lucky_charm.Values[3], rank = 2, luckyHatcher = true, globalBonus = Balance.GlobalLuckBonus })
			t.expect(total).near(want)
			t.expect(bought > 0).truthy()
		end)

		t.test("the Details table sums to 100 for every egg, at base luck and with luck", function()
			local actor = fakeActor()
			for _, rank in { 0, 3 } do
				data(actor).Rank = rank
				for eggId, egg in Eggs.ById do
					local details = IncubatorService.details(actor, eggId) :: any
					local sum = 0
					for _, row in details.Rows do
						sum += row.Percent
						t.expect(Pets.ById[row.Pet].District).equal(egg.District)
					end
					t.expect(sum).near(100, 1e-6)
					local finishes = 0
					for _, row in details.Finish do
						finishes += row.Percent
					end
					t.expect(finishes <= 100).truthy()
				end
			end
			t.expect(IncubatorService.details(actor, "no_egg")).equal(nil)
		end)

		t.test("a reveal creates the pet, fills the Index, counts the stats and frees the incubator", function()
			local actor = fakeActor()
			giveEggs(actor, "green_egg_night", 1, 0)
			IncubatorService.incubate(actor, "green_egg_night")
			local ok, hatch = IncubatorService.reveal(actor, 1)
			t.expect(ok).truthy()
			local pet = PetService.get(actor, hatch.Uid) :: Types.PetRecord
			t.expect(pet.Id).equal(hatch.Pet)
			t.expect(pet.Origin).equal("hatched")
			t.expect(pet.Slot and pet.Slot.Kind).equal("interior")
			t.expect(hatch.New).equal(true)
			t.expect(data(actor).Index[hatch.Pet]).equal(true)
			t.expect(data(actor).Stats.eggs_hatched).equal(1)
			t.expect(data(actor).Stats.night_eggs_hatched).equal(1)
			t.expect(data(actor).Incubators[1]).equal(false)
		end)

		t.test("an unfinished egg does not reveal", function()
			local actor = fakeActor()
			data(actor).Stats.eggs_hatched = 1
			giveEggs(actor, "green_egg", 1, 0)
			IncubatorService.incubate(actor, "green_egg")
			local ok, reason = IncubatorService.reveal(actor, 1)
			t.expect(ok).equal(false)
			t.expect(reason).equal("not_ready")
		end)

		t.test("a grabbed egg from a further district raises Reach, a Robux egg does not", function()
			local actor = fakeActor()
			giveEggs(actor, "boardwalk_egg", 1, 0)
			IncubatorService.incubate(actor, "boardwalk_egg")
			IncubatorService.reveal(actor, 1)
			t.expect(data(actor).Reach).equal(2)
			local other = fakeActor()
			giveEggs(other, "boardwalk_egg", 0, 1)
			IncubatorService.incubate(other, "boardwalk_egg")
			IncubatorService.reveal(other, 1)
			t.expect(data(other).Reach).equal(1)
		end)

		t.test("a full storage blocks the reveal", function()
			local actor = fakeActor()
			data(actor).PetStorageExtra = -Balance.PetStorageBase
			for _ = 1, Homes.Tiers[1].InteriorSlots do
				PetService.add(actor, record("green_duckling"))
			end
			t.expect(PetService.hasRoom(actor)).equal(false)
			giveEggs(actor, "green_egg", 1, 0)
			IncubatorService.incubate(actor, "green_egg")
			local ok, reason = IncubatorService.reveal(actor, 1)
			t.expect(ok).equal(false)
			t.expect(reason).equal("full")
		end)

		t.test("the hatch distribution over 200,000 rolls sits inside 3 standard errors at luck 1 and 3", function()
			local rng = Random.new(20261206)
			local rolls = 200000
			for _, luck in { 1, 3 } do
				local _, odds = Formulas.adjustedOdds("green_egg", luck)
				local want: { [string]: number } = {}
				for _, entry in odds do
					local rarity = Pets.ById[entry.pet].Rarity
					want[rarity] = (want[rarity] or 0) + entry.percent / 100
				end
				local counts: { [string]: number } = {}
				for _ = 1, rolls do
					local rarity = Pets.ById[Formulas.rollPet("green_egg", luck, rng)].Rarity
					counts[rarity] = (counts[rarity] or 0) + 1
				end
				for rarity, p in want do
					local expected = rolls * p
					local se = math.sqrt(rolls * p * (1 - p))
					t.expect(math.abs((counts[rarity] or 0) - expected) <= 3 * se).truthy()
				end
			end
		end)
	end)

	t.describe("Home slots", function()
		t.test("every pet point and egg point of every home template sits over its own base", function()
			local homes = game:GetService("ServerStorage"):FindFirstChild("Assets")
			homes = homes and homes:FindFirstChild("Homes")
			t.expect(homes ~= nil).truthy()
			local checked = 0
			for _, item in (homes :: Instance):GetDescendants() do
				if item:IsA("Attachment") and (item.Name == "PetPoint" or item.Name == "EggPoint") then
					local base = item.Parent :: BasePart
					local offset = item.WorldPosition - base.Position
					t.expect(Vector3.new(offset.X, 0, offset.Z).Magnitude < 0.01).truthy()
					t.expect(offset.Y >= 0 and offset.Y < 5).truthy()
					checked += 1
				end
			end
			t.expect(checked > 0).truthy()
		end)
	end)

	t.describe("Pets", function()
		t.test("a new pet takes the first free interior slot, then storage", function()
			local actor = fakeActor()
			local interior = Homes.Tiers[1].InteriorSlots
			for index = 1, interior do
				local uid = PetService.add(actor, record("green_duckling")) :: string
				local pet = PetService.get(actor, uid) :: Types.PetRecord
				t.expect(pet.Slot and pet.Slot.Index).equal(index)
			end
			local uid = PetService.add(actor, record("green_koi")) :: string
			t.expect((PetService.get(actor, uid) :: Types.PetRecord).Slot).equal(nil)
			t.expect(PetService.storageCount(actor)).equal(1)
		end)

		t.test("placing on a taken slot swaps the two pets", function()
			local actor = fakeActor()
			local a = PetService.add(actor, record("green_duckling")) :: string
			local b = PetService.add(actor, record("green_koi")) :: string
			t.expect(PetService.place(actor, b, "interior", 1)).truthy()
			t.expect((PetService.get(actor, b) :: any).Slot.Index).equal(1)
			t.expect((PetService.get(actor, a) :: any).Slot.Index).equal(2)
			t.expect(PetService.place(actor, a, "showcase", 1)).truthy()
			t.expect((PetService.get(actor, a) :: any).Slot.Kind).equal("showcase")
			local ok, reason = PetService.place(actor, a, "showcase", PetService.slotCount(actor, "showcase") + 1)
			t.expect(ok).equal(false)
			t.expect(reason).equal("not_allowed")
		end)

		t.test("income sums placed pets only, with the showcase bonus, times the player multiplier", function()
			local actor = fakeActor()
			local a = PetService.add(actor, record("green_duckling")) :: string
			local b = PetService.add(actor, record("green_koi")) :: string
			PetService.place(actor, b, "showcase", 1)
			PetService.store(actor, PetService.add(actor, record("green_mallard")) :: string)
			local want = (Formulas.petIncome("green_duckling", 1, "Normal", "Regular", {}, false)
				+ Formulas.petIncome("green_koi", 1, "Normal", "Regular", {}, true))
				* EconomyService.multiplier(actor)
			t.expect(PetService.incomePerSecond(actor)).near(want)
			t.expect(a ~= b).truthy()
		end)

		t.test("selling pays seconds of income and refuses favorites and bonded pets", function()
			local actor = fakeActor()
			local a = PetService.add(actor, record("green_duckling")) :: string
			local price = Formulas.petSellPrice(Formulas.petIncome("green_duckling", 1, "Normal", "Regular", {}, false), EconomyService.multiplier(actor))
			local cash = data(actor).Cash
			local ok, result = PetService.sell(actor, { a })
			t.expect(ok).truthy()
			t.expect(result.Cash).near(price)
			t.expect(data(actor).Cash).near(cash + price)
			t.expect(PetService.get(actor, a)).equal(nil)
			local b = PetService.add(actor, record("green_koi")) :: string
			PetService.favorite(actor, b, true)
			t.expect(PetService.sell(actor, { b })).equal(false)
			local bonded = record("green_koi")
			bonded.Bonded = true
			local c = PetService.add(actor, bonded) :: string
			t.expect(PetService.sell(actor, { c })).equal(false)
		end)

		t.test("storing needs room in storage", function()
			local actor = fakeActor()
			data(actor).PetStorageExtra = -Balance.PetStorageBase
			local a = PetService.add(actor, record("green_duckling")) :: string
			local ok, reason = PetService.store(actor, a)
			t.expect(ok).equal(false)
			t.expect(reason).equal("full")
		end)

		t.test("a pet past the owner's Reach earns at the Reach, and more once they reach its district", function()
			local actor = fakeActor()
			local far = record("harbor_sardine")
			local capped = Formulas.petIncome("harbor_sardine", 1, "Normal", "Regular", {}, false)
			t.expect(Formulas.effectiveDistrictOrder("harbor_sardine", 1)).equal(1)
			local uid = PetService.add(actor, far) :: string
			t.expect(PetService.income(actor, PetService.get(actor, uid) :: Types.PetRecord)).near(capped)
			StateService.set(actor, { "Reach" }, Districts.ById[Pets.ById.harbor_sardine.District].Order)
			t.expect(PetService.income(actor, PetService.get(actor, uid) :: Types.PetRecord) > capped).truthy()
		end)
	end)

	local FUSE = Finishes.FuseCount

	local function addMany(actor: Types.Actor, petId: string, count: number, change: ((Types.PetRecord, number) -> ())?): { string }
		local list = {}
		for index = 1, count do
			local pet = record(petId)
			if change then
				change(pet, index)
			end
			table.insert(list, PetService.add(actor, pet) :: string)
		end
		return list
	end

	t.describe("Fusing", function()
		t.test("matching pets fuse into one of the next finish, keeping id and size", function()
			local actor = fakeActor()
			local list = addMany(actor, "green_duckling", FUSE, function(pet)
				pet.Size = "Big"
			end)
			local ok, result = PetService.fuse(actor, list)
			t.expect(ok).truthy()
			local fused = PetService.get(actor, result.Uid) :: Types.PetRecord
			t.expect(fused.Id).equal("green_duckling")
			t.expect(fused.Finish).equal(Finishes.Finishes[2].Id)
			t.expect(fused.Size).equal("Big")
			t.expect(fused.Origin).equal(Fuse.Origin)
			for _, uid in list do
				t.expect(PetService.get(actor, uid)).equal(nil)
			end
			t.expect(data(actor).Stats.pets_fused).equal(1)
		end)

		t.test("each finish fuses into the next, and the top finish does not fuse", function()
			for index = 1, #Finishes.Finishes - 1 do
				t.expect(Fuse.nextFinish(Finishes.Finishes[index].Id)).equal(Finishes.Finishes[index + 1].Id)
			end
			local top = Finishes.Finishes[#Finishes.Finishes].Id
			t.expect(Fuse.nextFinish(top)).equal(nil)
			local actor = fakeActor()
			local list = addMany(actor, "green_duckling", FUSE, function(pet)
				pet.Finish = top
			end)
			t.expect(PetService.fuse(actor, list)).equal(false)
			t.expect(PetService.get(actor, list[1]) ~= nil).truthy()
		end)

		t.test("auras are dropped in a fuse", function()
			local actor = fakeActor()
			local list = addMany(actor, "green_duckling", FUSE, function(pet)
				pet.Auras = { Finishes.Auras[1].Id }
			end)
			local _, result = PetService.fuse(actor, list)
			t.expect(#(PetService.get(actor, result.Uid) :: Types.PetRecord).Auras).equal(0)
		end)

		t.test("mismatched id, finish or size, or the wrong count, is refused", function()
			local actor = fakeActor()
			local changes: { (Types.PetRecord) -> () } = {
				function(pet)
					pet.Id = "green_koi"
				end,
				function(pet)
					pet.Finish = Finishes.Finishes[2].Id
				end,
				function(pet)
					pet.Size = "Huge"
				end,
			}
			for _, change in changes do
				local list = addMany(actor, "green_duckling", FUSE, function(pet, index)
					if index == FUSE then
						change(pet)
					end
				end)
				t.expect(PetService.fuse(actor, list)).equal(false)
				t.expect(PetService.get(actor, list[1]) ~= nil).truthy()
			end
			local short = addMany(actor, "green_duckling", FUSE - 1)
			t.expect(PetService.fuse(actor, short)).equal(false)
			local twice = addMany(actor, "green_duckling", FUSE - 1)
			table.insert(twice, twice[1])
			t.expect(PetService.fuse(actor, twice)).equal(false)
		end)

		t.test("bonded and favorite pets are refused", function()
			local actor = fakeActor()
			local bonded = addMany(actor, "green_duckling", FUSE, function(pet, index)
				pet.Bonded = index == 1
			end)
			t.expect(PetService.fuse(actor, bonded)).equal(false)
			local favorite = addMany(actor, "green_duckling", FUSE)
			PetService.favorite(actor, favorite[2], true)
			t.expect(PetService.fuse(actor, favorite)).equal(false)
			t.expect(PetService.get(actor, favorite[2]) ~= nil).truthy()
		end)

		t.test("the fused pet carries the strongest Paid mark", function()
			local cases: { { marks: { Types.PaidMark }, want: Types.PaidMark } } = {
				{ marks = { "egg", "egg", "egg" }, want = "egg" },
				{ marks = { "luck", "none", "none" }, want = "luck" },
				{ marks = { "none", "luck", "luck" }, want = "luck" },
				{ marks = { "none", "none", "none" }, want = "none" },
				{ marks = { "egg", "luck", "none" }, want = "egg" },
			}
			for _, case in cases do
				local actor = fakeActor()
				local list = addMany(actor, "green_duckling", FUSE, function(pet, index)
					pet.Paid = case.marks[(index - 1) % #case.marks + 1]
				end)
				local ok, result = PetService.fuse(actor, list)
				t.expect(ok).truthy()
				t.expect((PetService.get(actor, result.Uid) :: Types.PetRecord).Paid).equal(case.want)
			end
		end)

		t.test("the fused pet takes a slot its sources held, and a follower's place", function()
			local actor = fakeActor()
			local list = addMany(actor, "green_duckling", FUSE)
			PetService.place(actor, list[2], "showcase", 1)
			PetService.setFollowers(actor, { list[3] })
			local _, result = PetService.fuse(actor, list)
			local fused = PetService.get(actor, result.Uid) :: Types.PetRecord
			t.expect(fused.Slot ~= nil).truthy()
			t.expect(data(actor).Followers[1]).equal(result.Uid)
			t.expect(#data(actor).Followers).equal(1)
		end)
	end)

	t.describe("Followers", function()
		t.test("the follower cap is the base, plus the Entourage pass, plus membership", function()
			local actor = fakeActor()
			t.expect(PetService.followerCap(actor)).equal(Balance.FollowerSlotsBase)
			data(actor).Purchases.GiftedPasses.entourage = true
			t.expect(PetService.followerCap(actor)).equal(Balance.FollowerSlotsBase + Balance.PassExtraFollowers)
			StateService.set(actor, { "Session", "Member" }, true)
			t.expect(PetService.followerCap(actor)).equal(Balance.FollowerSlotsBase + Balance.PassExtraFollowers + Monetization.Subscription.ExtraFollowers)
		end)

		t.test("followers must be owned, unique and within the cap", function()
			local actor = fakeActor()
			local list = addMany(actor, "green_duckling", Balance.FollowerSlotsBase + 1)
			t.expect(PetService.setFollowers(actor, { list[1], list[1] })).equal(false)
			t.expect(PetService.setFollowers(actor, { "nobody" })).equal(false)
			t.expect(PetService.setFollowers(actor, list)).equal(false)
			table.remove(list)
			t.expect(PetService.setFollowers(actor, list)).truthy()
			t.expect(#data(actor).Followers).equal(Balance.FollowerSlotsBase)
			t.expect(PetService.setFollowers(actor, {})).truthy()
			t.expect(#data(actor).Followers).equal(0)
		end)

		t.test("a sold pet stops following, and a lapsed pass trims the list", function()
			local actor = fakeActor()
			data(actor).Purchases.GiftedPasses.entourage = true
			local list = addMany(actor, "green_duckling", Balance.FollowerSlotsBase + 1)
			t.expect(PetService.setFollowers(actor, list)).truthy()
			PetService.sell(actor, { list[1] })
			t.expect(table.find(data(actor).Followers, list[1])).equal(nil)
			StateService.set(actor, { "Followers" }, list)
			data(actor).Purchases.GiftedPasses.entourage = nil
			PetService.refresh(actor)
			t.expect(#data(actor).Followers).equal(Balance.FollowerSlotsBase)
		end)
	end)
end

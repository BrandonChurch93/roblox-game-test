--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Runner = require(Shared.Tests.Runner)
local ShopRules = require(Shared.ShopRules)
local Signal = require(Shared.Signal)
local Types = require(Shared.Types)
local Balance = require(Shared.Config.Balance) :: any
local Monetization = require(Shared.Config.Monetization) :: any
local Season = require(Shared.Config.Season) :: any
local Sprint = require(Shared.Config.Sprint) :: any
local Services = script.Parent.Parent:WaitForChild("Services")
local DataService = require(Services.DataService)
local EconomyService = require(Services.EconomyService)
local EggService = require(Services.EggService)
local IncubatorService = require(Services.IncubatorService)
local MonetizationService = require(Services.MonetizationService)
local PetService = require(Services.PetService)
local PolicyFlags = require(Services.PolicyFlags)
local SeasonService = require(Services.SeasonService)
local SettingsService = require(Services.SettingsService)
local StateService = require(Services.StateService)
local VehicleService = require(Services.VehicleService)

local SHORT_WAIT = 0.3
local GRANTED = MonetizationService.GRANTED
local NOT_PROCESSED = MonetizationService.NOT_PROCESSED

local function deepCopy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, child in value do
		copy[key] = deepCopy(child)
	end
	return copy
end

-- A profile whose save lands at once, or (lands = false) never until the test fires OnAfterSave itself.
local function fakeProfile(lands: boolean): any
	local afterSave = Signal.new()
	local profile: any = {
		Data = DataService.template(),
		LastSavedData = DataService.template(),
		OnAfterSave = afterSave,
		Saves = 0,
	}
	function profile.Save(self: any)
		self.Saves += 1
		if lands then
			self.LastSavedData = deepCopy(self.Data)
			afterSave:Fire(self.LastSavedData)
		end
	end
	return profile
end

local function context(fields: { [string]: any }?): ShopRules.Context
	local made: any = {
		Enabled = true,
		Known = true,
		Restricted = false,
		SubscriptionAllowed = true,
		Passes = {},
		Member = false,
		ProductCounts = {},
		StarterPack = false,
		EggCount = 0,
		SprintLevel = 0,
		Season = DataService.newSeasonEntry(),
		HatchLongest = nil,
		HasPlot = true,
	}
	for key, value in fields or {} do
		made[key] = value
	end
	return made
end

local function item(id: string): ShopRules.Item
	return ShopRules.item(id) :: ShopRules.Item
end

local function buyer(name: string): Types.Actor
	local actor = DataService.openSimulated(name, Vector3.new(0, 10, 0)) :: Types.Actor
	PolicyFlags.setForTest(actor, { PaidRandomRestricted = false, TradingAllowed = true, Known = true })
	return actor
end

local function run(body: (Types.Actor) -> ())
	local actor = buyer("ShopBuyer")
	local ok, failure = pcall(body, actor)
	DataService.release(actor)
	if not ok then
		error(failure, 0)
	end
end

return function(t: Runner.Context)
	t.describe("Receipts", function()
		t.test("the same purchase id twice grants once", function()
			local profile = fakeProfile(true)
			local grants = 0
			local function grant()
				grants += 1
				return true
			end
			t.expect(MonetizationService.settle({ Profile = profile, PurchaseId = "p1", Grant = grant, WaitSeconds = SHORT_WAIT })).equal(GRANTED)
			t.expect(MonetizationService.settle({ Profile = profile, PurchaseId = "p1", Grant = grant, WaitSeconds = SHORT_WAIT })).equal(GRANTED)
			t.expect(grants).equal(1)
			t.expect(#profile.Data.Purchases.ReceiptIds).equal(1)
		end)

		t.test("no profile answers not processed yet and grants nothing", function()
			local grants = 0
			local result = MonetizationService.settle({
				Profile = nil,
				PurchaseId = "p2",
				Grant = function()
					grants += 1
					return true
				end,
			})
			t.expect(result).equal(NOT_PROCESSED)
			t.expect(grants).equal(0)
		end)

		t.test("a save that never lands answers not processed; the retry after the save answers granted; one grant", function()
			local profile = fakeProfile(false)
			local grants = 0
			local function grant()
				grants += 1
				return true
			end
			t.expect(MonetizationService.settle({ Profile = profile, PurchaseId = "p3", Grant = grant, WaitSeconds = SHORT_WAIT })).equal(NOT_PROCESSED)
			t.expect(grants).equal(1)
			t.expect(table.find(profile.Data.Purchases.ReceiptIds, "p3") ~= nil).equal(true)
			profile.LastSavedData = deepCopy(profile.Data)
			profile.OnAfterSave:Fire(profile.LastSavedData)
			t.expect(MonetizationService.settle({ Profile = profile, PurchaseId = "p3", Grant = grant, WaitSeconds = SHORT_WAIT })).equal(GRANTED)
			t.expect(grants).equal(1)
		end)

		t.test("a retry while the save is still out waits on the same grant instead of granting again", function()
			local profile = fakeProfile(false)
			local grants = 0
			local function grant()
				grants += 1
				return true
			end
			MonetizationService.settle({ Profile = profile, PurchaseId = "p4", Grant = grant, WaitSeconds = SHORT_WAIT })
			local landed = false
			task.delay(SHORT_WAIT / 3, function()
				profile.LastSavedData = deepCopy(profile.Data)
				profile.OnAfterSave:Fire(profile.LastSavedData)
				landed = true
			end)
			t.expect(MonetizationService.settle({ Profile = profile, PurchaseId = "p4", Grant = grant, WaitSeconds = SHORT_WAIT * 3 })).equal(GRANTED)
			t.expect(landed).equal(true)
			t.expect(grants).equal(1)
		end)

		t.test("a grant that fails answers not processed and records no id", function()
			local profile = fakeProfile(true)
			local result = MonetizationService.settle({
				Profile = profile,
				PurchaseId = "p5",
				Grant = function()
					return false
				end,
				WaitSeconds = SHORT_WAIT,
			})
			t.expect(result).equal(NOT_PROCESSED)
			t.expect(#profile.Data.Purchases.ReceiptIds).equal(0)
		end)

		t.test("ReceiptIds never grows past ReceiptHistoryMax", function()
			local profile = fakeProfile(true)
			for index = 1, Balance.ReceiptHistoryMax do
				table.insert(profile.Data.Purchases.ReceiptIds, `old_{index}`)
			end
			for index = 1, 3 do
				MonetizationService.settle({
					Profile = profile,
					PurchaseId = `new_{index}`,
					Grant = function()
						return true
					end,
					WaitSeconds = SHORT_WAIT,
				})
			end
			t.expect(#profile.Data.Purchases.ReceiptIds).equal(Balance.ReceiptHistoryMax)
			t.expect(profile.Data.Purchases.ReceiptIds[Balance.ReceiptHistoryMax]).equal("new_3")
		end)
	end)

	t.describe("Shop rules", function()
		t.test("a restricted player, and one whose policy is unknown, sees no paid random item", function()
			for _, ctx in { context({ Restricted = true }), context({ Known = false }) } do
				for _, row in Monetization.Products do
					local hidden = ShopRules.isHidden(item(row.Id), ctx)
					t.expect(hidden).equal(row.IsPaidRandom == true)
				end
				for _, row in Monetization.Passes do
					t.expect(ShopRules.isHidden(item(row.Id), ctx)).equal(row.IsPaidRandomModifier == true)
				end
			end
			for _, row in Monetization.Products do
				t.expect(ShopRules.isHidden(item(row.Id), context())).equal(false)
			end
		end)

		t.test("nothing flagged can be gifted, and every gift names a pass", function()
			for _, row in Monetization.Products do
				if row.Giftable then
					t.expect(row.Kind).equal("gift_pass")
					t.expect(ShopRules.pass(row.Payload) ~= nil).equal(true)
					t.expect(ShopRules.isPaidRandom(item(row.Id))).equal(false)
				end
			end
		end)

		t.test("switched off or without an id, every item reads Off", function()
			for _, row in Monetization.Products do
				t.expect(ShopRules.blocker(item(row.Id), context({ Enabled = false }))).equal(ShopRules.Reason.Off)
				t.expect(ShopRules.blocker(item(row.Id), context()) ~= nil).equal(true)
			end
		end)

		t.test("refusals before the prompt", function()
			local reason = ShopRules.Reason
			t.expect(ShopRules.ruleBlocker(item("royal_egg_10"), context({ EggCount = Balance.EggInventoryMax - 9 }))).equal(reason.Full)
			t.expect(ShopRules.ruleBlocker(item("royal_egg_10"), context({ EggCount = Balance.EggInventoryMax - 10 }))).equal(nil)
			t.expect(ShopRules.ruleBlocker(item("sprint_shake"), context({ SprintLevel = Sprint.MaxLevel }))).equal(reason.MaxLevel)
			t.expect(ShopRules.ruleBlocker(item("showcase_slot"), context({ ProductCounts = { showcase_slot = Monetization.ProductLimits.showcase_slot } }))).equal(reason.Limit)
			t.expect(ShopRules.ruleBlocker(item("starter_pack"), context({ StarterPack = true }))).equal(reason.Owned)
			t.expect(ShopRules.ruleBlocker(item("vip"), context({ Passes = { vip = true } }))).equal(reason.Owned)
			t.expect(ShopRules.ruleBlocker(item("hatch_now_1"), context())).equal(reason.NothingToHatch)
			t.expect(ShopRules.ruleBlocker(item("lockdown"), context({ HasPlot = false }))).equal(reason.NoPlot)
			local full = DataService.newSeasonEntry()
			full.BoughtTiers = Season.Tiers - 5
			t.expect(ShopRules.ruleBlocker(item("bay_pass_tiers"), context({ Season = full }))).equal(reason.NoRoom)
			local premium = DataService.newSeasonEntry()
			premium.Premium = true
			t.expect(ShopRules.ruleBlocker(item("bay_pass"), context({ Season = premium }))).equal(reason.Owned)
			t.expect(ShopRules.ruleBlocker(item("gift_vip"), context())).equal(reason.NoRecipient)
			t.expect(ShopRules.ruleBlocker(item("gift_vip"), context({ Recipient = { Passes = { vip = true }, Restricted = false } }))).equal(reason.RecipientOwns)
			t.expect(ShopRules.ruleBlocker(item("gift_vip"), context({ Recipient = { Passes = {}, Restricted = false } }))).equal(nil)
			t.expect(ShopRules.ruleBlocker(item(Monetization.Subscription.Id), context({ SubscriptionAllowed = false }))).equal(reason.Hidden)
			t.expect(ShopRules.ruleBlocker(item(Monetization.Subscription.Id), context({ Member = true }))).equal(reason.Owned)
		end)

		t.test("Hatch Now offers the cheapest product that covers the longest timer", function()
			t.expect(ShopRules.hatchNowFor(nil)).equal(nil)
			t.expect(ShopRules.hatchNowFor(600)).equal("hatch_now_1")
			t.expect(ShopRules.hatchNowFor(901)).equal("hatch_now_2")
			t.expect(ShopRules.hatchNowFor(14400)).equal("hatch_now_3")
			t.expect(ShopRules.hatchNowFor(14401)).equal("hatch_now_4")
		end)

		t.test("every listed item sits on exactly one tab and the featured item leads Featured", function()
			local seen: { [string]: string } = {}
			for _, tab in ShopRules.Tabs do
				for _, id in ShopRules.list(tab) do
					t.expect(seen[id]).equal(nil)
					seen[id] = tab
				end
			end
			t.expect(ShopRules.list("Featured")[1]).equal(Monetization.FeaturedItem)
			t.expect(seen.gift_vip).equal(nil)
			t.expect(seen.ad_double_offline).equal(nil)
			t.expect(seen.vip).equal("Passes")
		end)
	end)

	t.describe("Grants", function()
		t.test("with Monetization off the server opens no prompt", function()
			if Monetization.Enabled then
				return
			end
			run(function(actor)
				for _, row in Monetization.Products do
					local ok, reason = MonetizationService.buy(actor, row.Id, nil)
					t.expect(ok).equal(false)
					t.expect(reason == ShopRules.Reason.Off or reason == ShopRules.Reason.NoRecipient or reason == ShopRules.Reason.Hidden).equal(true)
				end
			end)
		end)

		t.test("an egg receipt adds bought eggs past a full inventory, once per purchase id", function()
			run(function(actor)
				SettingsService.set(actor, "AutoIncubate", false)
				local before = EggService.inventoryCount(actor)
				t.expect(MonetizationService.receipt(actor, "royal_egg_3", "egg_receipt")).equal(GRANTED)
				t.expect(MonetizationService.receipt(actor, "royal_egg_3", "egg_receipt")).equal(GRANTED)
				t.expect(EggService.inventoryCount(actor)).equal(before + 3)
				local count = StateService.get(actor, { "Eggs", "royal_egg" })
				t.expect(count.Paid).equal(3)
			end)
		end)

		t.test("passes: VIP and Double Cash raise income, the pass cars come and are only driven with the pass", function()
			run(function(actor)
				local base = EconomyService.multiplier(actor)
				MonetizationService.setPass(actor, "vip", true)
				t.expect(EconomyService.multiplier(actor)).near(base * (1 + Balance.VipCashBonus))
				t.expect(VehicleService.owns(actor, "goldline")).equal(true)
				MonetizationService.setPass(actor, "cash_x2", true)
				t.expect(EconomyService.multiplier(actor)).near(base * (1 + Balance.VipCashBonus) * Balance.CashPassMultiplier)
				t.expect(VehicleService.mayDrive(actor, "halcyon")).equal(false)
				MonetizationService.setPass(actor, "supercars", true)
				for _, id in { "prism", "umbra", "halcyon" } do
					t.expect(VehicleService.owns(actor, id)).equal(true)
				end
				t.expect(VehicleService.mayDrive(actor, "halcyon")).equal(true)
				MonetizationService.setPass(actor, "supercars", false)
				t.expect(VehicleService.mayDrive(actor, "halcyon")).equal(false)
				t.expect(VehicleService.owns(actor, "halcyon")).equal(true)
			end)
		end)

		t.test("a Cash Boost counts in income now but not in the income kept while away", function()
			run(function(actor)
				local lasting = EconomyService.multiplier(actor, true)
				t.expect(MonetizationService.receipt(actor, "cash_boost", "boost_receipt")).equal(GRANTED)
				t.expect(EconomyService.multiplier(actor)).near(lasting * ShopRules.product("cash_boost").Payload.Multiplier)
				t.expect(EconomyService.multiplier(actor, true)).near(lasting)
			end)
		end)

		t.test("membership: perks while subscribed; car, pet and title stay after the lapse", function()
			run(function(actor)
				local incubators = IncubatorService.slotCount(actor)
				local followers = PetService.followerCap(actor)
				MonetizationService.setSubscribed(actor, true)
				t.expect(IncubatorService.slotCount(actor)).equal(incubators + Monetization.Subscription.ExtraIncubators)
				t.expect(PetService.followerCap(actor)).equal(followers + Monetization.Subscription.ExtraFollowers)
				MonetizationService.setSubscribed(actor, false)
				t.expect(IncubatorService.slotCount(actor)).equal(incubators)
				t.expect(PetService.followerCap(actor)).equal(followers)
				local data: any = actor.Data
				t.expect(VehicleService.owns(actor, Monetization.Subscription.GrantsOnce.Vehicle)).equal(true)
				t.expect(data.Cosmetics.Titles[Monetization.Subscription.GrantsOnce.Title]).equal(true)
				local pets = 0
				for _, record in data.Pets do
					if record.Id == Monetization.Subscription.GrantsOnce.Pet then
						pets += 1
					end
				end
				t.expect(pets).equal(1)
				MonetizationService.setSubscribed(actor, true)
				MonetizationService.setSubscribed(actor, false)
				local again = 0
				for _, record in data.Pets do
					if record.Id == Monetization.Subscription.GrantsOnce.Pet then
						again += 1
					end
				end
				t.expect(again).equal(1)
			end)
		end)

		t.test("the tier skip adds its tiers and holds tokens back for XP", function()
			run(function(actor)
				local before = SeasonService.entry(actor).BoughtTiers
				t.expect(MonetizationService.receipt(actor, "bay_pass_tiers", "tiers_receipt")).equal(GRANTED)
				t.expect(SeasonService.entry(actor).BoughtTiers).equal(before + 10)
				t.expect(EconomyService.balance(actor, "FestivalTokens")).equal(0)
			end)
		end)
	end)
end

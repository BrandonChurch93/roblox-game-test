--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Services = script.Parent.Parent:WaitForChild("Services")
local Runner = require(Shared.Tests.Runner)
local Types = require(Shared.Types)
local Net = require(Shared.Net)
local Monetization = require(Shared.Config.Monetization) :: any
local Outfits = require(Shared.Config.Outfits) :: any
local Theme = require(Shared.Config.Theme) :: any
local DataService = require(Services.DataService)
local OutfitService = require(Services.OutfitService)

local FAKE_USER_ID = -930000
local nextFake = FAKE_USER_ID
local FIRST_ID = 990000000001

local function fakeActor(): Types.Actor
	nextFake -= 1
	return {
		UserId = nextFake,
		Name = "Fake" .. math.abs(nextFake),
		Player = nil,
		Simulated = true,
		Data = DataService.template(),
		Profile = nil,
		getPosition = function()
			return Vector3.zero
		end,
	}
end

local function row(id: number, assetType: string, overrides: { [string]: any }?): { [string]: any }
	local made: { [string]: any } = {
		ItemType = "Asset",
		Id = id,
		AssetType = assetType,
		Name = "Item " .. id,
		Price = 0,
		CreatorTargetId = Outfits.CreatorId,
		SaleLocationType = Outfits.SaleLocations[1],
		ItemRestrictions = {},
	}
	for key, value in overrides or {} do
		made[key] = value
	end
	return made
end

-- A stand in for CatalogPages: one list of rows per page.
local function fakeSearch(rowsByPage: { { any } }): OutfitService.Search
	return function(_params: CatalogSearchParams): any
		local index = 1
		local pages = {}
		pages.IsFinished = #rowsByPage <= 1
		function pages.GetCurrentPage(_self: any): { any }
			return rowsByPage[index]
		end
		function pages.AdvanceToNextPageAsync(self: any)
			index += 1
			self.IsFinished = index >= #rowsByPage
		end
		return pages
	end
end

local function wardrobe(actor: Types.Actor): any
	return (actor.Data :: any).Wardrobe
end

return function(t: Runner.Context)
	t.describe("Outfits config", function()
		t.test("every category has a known glyph and wearable asset types, each in one category", function()
			local known: { [string]: boolean } = {}
			for _, name in Theme.Glyphs do
				known[name] = true
			end
			local seen: { [string]: string } = {}
			for _, categoryId in Outfits.Order do
				local category = Outfits.Categories[categoryId]
				t.expect(category ~= nil).equal(true)
				t.expect(category.Id).equal(categoryId)
				if not known[category.Glyph] then
					error(categoryId .. " has no known glyph: " .. tostring(category.Glyph), 0)
				end
				for _, assetType in category.AssetTypes do
					if seen[assetType] then
						error(assetType .. " is in " .. seen[assetType] .. " and " .. categoryId, 0)
					end
					seen[assetType] = categoryId
					t.expect((Enum.AvatarAssetType :: any)[assetType] ~= nil).equal(true)
					local accessory = Outfits.AccessoryTypes[assetType]
					if accessory then
						t.expect((Enum.AccessoryType :: any)[accessory] ~= nil).equal(true)
					else
						t.expect(Outfits.ClassicProperties[assetType] ~= nil).equal(true)
					end
					t.expect(OutfitService.categoryOf(assetType)).equal(categoryId)
				end
			end
		end)
		t.test("every clothing accessory has a layer order and the page size is one the search takes", function()
			local rigid = { Hat = true, Hair = true, Face = true, Neck = true, Shoulder = true, Front = true, Back = true, Waist = true }
			for _, accessory in Outfits.AccessoryTypes do
				t.expect(rigid[accessory] == true or Outfits.LayerOrder[accessory] ~= nil).equal(true)
			end
			t.expect(table.find({ 10, 28, 30, 60, 120 }, Outfits.PageSize) ~= nil).equal(true)
			t.expect(Outfits.Slots > 0).equal(true)
		end)
	end)

	t.describe("Outfits catalog rows", function()
		t.test("only Roblox's own wearable items on sale here pass, with clean names", function()
			local good = OutfitService.accept(row(FIRST_ID, "Hat", { Name = "Sunny  Cap!", Price = 75 }))
			t.expect(good ~= nil).equal(true)
			local item = good :: any
			t.expect(item.Name).equal("Sunny Cap")
			t.expect(item.Price).equal(75)
			t.expect(item.Type).equal("Hat")
			t.expect(OutfitService.accept(row(FIRST_ID, "Hat", { CreatorTargetId = 2 }))).equal(nil)
			t.expect(OutfitService.accept(row(FIRST_ID, "Hat", { SaleLocationType = "ShopOnly" }))).equal(nil)
			t.expect(OutfitService.accept(row(FIRST_ID, "Hat", { ItemRestrictions = { "Limited" } }))).equal(nil)
			t.expect(OutfitService.accept(row(FIRST_ID, "Hat", { ItemType = "Bundle" }))).equal(nil)
			t.expect(OutfitService.accept(row(FIRST_ID, "Gear"))).equal(nil)
			t.expect(OutfitService.accept(row(FIRST_ID, "Hat", { Price = false }))).equal(nil)
			t.expect(OutfitService.cleanName("Red \u{2014} Blue")).equal("Red - Blue")
			t.expect(OutfitService.cleanName("  Wow!! Hat \u{2013} Two ")).equal("Wow Hat - Two")
		end)
		t.test("a category loads page by page through the search and says when more is left", function()
			OutfitService.setSearch(fakeSearch({
				{ row(FIRST_ID, "Hat"), row(FIRST_ID + 1, "Hat", { CreatorTargetId = 5 }), row(FIRST_ID + 2, "Hat") },
				{ row(FIRST_ID + 3, "Hat") },
			}))
			local ok, first = OutfitService.page("hats", 1)
			t.expect(ok).equal(true)
			t.expect(#first.Items).equal(2)
			t.expect(first.More).equal(true)
			t.expect(first.Buy).equal(Monetization.Enabled == true)
			local ok2, second = OutfitService.page("hats", 2)
			t.expect(ok2).equal(true)
			t.expect(#second.Items).equal(3)
			t.expect(second.More).equal(false)
			t.expect(second.Items[3].Id).equal(FIRST_ID + 3)
			local missing = OutfitService.page("shoes", 1)
			t.expect(missing).equal(false)
			OutfitService.setSearch(function(_params: CatalogSearchParams): any
				error("offline", 0)
			end)
			local failed, reason = OutfitService.page("hair", 1)
			t.expect(failed).equal(false)
			t.expect(reason).equal(Net.Reason.Failed)
			OutfitService.setSearch(nil)
		end)
	end)

	t.describe("Outfits look", function()
		t.test("a worn category replaces only its own items and keeps the rest of the avatar", function()
			local base = Instance.new("HumanoidDescription")
			base.Shirt = 333
			base.Pants = 444
			base:SetAccessories({
				{ AssetId = 111, AccessoryType = Enum.AccessoryType.Hat, IsLayered = false },
				{ AssetId = 222, AccessoryType = Enum.AccessoryType.Face, IsLayered = false },
			}, true)
			local look = OutfitService.describe(base, {
				hats = { Id = 999, Type = "Hat" },
				tops = { Id = 555, Type = "ShirtAccessory" },
			})
			local byId: { [number]: any } = {}
			for _, entry in look:GetAccessories(true) do
				byId[entry.AssetId] = entry
			end
			t.expect(byId[111]).equal(nil)
			t.expect(byId[222] ~= nil).equal(true)
			t.expect(byId[999].AccessoryType).equal(Enum.AccessoryType.Hat)
			t.expect(byId[555].IsLayered).equal(true)
			t.expect(byId[555].Order).equal(Outfits.LayerOrder.Shirt)
			t.expect(look.Shirt).equal(0)
			t.expect(look.Pants).equal(444)
			local classic = OutfitService.describe(base, { bottoms = { Id = 777, Type = "Pants" } })
			t.expect(classic.Pants).equal(777)
			t.expect(classic.Shirt).equal(333)
			t.expect(#classic:GetAccessories(true)).equal(2)
			t.expect(#base:GetAccessories(true)).equal(2)
			look:Destroy()
			classic:Destroy()
			base:Destroy()
		end)
		t.test("only an item the catalog served can be worn, and only in its own category", function()
			OutfitService.setSearch(fakeSearch({ { row(FIRST_ID + 10, "Hat"), row(FIRST_ID + 11, "Hat") } }))
			OutfitService.page("hats", 1)
			local actor = fakeActor()
			t.expect((OutfitService.wear(actor, "hats", FIRST_ID + 99))).equal(false)
			t.expect((OutfitService.wear(actor, "hair", FIRST_ID + 10))).equal(false)
			t.expect((OutfitService.wear(actor, "nope", FIRST_ID + 10))).equal(false)
			t.expect((OutfitService.wear(actor, "hats", FIRST_ID + 10))).equal(true)
			t.expect(wardrobe(actor).Wearing.hats.Id).equal(FIRST_ID + 10)
			t.expect(wardrobe(actor).Wearing.hats.Type).equal("Hat")
			t.expect((OutfitService.wear(actor, "hats", FIRST_ID + 11))).equal(true)
			t.expect(wardrobe(actor).Wearing.hats.Id).equal(FIRST_ID + 11)
			t.expect((OutfitService.wear(actor, "hats", 0))).equal(true)
			t.expect(wardrobe(actor).Wearing.hats).equal(nil)
			OutfitService.setSearch(nil)
		end)
		t.test("a slot saves what is worn and puts it on again; an empty look is not saved", function()
			OutfitService.setSearch(fakeSearch({ { row(FIRST_ID + 20, "FaceAccessory") } }))
			OutfitService.page("face", 1)
			local actor = fakeActor()
			t.expect(#wardrobe(actor).Saved).equal(Outfits.Slots)
			local empty, reason = OutfitService.save(actor, 1)
			t.expect(empty).equal(false)
			t.expect(reason).equal(Net.Reason.Empty)
			t.expect((OutfitService.wearSaved(actor, 1))).equal(false)
			OutfitService.wear(actor, "face", FIRST_ID + 20)
			t.expect((OutfitService.save(actor, 2))).equal(true)
			t.expect(wardrobe(actor).Saved[2].face.Id).equal(FIRST_ID + 20)
			t.expect((OutfitService.save(actor, Outfits.Slots + 1))).equal(false)
			OutfitService.clear(actor)
			t.expect(next(wardrobe(actor).Wearing)).equal(nil)
			t.expect((OutfitService.wearSaved(actor, 2))).equal(true)
			t.expect(wardrobe(actor).Wearing.face.Id).equal(FIRST_ID + 20)
			t.expect(wardrobe(actor).Wearing == wardrobe(actor).Saved[2]).equal(false)
			OutfitService.setSearch(nil)
		end)
		t.test("the remotes take only ids, pages and slots in range, and buying waits on the payments switch", function()
			local wear = Net.Remotes.WearItem.Args :: { Net.Validator }
			t.expect((wear[1]("hats"))).equal(true)
			t.expect((wear[1]("hats!"))).equal(false)
			t.expect((wear[2](0))).equal(true)
			t.expect((wear[2](-1))).equal(false)
			t.expect((wear[2](1.5))).equal(false)
			t.expect((wear[2]("1"))).equal(false)
			local page = Net.Remotes.CatalogPage.Args :: { Net.Validator }
			t.expect((page[2](Outfits.MaxPages))).equal(true)
			t.expect((page[2](Outfits.MaxPages + 1))).equal(false)
			local save = Net.Remotes.SaveOutfit.Args :: { Net.Validator }
			t.expect((save[1](Outfits.Slots))).equal(true)
			t.expect((save[1](0))).equal(false)
			local buy = Net.Remotes.BuyItem.Args :: { Net.Validator }
			t.expect((buy[1](0))).equal(false)
			t.expect(OutfitService.buyEnabled()).equal(Monetization.Enabled == true)
			t.expect((OutfitService.buy(fakeActor(), FIRST_ID))).equal(false)
		end)
	end)
end

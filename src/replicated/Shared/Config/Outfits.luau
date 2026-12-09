--!nonstrict
-- Constants for the Outfits screen at Thread (OutfitService on the server, Screens/Outfits on the client).
-- Each value lives here once; read it from this module, never retype it.
-- Nonstrict on purpose: rows differ in shape, so strict inference would flag valid data.
return {
	-- Only Roblox's own catalog items are offered: user 1 is Roblox. Items by other creators are never searched.
	CreatorId = 1,
	CreatorType = "User",
	Sort = "Bestselling",
	-- A page is one search page; SearchCatalogAsync accepts 10, 28, 30, 60 or 120.
	PageSize = 30,
	MaxPages = 4,
	-- A category's search is kept this long on the server, so many players opening Thread make one search, not many.
	CacheSeconds = 600,
	-- Items offered: on sale in every experience and with no limited or collectible rule.
	SaleLocations = { "ShopAndAllExperiences" },
	Slots = 5,
	-- The largest whole number a remote carries exactly; catalog ids stay under it.
	AssetIdMax = 9007199254740991,
	-- One search at a time per category; a second ask waits for it up to this long.
	SearchWaitSeconds = 8,
	-- A new look waits this long after the last pick, so quick picks put on one look, not several.
	ApplyDelaySeconds = 0.25,
	ApplyRetries = 2,
	-- The thumbnail the screen shows for an item: the catalog's own picture.
	Thumbnail = "rbxthumb://type=Asset&id={id}&w=150&h=150",
	-- AvatarAssetType names to the AccessoryType each one is worn as.
	AccessoryTypes = {
		Hat = "Hat",
		HairAccessory = "Hair",
		FaceAccessory = "Face",
		NeckAccessory = "Neck",
		ShoulderAccessory = "Shoulder",
		FrontAccessory = "Front",
		BackAccessory = "Back",
		WaistAccessory = "Waist",
		TShirtAccessory = "TShirt",
		ShirtAccessory = "Shirt",
		PantsAccessory = "Pants",
		JacketAccessory = "Jacket",
		SweaterAccessory = "Sweater",
		ShortsAccessory = "Shorts",
		DressSkirtAccessory = "DressSkirt",
	},
	-- Layered clothing is worn in this order, inner first.
	LayerOrder = {
		Pants = 1,
		Shorts = 1,
		DressSkirt = 2,
		TShirt = 3,
		Shirt = 4,
		Sweater = 5,
		Jacket = 6,
	},
	-- Classic clothing is a property of the description, not an accessory.
	ClassicProperties = { Shirt = "Shirt", Pants = "Pants" },
	Order = { "hats", "hair", "face", "tops", "bottoms", "back" },
	Categories = {
		hats = { Id = "hats", Name = "Hats", Glyph = "cap", AssetTypes = { "Hat" } },
		hair = { Id = "hair", Name = "Hair", Glyph = "hair", AssetTypes = { "HairAccessory" } },
		face = { Id = "face", Name = "Face", Glyph = "glasses", AssetTypes = { "FaceAccessory" } },
		tops = {
			Id = "tops",
			Name = "Tops",
			Glyph = "shirt",
			AssetTypes = { "Shirt", "TShirtAccessory", "ShirtAccessory", "SweaterAccessory", "JacketAccessory" },
		},
		bottoms = {
			Id = "bottoms",
			Name = "Bottoms",
			Glyph = "pants",
			AssetTypes = { "Pants", "PantsAccessory", "ShortsAccessory", "DressSkirtAccessory" },
		},
		back = { Id = "back", Name = "Back", Glyph = "backpack", AssetTypes = { "BackAccessory" } },
	},
}

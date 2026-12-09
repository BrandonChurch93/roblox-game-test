--!strict
local AvatarEditorService = game:GetService("AvatarEditorService")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Log = require(Shared.Log)
local Net = require(Shared.Net)
local Types = require(Shared.Types)
local Monetization = require(Shared.Config.Monetization) :: any
local Outfits = require(Shared.Config.Outfits) :: any
local ActorService = require(script.Parent.ActorService)
local AdminService = require(script.Parent.AdminService)
local RoleService = require(script.Parent.RoleService)
local StateService = require(script.Parent.StateService)

local OutfitService = {}

type Actor = Types.Actor
export type Item = { Id: number, Name: string, Price: number, Type: string }
export type Worn = { Id: number, Type: string }
export type Search = (params: CatalogSearchParams) -> any
type Cache = {
	Items: { Item },
	Bounds: { number },
	Pages: any,
	Finished: boolean,
	At: number,
	Loading: boolean,
	Waiting: { thread },
	Failed: boolean,
}
type Applying = { Pending: boolean, Running: boolean }

local TAG = "Outfits"
local WEARING_PATH = { "Wardrobe", "Wearing" }
local SAVED_PATH = { "Wardrobe", "Saved" }

local CATEGORY_OF: { [string]: string } = {}
for _, categoryId in Outfits.Order do
	for _, assetType in Outfits.Categories[categoryId].AssetTypes do
		CATEGORY_OF[assetType] = categoryId
	end
end

local caches: { [string]: Cache } = {}
local known: { [number]: { Category: string, Item: Item } } = {}
local bases: { [number]: HumanoidDescription } = {}
local applying: { [number]: Applying } = {}
local owned: { [number]: { [number]: boolean } } = {}
local hooks: { [number]: { RBXScriptConnection } } = {}
local connections: { RBXScriptConnection } = {}
local buyOverride: boolean? = nil

local search: Search = function(params: CatalogSearchParams): any
	return AvatarEditorService:SearchCatalogAsync(params)
end

function OutfitService.categoryOf(assetType: string): string?
	return CATEGORY_OF[assetType]
end

-- Catalog names are Roblox's own, but the copy rules still hold: no exclamation points and no long dashes.
function OutfitService.cleanName(name: string): string
	local text = string.gsub(name, "!", "")
	text = string.gsub(text, "\u{2014}", "-")
	text = string.gsub(text, "\u{2013}", "-")
	text = string.gsub(text, "%s+", " ")
	text = string.match(text, "^%s*(.-)%s*$") or text
	return text
end

-- A catalog row becomes an item only when it can be worn, sold in this place and is not limited.
function OutfitService.accept(row: any): Item?
	if type(row) ~= "table" or row.ItemType ~= "Asset" or type(row.Id) ~= "number" then
		return nil
	end
	if type(row.AssetType) ~= "string" or not CATEGORY_OF[row.AssetType] then
		return nil
	end
	if row.CreatorTargetId ~= Outfits.CreatorId then
		return nil
	end
	if not table.find(Outfits.SaleLocations, row.SaleLocationType) then
		return nil
	end
	if type(row.ItemRestrictions) == "table" and #row.ItemRestrictions > 0 then
		return nil
	end
	local price = row.Price
	if type(price) ~= "number" or price < 0 then
		return nil
	end
	return { Id = row.Id, Name = OutfitService.cleanName(tostring(row.Name or "")), Price = price, Type = row.AssetType }
end

-- Builds the look to wear: the player's own avatar, with each worn category replacing everything of that category.
function OutfitService.describe(base: HumanoidDescription, wearing: { [string]: Worn }): HumanoidDescription
	local description = base:Clone()
	local clearAccessories: { [string]: boolean } = {}
	local clearClassic: { [string]: boolean } = {}
	for categoryId in wearing do
		local category = Outfits.Categories[categoryId]
		for _, assetType in (if category then category.AssetTypes else {}) do
			local accessory = Outfits.AccessoryTypes[assetType]
			if accessory then
				clearAccessories[accessory] = true
			end
			local property = Outfits.ClassicProperties[assetType]
			if property then
				clearClassic[property] = true
			end
		end
	end
	local list: { any } = {}
	for _, entry in description:GetAccessories(true) do
		if not clearAccessories[entry.AccessoryType.Name] then
			table.insert(list, entry)
		end
	end
	for property in clearClassic do
		(description :: any)[property] = 0
	end
	for _, worn in wearing do
		local accessory = Outfits.AccessoryTypes[worn.Type]
		if accessory then
			local order = Outfits.LayerOrder[accessory]
			table.insert(list, {
				AssetId = worn.Id,
				AccessoryType = (Enum.AccessoryType :: any)[accessory],
				IsLayered = order ~= nil,
				Order = order,
			})
		else
			local property = Outfits.ClassicProperties[worn.Type]
			if property then
				(description :: any)[property] = worn.Id
			end
		end
	end
	description:SetAccessories(list, true)
	return description
end

function OutfitService.setSearch(replacement: Search?)
	search = replacement or function(params: CatalogSearchParams): any
		return AvatarEditorService:SearchCatalogAsync(params)
	end
	table.clear(caches)
end

local function params(categoryId: string): CatalogSearchParams
	local category = Outfits.Categories[categoryId]
	local made = CatalogSearchParams.new()
	local types = {}
	for _, assetType in category.AssetTypes do
		table.insert(types, (Enum.AvatarAssetType :: any)[assetType])
	end
	made.AssetTypes = types
	made.CreatorType = (Enum.CreatorTypeFilter :: any)[Outfits.CreatorType]
	made.CreatorId = Outfits.CreatorId
	made.SortType = (Enum.CatalogSortType :: any)[Outfits.Sort]
	made.Limit = Outfits.PageSize
	return made
end

local function release(cache: Cache)
	local waiting = cache.Waiting
	cache.Waiting = {}
	for _, thread in waiting do
		task.spawn(thread)
	end
end

local function take(cache: Cache, categoryId: string, rows: { any })
	for _, row in rows do
		local item = OutfitService.accept(row)
		local seen = item and known[item.Id]
		if item and (not seen or seen.Category == categoryId) then
			known[item.Id] = { Category = categoryId, Item = item }
			table.insert(cache.Items, item)
		end
	end
	table.insert(cache.Bounds, #cache.Items)
end

-- Loads search pages until the category has `page` pages or none are left. One load runs at a time per category.
local function load(categoryId: string, page: number): Cache
	local cache = caches[categoryId]
	if cache and not cache.Loading and (cache.Failed or os.clock() - cache.At > Outfits.CacheSeconds) then
		cache = nil
	end
	if not cache then
		local made: Cache = { Items = {}, Bounds = {}, Pages = nil, Finished = false, At = os.clock(), Loading = false, Waiting = {}, Failed = false }
		caches[categoryId] = made
		cache = made
	end
	local current = cache :: Cache
	while current.Loading do
		table.insert(current.Waiting, coroutine.running())
		coroutine.yield()
	end
	while #current.Bounds < page and not current.Finished do
		current.Loading = true
		local ok, why = pcall(function()
			if current.Pages == nil then
				current.Pages = search(params(categoryId))
			else
				current.Pages:AdvanceToNextPageAsync()
			end
			take(current, categoryId, current.Pages:GetCurrentPage())
			current.Finished = current.Pages.IsFinished or #current.Bounds >= Outfits.MaxPages
		end)
		current.Loading = false
		if not ok then
			current.Failed = #current.Bounds == 0
			current.Finished = #current.Bounds > 0
			Log.warn(TAG, "catalog search for %s failed: %s", categoryId, tostring(why))
			break
		end
	end
	release(current)
	return current
end

function OutfitService.page(categoryId: string, page: number): (boolean, any)
	if not Outfits.Categories[categoryId] then
		return false, Net.Reason.NotFound
	end
	local wanted = math.clamp(math.floor(page), 1, Outfits.MaxPages)
	local cache = load(categoryId, wanted)
	if cache.Failed then
		return false, Net.Reason.Failed
	end
	local count = cache.Bounds[math.min(wanted, #cache.Bounds)] or 0
	local items = table.move(cache.Items, 1, count, 1, {})
	return true, {
		Category = categoryId,
		Page = math.min(wanted, #cache.Bounds),
		Items = items,
		More = not cache.Finished or #cache.Bounds > wanted,
		Buy = OutfitService.buyEnabled(),
	}
end

function OutfitService.buyEnabled(): boolean
	if buyOverride ~= nil then
		return buyOverride
	end
	return Monetization.Enabled == true
end

function OutfitService.known(assetId: number): Item?
	local entry = known[assetId]
	return if entry then entry.Item else nil
end

local function wardrobe(actor: Actor): any
	return (actor.Data :: any).Wardrobe
end

local function humanoidOf(actor: Actor): Humanoid?
	local character = actor.Player and actor.Player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return if humanoid and humanoid.Health > 0 then humanoid else nil
end

local function baseOf(actor: Actor, humanoid: Humanoid): HumanoidDescription
	local base = bases[actor.UserId]
	if not base then
		base = humanoid:GetAppliedDescription()
		bases[actor.UserId] = base
	end
	return base :: HumanoidDescription
end

local function applyNow(actor: Actor)
	local humanoid = humanoidOf(actor)
	if not humanoid or not actor.Data then
		return
	end
	local description = OutfitService.describe(baseOf(actor, humanoid), wardrobe(actor).Wearing)
	for attempt = 1, Outfits.ApplyRetries + 1 do
		local ok, why = pcall(humanoid.ApplyDescriptionAsync, humanoid, description)
		if ok then
			break
		end
		Log.warn(TAG, "apply for %s failed (try %d): %s", actor.Name, attempt, tostring(why))
	end
	description:Destroy()
	RoleService.dress(actor)
end

-- Picks made in quick succession put on one look: the newest state is applied once the last apply is done.
function OutfitService.apply(actor: Actor)
	local state = applying[actor.UserId]
	if not state then
		state = { Pending = false, Running = false }
		applying[actor.UserId] = state
	end
	local current = state :: Applying
	current.Pending = true
	if current.Running then
		return
	end
	current.Running = true
	task.spawn(function()
		while current.Pending do
			current.Pending = false
			task.wait(Outfits.ApplyDelaySeconds)
			if not actor.Player or not actor.Player.Parent then
				break
			end
			applyNow(actor)
		end
		current.Running = false
	end)
end

local function owns(actor: Actor, assetId: number): boolean
	local mine = owned[actor.UserId]
	if not mine then
		mine = {}
		owned[actor.UserId] = mine
	end
	local list = mine :: { [number]: boolean }
	if list[assetId] ~= nil then
		return list[assetId]
	end
	local player = actor.Player
	if not player then
		return false
	end
	local ok, result = pcall(MarketplaceService.PlayerOwnsAsset, MarketplaceService, player, assetId)
	if ok then
		list[assetId] = result == true
		return result == true
	end
	return false
end

function OutfitService.wear(actor: Actor, categoryId: string, assetId: number): (boolean, any)
	if not actor.Data then
		return false, Net.Reason.NotReady
	end
	if not Outfits.Categories[categoryId] then
		return false, Net.Reason.NotFound
	end
	if assetId == 0 then
		StateService.set(actor, { "Wardrobe", "Wearing", categoryId }, nil)
		OutfitService.apply(actor)
		return true, { Owned = false }
	end
	local entry = known[assetId]
	if not entry or entry.Category ~= categoryId then
		return false, Net.Reason.NotFound
	end
	StateService.set(actor, { "Wardrobe", "Wearing", categoryId }, { Id = assetId, Type = entry.Item.Type })
	OutfitService.apply(actor)
	return true, { Owned = owns(actor, assetId) }
end

function OutfitService.clear(actor: Actor): (boolean, any)
	if not actor.Data then
		return false, Net.Reason.NotReady
	end
	StateService.set(actor, WEARING_PATH, {})
	OutfitService.apply(actor)
	return true, nil
end

local function copyWorn(source: { [string]: Worn }): { [string]: Worn }
	local copy = {}
	for categoryId, worn in source do
		if Outfits.Categories[categoryId] and type(worn) == "table" then
			copy[categoryId] = { Id = worn.Id, Type = worn.Type }
		end
	end
	return copy
end

function OutfitService.save(actor: Actor, slot: number): (boolean, any)
	if not actor.Data then
		return false, Net.Reason.NotReady
	end
	if slot < 1 or slot > Outfits.Slots then
		return false, Net.Reason.NotFound
	end
	local wearing = wardrobe(actor).Wearing
	if next(wearing) == nil then
		if actor.Player then
			Net.fire("Notice", actor.Player, "Outfits.NothingOn", {})
		end
		return false, Net.Reason.Empty
	end
	StateService.set(actor, { "Wardrobe", "Saved", slot }, copyWorn(wearing))
	if actor.Player then
		Net.fire("Notice", actor.Player, "Outfits.Saved", { slot = slot })
	end
	return true, nil
end

function OutfitService.wearSaved(actor: Actor, slot: number): (boolean, any)
	if not actor.Data then
		return false, Net.Reason.NotReady
	end
	local saved = wardrobe(actor).Saved[slot]
	if type(saved) ~= "table" then
		return false, Net.Reason.Empty
	end
	StateService.set(actor, WEARING_PATH, copyWorn(saved))
	OutfitService.apply(actor)
	return true, nil
end

function OutfitService.buy(actor: Actor, assetId: number): (boolean, any)
	local player = actor.Player
	if not player or not actor.Data then
		return false, Net.Reason.NotReady
	end
	if not OutfitService.buyEnabled() then
		return false, Net.Reason.NotAllowed
	end
	if not known[assetId] then
		return false, Net.Reason.NotFound
	end
	if owns(actor, assetId) then
		return false, Net.Reason.NotAllowed
	end
	-- Prompted from the server: an item sold only through the API must be, and the server's prompt sells original copies first.
	MarketplaceService:PromptPurchase(player, assetId)
	return true, nil
end

local function hook(actor: Actor)
	local player = actor.Player
	if not player or not actor.Data then
		return
	end
	local list: { RBXScriptConnection } = {}
	table.insert(list, player.CharacterAppearanceLoaded:Connect(function(character: Model)
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid and not bases[actor.UserId] then
			bases[actor.UserId] = humanoid:GetAppliedDescription()
		end
		if next(wardrobe(actor).Wearing) ~= nil then
			OutfitService.apply(actor)
		end
	end))
	hooks[actor.UserId] = list
	if player:HasAppearanceLoaded() and next(wardrobe(actor).Wearing) ~= nil then
		OutfitService.apply(actor)
	end
end

local function unhook(actor: Actor)
	for _, connection in hooks[actor.UserId] or {} do
		connection:Disconnect()
	end
	hooks[actor.UserId] = nil
	local base = bases[actor.UserId]
	if base then
		base:Destroy()
	end
	bases[actor.UserId] = nil
	applying[actor.UserId] = nil
	owned[actor.UserId] = nil
end

local function actorFor(player: Player): Actor?
	local actor = ActorService.get(player)
	return if actor and actor.Data then actor else nil
end

local function registerCommands()
	AdminService.register("outfitBuy", function(arguments)
		if arguments.Flag == nil then
			buyOverride = nil
		else
			buyOverride = arguments.Flag == true
		end
		return { Buy = OutfitService.buyEnabled() }
	end)
	AdminService.register("outfitInfo", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		local humanoid = humanoidOf(actor)
		local applied = humanoid and humanoid:GetAppliedDescription()
		local accessories = {}
		if applied then
			for _, entry in applied:GetAccessories(true) do
				table.insert(accessories, { Id = entry.AssetId, Type = entry.AccessoryType.Name, Layered = entry.IsLayered })
			end
		end
		local cached = {}
		for categoryId, cache in caches do
			cached[categoryId] = { Items = #cache.Items, Pages = #cache.Bounds, Finished = cache.Finished, Failed = cache.Failed }
		end
		return {
			Wardrobe = wardrobe(actor),
			Accessories = accessories,
			Shirt = applied and applied.Shirt,
			Pants = applied and applied.Pants,
			HasBase = bases[actor.UserId] ~= nil,
			Caches = cached,
			Buy = OutfitService.buyEnabled(),
		}
	end)
	AdminService.register("outfitPage", function(arguments)
		local ok, result = OutfitService.page(tostring(arguments.Id), tonumber(arguments.Amount) or 1)
		if not ok then
			return { Ok = false, Reason = result }
		end
		local first = {}
		for index = 1, math.min(#result.Items, 6) do
			local item = result.Items[index]
			table.insert(first, string.format("%d %s %d %s", item.Id, item.Name, item.Price, item.Type))
		end
		return { Ok = true, Count = #result.Items, More = result.More, Page = result.Page, First = first }
	end)
end

function OutfitService.init()
	registerCommands()
end

function OutfitService.start()
	Net.on("CatalogPage", function(player: Player, categoryId: string, page: number)
		if not actorFor(player) then
			return false, Net.Reason.NotReady
		end
		return OutfitService.page(categoryId, page)
	end)
	Net.on("WearItem", function(player: Player, categoryId: string, assetId: number)
		local actor = actorFor(player)
		if not actor then
			return false, Net.Reason.NotReady
		end
		return OutfitService.wear(actor, categoryId, assetId)
	end)
	Net.on("ClearOutfit", function(player: Player)
		local actor = actorFor(player)
		if not actor then
			return false, Net.Reason.NotReady
		end
		return OutfitService.clear(actor)
	end)
	Net.on("SaveOutfit", function(player: Player, slot: number)
		local actor = actorFor(player)
		if not actor then
			return false, Net.Reason.NotReady
		end
		return OutfitService.save(actor, slot)
	end)
	Net.on("WearOutfit", function(player: Player, slot: number)
		local actor = actorFor(player)
		if not actor then
			return false, Net.Reason.NotReady
		end
		return OutfitService.wearSaved(actor, slot)
	end)
	Net.on("BuyItem", function(player: Player, assetId: number)
		local actor = actorFor(player)
		if not actor then
			return false, Net.Reason.NotReady
		end
		return OutfitService.buy(actor, assetId)
	end)
	table.insert(connections, MarketplaceService.PromptPurchaseFinished:Connect(function(player: Player, assetId: number, purchased: boolean)
		local actor = actorFor(player)
		local item = OutfitService.known(assetId)
		if not actor or not item or not purchased then
			return
		end
		local mine = owned[actor.UserId] or {}
		mine[assetId] = true
		owned[actor.UserId] = mine
		Net.fire("Notice", player, "Outfits.Bought", { item = item.Name })
		Net.fire("ItemOwned", player, assetId)
	end))
	table.insert(connections, ActorService.Added:Connect(hook))
	for _, actor in ActorService.all() do
		hook(actor)
	end
	table.insert(connections, ActorService.Removing:Connect(unhook))
	-- The first page of every category loads at start, so the first player at Thread sees items at once.
	for _, categoryId in Outfits.Order do
		task.spawn(load, categoryId, 1)
	end
end

function OutfitService.stop()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	for userId in hooks do
		for _, connection in hooks[userId] do
			connection:Disconnect()
		end
	end
	table.clear(hooks)
end

return OutfitService

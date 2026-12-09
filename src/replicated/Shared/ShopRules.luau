--!strict
-- What the shop offers and why it refuses (`09-MONETIZATION.md` sections 3 to 5). The server enforces these
-- answers before any prompt opens; the client reads the same answers to hide and label, never to decide.
local Config = script.Parent.Config
local Balance = require(Config.Balance) :: any
local Monetization = require(Config.Monetization) :: any
local Season = require(Config.Season) :: any
local Sprint = require(Config.Sprint) :: any
local SeasonRules = require(script.Parent.SeasonRules)
local LiveConfig = require(script.Parent.LiveConfig)

local ShopRules = {}

export type ItemKind = "pass" | "product" | "membership"
export type Item = { Id: string, Kind: ItemKind, Row: any }
export type Tab = "Featured" | "Passes" | "Boosts" | "Eggs" | "Cash" | "Membership"

export type Context = {
	Enabled: boolean?,
	Known: boolean,
	Restricted: boolean,
	SubscriptionAllowed: boolean,
	AdsAllowed: boolean?,
	Passes: { [string]: boolean },
	Member: boolean,
	ProductCounts: { [string]: number },
	StarterPack: boolean,
	EggCount: number,
	SprintLevel: number,
	Season: any?,
	HatchLongest: number?,
	HasPlot: boolean?,
	Recipient: { Passes: { [string]: boolean }, Restricted: boolean }?,
}

ShopRules.Reason = {
	Off = "Off",
	Hidden = "Hidden",
	Owned = "Owned",
	Limit = "Limit",
	Full = "Full",
	MaxLevel = "MaxLevel",
	NoRoom = "NoRoom",
	SeasonOver = "SeasonOver",
	NothingToHatch = "NothingToHatch",
	NotEligible = "NotEligible",
	NoRecipient = "NoRecipient",
	RecipientOwns = "RecipientOwns",
	NoPlot = "NoPlot",
	NotSold = "NotSold",
}

ShopRules.Tabs = { "Featured", "Passes", "Boosts", "Eggs", "Cash", "Membership" } :: { Tab }

local MEMBERSHIP_ID = Monetization.Subscription.Id
local FEATURED_KINDS: { [string]: boolean } = { starter_pack = true, season_premium = true, season_tiers = true }
local BOOST_KINDS: { [string]: boolean } = {
	server_luck = true,
	server_cash = true,
	personal_luck = true,
	personal_cash = true,
	hatch_now = true,
	sprint_levels = true,
	gate_lock_minutes = true,
	showcase_slot = true,
	pet_storage = true,
}
local NEVER_LISTED: { [string]: boolean } = { gift_pass = true, ad_reward = true }

local passesById: { [string]: any } = {}
local productsById: { [string]: any } = {}
local byRobloxProduct: { [number]: string } = {}
local byRobloxPass: { [number]: string } = {}
for _, row in Monetization.Passes do
	passesById[row.Id] = row
	if row.GamePassId ~= 0 then
		byRobloxPass[row.GamePassId] = row.Id
	end
end
for _, row in Monetization.Products do
	productsById[row.Id] = row
	if row.ProductId ~= 0 then
		byRobloxProduct[row.ProductId] = row.Id
	end
end

function ShopRules.item(id: string): Item?
	if passesById[id] then
		return { Id = id, Kind = "pass", Row = passesById[id] }
	elseif productsById[id] then
		return { Id = id, Kind = "product", Row = productsById[id] }
	elseif id == MEMBERSHIP_ID then
		return { Id = id, Kind = "membership", Row = Monetization.Subscription }
	end
	return nil
end

function ShopRules.pass(id: string): any?
	return passesById[id]
end

function ShopRules.product(id: string): any?
	return productsById[id]
end

function ShopRules.fromProductId(productId: number): string?
	return byRobloxProduct[productId]
end

function ShopRules.fromPassId(passId: number): string?
	return byRobloxPass[passId]
end

-- The id Roblox knows the item by: a number for passes and products, a string for the membership.
function ShopRules.robloxId(item: Item): any
	if item.Kind == "pass" then
		return item.Row.GamePassId
	elseif item.Kind == "product" then
		return item.Row.ProductId
	end
	return item.Row.SubscriptionId
end

function ShopRules.isListed(item: Item): boolean
	local id = ShopRules.robloxId(item)
	return id ~= 0 and id ~= ""
end

-- A paid random item, or a paid change to odds: never shown to or sold to a restricted player.
function ShopRules.isPaidRandom(item: Item): boolean
	if item.Kind == "pass" then
		return item.Row.IsPaidRandomModifier == true
	elseif item.Kind == "product" then
		if item.Row.IsPaidRandom == true then
			return true
		end
		if item.Row.Kind == "gift_pass" then
			local pass = passesById[item.Row.Payload]
			return pass ~= nil and pass.IsPaidRandomModifier == true
		end
	end
	return false
end

function ShopRules.tabOf(item: Item): Tab?
	if item.Kind == "membership" then
		return "Membership"
	elseif item.Kind == "pass" then
		return "Passes"
	end
	local kind = item.Row.Kind
	if NEVER_LISTED[kind] then
		return nil
	elseif FEATURED_KINDS[kind] then
		return "Featured"
	elseif kind == "egg" then
		return "Eggs"
	elseif kind == "cash_minutes" then
		return "Cash"
	elseif BOOST_KINDS[kind] then
		return "Boosts"
	end
	return nil
end

-- The live featured id when it names a catalog item, else the Config one.
function ShopRules.featured(): string
	local id = LiveConfig.get("FeaturedItem")
	return if ShopRules.item(id) then id else Monetization.FeaturedItem
end

-- The ids on a tab, in Config order. Featured also leads with the featured item.
function ShopRules.list(tab: Tab): { string }
	local ids = {}
	if tab == "Membership" then
		return { MEMBERSHIP_ID }
	end
	if tab == "Featured" then
		table.insert(ids, ShopRules.featured())
	end
	local rows = if tab == "Passes" then Monetization.Passes else Monetization.Products
	for _, row in rows do
		local item = ShopRules.item(row.Id) :: Item
		if ShopRules.tabOf(item) == tab and not table.find(ids, row.Id) then
			table.insert(ids, row.Id)
		end
	end
	return ids
end

-- The gift product for a pass, if that pass can be given.
function ShopRules.giftFor(passId: string): string?
	for _, row in Monetization.Products do
		if row.Kind == "gift_pass" and row.Giftable and row.Payload == passId then
			return row.Id
		end
	end
	return nil
end

-- The cheapest Hatch Now that covers the longest timer still running (`MaxSeconds` zero covers any).
function ShopRules.hatchNowFor(longest: number?): string?
	if not longest or longest <= 0 then
		return nil
	end
	local best: any = nil
	for _, row in Monetization.Products do
		if row.Kind == "hatch_now" and (row.Payload.MaxSeconds == 0 or row.Payload.MaxSeconds >= longest) then
			if not best or row.ReferencePrice < best.ReferencePrice then
				best = row
			end
		end
	end
	return if best then best.Id else nil
end

local function limitReached(row: any, counts: { [string]: number }): boolean
	local limit = Monetization.ProductLimits[row.Kind]
	return limit ~= nil and (counts[row.Kind] or 0) >= limit
end

local function productBlocker(row: any, ctx: Context): string?
	local kind = row.Kind
	if limitReached(row, ctx.ProductCounts) then
		return ShopRules.Reason.Limit
	end
	if kind == "starter_pack" then
		return if ctx.StarterPack then ShopRules.Reason.Owned else nil
	elseif kind == "egg" then
		return if ctx.EggCount + row.Payload.Count > Balance.EggInventoryMax then ShopRules.Reason.Full else nil
	elseif kind == "sprint_levels" then
		return if ctx.SprintLevel >= Sprint.MaxLevel then ShopRules.Reason.MaxLevel else nil
	elseif kind == "season_premium" or kind == "season_tiers" then
		local entry = ctx.Season
		if (kind == "season_premium" and row.Payload ~= Season.Id) or not entry then
			return ShopRules.Reason.SeasonOver
		end
		if kind == "season_premium" then
			return if entry.Premium then ShopRules.Reason.Owned else nil
		end
		return if SeasonRules.canSkip(entry, row.Payload) then nil else ShopRules.Reason.NoRoom
	elseif kind == "hatch_now" then
		local longest = ctx.HatchLongest
		if not longest or longest <= 0 then
			return ShopRules.Reason.NothingToHatch
		end
		return nil
	elseif kind == "gate_lock_minutes" then
		return if ctx.HasPlot == false then ShopRules.Reason.NoPlot else nil
	elseif kind == "gift_pass" then
		local recipient = ctx.Recipient
		if not recipient then
			return ShopRules.Reason.NoRecipient
		end
		if recipient.Passes[row.Payload] then
			return ShopRules.Reason.RecipientOwns
		end
		return nil
	elseif kind == "ad_reward" then
		return ShopRules.Reason.NotSold
	end
	return nil
end

function ShopRules.hideReason(item: Item, ctx: Context): string?
	if ShopRules.isPaidRandom(item) and (ctx.Restricted or not ctx.Known) then
		return ShopRules.Reason.Hidden
	end
	if item.Kind == "membership" and not ctx.SubscriptionAllowed then
		return ShopRules.Reason.Hidden
	end
	return nil
end

-- The rules of the item for this player, before the sale switches: what a test purchase is checked against.
function ShopRules.ruleBlocker(item: Item, ctx: Context): string?
	local hidden = ShopRules.hideReason(item, ctx)
	if hidden then
		return hidden
	end
	if item.Kind == "pass" then
		return if ctx.Passes[item.Id] then ShopRules.Reason.Owned else nil
	elseif item.Kind == "membership" then
		return if ctx.Member then ShopRules.Reason.Owned else nil
	end
	return productBlocker(item.Row, ctx)
end

-- Nil when the item can be bought now; else the reason. `Hidden` means the player must not see it at all.
function ShopRules.blocker(item: Item, ctx: Context): string?
	local hidden = ShopRules.hideReason(item, ctx)
	if hidden then
		return hidden
	end
	local enabled = if ctx.Enabled == nil then Monetization.Enabled else ctx.Enabled
	if not enabled or not ShopRules.isListed(item) then
		return ShopRules.Reason.Off
	end
	return ShopRules.ruleBlocker(item, ctx)
end

function ShopRules.isHidden(item: Item, ctx: Context): boolean
	return ShopRules.hideReason(item, ctx) ~= nil
end

return ShopRules

--!strict
-- The client's reading of the shop: the same `ShopRules` answers the server enforces, built from this player's state,
-- plus the live prices and the words a card shows. It hides and labels; the server decides.
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Format = require(Shared.Format)
local Formulas = require(Shared.Formulas)
local Net = require(Shared.Net)
local ShopRules = require(Shared.ShopRules)
local Monetization = require(Shared.Config.Monetization) :: any
local Season = require(Shared.Config.Season) :: any
local Text = require(Shared.Config.Text) :: any
local UI = script.Parent
local Preview = require(UI.Preview)
local Theme = require(UI.Theme)
local Controllers = UI.Parent.Controllers

local ShopView = {}

local T = Text.ShopScreen
local COMPONENT = Theme.Component
local PASS_GRANT_PREFIX = "pass_"
local MEMBERSHIP_GRANT = "membership"
local SEASON_GRANT = "season_premium"
local SEASON_ITEM = "bay_pass"
local GIFT_KIND = "gift_pass"

-- The state a card's answer depends on: a screen re-renders when any of these change.
ShopView.Paths = {
	{ "Session", "Policy" },
	{ "Session", "Passes" },
	{ "Session", "Member" },
	{ "Session", "Income" },
	{ "Purchases" },
	{ "Eggs" },
	{ "Sprint" },
	{ "Seasons" },
	{ "Incubators" },
	{ "Reach" },
}

-- Which timed boosts are running: their seconds tick every second, so screens re-render only when this set changes.
function ShopView.runningBoosts(StateController: any): string
	local ids: { string } = {}
	for id, left in StateController.get("Boosts") or {} do
		if type(left) == "number" and left > 0 then
			table.insert(ids, id)
		end
	end
	for id, on in StateController.getWorld({ "Boosts" }) or {} do
		if on == true then
			table.insert(ids, "world_" .. id)
		end
	end
	table.sort(ids)
	return table.concat(ids, ",")
end

local prices: { [string]: number } = {}
local asked: { [string]: boolean } = {}
local waiting: { [string]: { (number?) -> () } } = {}

local function emptySeason(): any
	return { Xp = 0, BoughtTiers = 0, Premium = false, ClaimedFree = {}, ClaimedPremium = {}, Tokens = 0 }
end

function ShopView.hasPass(StateController: any, passId: string): boolean
	return StateController.get({ "Session", "Passes", passId }) == true or StateController.get({ "Purchases", "GiftedPasses", passId }) == true
end

function ShopView.longestHatch(StateController: any): number?
	local now = StateController.serverNow()
	local longest: number? = nil
	for _, entry in StateController.get("Incubators") or {} do
		if type(entry) == "table" then
			local left = entry.StartedAt + entry.Duration - now
			if left > 0 and (longest == nil or left > longest) then
				longest = left
			end
		end
	end
	return longest
end

function ShopView.context(StateController: any): ShopRules.Context
	local policy = StateController.get({ "Session", "Policy" }) or {}
	local purchases = StateController.get("Purchases") or {}
	local passes: { [string]: boolean } = {}
	for _, row in Monetization.Passes do
		if ShopView.hasPass(StateController, row.Id) then
			passes[row.Id] = true
		end
	end
	local eggs = 0
	for _, count in StateController.get("Eggs") or {} do
		eggs += (count.Free or 0) + (count.Paid or 0)
	end
	return {
		Known = policy.Known == true,
		Restricted = policy.PaidRandomRestricted ~= false,
		SubscriptionAllowed = policy.SubscriptionAllowed == true,
		AdsAllowed = policy.AdsAllowed == true,
		Passes = passes,
		Member = StateController.get({ "Session", "Member" }) == true,
		ProductCounts = purchases.ProductCounts or {},
		StarterPack = purchases.StarterPack == true,
		EggCount = eggs,
		SprintLevel = StateController.get({ "Sprint", "Level" }) or 0,
		Season = StateController.get({ "Seasons", Season.Id }) or emptySeason(),
		HatchLongest = ShopView.longestHatch(StateController),
		HasPlot = nil,
	}
end

-- A Config grant name ("pass_supercars", "membership") or an item id, as the item id the shop lists.
function ShopView.resolve(name: string?): string?
	if not name then
		return nil
	end
	if string.sub(name, 1, #PASS_GRANT_PREFIX) == PASS_GRANT_PREFIX then
		return string.sub(name, #PASS_GRANT_PREFIX + 1)
	elseif name == MEMBERSHIP_GRANT then
		return Monetization.Subscription.Id
	elseif name == SEASON_GRANT then
		return SEASON_ITEM
	end
	return if ShopRules.item(name) then name else nil
end

function ShopView.glyph(item: ShopRules.Item): string
	local glyphs = COMPONENT.ShopGlyphs
	if item.Kind == "membership" then
		return glyphs.membership
	elseif item.Kind == "pass" then
		return glyphs[item.Id] or glyphs.membership
	end
	return glyphs[item.Row.Kind] or glyphs.cash_minutes
end

function ShopView.name(item: ShopRules.Item): string
	return Copy.row(item.Row, "Name")
end

function ShopView.line(item: ShopRules.Item): string
	return Copy.row(item.Row, "Description")
end

-- What a cash pack pays this player now, the same formula the grant runs.
function ShopView.cashNow(StateController: any, item: ShopRules.Item): number?
	if item.Kind ~= "product" or item.Row.Kind ~= "cash_minutes" then
		return nil
	end
	return ShopView.cashMinutes(StateController, item.Row.Payload)
end

function ShopView.cashMinutes(StateController: any, minutes: number): number
	local income = StateController.get({ "Session", "Income" }) or 0
	local reach = StateController.get("Reach") or 1
	return math.floor(Formulas.cashMinutes(minutes, income, reach) + 0.5)
end

function ShopView.reasonText(reason: string?): string
	if reason and T.Reasons[reason] then
		return T.Reasons[reason]
	end
	return Preview.reason(reason)
end

-- The live Robux price, cached; nil until Roblox answers, and for the membership, which shows "View".
function ShopView.price(item: ShopRules.Item, onReady: ((number?) -> ())?): number?
	if prices[item.Id] then
		return prices[item.Id]
	end
	if item.Kind == "membership" or not ShopRules.isListed(item) then
		return nil
	end
	if onReady then
		waiting[item.Id] = waiting[item.Id] or {}
		table.insert(waiting[item.Id], onReady)
	end
	if asked[item.Id] then
		return nil
	end
	asked[item.Id] = true
	task.spawn(function()
		local infoType = if item.Kind == "pass" then Enum.InfoType.GamePass else Enum.InfoType.Product
		local ok, info = pcall(function()
			return MarketplaceService:GetProductInfoAsync(ShopRules.robloxId(item), infoType)
		end)
		local price = if ok and type(info) == "table" and type(info.PriceInRobux) == "number" then info.PriceInRobux else nil
		if price then
			prices[item.Id] = price
		else
			asked[item.Id] = nil
		end
		local callbacks = waiting[item.Id] or {}
		waiting[item.Id] = nil
		for _, callback in callbacks do
			task.spawn(callback, price)
		end
	end)
	return nil
end

export type Offer = {
	Hidden: boolean,
	Reason: string?,
	Label: string,
	Enabled: boolean,
	Owned: boolean,
}

-- What a card's button says and whether it can be pressed. With the shop off or no id it reads "Coming soon".
function ShopView.offer(item: ShopRules.Item, context: ShopRules.Context): Offer
	local reason = ShopRules.blocker(item, context)
	if reason == ShopRules.Reason.Hidden then
		return { Hidden = true, Reason = reason, Label = "", Enabled = false, Owned = false }
	end
	local owned = reason == ShopRules.Reason.Owned
	if reason == ShopRules.Reason.Off then
		return { Hidden = false, Reason = reason, Label = T.ComingSoon, Enabled = false, Owned = false }
	end
	local price = ShopView.price(item)
	local label = if price then Format.number(price) else T.View
	return { Hidden = false, Reason = reason, Label = label, Enabled = reason == nil, Owned = owned }
end

function ShopView.isGift(item: ShopRules.Item): boolean
	return item.Kind == "product" and item.Row.Kind == GIFT_KIND
end

-- Asks the server to open the prompt. Every refusal comes back with its reason and is said in a toast.
function ShopView.buy(itemId: string, recipientId: number?): boolean
	local NotificationController = require(Controllers.NotificationController) :: any
	local ok, reason = Net.request("Buy", itemId, recipientId)
	if not ok then
		NotificationController.toast(ShopView.reasonText(reason), "bad")
	end
	return ok
end

function ShopView.step(step: string, itemId: string?)
	Net.send("ShopStep", step, itemId)
end

-- Opens the Shop at an item, for the quiet buttons beside the things they help.
function ShopView.open(itemId: string?)
	local UIController = require(Controllers.UIController) :: any
	UIController.open("Shop", { Item = itemId })
end

-- Whether a quiet in-context button for this item should show: not for an item this player cannot see or already has.
function ShopView.offered(StateController: any, itemId: string): boolean
	local item = ShopRules.item(itemId)
	if not item then
		return false
	end
	local offer = ShopView.offer(item, ShopView.context(StateController))
	return not offer.Hidden and not offer.Owned
end

-- Whether any gift can be offered at all: the Trade player list shows its Gift button only then.
function ShopView.canGift(StateController: any): boolean
	local context = ShopView.context(StateController)
	for _, row in Monetization.Products do
		if row.Kind == GIFT_KIND and row.Giftable then
			local item = ShopRules.item(row.Id)
			if item and not ShopRules.isHidden(item, context) then
				return true
			end
		end
	end
	return false
end

export type ContextProps = {
	Item: string,
	Text: string,
	Glyph: string?,
	Parent: Instance?,
	LayoutOrder: number?,
	Name: string?,
}

-- One quiet button beside the thing it helps (`09-MONETIZATION.md` section 3). It opens the Shop at the item's card:
-- the purchase still starts from that card. Nil when the item is hidden from this player or already theirs.
function ShopView.contextButton(StateController: any, props: ContextProps): any?
	if not ShopView.offered(StateController, props.Item) then
		return nil
	end
	local Button = require(UI.Components.Button) :: any
	local itemId = props.Item
	return Button.new({
		Text = props.Text,
		Glyph = props.Glyph or "cart",
		Variant = "ghost",
		Size = "Small",
		Parent = props.Parent,
		LayoutOrder = props.LayoutOrder,
		Name = props.Name or "ShopLink",
		OnActivated = function()
			ShopView.open(itemId)
		end,
	})
end

return ShopView

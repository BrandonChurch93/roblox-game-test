--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Net = require(Shared.Net)
local Eggs = require(Shared.Config.Eggs) :: any
local Events = require(Shared.Config.Events) :: any
local Season = require(Shared.Config.Season) :: any
local Text = require(Shared.Config.Text) :: any
local UI = script.Parent.Parent
local EggOddsSheet = require(UI.EggOddsSheet)
local Layers = require(UI.Layers)
local Make = require(UI.Make)
local Preview = require(UI.Preview)
local Theme = require(UI.Theme)
local Components = UI.Components
local Button = require(Components.Button)
local Panel = require(Components.Panel)
local PriceTag = require(Components.PriceTag)
local Viewport3D = require(Components.Viewport3D)
local Controllers = UI.Parent.Controllers

local T = Text.CityHallScreen
local COMPONENT = Theme.Component
local SHOP = Events.Play.TokenShop
local FILL = "Paper"
local WELL = "Sand"
local LINE = "Ink"

type Owned = { Destroy: (any) -> () }
type Offer = { Currency: string, Price: number, Tag: PriceTag.PriceTag, Button: Button.Button }

local function balancePath(currency: string): { string }
	if currency == "FestivalTokens" then
		return { "Seasons", Season.Id, "Tokens" }
	end
	return { currency }
end

local function build(context: { close: () -> (), args: any })
	local StateController = require(Controllers.StateController) :: any
	local NotificationController = require(Controllers.NotificationController) :: any

	local owned: { Owned } = {}
	local unsubscribe: { () -> () } = {}
	local offers: { Offer } = {}
	local wallets: { [string]: PriceTag.PriceTag } = {}
	local firstFocus: GuiObject? = nil
	local busy = false

	local function keep<X>(object: X): X
		table.insert(owned, object :: any)
		return object
	end

	local function balance(currency: string): number
		return StateController.get(balancePath(currency)) or 0
	end

	local function request(name: string, ...: any): (boolean, any)
		if busy then
			return false, nil
		end
		busy = true
		local ok, result = Net.request(name, ...)
		busy = false
		if not ok then
			NotificationController.toast(Preview.reason(result), "bad")
		end
		return ok, result
	end

	local panel = Panel.new({
		Title = T.Title,
		Glyph = Theme.Map.ServiceGlyphs.rank_and_index,
		Name = "CityHall",
		Footer = not Layers.isSheet(),
		Width = COMPONENT.HallPanelWidth,
		Height = COMPONENT.HallPanelHeight,
		OnClose = context.close,
	})
	local body = panel.Body
	Make.list(body, "V", Theme.Space.S)
	-- Both token balances on the heading's line, so each price reads against what the player holds.
	local head = Make.frame({ Name = "Head", Size = UDim2.new(1, 0, 0, COMPONENT.PriceTagHeight), LayoutOrder = 0 }, body)
	Make.list(head, "H", Theme.Space.M)
	local heading = Make.label(T.Heading, { Size = "Label", Font = "Heading", Text = "Ink", On = FILL }, {
		Name = "Heading",
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = 0,
	}, head)
	Make.flex(heading)
	for order, row in SHOP.Eggs do
		if not wallets[row.Currency] then
			wallets[row.Currency] = PriceTag.new({ Currency = row.Currency, Amount = balance(row.Currency), Plain = true, Parent = head, LayoutOrder = order })
		end
	end
	if panel.Footer then
		local hint = Make.label(T.Hint, { Size = "Body", Font = "Body", Text = "InkSoft", On = FILL }, {
			Name = "Hint",
			TextXAlignment = Enum.TextXAlignment.Left,
			LayoutOrder = 1,
		}, panel.Footer)
		Make.flex(hint)
		local UIController = require(Controllers.UIController) :: any
		keep(Button.new({
			Text = Text.RankScreen.Title,
			Glyph = "crown",
			Variant = "ghost",
			Size = "Small",
			Parent = panel.Footer,
			LayoutOrder = 2,
			Name = "Rank",
			OnActivated = function()
				UIController.open("Rank")
			end,
		}))
	end

	local function chances(eggId: string)
		local ok, details = request("EggDetails", eggId)
		if ok and type(details) == "table" then
			EggOddsSheet.open({ EggId = eggId, Details = details })
		end
	end

	local function offerRow(order: number, row: any)
		local eggId: string = row.Egg
		local price: number = Events.Rewards[row.Price]
		local height: number = COMPONENT.HallRowHeight
		local frame = Make.fill(FILL, { Name = eggId, Size = UDim2.new(1, 0, 0, height), LayoutOrder = order }, body)
		keep({ Destroy = function()
			frame:Destroy()
		end })
		Make.corner(frame, "Medium")
		Make.stroke(frame, "Thin", LINE)
		Make.padding(frame, Theme.Space.M)
		Make.list(frame, "H", Theme.Space.M, { VerticalAlignment = Enum.VerticalAlignment.Center })
		local inner = height - 2 * Theme.Space.M
		local well = Make.fill(WELL, { Size = UDim2.fromOffset(inner, inner), LayoutOrder = 1 }, frame)
		Make.corner(well, "Medium")
		Preview.eggStage(well, eggId, "Small")
		keep(Viewport3D.new({ Model = Preview.egg(eggId), Fallback = "egg", FallbackOn = WELL, Turning = true, Parent = well }))
		local column = Make.frame({ Size = UDim2.fromScale(0, 1), LayoutOrder = 2 }, frame)
		Make.flex(column)
		-- The focus ring reaches past Chances: at XS it lay over a From line that wraps.
		Make.list(column, "V", Theme.Space.M, { VerticalAlignment = Enum.VerticalAlignment.Center })
		Make.label(Eggs.ById[eggId].Name, { Size = "Title", Font = "Heading", Text = "Ink", On = FILL }, {
			TextXAlignment = Enum.TextXAlignment.Left,
			LayoutOrder = 1,
		}, column)
		Make.label(T.From[row.Currency], { Size = "Body", Font = "Body", Text = "InkSoft", On = FILL }, {
			AutomaticSize = Enum.AutomaticSize.Y,
			Size = UDim2.fromScale(1, 0),
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			LayoutOrder = 2,
		}, column)
		local more = keep(Button.new({
			Text = T.Chances,
			Variant = "ghost",
			Glyph = "info",
			Size = "Small",
			Parent = column,
			LayoutOrder = 3,
			Name = "Chances",
			OnActivated = function()
				chances(eggId)
			end,
		}))
		firstFocus = firstFocus or more.Instance
		local buyColumn = Make.frame({ Size = UDim2.new(0, COMPONENT.LabSellAllWidth, 1, 0), LayoutOrder = 3 }, frame)
		Make.list(buyColumn, "V", Theme.Space.S, {
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
			VerticalAlignment = Enum.VerticalAlignment.Center,
		})
		local tag = keep(PriceTag.new({ Currency = row.Currency, Amount = price, Balance = balance(row.Currency), Parent = buyColumn, LayoutOrder = 1 }))
		local buy = keep(Button.new({
			Text = T.Buy,
			Variant = "primary",
			Size = "Small",
			Width = COMPONENT.LabSellAllWidth,
			Parent = buyColumn,
			LayoutOrder = 2,
			Name = "Buy",
			OnActivated = function()
				if tag:isShort() then
					tag:refuse()
					return
				end
				request("BuyTokenEgg", eggId)
			end,
		}))
		buy:setDisabled(tag:isShort())
		table.insert(offers, { Currency = row.Currency, Price = price, Tag = tag, Button = buy })
	end

	for order, row in SHOP.Eggs do
		offerRow(order, row)
	end

	for currency, wallet in wallets do
		table.insert(unsubscribe, StateController.observe(balancePath(currency), function(value: any)
			local amount = if type(value) == "number" then value else 0
			wallet:set(amount)
			for _, offer in offers do
				if offer.Currency == currency then
					offer.Tag:set(offer.Price, amount)
					offer.Button:setDisabled(offer.Tag:isShort())
				end
			end
		end))
	end

	return {
		Panel = panel,
		FirstFocus = firstFocus,
		Destroy = function()
			for _, wallet in wallets do
				wallet:Destroy()
			end
			for _, release in unsubscribe do
				release()
			end
			for _, object in owned do
				object:Destroy()
			end
		end,
	}
end

return {
	Name = "CityHall",
	build = build,
}

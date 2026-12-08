--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Format = require(Shared.Format)
local Formulas = require(Shared.Formulas)
local Net = require(Shared.Net)
local Districts = require(Shared.Config.Districts) :: any
local Eggs = require(Shared.Config.Eggs) :: any
local Text = require(Shared.Config.Text) :: any
local Upgrades = require(Shared.Config.Upgrades) :: any
local UI = script.Parent.Parent
local Glyph = require(UI.Glyph)
local Layers = require(UI.Layers)
local Make = require(UI.Make)
local Preview = require(UI.Preview)
local Theme = require(UI.Theme)
local UpgradeRow = require(UI.UpgradeRow)
local Components = UI.Components
local Button = require(Components.Button)
local Panel = require(Components.Panel)
local PriceTag = require(Components.PriceTag)
local Viewport3D = require(Components.Viewport3D)
local Controllers = UI.Parent.Controllers

local T = Text.EggLabScreen
local COMPONENT = Theme.Component
local FILL = "Paper"
local WELL = "Sand"
local LINE = "Ink"
local MUTED = "TextMuted"

type Owned = { Destroy: (any) -> () }

local function build(context: { close: () -> (), args: any })
	local StateController = require(Controllers.StateController) :: any
	local UIController = require(Controllers.UIController) :: any
	local NotificationController = require(Controllers.NotificationController) :: any

	local owned: { Owned } = {}
	local unsubscribe: { () -> () } = {}
	local offers: { UpgradeRow.Offer } = {}
	local tab: string = if context.args and context.args.Tab == "Sell" then "Sell" else "Upgrades"
	local firstFocus: GuiObject? = nil
	local busy = false
	local running = true
	local later: () -> ()
	local render: () -> ()

	local function keep<X>(object: X): X
		table.insert(owned, object :: any)
		return object
	end

	local function instanceOwned<X>(instance: X): X
		keep({ Destroy = function()
			(instance :: any):Destroy()
		end })
		return instance
	end

	local panel
	panel = Panel.new({
		Title = T.Title,
		Glyph = Theme.Map.ServiceGlyphs.upgrades_and_egg_sell,
		Name = "EggLab",
		-- On a phone the hint's line is worth more as another row.
		Footer = not Layers.isSheet(),
		Width = COMPONENT.LabPanelWidth,
		Height = COMPONENT.LabPanelHeight,
		Tabs = {
			{ Id = "Upgrades", Text = T.Tabs.Upgrades },
			{ Id = "Sell", Text = T.Tabs.Sell },
		},
		SelectedTab = tab,
		OnTab = function(id: string)
			tab = id
			panel.Body.CanvasPosition = Vector2.zero
			render()
		end,
		OnClose = context.close,
	})
	local body = panel.Body
	Make.list(body, "V", Theme.Space.S)
	-- The player's cash beside the tabs, so every "Need ... more" can be read against it.
	local wallet = PriceTag.new({ Amount = StateController.get("Cash") or 0, Plain = true, Parent = panel.Slot })
	local hint = Make.label("", { Size = "Body", Font = "Body", Text = "InkSoft", On = FILL }, {
		Name = "Hint",
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = 1,
	}, panel.Footer)
	if panel.Footer then
		Make.flex(hint)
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

	local function card(order: number, height: number, fill: string): Frame
		local frame = Make.fill(fill, { Size = UDim2.new(1, 0, 0, height), LayoutOrder = order }, body)
		Make.corner(frame, "Medium")
		Make.stroke(frame, "Thin", if fill == FILL then LINE else MUTED)
		Make.padding(frame, Theme.Space.M)
		Make.list(frame, "H", Theme.Space.M, { VerticalAlignment = Enum.VerticalAlignment.Center })
		return instanceOwned(frame)
	end

	local function badge(parent: Instance, fill: string, size: number, radius: string?): Frame
		local frame = Make.fill(fill, { Size = UDim2.fromOffset(size, size), LayoutOrder = 1 }, parent)
		Make.corner(frame, radius or "Small")
		return frame
	end

	local function upgradeRow(order: number, id: string, cash: number)
		local focus = UpgradeRow.build({
			Id = id,
			Level = StateController.get({ "Upgrades", id }) or 0,
			Cash = cash,
			Order = order,
			Parent = body,
			Keep = keep,
			Offers = offers,
			OnBuy = function(upgrade: string, level: number)
				request("BuyUpgrade", upgrade, level)
			end,
		})
		firstFocus = firstFocus or focus
	end

	local function sellPrice(eggId: string): number
		local district = Districts.ById[Eggs.ById[eggId].District]
		local order = if district then district.Order else (StateController.get("Reach") or 1)
		return Formulas.eggSellPrice(order, StateController.get({ "Session", "Multiplier" }) or 1)
	end

	local function sellRow(order: number, eggId: string, free: number)
		local each = sellPrice(eggId)
		local frame = card(order, COMPONENT.LabSellRowHeight, FILL)
		frame.Name = eggId
		local inner = COMPONENT.LabSellRowHeight - 2 * Theme.Space.M
		local well = badge(frame, WELL, inner)
		Preview.eggStage(well, eggId, "Small")
		keep(Viewport3D.new({ Model = Preview.egg(eggId), Fallback = "egg", FallbackOn = WELL, Turning = false, Parent = well }))
		local column = Make.frame({ Size = UDim2.fromScale(0, 1), LayoutOrder = 2 }, frame)
		Make.flex(column)
		Make.list(column, "V", Theme.Space.XS, { VerticalAlignment = Enum.VerticalAlignment.Center })
		Make.label(Eggs.ById[eggId].Name, { Size = "Label", Font = "Heading", Text = "Ink", On = FILL }, {
			AutomaticSize = Enum.AutomaticSize.Y,
			Size = UDim2.fromScale(1, 0),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			LayoutOrder = 1,
		}, column)
		Make.label(
			Copy.named(T.HaveEach, { count = Copy.fillNumber(free), price = Format.cash(each) }),
			{ Size = "Body", Font = "Body", Text = "InkSoft", On = FILL },
			{ LayoutOrder = 2 },
			column
		)
		-- One egg needs one button; Sell one and Sell all would do the same thing.
		if free == 1 then
			local only = keep(Button.new({
				Text = Copy.named(T.SellOnlyFor, { price = Format.cash(each) }),
				Variant = "cash",
				Size = "Small",
				Width = COMPONENT.LabSellAllWidth,
				Parent = frame,
				LayoutOrder = 3,
				Name = "SellOne",
				OnActivated = function()
					request("SellEggs", eggId, 1)
				end,
			}))
			firstFocus = firstFocus or only.Instance
			return
		end
		local one = keep(Button.new({
			Text = T.SellOne,
			Variant = "ghost",
			Size = "Small",
			Parent = frame,
			LayoutOrder = 4,
			Name = "SellOne",
			OnActivated = function()
				request("SellEggs", eggId, 1)
			end,
		}))
		firstFocus = firstFocus or one.Instance
		keep(Button.new({
			Text = Copy.named(T.SellAllFor, { price = Format.cash(each * free) }),
			Variant = "cash",
			Size = "Small",
			-- One width for every cash button keeps each Sell one in the same column.
			Width = COMPONENT.LabSellAllWidth,
			Parent = frame,
			LayoutOrder = 5,
			Name = "SellAll",
			OnActivated = function()
				UIController.confirm({
					Title = Eggs.ById[eggId].Name,
					Body = Copy.named(T.SellAllBody, { count = Copy.fillNumber(free), price = Format.cash(each * free) }),
					Glyph = "coin",
					ConfirmText = T.SellAll,
					OnConfirm = function()
						request("SellEggs", eggId, free)
					end,
				})
			end,
		}))
	end

	function render()
		for _, object in owned do
			object:Destroy()
		end
		table.clear(owned)
		table.clear(offers)
		firstFocus = nil
		if tab == "Upgrades" then
			hint.Text = T.Hint
			local cash: number = StateController.get("Cash") or 0
			local restricted = StateController.get({ "Session", "Policy", "PaidRandomRestricted" }) == true
			for order, id in Upgrades.Order do
				if not (restricted and Upgrades.ById[id].IsPaidRandomModifier) then
					upgradeRow(order, id, cash)
				end
			end
			return
		end
		hint.Text = T.SellHint
		local eggs = StateController.get("Eggs") or {}
		local ids: { string } = {}
		for eggId, count in eggs do
			if Eggs.ById[eggId] and count.Free > 0 then
				table.insert(ids, eggId)
			end
		end
		table.sort(ids)
		if #ids == 0 then
			local empty = instanceOwned(Make.frame({ Name = "Empty", Size = UDim2.new(1, 0, 0, COMPONENT.LabEmptyHeight), LayoutOrder = 1 }, body))
			Make.list(empty, "V", Theme.Space.L, {
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				VerticalAlignment = Enum.VerticalAlignment.Center,
			})
			local well = badge(empty, WELL, COMPONENT.LabEmptyWell, "Pill")
			local glyph = Glyph.new("egg", COMPONENT.GlyphSize.Huge, Theme.text("Ink", WELL))
			glyph.AnchorPoint = Vector2.new(0.5, 0.5)
			glyph.Position = UDim2.fromScale(0.5, 0.5)
			glyph.Parent = well
			Make.label(T.SellEmpty, { Size = "Label", Font = "Body", Text = "InkSoft", On = FILL }, { LayoutOrder = 2 }, empty)
			return
		end
		for order, eggId in ids do
			sellRow(order, eggId, eggs[eggId].Free)
		end
	end

	render()
	local pending = false
	function later()
		if pending then
			return
		end
		pending = true
		task.defer(function()
			pending = false
			if running then
				render()
			end
		end)
	end
	for _, path in { { "Upgrades" }, { "Eggs" }, { "Session", "Policy" } } do
		table.insert(unsubscribe, StateController.observe(path, later))
	end
	-- Cash moves every income tick: only the price tags follow it, so the rows do not rebuild each second.
	table.insert(unsubscribe, StateController.observe({ "Cash" }, function(value: any)
		if type(value) ~= "number" then
			return
		end
		wallet:set(value)
		for _, offer in offers do
			offer.Tag:set(offer.Price, value)
			offer.Button:setDisabled(offer.Tag:isShort())
		end
	end))

	return {
		Panel = panel,
		FirstFocus = firstFocus,
		Destroy = function()
			running = false
			wallet:Destroy()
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
	Name = "EggLab",
	build = build,
}

--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Format = require(Shared.Format)
local Formulas = require(Shared.Formulas)
local Net = require(Shared.Net)
local Districts = require(Shared.Config.Districts) :: any
local Sprint = require(Shared.Config.Sprint) :: any
local Text = require(Shared.Config.Text) :: any
local UI = script.Parent.Parent
local Glyph = require(UI.Glyph)
local Layers = require(UI.Layers)
local Make = require(UI.Make)
local Preview = require(UI.Preview)
local Theme = require(UI.Theme)
local Components = UI.Components
local Button = require(Components.Button)
local Chip = require(Components.Chip)
local Panel = require(Components.Panel)
local PriceTag = require(Components.PriceTag)
local ProgressBar = require(Components.ProgressBar)
local Controllers = UI.Parent.Controllers

local T = Text.GymScreen
local COMPONENT = Theme.Component
local FILL = "Paper"
local WELL = "Sand"
local LINE = "Ink"
local MARK = "Mint"
local MARK_DEEP = "MintDeep"
local MUTED = "TextMuted"

type Owned = { Destroy: (any) -> () }

local function districtRows(): { any }
	local rows = {}
	for id, row in Districts.ById do
		table.insert(rows, { Id = id, Name = row.Name, Order = row.Order })
	end
	table.sort(rows, function(a, b)
		return a.Order < b.Order
	end)
	return rows
end

local function build(context: { close: () -> (), args: any })
	local StateController = require(Controllers.StateController) :: any
	local NotificationController = require(Controllers.NotificationController) :: any

	local owned: { Owned } = {}
	local unsubscribe: { () -> () } = {}
	local firstFocus: GuiObject? = nil
	local offer: { Tag: PriceTag.PriceTag, Price: number, Button: Button.Button }? = nil
	local busy = false
	local running = true
	local later: () -> ()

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

	local panel = Panel.new({
		Title = T.Title,
		Glyph = "shoe",
		Name = "Gym",
		-- On a phone the hint's line left room for one belt row.
		Footer = not Layers.isSheet(),
		Width = COMPONENT.GymPanelWidth,
		Height = COMPONENT.GymPanelHeight,
		OnClose = context.close,
	})
	local body = panel.Body
	Make.list(body, "V", Theme.Space.M)
	local hint = Make.label(T.Hint, { Size = "Body", Font = "Body", Text = "InkSoft", On = FILL }, {
		Name = "Hint",
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = 1,
	}, panel.Footer)
	if panel.Footer then
		Make.flex(hint)
	end

	local function card(parent: Instance, order: number, height: number?, fill: string?): Frame
		local frame = Make.fill(fill or FILL, {
			Size = if height then UDim2.new(1, 0, 0, height) else UDim2.fromScale(1, 0),
			AutomaticSize = if height then Enum.AutomaticSize.None else Enum.AutomaticSize.Y,
			LayoutOrder = order,
		}, parent)
		Make.corner(frame, "Medium")
		Make.stroke(frame, "Thin", if (fill or FILL) == FILL then LINE else MUTED)
		Make.padding(frame, Theme.Space.M)
		return instanceOwned(frame)
	end

	local function heading(text: string, order: number)
		instanceOwned(Make.label(text, { Size = "Title", Font = "Display", Text = "Ink", On = FILL }, { LayoutOrder = order }, body))
	end

	local function buy(tier: number)
		if busy then
			return
		end
		busy = true
		local ok, reason = Net.request("BuyTreadmill", tier)
		busy = false
		if not ok then
			NotificationController.toast(Preview.reason(reason), "bad")
		end
	end

	local function status(order: number)
		local level: number = StateController.get({ "Sprint", "Level" }) or 0
		local xp: number = StateController.get({ "Sprint", "Xp" }) or 0
		local top = level >= Sprint.MaxLevel
		local need = Formulas.sprintXpToNext(level)
		local frame = card(body, order)
		frame.Name = "Status"
		Make.list(frame, "H", Theme.Space.L, { VerticalAlignment = Enum.VerticalAlignment.Center })
		-- A ring here showed the same progress as the bar beside it (G8.3 Gym round 1): a plain badge marks the card.
		local badgeSize: number = COMPONENT.GymStatusBadge
		local badge = Make.fill(MARK, { Size = UDim2.fromOffset(badgeSize, badgeSize), LayoutOrder = 1 }, frame)
		Make.corner(badge, "Medium")
		Make.stroke(badge, "Thin", LINE)
		local shoe = Glyph.new("shoe", COMPONENT.GlyphSize.Large, Theme.text("Ink", MARK))
		shoe.AnchorPoint = Vector2.new(0.5, 0.5)
		shoe.Position = UDim2.fromScale(0.5, 0.5)
		shoe.Parent = badge
		local column = Make.frame({ Size = UDim2.fromScale(0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2 }, frame)
		Make.flex(column)
		Make.list(column, "V", Theme.Space.S)
		Make.label(Copy.named(T.Level, { level = Copy.fillNumber(level) }), { Size = "Headline", Font = "Display", Text = "Ink", On = FILL }, { LayoutOrder = 1 }, column)
		local speedLine = Make.frame({ Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2 }, column)
		Make.list(speedLine, "H", Theme.Space.S, { VerticalAlignment = Enum.VerticalAlignment.Center })
		local glyph = Glyph.new("shoe", COMPONENT.GlyphSize.Small, Theme.text("InkSoft", FILL))
		glyph.LayoutOrder = 1
		glyph.Parent = speedLine
		Make.label(Copy.named(T.Speed, { speed = Copy.fillNumber(Formulas.walkSpeed(level)) }), { Size = "Label", Font = "Heading", Text = "InkSoft", On = FILL }, { LayoutOrder = 2 }, speedLine)
		if top then
			Make.label(T.Top, { Size = "Body", Font = "Body", Text = "TextGood", On = FILL }, { LayoutOrder = 3 }, column)
		else
			ProgressBar.new({ Value = xp / need, Color = MARK, Parent = column, LayoutOrder = 3 })
			Make.label(
				Copy.named(T.Progress, { xp = Format.number(xp), need = Format.number(need), next = Copy.fillNumber(level + 1) }),
				{ Size = "Body", Font = "Body", Text = "InkSoft", On = FILL },
				{ LayoutOrder = 4 },
				column
			)
		end
	end

	local function beltRow(parent: Instance, tier: number, have: number, cash: number)
		local row = Sprint.Treadmills[tier]
		local mine = tier <= have
		local current = tier == have
		local nextUp = tier == have + 1
		local frame = card(parent, tier, COMPONENT.GymRowHeight, if mine or nextUp then FILL else WELL)
		frame.Name = `Belt{tier}`
		local on = if mine or nextUp then FILL else WELL
		if current then
			local stroke = frame:FindFirstChildOfClass("UIStroke")
			if stroke then
				stroke.Color = Theme.color(MARK_DEEP)
				stroke.Thickness = Theme.Stroke.Heavy
			end
		end
		Make.list(frame, "H", Theme.Space.M, { VerticalAlignment = Enum.VerticalAlignment.Center })
		local badgeSize = COMPONENT.GymRowHeight - 2 * Theme.Space.M
		local badge = Make.fill(if mine then MARK else if nextUp then WELL else FILL, { Size = UDim2.fromOffset(badgeSize, badgeSize), LayoutOrder = 1 }, frame)
		Make.corner(badge, "Small")
		local mark = Glyph.new(if mine or nextUp then "shoe" else "lock", COMPONENT.GlyphSize.Medium, Theme.text(if mine then "Ink" else MUTED, if mine then MARK else if nextUp then WELL else FILL))
		mark.AnchorPoint = Vector2.new(0.5, 0.5)
		mark.Position = UDim2.fromScale(0.5, 0.5)
		mark.Parent = badge
		local column = Make.frame({ Size = UDim2.fromScale(0, 1), LayoutOrder = 2 }, frame)
		Make.flex(column)
		Make.list(column, "V", Theme.Space.XS, { VerticalAlignment = Enum.VerticalAlignment.Center })
		Make.label(row.Name, { Size = "Label", Font = "Heading", Text = if mine or nextUp then "Ink" else "InkSoft", On = on }, { LayoutOrder = 1 }, column)
		Make.label(Copy.named(T.Rate, { rate = Format.rate(row.XpPerSecond) }), { Size = "Body", Font = "Body", Text = if mine then "TextGood" else "InkSoft", On = on }, { LayoutOrder = 2 }, column)
		if current then
			keep(Chip.new({ Text = T.InUse, Glyph = "check", Fill = MARK, Size = "Large", Parent = frame, LayoutOrder = 3, Name = "InUse" }))
		elseif mine then
			keep(Chip.new({ Text = T.Owned, Glyph = "check", Fill = WELL, Size = "Large", Parent = frame, LayoutOrder = 3, Name = "Owned" }))
		elseif nextUp then
			local tag = keep(PriceTag.new({ Amount = row.Price, Balance = cash, ShortOnly = true, Parent = frame, LayoutOrder = 3 }))
			local button = keep(Button.new({
				Text = PriceTag.format("Cash", row.Price),
				Glyph = PriceTag.glyph("Cash"),
				Variant = "cash",
				Size = "Small",
				Width = COMPONENT.RowPriceButtonWidth,
				Disabled = tag:isShort(),
				Parent = frame,
				LayoutOrder = 4,
				Name = "Buy",
				OnActivated = function()
					buy(tier)
				end,
				OnRefused = function()
					tag:refuse()
				end,
			}))
			offer = { Tag = tag, Price = row.Price, Button = button }
			firstFocus = button.Instance
		else
			Make.label(Copy.named(T.BuyFirst, { belt = Sprint.Treadmills[tier - 1].Name }), { Size = "Body", Font = "Body", Text = MUTED, On = on }, { LayoutOrder = 3 }, frame)
		end
	end

	local function districtGrid(order: number)
		local level: number = StateController.get({ "Sprint", "Level" }) or 0
		local frame = instanceOwned(Make.frame({ Name = "Districts", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order }, body))
		local gap = Theme.Space.M
		local columns: number = COMPONENT.GymDistrictColumns
		local cell = math.floor((panel:contentWidth() - (columns - 1) * gap) / columns)
		Make.new("UIGridLayout", {
			CellSize = UDim2.fromOffset(cell, COMPONENT.GymDistrictHeight),
			CellPadding = UDim2.fromOffset(gap, gap),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}, frame)
		-- Done districts stay quiet; the first one still ahead is the goal and carries the weight (G8.3 Gym round 1).
		local goalFound = false
		for index, district in districtRows() do
			local need = Formulas.recommendedSprintLevel(district.Id)
			local ready = level >= need
			local goal = not ready and not goalFound
			goalFound = goalFound or goal
			local on = if ready or goal then FILL else WELL
			local tile = Make.fill(on, { Name = district.Id, LayoutOrder = index }, frame)
			Make.corner(tile, "Small")
			Make.stroke(tile, if goal then "Regular" else "Thin", if goal then LINE else MUTED)
			Make.padding(tile, Theme.Space.M, Theme.Space.S, Theme.Space.M, Theme.Space.S)
			Make.list(tile, "H", Theme.Space.S, { VerticalAlignment = Enum.VerticalAlignment.Center })
			local name = Make.label(district.Name, { Size = "Label", Font = "Heading", Text = if ready or goal then "Ink" else "InkSoft", On = on }, {
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
				LayoutOrder = 1,
			}, tile)
			Make.flex(name)
			local glyphName = if ready then "check" elseif goal then "shoe" else "lock"
			local tone = if ready then "TextGood" elseif goal then "Ink" else MUTED
			local glyph = Glyph.new(glyphName, COMPONENT.GlyphSize.Small, Theme.text(tone, on))
			glyph.LayoutOrder = 2
			glyph.Parent = tile
			local words = if ready then T.Ready
				elseif goal then Copy.named(T.NeedToGo, { level = Copy.fillNumber(need), count = Copy.fillNumber(need - level) })
				else Copy.named(T.Need, { level = Copy.fillNumber(need) })
			Make.label(words, {
				Size = "Body",
				Font = "Heading",
				Text = tone,
				On = on,
			}, { LayoutOrder = 3 }, tile)
		end
	end

	local function render()
		for _, object in owned do
			object:Destroy()
		end
		table.clear(owned)
		firstFocus = nil
		offer = nil
		local have: number = StateController.get({ "Sprint", "Treadmill" }) or 1
		local cash: number = StateController.get("Cash") or 0
		status(1)
		heading(T.Belts, 2)
		local belts = instanceOwned(Make.frame({ Name = "Belts", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 3 }, body))
		Make.list(belts, "V", Theme.Space.S)
		for tier = 1, #Sprint.Treadmills do
			beltRow(belts, tier, have, cash)
		end
		heading(T.Districts, 4)
		districtGrid(5)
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
	table.insert(unsubscribe, StateController.observe({ "Sprint" }, later))
	-- Cash moves every income tick: only the price tag follows it, so the list does not rebuild each second.
	table.insert(unsubscribe, StateController.observe({ "Cash" }, function(value: any)
		local current = offer
		if current and type(value) == "number" then
			current.Tag:set(current.Price, value)
			current.Button:setDisabled(current.Tag:isShort())
		end
	end))

	return {
		Panel = panel,
		FirstFocus = firstFocus,
		Destroy = function()
			running = false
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
	Name = "Gym",
	build = build,
}

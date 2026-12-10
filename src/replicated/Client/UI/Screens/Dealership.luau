--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Net = require(Shared.Net)
local Districts = require(Shared.Config.Districts) :: any
local Monetization = require(Shared.Config.Monetization) :: any
local Text = require(Shared.Config.Text) :: any
local Vehicles = require(Shared.Config.Vehicles) :: any
local UI = script.Parent.Parent
local CarStage = require(UI.CarStage)
local CarStats = require(UI.CarStats)
local Focus = require(UI.Focus)
local Glyph = require(UI.Glyph)
local Layers = require(UI.Layers)
local Make = require(UI.Make)
local Motion = require(UI.Motion)
local Preview = require(UI.Preview)
local Theme = require(UI.Theme)
local UiSound = require(UI.UiSound)
local Components = UI.Components
local Button = require(Components.Button)
local Chip = require(Components.Chip)
local Panel = require(Components.Panel)
local PriceTag = require(Components.PriceTag)
local ProgressBar = require(Components.ProgressBar)
local Controllers = UI.Parent.Controllers

local T = Text.DealershipScreen
local COMPONENT = Theme.Component
local SHEET = COMPONENT.DealerSheet
local TOUCH: number = Theme.Layout.TouchTargetMin
local FILL = "Paper"
local LINE = "Ink"
local MUTED = "TextMuted"
local PREMIUM = "Premium"
local PASS_PREFIX = "pass_"
local MEMBERSHIP = "membership"
local SEASON = "season_premium"

type Owned = { Destroy: (any) -> () }

local function tabs(): { { Id: string, Text: string } }
	local items = {}
	for _, class in Vehicles.ClassOrder do
		table.insert(items, { Id = class, Text = T.Tabs[class] })
	end
	table.insert(items, { Id = PREMIUM, Text = T.Tabs.Premium })
	return items
end

local function carsIn(tab: string): { string }
	if tab == PREMIUM then
		return Vehicles.PremiumOrder
	end
	local list = {}
	for _, id in Vehicles.CashOrder do
		if Vehicles.ById[id].Class == tab then
			table.insert(list, id)
		end
	end
	return list
end

local function tabOf(id: string): string?
	local row = Vehicles.ById[id]
	if not row then
		return nil
	elseif row.Source == "premium" then
		return PREMIUM
	elseif row.Source == "cash" then
		return row.Class
	end
	return nil
end

local function passName(id: string): string
	for _, row in Monetization.Passes do
		if row.Id == id then
			return row.Name
		end
	end
	return id
end

local function sourceLine(row: any): string
	local grant: string = row.Grant or ""
	if string.sub(grant, 1, #PASS_PREFIX) == PASS_PREFIX then
		return Copy.named(T.Source.Pass, { pass = passName(string.sub(grant, #PASS_PREFIX + 1)) })
	elseif grant == MEMBERSHIP then
		return Copy.named(T.Source.Membership, { name = Monetization.Subscription.Name })
	elseif grant == SEASON then
		return T.Source.Season
	end
	return ""
end

local function build(context: { close: () -> (), args: any })
	local StateController = require(Controllers.StateController) :: any
	local NotificationController = require(Controllers.NotificationController) :: any
	local UIController = require(Controllers.UIController) :: any

	local sheet = Layers.isSheet()
	local owned: { Owned } = {}
	local unsubscribe: { () -> () } = {}
	local connections: { RBXScriptConnection } = {}
	local offer: { Tag: PriceTag.PriceTag, Price: number, Button: any }? = nil
	local asked: string? = if context.args and type(context.args.Car) == "string" then context.args.Car else nil
	local tab: string = (asked and tabOf(asked)) or Vehicles.ClassOrder[1]
	local selected: string? = if asked and tabOf(asked) then asked else nil
	local firstFocus: GuiObject? = nil
	local busy = false
	local running = true
	local render: () -> ()
	local wallet: PriceTag.PriceTag? = nil
	local rowPrices: { { Label: TextLabel, Glyph: GuiObject, Price: number, On: string } } = {}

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

	local function ownedCars(): { [string]: any }
		return StateController.get({ "Vehicles", "Owned" }) or {}
	end

	local function bestCar(): string?
		return CarStats.best(ownedCars())
	end

	local function opens(row: any, bestSpeed: number): string?
		local rank: number = StateController.get("Rank") or 0
		local found: any = nil
		for _, id in Districts.Order do
			local district = Districts.ById[id]
			if district.MinCarSpeed > bestSpeed and district.MinCarSpeed <= row.TopSpeed then
				found = district
			end
		end
		if not found then
			return nil
		elseif found.MinRank > rank then
			return Copy.named(T.OpensRank, { district = found.Name, rank = Copy.fillNumber(found.MinRank) })
		end
		return Copy.named(T.Opens, { district = found.Name })
	end

	local panel
	panel = Panel.new({
		Title = T.Title,
		Glyph = "car",
		Name = "Dealership",
		-- On a phone the hint's line pushed the last stat rows under the fade.
		Footer = not sheet,
		Width = COMPONENT.DealerPanelWidth,
		Height = COMPONENT.DealerPanelHeight,
		Tabs = tabs(),
		SelectedTab = tab,
		OnTab = function(id: string)
			tab = id
			selected = nil
			panel.Body.CanvasPosition = Vector2.zero
			render()
		end,
		OnClose = context.close,
	})
	local body = panel.Body
	Make.list(body, "V", Theme.Space.M)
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

	local function pick(id: string)
		if id == selected then
			return
		end
		UiSound.play("click")
		selected = id
		render()
	end

	local function pressable(hit: GuiButton, scale: UIScale, onPick: () -> ())
		Focus.attach(hit, "Medium")
		for _, connection in Motion.pressable(hit, scale) do
			table.insert(connections, connection)
		end
		table.insert(connections, hit.Activated:Connect(onPick))
	end

	local function paintPrice(entry: { Label: TextLabel, Glyph: GuiObject, Price: number, On: string }, cash: number)
		local short = cash < entry.Price
		entry.Label.TextColor3 = Theme.text(if short then MUTED else "Ink", entry.On)
		Glyph.recolor(entry.Glyph, Theme.color(if short then MUTED else COMPONENT.DealerRowCoin))
	end

	local function listRow(parent: Instance, order: number, id: string, mine: boolean, cash: number)
		local row = Vehicles.ById[id]
		local chosen = id == selected
		local fill = if chosen then COMPONENT.DealerSelected else FILL
		local frame = Make.fill(fill, { Name = id, Size = UDim2.new(1, 0, 0, COMPONENT.DealerRowHeight), LayoutOrder = order }, parent)
		Make.corner(frame, "Medium")
		Make.stroke(frame, if chosen then "Heavy" else "Thin", LINE)
		local scale = Make.scale(frame)
		-- The hit button is a sibling of the content: inside the list it would take a slot and push the names out.
		local inner = Make.frame({ Name = "Content", Size = UDim2.fromScale(1, 1) }, frame)
		-- Every row keeps room for the selection bar, so a name does not jump when its row is picked.
		Make.padding(inner, Theme.Space.M + Theme.Space.S, Theme.Space.M, Theme.Space.M, Theme.Space.M)
		Make.list(inner, "H", Theme.Space.S, { VerticalAlignment = Enum.VerticalAlignment.Center })
		local names = Make.frame({ Size = UDim2.fromScale(0, 1), LayoutOrder = 1 }, inner)
		Make.flex(names)
		Make.list(names, "V", 0, { VerticalAlignment = Enum.VerticalAlignment.Center })
		Make.label(row.Name, { Size = "Label", Font = "Heading", Text = "Ink", On = fill }, { LayoutOrder = 1 }, names)
		Make.label(CarStats.mph(row.TopSpeed), { Size = "Caption", Font = "Body", Text = MUTED, On = fill }, { LayoutOrder = 2 }, names)
		if chosen then
			local bar = Make.fill(COMPONENT.DealerSelectedBar, {
				Name = "Accent",
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, Theme.Space.S, 0.5, 0),
				Size = UDim2.new(0, COMPONENT.DealerSelectedBarWidth, 1, -2 * Theme.Space.M),
				ZIndex = 2,
			}, frame)
			Make.corner(bar, "Pill")
		end
		if mine then
			local check = Glyph.new("check", COMPONENT.GlyphSize.Small, Theme.text("Ink", fill))
			check.LayoutOrder = 2
			check.Parent = inner
		elseif row.Source == "cash" then
			local price = Make.frame({ Name = "Price", Size = UDim2.fromScale(0, 1), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 2 }, inner)
			Make.list(price, "H", Theme.Space.XS, { VerticalAlignment = Enum.VerticalAlignment.Center })
			local coin = Glyph.new(PriceTag.glyph("Cash"), COMPONENT.GlyphSize.Small, Theme.color(COMPONENT.DealerRowCoin))
			coin.LayoutOrder = 1
			coin.Parent = price
			local label = Make.label(PriceTag.format("Cash", row.Price), { Size = "Label", Font = "Numbers", Text = "Ink", On = fill }, { LayoutOrder = 2 }, price)
			local entry = { Label = label, Glyph = coin, Price = row.Price, On = fill }
			paintPrice(entry, cash)
			table.insert(rowPrices, entry)
		end
		local hit = Make.hit({ Name = "Hit", Size = UDim2.fromScale(1, 1), ZIndex = 4 }, frame)
		pressable(hit, scale, function()
			pick(id)
		end)
		if chosen then
			firstFocus = firstFocus or hit
		end
	end

	local function pickerChip(parent: Instance, order: number, id: string, mine: boolean)
		local row = Vehicles.ById[id]
		local chosen = id == selected
		local fill = if chosen then COMPONENT.DealerSelected else FILL
		local frame = Make.fill(fill, { Name = id, Size = UDim2.fromOffset(0, SHEET.PickerHeight), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = order }, parent)
		Make.corner(frame, "Pill")
		Make.stroke(frame, if chosen then "Heavy" else "Thin", LINE)
		local scale = Make.scale(frame)
		local inner = Make.frame({ Name = "Content", Size = UDim2.fromScale(0, 1), AutomaticSize = Enum.AutomaticSize.X }, frame)
		Make.padding(inner, Theme.Space.L, 0, Theme.Space.L, 0)
		Make.list(inner, "H", Theme.Space.XS, { VerticalAlignment = Enum.VerticalAlignment.Center })
		if mine then
			local check = Glyph.new("check", COMPONENT.GlyphSize.Tiny, Theme.text("Ink", fill))
			check.LayoutOrder = 1
			check.Parent = inner
		end
		Make.label(row.Name, { Size = "Body", Font = "Heading", Text = "Ink", On = fill }, { LayoutOrder = 2 }, inner)
		local hit = Make.hit({ Name = "Hit", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), ZIndex = 4 }, frame)
		Make.new("UISizeConstraint", { MinSize = Vector2.new(TOUCH, TOUCH) }, hit)
		pressable(hit, scale, function()
			pick(id)
		end)
		if chosen then
			firstFocus = firstFocus or hit
		end
	end

	local function stage(parent: Instance, order: number, id: string, size: UDim2)
		keep(CarStage.new({ Id = id, Size = size, Label = CarStats.classText(id), Glyph = "gauge", Parent = parent, LayoutOrder = order }))
	end

	local function statRows(parent: Instance, order: number, row: any, best: any?)
		local height = if sheet then SHEET.StatHeight else COMPONENT.DealerStatHeight
		local labelWidth = if sheet then SHEET.LabelWidth else COMPONENT.DealerStatLabelWidth
		local valueWidth = if sheet then SHEET.ValueWidth else COMPONENT.DealerStatValueWidth
		local deltaWidth = if sheet then SHEET.DeltaWidth else COMPONENT.DealerDeltaWidth
		local list = Make.frame({ Name = "Stats", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order }, parent)
		Make.list(list, "V", Theme.Space.XS)
		for index, stat in CarStats.All do
			local value: number = row[stat.Key]
			local line = Make.frame({ Name = stat.Key, Size = UDim2.new(1, 0, 0, height), LayoutOrder = index }, list)
			Make.list(line, "H", Theme.Space.S, { VerticalAlignment = Enum.VerticalAlignment.Center })
			Make.label(CarStats.label(stat.Key), { Size = "Body", Font = "Body", Text = "InkSoft", On = FILL }, {
				AutomaticSize = Enum.AutomaticSize.None,
				Size = UDim2.new(0, labelWidth, 1, 0),
				TextXAlignment = Enum.TextXAlignment.Left,
				LayoutOrder = 1,
			}, line)
			local barHolder = Make.frame({ Size = UDim2.fromScale(0, 1), LayoutOrder = 2 }, line)
			Make.flex(barHolder)
			local bar = keep(ProgressBar.new({ Value = CarStats.share(stat, value), Color = COMPONENT.DealerBar, Parent = barHolder }))
			bar.Instance.AnchorPoint = Vector2.new(0, 0.5)
			bar.Instance.Position = UDim2.fromScale(0, 0.5)
			local track = bar.Instance:FindFirstChild("Track")
			local bestShare = if best then CarStats.share(stat, best[stat.Key]) else 0
			if best and track and bestShare > 0 then
				local mark = Make.fill(COMPONENT.DealerBest, {
					Name = "Best",
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(math.clamp(bestShare, 0, 1), 0.5),
					Size = UDim2.new(0, COMPONENT.DealerBestWidth, 1, Theme.Space.S),
					ZIndex = 3,
				}, track)
				Make.corner(mark, "Pill")
			end
			Make.label(CarStats.value(stat.Key, value), { Size = "Label", Font = "Numbers", Text = "Ink", On = FILL }, {
				Name = "Value",
				AutomaticSize = Enum.AutomaticSize.None,
				Size = UDim2.new(0, valueWidth, 1, 0),
				TextXAlignment = Enum.TextXAlignment.Right,
				LayoutOrder = 3,
			}, line)
			local delta = Make.frame({ Name = "Delta", Size = UDim2.new(0, deltaWidth, 1, 0), LayoutOrder = 4 }, line)
			Make.list(delta, "H", 0, { VerticalAlignment = Enum.VerticalAlignment.Center, HorizontalAlignment = Enum.HorizontalAlignment.Right })
			local difference = if best then value - best[stat.Key] else 0
			if difference ~= 0 then
				local better = if stat.Lower then difference < 0 else difference > 0
				local role = if better then "TextGood" else "TextBad"
				-- The arrow follows the number and the color follows the car: a shorter time is a down arrow in green.
				local arrow = Glyph.new(if difference > 0 then "arrow_up" else "arrow_down", COMPONENT.GlyphSize.Tiny, Theme.text(role, FILL))
				arrow.LayoutOrder = 1
				arrow.Parent = delta
				Make.label(Copy.fillNumber(math.abs(difference)), { Size = "Body", Font = "Numbers", Text = role, On = FILL }, { LayoutOrder = 2 }, delta)
			end
		end
	end

	-- The name, what the car opens and the way to get it share one row, so the stats and Buy fit without a scroll.
	local function head(parent: Instance, order: number, id: string, mine: boolean, bestSpeed: number, cash: number)
		local row = Vehicles.ById[id]
		local line = Make.frame({ Name = "Head", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order }, parent)
		Make.list(line, "H", Theme.Space.S, { VerticalAlignment = Enum.VerticalAlignment.Center })
		local names = Make.frame({ Name = "Names", Size = UDim2.fromScale(0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1 }, line)
		Make.flex(names)
		Make.list(names, "V", 0)
		Make.label(row.Name, { Size = if sheet then "Title" else "Headline", Font = "Display", Text = "Ink", On = FILL }, { Name = "Name", LayoutOrder = 1 }, names)
		local note: string? = nil
		local noteRole = "TextGood"
		if row.Source == "premium" then
			note, noteRole = sourceLine(row), "InkSoft"
		elseif not mine then
			note = opens(row, bestSpeed)
		end
		if note and note ~= "" then
			Make.label(note, { Size = "Body", Font = "Heading", Text = noteRole, On = FILL }, {
				Name = "Note",
				AutomaticSize = Enum.AutomaticSize.Y,
				Size = UDim2.fromScale(1, 0),
				TextXAlignment = Enum.TextXAlignment.Left,
				TextWrapped = true,
				LayoutOrder = 2,
			}, names)
		end
		if mine then
			keep(Chip.new({ Text = T.Owned, Glyph = "check", Fill = COMPONENT.DealerOwned, Size = "Large", Parent = line, LayoutOrder = 2, Name = "Owned" }))
			return
		end
		if row.Source == "premium" then
			if UIController.has("Shop") then
				local shop = keep(Button.new({
					Text = T.Shop,
					Glyph = "cart",
					Variant = "ghost",
					Parent = line,
					LayoutOrder = 2,
					Name = "Shop",
					OnActivated = function()
						UIController.open("Shop", { Item = row.Grant })
					end,
				}))
				firstFocus = shop.Instance
			end
			return
		end
		local tag = keep(PriceTag.new({ Amount = row.Price, Balance = cash, ShortOnly = true, Parent = line, LayoutOrder = 2 }))
		local buy = keep(Button.new({
			Text = PriceTag.format("Cash", row.Price),
			Glyph = PriceTag.glyph("Cash"),
			Variant = "cash",
			Disabled = tag:isShort(),
			Parent = line,
			LayoutOrder = 3,
			Name = "Buy",
			OnActivated = function()
				request("BuyCar", id)
			end,
			OnRefused = function()
				tag:refuse()
			end,
		}))
		offer = { Tag = tag, Price = row.Price, Button = buy }
		firstFocus = buy.Instance
	end

	local function detail(parent: Instance, id: string, mine: boolean, best: string?, cash: number)
		local row = Vehicles.ById[id]
		local bestRow = if best then Vehicles.ById[best] else nil
		local bestSpeed: number = if bestRow then bestRow.TopSpeed else 0
		local compared = if id ~= best then bestRow else nil
		if not sheet then
			stage(parent, 1, id, UDim2.new(1, 0, 0, COMPONENT.DealerStageHeight))
			head(parent, 2, id, mine, bestSpeed, cash)
			statRows(parent, 3, row, compared)
			return
		end
		-- A phone in landscape is wide and short: the stage stands beside the name and stats instead of above them.
		local gap = Theme.Space.M
		local columns = Make.frame({ Name = "Columns", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1 }, parent)
		Make.list(columns, "H", gap)
		stage(columns, 1, id, UDim2.fromOffset(SHEET.StageWidth, SHEET.StageHeight))
		local right = Make.frame({ Name = "Info", Size = UDim2.fromOffset(panel:contentWidth() - SHEET.StageWidth - gap, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2 }, columns)
		Make.list(right, "V", Theme.Space.S)
		head(right, 1, id, mine, bestSpeed, cash)
		statRows(right, 2, row, compared)
	end

	local function renderList(cars: { string }, mine: { [string]: any }, best: string?, cash: number)
		local gap = Theme.Space.L
		local columns = instanceOwned(Make.frame({ Name = "Columns", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1 }, body))
		Make.list(columns, "H", gap, { VerticalAlignment = Enum.VerticalAlignment.Top })
		local list = Make.frame({ Name = "Cars", Size = UDim2.fromOffset(COMPONENT.DealerListWidth, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1 }, columns)
		Make.list(list, "V", Theme.Space.S)
		for index, id in cars do
			listRow(list, index, id, mine[id] ~= nil, cash)
		end
		local right = Make.frame({ Name = "Detail", Size = UDim2.fromOffset(panel:contentWidth() - COMPONENT.DealerListWidth - gap, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2 }, columns)
		Make.list(right, "V", Theme.Space.M)
		detail(right, selected :: string, mine[selected :: string] ~= nil, best, cash)
	end

	local function renderSheet(cars: { string }, mine: { [string]: any }, best: string?, cash: number)
		local strip = instanceOwned(Make.new("ScrollingFrame", {
			Name = "Picker",
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			-- As tall as a touch target, so the chips' hits are not cut by the strip.
			Size = UDim2.new(1, 0, 0, math.max(SHEET.PickerHeight + 2 * Theme.Stroke.Heavy, TOUCH)),
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.X,
			ScrollingDirection = Enum.ScrollingDirection.X,
			ScrollBarThickness = 0,
			LayoutOrder = 1,
		}, body))
		Make.padding(strip, Theme.Stroke.Heavy)
		Make.list(strip, "H", Theme.Space.S, { VerticalAlignment = Enum.VerticalAlignment.Center })
		for index, id in cars do
			pickerChip(strip, index, id, mine[id] ~= nil)
		end
		local column = instanceOwned(Make.frame({ Name = "Detail", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2 }, body))
		Make.list(column, "V", Theme.Space.S)
		detail(column, selected :: string, mine[selected :: string] ~= nil, best, cash)
	end

	function render()
		for _, object in owned do
			object:Destroy()
		end
		table.clear(owned)
		for _, connection in connections do
			connection:Disconnect()
		end
		table.clear(connections)
		offer = nil
		table.clear(rowPrices)
		firstFocus = nil
		local cash: number = StateController.get("Cash") or 0
		local mine = ownedCars()
		local best = bestCar()
		local cars = carsIn(tab)
		if not selected or not table.find(cars, selected) then
			selected = cars[1]
			for _, id in cars do
				if mine[id] == nil then
					selected = id
					break
				end
			end
		end
		-- On the best car itself no marks are drawn, so the footer names it as the yardstick instead of explaining marks that are not there.
		local bestName = if best then Vehicles.ById[best].Name else ""
		hint.Text = if not best then "" elseif best == selected then Copy.named(T.HintBest, { car = bestName }) else Copy.named(T.Hint, { car = bestName })
		wallet = keep(PriceTag.new({ Currency = "Cash", Amount = cash, Plain = true, Parent = panel.Slot }))
		if sheet then
			renderSheet(cars, mine, best, cash)
		else
			renderList(cars, mine, best, cash)
		end
	end

	render()
	local pending = false
	local function later()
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
	for _, path in { { "Vehicles" }, { "Rank" } } do
		table.insert(unsubscribe, StateController.observe(path, later))
	end
	-- Cash moves every income tick: only the price tag follows it, so the stage does not rebuild each second.
	table.insert(unsubscribe, StateController.observe({ "Cash" }, function(value: any)
		if type(value) ~= "number" then
			return
		end
		if wallet then
			wallet:set(value)
		end
		local current = offer
		if current then
			current.Tag:set(current.Price, value)
			current.Button:setDisabled(current.Tag:isShort())
		end
		for _, entry in rowPrices do
			paintPrice(entry, value)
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
			for _, connection in connections do
				connection:Disconnect()
			end
			for _, object in owned do
				object:Destroy()
			end
		end,
	}
end

return {
	Name = "Dealership",
	build = build,
}

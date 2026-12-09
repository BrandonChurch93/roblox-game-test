--!strict
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Net = require(Shared.Net)
local Balance = require(Shared.Config.Balance) :: any
local Text = require(Shared.Config.Text) :: any
local Vehicles = require(Shared.Config.Vehicles) :: any
local World = require(Shared.Config.World) :: any
local UI = script.Parent.Parent
local CarStage = require(UI.CarStage)
local CarStats = require(UI.CarStats)
local Focus = require(UI.Focus)
local Glyph = require(UI.Glyph)
local Make = require(UI.Make)
local Motion = require(UI.Motion)
local Preview = require(UI.Preview)
local ShopView = require(UI.ShopView)
local Theme = require(UI.Theme)
local UiSound = require(UI.UiSound)
local Components = UI.Components
local Button = require(Components.Button)
local Chip = require(Components.Chip)
local Panel = require(Components.Panel)
local ProgressBar = require(Components.ProgressBar)
local Controllers = UI.Parent.Controllers

local T = Text.GarageScreen
local COMPONENT = Theme.Component
local FILL = "Paper"
local LINE = "Ink"
local SOFT = "InkSoft"
local TUNE_SHOP = "tune_shop"
local TUNE_SCREEN = "Tune"
local TUNE_BAY = "tune_bay"
local SERVICE_TAG = "ServicePoint"
-- A card has room for the four driving stats as bars; trunk and seats are counts on the line under them.
local BAR_STATS: { CarStats.Stat } = { CarStats.All[1], CarStats.All[2], CarStats.All[3], CarStats.All[4] }

type Owned = { Destroy: (any) -> () }

local PASS_GRANT_PREFIX = "pass_"

-- The pass a car needs to be driven, for the cars a pass grants.
local function passOf(carId: string): string?
	local row = Vehicles.ById[carId]
	local grant = if row then row.Grant else nil
	if type(grant) == "string" and string.sub(grant, 1, #PASS_GRANT_PREFIX) == PASS_GRANT_PREFIX then
		return string.sub(grant, #PASS_GRANT_PREFIX + 1)
	end
	return nil
end

local function atTuneBay(): boolean
	local character = Players.LocalPlayer.Character
	if not character then
		return false
	end
	local position = character:GetPivot().Position
	for _, point in CollectionService:GetTagged(SERVICE_TAG) do
		if point:IsA("BasePart") and point:GetAttribute("Id") == TUNE_BAY then
			return (point.Position - position).Magnitude <= Balance.TuneShopRangeStuds
		end
	end
	return false
end

local function tuneShop(): any?
	for _, row in World.Landmarks do
		if row.Id == TUNE_SHOP then
			return row
		end
	end
	return nil
end

-- The active car leads, then the fastest: the order a player reaches for them.
local function sorted(owned: { [string]: any }, active: string?): { string }
	local list: { string } = {}
	for id in owned do
		if Vehicles.ById[id] then
			table.insert(list, id)
		end
	end
	table.sort(list, function(a: string, b: string): boolean
		if (a == active) ~= (b == active) then
			return a == active
		end
		local speedA, speedB = Vehicles.ById[a].TopSpeed, Vehicles.ById[b].TopSpeed
		if speedA ~= speedB then
			return speedA > speedB
		end
		return a < b
	end)
	return list
end

local function build(context: { close: () -> (), args: any })
	local StateController = require(Controllers.StateController) :: any
	local NotificationController = require(Controllers.NotificationController) :: any
	local UIController = require(Controllers.UIController) :: any
	local MinimapController = require(Controllers.MinimapController) :: any

	local owned: { Owned } = {}
	local unsubscribe: { () -> () } = {}
	local connections: { RBXScriptConnection } = {}
	local selected: string? = if context.args and type(context.args.Car) == "string" then context.args.Car else nil
	local firstFocus: GuiObject? = nil
	local busy = false
	local running = true
	local render: () -> ()
	local valetReady: thread? = nil

	local function keep<X>(object: X): X
		table.insert(owned, object :: any)
		return object
	end

	local panel = Panel.new({
		Title = T.Title,
		Glyph = "car",
		Name = "Garage",
		Footer = true,
		Width = COMPONENT.GaragePanelWidth,
		Height = COMPONENT.GaragePanelHeight,
		OnClose = context.close,
	})
	local body = panel.Body
	local footer = panel.Footer :: Frame
	Make.list(body, "V", Theme.Space.M)

	local summary = Make.frame({ Name = "Summary", Size = UDim2.fromScale(0, 1), LayoutOrder = 1 }, footer)
	Make.flex(summary)
	Make.list(summary, "V", 0, { VerticalAlignment = Enum.VerticalAlignment.Center })
	local bestLine = Make.label("", { Size = "Title", Font = "Heading", Text = "Ink", On = FILL }, {
		Name = "Best",
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = 1,
	}, summary)
	-- The way to the next Speed Gate is the reason to buy the next car, so it gets a bar and not only a line (Garage critic, round 1).
	local gateRow = Make.frame({ Name = "GateRow", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2 }, summary)
	Make.list(gateRow, "H", Theme.Space.S, { VerticalAlignment = Enum.VerticalAlignment.Center })
	local gateBar = ProgressBar.new({
		Value = 0,
		Color = COMPONENT.DealerBar,
		Height = COMPONENT.GarageBarHeight,
		Size = UDim2.fromOffset(COMPONENT.GarageGateBarWidth, COMPONENT.GarageBarHeight),
		Parent = gateRow,
		LayoutOrder = 1,
	})
	local gateLine = Make.label("", { Size = "Body", Font = "Body", Text = SOFT, On = FILL }, {
		Name = "Gate",
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = 2,
	}, gateRow)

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

	-- The shop does the work, so Customize opens the Tune screen only there and elsewhere points the way.
	local function customize()
		if UIController.has(TUNE_SCREEN) and atTuneBay() then
			UIController.open(TUNE_SCREEN, { Car = selected })
			return
		end
		local shop = tuneShop()
		if shop then
			MinimapController.setPin(Vector2.new(shop.Position[1], shop.Position[2]))
			NotificationController.toast(Copy.named(T.TuneMarked, { place = shop.Name }), "info", "pin")
		end
	end

	local customizeButton = Button.new({
		Text = T.Customize,
		Glyph = "wrench",
		Variant = "ghost",
		Parent = footer,
		LayoutOrder = 2,
		Name = "Customize",
		OnActivated = customize,
	})
	local activeButton = Button.new({
		Text = T.SetActive,
		Glyph = "check",
		Variant = "primary",
		Parent = footer,
		LayoutOrder = 3,
		Name = "SetActive",
		OnActivated = function()
			local id = selected
			if id then
				request("SetActiveCar", id)
			end
		end,
	})
	local shopButton = Button.new({
		Text = Text.DealershipScreen.Shop,
		Glyph = "cart",
		Variant = "ghost",
		Parent = footer,
		LayoutOrder = 3,
		Name = "Shop",
		OnActivated = function()
			local pass = if selected then passOf(selected) else nil
			if pass then
				ShopView.open(pass)
			end
		end,
	})
	shopButton.Instance.Visible = false
	local valetButton = Button.new({
		Text = T.Valet,
		Glyph = "key",
		Variant = "primary",
		Parent = footer,
		LayoutOrder = 3,
		Name = "Valet",
		OnActivated = function()
			local ok = request("Valet")
			if ok then
				context.close()
			end
		end,
	})

	local function refreshValet()
		if valetReady then
			task.cancel(valetReady)
			valetReady = nil
		end
		local endsAt = StateController.get({ "Session", "ValetAt" })
		local wait = if type(endsAt) == "number" then endsAt - StateController.serverNow() else 0
		valetButton:setDisabled(wait > 0)
		if wait > 0 then
			valetReady = task.delay(wait, function()
				valetReady = nil
				if running then
					refreshValet()
				end
			end)
		end
	end

	local function pick(id: string)
		if id == selected then
			return
		end
		UiSound.play("click")
		selected = id
		render()
	end

	-- The label and value share a line over a full width bar: beside each other they left the bar a thumb's width (Garage capture 1).
	local function statLine(parent: Instance, order: number, row: any, stat: CarStats.Stat, fill: string)
		local value: number = row[stat.Key]
		local block = Make.frame({ Name = stat.Key, Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order }, parent)
		Make.list(block, "V", Theme.Space.XS)
		local top = Make.frame({ Name = "Line", Size = UDim2.new(1, 0, 0, COMPONENT.GarageStatHeight), LayoutOrder = 1 }, block)
		Make.label(CarStats.label(stat.Key), { Size = "Body", Font = "Body", Text = SOFT, On = fill }, {
			AutomaticSize = Enum.AutomaticSize.None,
			Size = UDim2.fromScale(1, 1),
			TextXAlignment = Enum.TextXAlignment.Left,
		}, top)
		Make.label(CarStats.value(stat.Key, value), { Size = "Body", Font = "Numbers", Text = "Ink", On = fill }, {
			AutomaticSize = Enum.AutomaticSize.None,
			Size = UDim2.fromScale(1, 1),
			TextXAlignment = Enum.TextXAlignment.Right,
		}, top)
		keep(ProgressBar.new({ Value = CarStats.share(stat, value), Color = COMPONENT.DealerBar, Height = COMPONENT.GarageBarHeight, Parent = block, LayoutOrder = 2 }))
	end

	local function count(parent: Instance, order: number, glyphName: string, text: string, fill: string)
		local holder = Make.frame({ Name = glyphName, Size = UDim2.fromScale(0, 1), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = order }, parent)
		Make.list(holder, "H", Theme.Space.XS, { VerticalAlignment = Enum.VerticalAlignment.Center })
		local glyph = Glyph.new(glyphName, COMPONENT.GlyphSize.Small, Theme.text(SOFT, fill))
		glyph.LayoutOrder = 1
		glyph.Parent = holder
		Make.label(text, { Size = "Body", Font = "Numbers", Text = "Ink", On = fill }, { LayoutOrder = 2 }, holder)
	end

	local function card(parent: Instance, order: number, id: string, active: boolean)
		local row = Vehicles.ById[id]
		local chosen = id == selected
		local fill = if chosen then COMPONENT.DealerSelected else FILL
		local frame = Make.fill(fill, { Name = id, LayoutOrder = order }, parent)
		Make.corner(frame, "Medium")
		Make.stroke(frame, if chosen then "Heavy" else "Regular", LINE)
		local scale = Make.scale(frame)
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
		-- Every card keeps room for the selection bar, so nothing moves when a card is picked.
		local inner = Make.frame({ Name = "Content", Size = UDim2.fromScale(1, 1) }, frame)
		Make.padding(inner, Theme.Space.M + Theme.Space.S, Theme.Space.M, Theme.Space.M, Theme.Space.M)
		Make.list(inner, "H", Theme.Space.M, { VerticalAlignment = Enum.VerticalAlignment.Center })
		-- The Active chip rides on the stage: beside a long name and its class chip it ran past the stat column (Garage critic, round 1).
		local pass = passOf(id)
		local lapsed = not active and pass ~= nil and not ShopView.hasPass(StateController, pass)
		keep(CarStage.new({
			Id = id,
			Size = UDim2.new(0, COMPONENT.GarageStageWidth, 1, 0),
			Turning = false,
			Fill = COMPONENT.GarageViewportFill,
			Label = if active then T.Active elseif lapsed then T.PassNeeded else nil,
			Glyph = if lapsed then "lock" else "key",
			ChipFill = if lapsed then COMPONENT.GarageLapsed else COMPONENT.GarageActive,
			ChipInset = Theme.Space.S,
			ChipName = "Active",
			Look = StateController.get({ "Vehicles", "Owned", id }),
			Parent = inner,
			LayoutOrder = 1,
		}))
		local info = Make.frame({ Name = "Info", Size = UDim2.fromScale(0, 1), LayoutOrder = 2 }, inner)
		Make.flex(info)
		Make.list(info, "V", Theme.Space.XS, { VerticalAlignment = Enum.VerticalAlignment.Center })
		local head = Make.frame({ Name = "Head", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1 }, info)
		Make.list(head, "H", Theme.Space.S, { VerticalAlignment = Enum.VerticalAlignment.Center })
		Make.label(row.Name, { Size = "Title", Font = "Heading", Text = "Ink", On = fill }, { Name = "Name", LayoutOrder = 1 }, head)
		keep(Chip.new({ Text = CarStats.classText(id), Glyph = "gauge", Fill = FILL, Size = "Small", Outline = true, Parent = head, LayoutOrder = 2, Name = "Class" }))
		for index, stat in BAR_STATS do
			statLine(info, 1 + index, row, stat, fill)
		end
		local foot = Make.frame({ Name = "Counts", Size = UDim2.new(1, 0, 0, COMPONENT.GarageStatHeight), LayoutOrder = 2 + #BAR_STATS }, info)
		Make.list(foot, "H", Theme.Space.L, { VerticalAlignment = Enum.VerticalAlignment.Center })
		count(foot, 1, "trunk", CarStats.value("Trunk", row.Trunk), fill)
		count(foot, 2, "people", CarStats.seats(row.Seats), fill)
		local hit = Make.hit({ Name = "Hit", Size = UDim2.fromScale(1, 1), ZIndex = 4 }, frame)
		Focus.attach(hit, "Medium")
		for _, connection in Motion.pressable(hit, scale) do
			table.insert(connections, connection)
		end
		table.insert(connections, hit.Activated:Connect(function()
			pick(id)
		end))
		if chosen then
			firstFocus = hit
		end
	end

	local grid: Frame? = nil

	function render()
		for _, object in owned do
			object:Destroy()
		end
		table.clear(owned)
		for _, connection in connections do
			connection:Disconnect()
		end
		table.clear(connections)
		if grid then
			grid:Destroy()
		end
		firstFocus = nil
		local mine = StateController.get({ "Vehicles", "Owned" }) or {}
		local active: string? = StateController.get({ "Vehicles", "Active" })
		local cars = sorted(mine, active)
		if not selected or not mine[selected :: string] then
			selected = active or cars[1]
		end

		local gap = Theme.Space.M
		local width = panel:contentWidth()
		local columns = math.max(1, math.floor((width + gap) / (COMPONENT.GarageCardMinWidth + gap)))
		local cell = (width - gap * (columns - 1)) / columns
		local made = Make.frame({ Name = "Cars", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1 }, body)
		Make.new("UIGridLayout", {
			CellSize = UDim2.fromOffset(cell, COMPONENT.GarageCardHeight),
			CellPadding = UDim2.fromOffset(gap, gap),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}, made)
		grid = made
		for index, id in cars do
			card(made, index, id, id == active)
		end

		local best = CarStats.best(mine)
		local bestSpeed: number = if best then Vehicles.ById[best].TopSpeed else 0
		bestLine.Text = Copy.named(T.Best, { speed = Copy.fillNumber(bestSpeed) })
		local rank: number = StateController.get("Rank") or 0
		local gate = CarStats.nextGate(bestSpeed, rank)
		gateBar.Instance.Visible = gate ~= nil
		if gate then
			gateBar:set(math.clamp(bestSpeed / gate.MinCarSpeed, 0, 1))
		end
		if not gate then
			gateLine.Text = T.AllOpen
		elseif (gate.MinRank or 0) > rank then
			gateLine.Text = Copy.named(T.NextGateRank, { district = gate.Name, speed = Copy.fillNumber(gate.MinCarSpeed), rank = Copy.fillNumber(gate.MinRank) })
		else
			gateLine.Text = Copy.named(T.NextGate, { district = gate.Name, speed = Copy.fillNumber(gate.MinCarSpeed) })
		end

		local isActive = selected ~= nil and selected == active
		-- A pass car stays in the garage after its pass ends but is driven only with the pass: its footer links to it.
		local lapsed = selected ~= nil and passOf(selected) ~= nil and not ShopView.hasPass(StateController, passOf(selected) :: string)
		activeButton.Instance.Visible = not isActive and not lapsed
		valetButton.Instance.Visible = isActive
		activeButton:setDisabled(selected == nil)
		shopButton.Instance.Visible = lapsed
	end

	render()
	refreshValet()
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
	for _, path in { { "Vehicles" }, { "Rank" }, { "Session", "Passes" }, { "Purchases", "GiftedPasses" } } do
		table.insert(unsubscribe, StateController.observe(path, later))
	end
	table.insert(unsubscribe, StateController.observe({ "Session", "ValetAt" }, refreshValet))

	return {
		Panel = panel,
		FirstFocus = firstFocus,
		Destroy = function()
			running = false
			if valetReady then
				task.cancel(valetReady)
				valetReady = nil
			end
			for _, release in unsubscribe do
				release()
			end
			for _, connection in connections do
				connection:Disconnect()
			end
			for _, object in owned do
				object:Destroy()
			end
			gateBar:Destroy()
			customizeButton:Destroy()
			activeButton:Destroy()
			shopButton:Destroy()
			valetButton:Destroy()
		end,
	}
end

return {
	Name = "Garage",
	build = build,
}

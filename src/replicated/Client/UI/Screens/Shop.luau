--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Format = require(Shared.Format)
local Net = require(Shared.Net)
local ShopRules = require(Shared.ShopRules)
local Monetization = require(Shared.Config.Monetization) :: any
local Season = require(Shared.Config.Season) :: any
local VehicleCosmetics = require(Shared.Config.VehicleCosmetics) :: any
local Text = require(Shared.Config.Text) :: any
local UI = script.Parent.Parent
local EggOddsSheet = require(UI.EggOddsSheet)
local GiftSheet = require(UI.GiftSheet)
local Glyph = require(UI.Glyph)
local Layers = require(UI.Layers)
local Make = require(UI.Make)
local Preview = require(UI.Preview)
local ShopView = require(UI.ShopView)
local Theme = require(UI.Theme)
local Components = UI.Components
local Button = require(Components.Button)
local Chip = require(Components.Chip)
local Countdown = require(Components.Countdown)
local Panel = require(Components.Panel)
local Viewport3D = require(Components.Viewport3D)
local Controllers = UI.Parent.Controllers

local T = Text.ShopScreen
local COMPONENT = Theme.Component
local FILL = "Paper"
local LINE = "Ink"
local SOFT = "InkSoft"
local OWNED_FILL = "Mint"
local NEW_FILL = "Coral"
local BAD = "TextBad"
local GOOD = "TextGood"
local SUBSCRIPTION = Monetization.Subscription
local MEMBERSHIP_TAB = "Membership"
local FEATURED_TAB = "Featured"
local EGG_KIND = "egg"
local TIMED_KINDS: { [string]: boolean } = { personal_luck = true, personal_cash = true, server_luck = true, server_cash = true }
local SERVER_KINDS: { [string]: boolean } = { server_luck = true, server_cash = true }
local SEASON_PREMIUM = "season_premium"
local SEASON_TIERS = "season_tiers"

-- The season's last premium pet stands for the Bay Pass: a lone flag beside the Starter Pack's turning pet read as a placeholder (UI, loop pass 3).
local function seasonPet(): string?
	local last: string? = nil
	for _, row in Season.Rewards do
		if row.Premium and row.Premium.Kind == "pet" then
			last = row.Premium.Value
		end
	end
	return last
end

type Owned = { Destroy: (any) -> () }

local function build(context: { close: () -> (), args: any })
	local StateController = require(Controllers.StateController) :: any
	local NotificationController = require(Controllers.NotificationController) :: any

	local owned: { Owned } = {}
	local unsubscribe: { () -> () } = {}
	local running = true
	local busy = false
	local firstFocus: GuiObject? = nil
	local args = context.args or {}
	local focusItem = ShopView.resolve(args.Item)
	local initial = ShopView.context(StateController)
	-- Read once: this visit retires the tag on the server, and the card keeps its "New" until the Shop closes.
	local starterSeen = StateController.get({ "Purchases", "StarterTagSeen" }) == true

	local tabs: { { Id: string, Text: string } } = {}
	for _, id in ShopRules.Tabs do
		if id ~= MEMBERSHIP_TAB or initial.SubscriptionAllowed then
			table.insert(tabs, { Id = id, Text = T.Tabs[id] })
		end
	end
	local tab: string = tabs[1].Id
	local focused = if focusItem then ShopRules.item(focusItem) else nil
	local wanted = if focused then ShopRules.tabOf(focused) else args.Tab
	for _, entry in tabs do
		if entry.Id == wanted then
			tab = entry.Id
		end
	end

	local function keep<X>(object: X): X
		table.insert(owned, object :: any)
		return object
	end

	local render: () -> ()
	local panel
	panel = Panel.new({
		Title = T.Title,
		Glyph = "cart",
		Name = "Shop",
		Width = COMPONENT.ShopPanelWidth,
		Height = COMPONENT.ShopPanelHeight,
		Tabs = tabs,
		SelectedTab = tab,
		OnTab = function(id: string)
			tab = id
			focusItem = nil
			ShopView.step("tab", id)
			render()
			panel.Body.CanvasPosition = Vector2.zero
		end,
		OnClose = context.close,
	})
	local body = panel.Body
	Make.list(body, "V", Theme.Space.M)

	local function buy(item: ShopRules.Item, recipientId: number?)
		if busy then
			return
		end
		busy = true
		ShopView.step("tap", item.Id)
		ShopView.buy(item.Id, recipientId)
		busy = false
	end

	local function openDetails(item: ShopRules.Item, offer: ShopView.Offer)
		local eggId = item.Row.Payload.Egg
		ShopView.step("details", item.Id)
		local ok, details = Net.request("EggDetails", eggId)
		if not running then
			return
		end
		if not ok or type(details) ~= "table" then
			NotificationController.toast(Preview.reason(details), "bad")
			return
		end
		EggOddsSheet.open({
			EggId = eggId,
			Details = details,
			Footer = function(footer: Frame)
				local name = Make.label(ShopView.name(item), { Size = "Label", Font = "Heading", Text = LINE, On = FILL }, {
					Name = "Item",
					LayoutOrder = 0,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextTruncate = Enum.TextTruncate.AtEnd,
				}, footer)
				Make.flex(name)
				return {
					Button.new({
						Text = offer.Label,
						Glyph = if offer.Reason == nil then "robux" else nil,
						Variant = "premium",
						Size = "Medium",
						Disabled = not offer.Enabled,
						Parent = footer,
						LayoutOrder = 1,
						Name = "Buy",
						OnActivated = function()
							task.spawn(buy, item)
						end,
					}),
				}
			end,
		})
	end

	local function well(parent: Instance, item: ShopRules.Item, fill: string, height: number, glyphSize: number?): Frame
		local frame = Make.fill(fill, { Name = "Well", Size = UDim2.new(1, 0, 0, height), LayoutOrder = 1, ClipsDescendants = true }, parent)
		Make.corner(frame, "Medium")
		if item.Kind == "product" and item.Row.Kind == EGG_KIND then
			keep(Viewport3D.new({ Model = Preview.egg(item.Row.Payload.Egg), Fallback = "egg", FallbackOn = fill, Turning = true, Fill = COMPONENT.ShopViewportFill, Parent = frame }))
		elseif item.Kind == "product" and type(item.Row.Payload) == "table" and item.Row.Payload.Pet then
			-- A pack that gives a pet shows the pet: three glyph tiles side by side read as one placeholder.
			keep(Viewport3D.new({ Model = Preview.pet(item.Row.Payload.Pet), Fallback = ShopView.glyph(item), FallbackOn = fill, Sway = true, Fill = COMPONENT.ShopViewportFill, Parent = frame }))
		elseif item.Kind == "product" and item.Row.Kind == SEASON_PREMIUM and seasonPet() then
			keep(Viewport3D.new({ Model = Preview.pet(seasonPet() :: string), Fallback = ShopView.glyph(item), FallbackOn = fill, Sway = true, Fill = COMPONENT.ShopViewportFill, Parent = frame }))
		elseif item.Kind == "product" and item.Row.Kind == SEASON_TIERS and type(item.Row.Payload) == "number" then
			-- Tiers have no picture of their own: a bare arrow beside the pet art read as a placeholder (UI, loop pass 3, tablet).
			local group = Make.frame({ Name = "Tiers", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), AutomaticSize = Enum.AutomaticSize.XY }, frame)
			Make.list(group, "H", Theme.Space.S, { VerticalAlignment = Enum.VerticalAlignment.Center })
			local mark = Glyph.new("arrow_up", glyphSize or COMPONENT.ShopWellGlyph, Theme.textOn(fill))
			mark.LayoutOrder = 1
			mark.Parent = group
			Make.label(Copy.named(T.TiersMark, { tiers = Copy.fillNumber(item.Row.Payload) }), { Size = if glyphSize then "Headline" else "Mega", Font = "Display", Text = "TextOnDark", On = fill }, { LayoutOrder = 2 }, group)
		else
			local mark = Glyph.new(ShopView.glyph(item), glyphSize or COMPONENT.ShopWellGlyph, Theme.textOn(fill))
			mark.AnchorPoint = Vector2.new(0.5, 0.5)
			mark.Position = UDim2.fromScale(0.5, 0.5)
			mark.Parent = frame
		end
		return frame
	end

	local function corner(parent: Instance, chip: Chip.Chip)
		chip.Instance.AnchorPoint = Vector2.new(1, 0)
		chip.Instance.Position = UDim2.new(1, -Theme.Space.S, 0, Theme.Space.S)
		chip.Instance.ZIndex = 3
		chip.Instance.Parent = parent
	end

	-- The line under the description: what a pack pays now, a boost's time left, a limit, or why it cannot be bought.
	local function note(parent: Instance, item: ShopRules.Item, offer: ShopView.Offer)
		local text: string? = nil
		local role = SOFT
		local row = item.Row
		if offer.Reason and offer.Reason ~= ShopRules.Reason.Off and not offer.Owned then
			text = ShopView.reasonText(offer.Reason)
			role = BAD
		elseif item.Kind == "product" and row.Kind == "cash_minutes" then
			text = Copy.named(T.CashNow, { cash = Format.cash(ShopView.cashNow(StateController, item) or 0) })
			role = GOOD
		elseif item.Kind == "product" and Monetization.ProductLimits[row.Kind] and row.Kind ~= "starter_pack" then
			local counts = StateController.get({ "Purchases", "ProductCounts" }) or {}
			text = Copy.named(T.Bought, { count = Format.number(counts[row.Kind] or 0), limit = Format.number(Monetization.ProductLimits[row.Kind]) })
		end
		local label = Make.label(text or "", { Size = "Body", Font = "Heading", Text = role, On = FILL }, {
			Name = "Note",
			Size = UDim2.new(1, 0, 0, Theme.Size.Body + Theme.Space.XS),
			AutomaticSize = Enum.AutomaticSize.None,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Visible = text ~= nil,
			LayoutOrder = 4,
		}, parent)
		return label
	end

	local function timeLeft(item: ShopRules.Item): number?
		local row = item.Row
		if item.Kind ~= "product" or not TIMED_KINDS[row.Kind] then
			return nil
		end
		if SERVER_KINDS[row.Kind] then
			local endsAt = StateController.getWorld({ "BoostEnds", row.Id })
			if StateController.getWorld({ "Boosts", row.Id }) == true and type(endsAt) == "number" then
				local left = endsAt - StateController.serverNow()
				return if left > 0 then left else nil
			end
			return nil
		end
		local left = StateController.get({ "Boosts", row.Id })
		return if type(left) == "number" and left > 0 then left else nil
	end

	-- The wide card lists what a pack holds at a glance: its sentence alone left half the card empty (UI, loop pass 3, tablet).
	local function contents(parent: Instance, payload: any)
		local parts: { { string } } = {}
		if payload.SprintLevels then
			table.insert(parts, { "bolt", Copy.named(T.Pack.Levels, { levels = Copy.fillNumber(payload.SprintLevels) }) })
		end
		if payload.CashBoostMinutes then
			table.insert(parts, { "coin", Copy.named(T.Pack.Cash, { times = Copy.fillNumber(payload.CashBoostMultiplier), minutes = Copy.fillNumber(payload.CashBoostMinutes) }) })
		end
		for _, finish in VehicleCosmetics.PaintFinishes do
			if finish.Id == payload.PaintFinish then
				table.insert(parts, { "sparkle", Copy.named(T.Pack.Paint, { name = finish.Name }) })
			end
		end
		if #parts == 0 then
			return
		end
		local row = Make.frame({ Name = "Contents", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 4 }, parent)
		Make.list(row, "H", Theme.Space.S, { Wraps = true })
		for index, part in parts do
			keep(Chip.new({ Text = part[2], Glyph = part[1], Fill = FILL, Outline = true, Size = "Small", Parent = row, LayoutOrder = index, Name = "Part" .. index }))
		end
	end

	local function card(parent: Instance, order: number, item: ShopRules.Item, ctx: ShopRules.Context, wide: boolean?)
		local offer = ShopView.offer(item, ctx)
		if offer.Hidden then
			return
		end
		local kindWell = if item.Kind == "product" then COMPONENT.ShopKindWells[item.Row.Kind] else nil
		local wellFill = kindWell or COMPONENT.ShopWells[tab] or "Sand"
		local isFocus = focusItem == item.Id
		local face = Make.fill(FILL, { Name = item.Id, LayoutOrder = order }, parent)
		Make.corner(face, "Medium")
		Make.stroke(face, if isFocus then "Heavy" else "Regular", if isFocus then COMPONENT.ShopFocusStroke else LINE)
		Make.padding(face, Theme.Space.M)
		Make.list(face, if wide then "H" else "V", if wide then Theme.Space.L else Theme.Space.S)
		local sheet = Layers.isSheet()
		local picture = well(
			face,
			item,
			wellFill,
			if sheet then COMPONENT.ShopWellHeightSheet else COMPONENT.ShopWellHeight,
			if sheet then COMPONENT.ShopWellGlyphSheet else nil
		)
		local column: Frame = face
		if wide then
			picture.Size = UDim2.fromScale(COMPONENT.ShopHeroWellShare, 1)
			column = Make.frame({ Name = "Words", Size = UDim2.fromScale(0, 1), LayoutOrder = 2 }, face)
			Make.flex(column)
			Make.list(column, "V", Theme.Space.S)
		end
		if offer.Owned then
			corner(picture, keep(Chip.new({ Text = T.Owned, Glyph = "check", Fill = OWNED_FILL, Size = "Small", Name = "Owned" })))
		elseif item.Id == ShopRules.featured() and not starterSeen then
			corner(picture, keep(Chip.new({ Text = T.New, Fill = NEW_FILL, Size = "Small", Name = "New" })))
		end
		local left = timeLeft(item)
		if left then
			local chip = keep(Chip.new({ Text = "", Glyph = "clock", Fill = FILL, Outline = true, Size = "Small", Name = "Running" }))
			chip.Instance.AnchorPoint = Vector2.new(0, 0)
			chip.Instance.Position = UDim2.fromOffset(Theme.Space.S, Theme.Space.S)
			chip.Instance.ZIndex = 3
			chip.Instance.Parent = picture
			local label = chip.Instance:FindFirstChildWhichIsA("TextLabel", true)
			if label then
				keep(Countdown.new({
					Label = label,
					EndsAt = StateController.serverNow() + left,
					Now = StateController.serverNow,
					Write = function(time: string): string
						return Copy.named(T.Running, { time = time })
					end,
				}))
			end
		end
		-- A long name ("Hatch Now (15 min or less)") takes a second line and the description gives up the room.
		-- The break goes before the parenthesis, so a card never ends a line on "or".
		local cardName = string.gsub(ShopView.name(item), " %(", "\n(", 1)
		Make.label(cardName, { Size = if wide then "Headline" else "Title", Font = "Display", Text = LINE, On = FILL }, {
			Name = "Name",
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			TextWrapped = true,
			LayoutOrder = 2,
		}, column)
		local line = Make.label(ShopView.line(item), { Size = "Body", Font = "Body", Text = SOFT, On = FILL }, {
			Name = "Line",
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.None,
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top,
			TextTruncate = Enum.TextTruncate.AtEnd,
			LayoutOrder = 3,
		}, column)
		Make.flex(line)
		if wide and item.Kind == "product" and type(item.Row.Payload) == "table" then
			contents(column, item.Row.Payload)
		end
		note(column, item, offer)
		local actions = Make.frame({ Name = "Actions", Size = UDim2.new(1, 0, 0, COMPONENT.ButtonHeight.Small), LayoutOrder = 5 }, column)
		Make.list(actions, "H", Theme.Space.S, { VerticalAlignment = Enum.VerticalAlignment.Center })
		local isEgg = item.Kind == "product" and item.Row.Kind == EGG_KIND
		if isEgg then
			keep(Button.new({
				Text = T.Details,
				Glyph = "info",
				Variant = "ghost",
				Size = "Small",
				Parent = actions,
				LayoutOrder = 1,
				Name = "Details",
				OnActivated = function()
					task.spawn(openDetails, item, offer)
				end,
			}))
		end
		local giftId = if item.Kind == "pass" then ShopRules.giftFor(item.Id) else nil
		local giftItem = if giftId then ShopRules.item(giftId) else nil
		if giftItem and not ShopRules.isHidden(giftItem, ctx) then
			keep(Button.new({
				Text = T.Gift,
				Glyph = "gift",
				Variant = "ghost",
				Size = "Small",
				Parent = actions,
				LayoutOrder = 2,
				Name = "Gift",
				OnActivated = function()
					ShopView.step("tap", giftId)
					GiftSheet.open({ GiftId = giftId })
				end,
			}))
		end
		Make.flex(Make.frame({ Name = "Spacer", LayoutOrder = 3 }, actions))
		if offer.Owned then
			return
		end
		local priceButton = keep(Button.new({
			Text = offer.Label,
			Glyph = if offer.Reason == nil and offer.Label ~= T.View then "robux" else nil,
			Variant = "premium",
			Size = "Small",
			Disabled = offer.Reason == ShopRules.Reason.Off or (not offer.Enabled and not isEgg),
			Parent = actions,
			LayoutOrder = 4,
			Name = "Price",
			OnActivated = function()
				if isEgg then
					-- A paid egg always shows its chances before the purchase: the price opens Details, which holds the buy.
					task.spawn(openDetails, item, offer)
				else
					task.spawn(buy, item)
				end
			end,
		}))
		if offer.Enabled and firstFocus == nil then
			firstFocus = priceButton.Instance
		end
		if offer.Reason == nil and offer.Label == T.View then
			ShopView.price(item, function()
				if running then
					render()
				end
			end)
		end
	end

	local function membership(ctx: ShopRules.Context)
		local item = ShopRules.item(SUBSCRIPTION.Id) :: ShopRules.Item
		local offer = ShopView.offer(item, ctx)
		if offer.Hidden then
			return
		end
		local fill = COMPONENT.ShopWells.Membership
		local face = Make.fill(FILL, { Name = item.Id, Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2 }, body)
		Make.corner(face, "Medium")
		Make.stroke(face, "Regular", LINE)
		Make.padding(face, Theme.Space.L)
		Make.list(face, "H", Theme.Space.L, { VerticalAlignment = Enum.VerticalAlignment.Top })
		local side = Make.frame({ Name = "Side", Size = UDim2.fromOffset(COMPONENT.ShopWellHeight * 2, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1 }, face)
		Make.list(side, "V", Theme.Space.S)
		local picture = well(side, item, fill, COMPONENT.ShopWellHeight * 2, COMPONENT.ShopWellGlyph * 2)
		if offer.Owned then
			corner(picture, keep(Chip.new({ Text = T.Owned, Glyph = "check", Fill = OWNED_FILL, Size = "Small", Name = "Owned" })))
		end
		local words = Make.frame({ Name = "Words", Size = UDim2.fromScale(0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2 }, face)
		Make.flex(words)
		Make.list(words, "V", Theme.Space.S)
		Make.label(ShopView.name(item), { Size = "Title", Font = "Display", Text = LINE, On = FILL }, { Name = "Name", LayoutOrder = 1 }, words)
		Make.label(T.MemberBenefits, { Size = "Label", Font = "Heading", Text = SOFT, On = FILL }, { Name = "Benefits", LayoutOrder = 2 }, words)
		for index in SUBSCRIPTION.Benefits do
			local row = Make.frame({ Name = `Benefit{index}`, Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2 + index }, words)
			Make.list(row, "H", Theme.Space.S, { VerticalAlignment = Enum.VerticalAlignment.Top })
			local mark = Glyph.new("check", COMPONENT.GlyphSize.Small, Theme.text(GOOD, FILL))
			mark.LayoutOrder = 1
			mark.Parent = row
			local text = Make.label(Copy.row(SUBSCRIPTION, "Benefits", index), { Size = "Body", Font = "Body", Text = LINE, On = FILL }, {
				Size = UDim2.fromScale(0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				TextWrapped = true,
				LayoutOrder = 2,
			}, row)
			Make.flex(text)
		end
		local actions = Make.frame({ Name = "Actions", Size = UDim2.new(1, 0, 0, COMPONENT.ButtonHeight.Medium), LayoutOrder = 20 }, words)
		Make.list(actions, "H", Theme.Space.M, { VerticalAlignment = Enum.VerticalAlignment.Center })
		local status = Make.label(if offer.Owned then T.MemberOn else "", { Size = "Label", Font = "Heading", Text = GOOD, On = FILL }, { Name = "Status", LayoutOrder = 1 }, actions)
		Make.flex(status)
		if not offer.Owned then
			local button = keep(Button.new({
				Text = offer.Label,
				Variant = "premium",
				Size = "Medium",
				Disabled = not offer.Enabled,
				Parent = actions,
				LayoutOrder = 2,
				Name = "Price",
				OnActivated = function()
					task.spawn(buy, item)
				end,
			}))
			if offer.Enabled and firstFocus == nil then
				firstFocus = button.Instance
			end
		end
	end

	local focusOrder: number? = nil
	render = function()
		for _, object in owned do
			object:Destroy()
		end
		table.clear(owned)
		for _, child in body:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		firstFocus = nil
		focusOrder = nil
		local ctx = ShopView.context(StateController)
		Make.label(T.Lines[tab], { Size = "Body", Font = "Body", Text = SOFT, On = FILL }, {
			Name = "Line",
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			TextWrapped = true,
			LayoutOrder = 1,
		}, body)
		local lineHeight = Theme.Size.Body + Theme.Space.XS
		if tab == MEMBERSHIP_TAB then
			membership(ctx)
			if not Layers.isSheet() then
				task.defer(function()
					local layout = body:FindFirstChildOfClass("UIListLayout")
					if running and layout and layout.AbsoluteContentSize.Y > 0 then
						panel:fit(math.ceil(layout.AbsoluteContentSize.Y / Layers.scale()))
					end
				end)
			end
			return
		end
		local sheet = Layers.isSheet()
		local gap = Theme.Space.M
		local items: { ShopRules.Item } = {}
		for _, id in ShopRules.list(tab :: ShopRules.Tab) do
			local item = ShopRules.item(id) :: ShopRules.Item
			if not ShopRules.isHidden(item, ctx) then
				table.insert(items, item)
			end
		end
		-- Featured leads with one wide card: three equal cards on a tab named Featured gave the eye nowhere to start (UI, loop pass 3).
		local hero: ShopRules.Item? = if tab == FEATURED_TAB and not sheet and #items > 1 then table.remove(items, 1) else nil
		local top = lineHeight + gap
		if hero then
			local holder = Make.frame({ Name = "Hero", Size = UDim2.new(1, 0, 0, COMPONENT.ShopHeroHeight), LayoutOrder = 2 }, body)
			card(holder, 1, hero, ctx, true)
			local face = holder:FindFirstChild(hero.Id)
			if face and face:IsA("GuiObject") then
				face.Size = UDim2.fromScale(1, 1)
			end
			top += COMPONENT.ShopHeroHeight + gap
		end
		local grid = Make.frame({ Name = "Grid", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 3 }, body)
		local columns: number = if sheet then COMPONENT.ShopColumnsSheet elseif hero then COMPONENT.ShopColumnsUnderHero else COMPONENT.ShopColumns
		local cell = math.floor((panel:contentWidth() - (columns - 1) * gap) / columns)
		local cardHeight: number = if sheet then COMPONENT.ShopCardHeightSheet else COMPONENT.ShopCardHeight
		Make.new("UIGridLayout", {
			CellSize = UDim2.fromOffset(cell, cardHeight),
			CellPadding = UDim2.fromOffset(gap, gap),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}, grid)
		local shown = 0
		for _, item in items do
			shown += 1
			if item.Id == focusItem then
				focusOrder = shown
			end
			card(grid, shown, item, ctx)
		end
		local rows = math.ceil(shown / columns)
		local tall = top + rows * cardHeight + math.max(0, rows - 1) * gap
		if not sheet then
			panel:fit(tall)
		end
		if focusOrder then
			local row = math.ceil(focusOrder / columns) - 1
			local y = top + row * (cardHeight + gap)
			task.defer(function()
				if running then
					body.CanvasPosition = Vector2.new(0, y * Layers.scale())
				end
			end)
		end
	end

	render()
	ShopView.step("view", focusItem)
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
	for _, path in ShopView.Paths do
		table.insert(unsubscribe, StateController.observe(path, later))
	end
	local boostSet = ShopView.runningBoosts(StateController)
	local function boostsChanged()
		local now = ShopView.runningBoosts(StateController)
		if now ~= boostSet then
			boostSet = now
			later()
		end
	end
	table.insert(unsubscribe, StateController.observe({ "Boosts" }, boostsChanged))
	table.insert(unsubscribe, StateController.observeWorld({ "Boosts" }, boostsChanged))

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
	Name = "Shop",
	build = build,
}

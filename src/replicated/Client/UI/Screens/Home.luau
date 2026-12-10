--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local HomePaint = require(Shared.HomePaint)
local Net = require(Shared.Net)
local HomePalette = require(Shared.Config.HomePalette) :: any
local Homes = require(Shared.Config.Homes) :: any
local Monetization = require(Shared.Config.Monetization) :: any
local Text = require(Shared.Config.Text) :: any
local UI = script.Parent.Parent
local Focus = require(UI.Focus)
local Glyph = require(UI.Glyph)
local Layers = require(UI.Layers)
local Make = require(UI.Make)
local Motion = require(UI.Motion)
local Preview = require(UI.Preview)
local ShopView = require(UI.ShopView)
local Theme = require(UI.Theme)
local UiSound = require(UI.UiSound)
local UpgradeRow = require(UI.UpgradeRow)
local Components = UI.Components
local Button = require(Components.Button)
local Chip = require(Components.Chip)
local Panel = require(Components.Panel)
local PriceTag = require(Components.PriceTag)
local ProgressBar = require(Components.ProgressBar)
local Viewport3D = require(Components.Viewport3D)
local HomePreview = require(Shared.Config.HomePreview) :: any
local Controllers = UI.Parent.Controllers

local T = Text.HomeScreen
local COMPONENT = Theme.Component
local TOUCH: number = Theme.Layout.TouchTargetMin
local FILL = "Paper"
local WELL = "Sand"
local LINE = "Ink"
local MARK = "Mint"
local MUTED = "TextMuted"
local STATS = {
	{ Key = "InteriorSlots", Glyph = "paw" },
	{ Key = "ShowcaseSlots", Glyph = "star" },
	{ Key = "Incubators", Glyph = "egg" },
	{ Key = "GarageSlots", Glyph = "car" },
	{ Key = "OfflineHours", Glyph = "moon" },
}
local DOTS = { "Sofa", "Armchair", "Curtain", "Rug", "Cushion" }
local GATE_UPGRADES = { "gate_lock_time", "gate_lock_cooldown" }
local DESIGNER_PASS = "designer_homes"
local CLASSIC = "classic"
local LOCKDOWN_PRODUCT = "lockdown"
local HINTS = { Home = T.Hint, Paint = T.PaintHint, Decor = T.DecorHint, GateLock = T.GateHint }
-- Each tab shows the balance its prices are paid in, so every "Need ... more" can be read against it. Paint is free.
local WALLETS: { [string]: PriceTag.Currency } = { Home = "Cash", Decor = "Gems", GateLock = "Cash" }

type Owned = { Destroy: (any) -> () }

local function statText(key: string, row: any): string
	local value: number = row[key]
	if key == "OfflineHours" then
		return Copy.named(T.Hours, { value = Copy.fillNumber(value) })
	end
	return Copy.fillNumber(value)
end

local function passName(id: string): string
	for _, row in Monetization.Passes do
		if row.Id == id then
			return row.Name
		end
	end
	return id
end

local function build(context: { close: () -> (), args: any })
	local StateController = require(Controllers.StateController) :: any
	local NotificationController = require(Controllers.NotificationController) :: any

	local owned: { Owned } = {}
	local unsubscribe: { () -> () } = {}
	local offers: { UpgradeRow.Offer } = {}
	local savings: { { Bar: any, Price: number } } = {}
	local tab: string = if context.args and HINTS[context.args.Tab] then context.args.Tab else "Home"
	local firstFocus: GuiObject? = nil
	local busy = false
	local running = true
	local render: () -> ()
	local wallet: PriceTag.PriceTag? = nil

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
		Glyph = "home",
		Name = "Home",
		-- On a phone the hint's line pushed the Upgrade button below the fold.
		Footer = not Layers.isSheet(),
		Width = COMPONENT.HomePanelWidth,
		Height = COMPONENT.HomePanelHeight,
		Tabs = {
			{ Id = "Home", Text = T.Tabs.Home },
			{ Id = "Paint", Text = T.Tabs.Paint },
			{ Id = "Decor", Text = T.Tabs.Decor },
			{ Id = "GateLock", Text = T.Tabs.GateLock },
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

	local function well(parent: Instance, size: number, glyphName: string, order: number, fill: string?): Frame
		local tone = fill or WELL
		local frame = Make.fill(tone, { Size = UDim2.fromOffset(size, size), LayoutOrder = order }, parent)
		Make.corner(frame, "Small")
		local glyph = Glyph.new(glyphName, COMPONENT.GlyphSize.Large, Theme.text("Ink", tone))
		glyph.AnchorPoint = Vector2.new(0.5, 0.5)
		glyph.Position = UDim2.fromScale(0.5, 0.5)
		glyph.Parent = frame
		return frame
	end

	local function cardSizes(): (number, number, number, number)
		if Layers.isSheet() then
			local sheet = COMPONENT.HomeSheet
			return sheet.CardHeight, sheet.Well, sheet.StatHeight, Theme.Space[sheet.Gap]
		end
		return COMPONENT.HomeCardHeight, COMPONENT.HomeCardWell, COMPONENT.HomeStatHeight, Theme.Space.S
	end

	local function homeCard(parent: Instance, width: number, order: number, row: any, before: any?)
		local cardHeight, wellSize, statHeight, gap = cardSizes()
		local frame = Make.fill(FILL, { Name = if before then "Next" else "Now", Size = UDim2.fromOffset(width, cardHeight), LayoutOrder = order }, parent)
		Make.corner(frame, "Medium")
		-- The next home is the goal: it alone takes the accent edge (UI, loop pass 2).
		Make.stroke(frame, if before then "Heavy" else "Thin", if before then COMPONENT.HomeNextStroke else LINE)
		Make.padding(frame, Theme.Space.L)
		Make.list(frame, "V", gap)
		-- The house itself, from the street: two glyph tiles and a list read as a form, not a home worth moving to (UI, loop pass 3).
		local folder = ReplicatedStorage:FindFirstChild("Assets") and ReplicatedStorage.Assets:FindFirstChild(HomePreview.Folder)
		local source = folder and folder:FindFirstChild(string.format("Tier%02d", row.Tier))
		local pictured = source ~= nil and not Layers.isSheet()
		if pictured then
			local stage = Make.fill(WELL, { Name = "Preview", Size = UDim2.new(1, 0, 0, COMPONENT.HomePreviewHeight), LayoutOrder = 0 }, frame)
			Make.corner(stage, "Small")
			keep(Viewport3D.new({ Model = (source :: Model):Clone(), Turning = false, Angle = COMPONENT.HomePreviewAngle, Fill = COMPONENT.HomePreviewFill, Parent = stage }))
		end
		Make.label(if before then T.Next else T.Now, { Size = "Body", Font = "Heading", Text = MUTED, On = FILL }, { LayoutOrder = 1 }, frame)
		local header = Make.frame({ Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2 }, frame)
		Make.list(header, "H", Theme.Space.M, { VerticalAlignment = Enum.VerticalAlignment.Center })
		-- The next home is the goal, so its badge takes the accent and yours stays Sand. Above a picture of the house the badge only repeats it.
		if not pictured then
			well(header, wellSize, "home", 1, if before then MARK else nil)
		end
		local names = Make.frame({ Size = UDim2.fromScale(0, 0), AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = 2 }, header)
		Make.list(names, "V", Theme.Space.XS)
		Make.label(row.Name, { Size = "Title", Font = "Display", Text = "Ink", On = FILL }, { LayoutOrder = 1 }, names)
		Make.label(Copy.named(T.Tier, { tier = Copy.fillNumber(row.Tier), max = Copy.fillNumber(#Homes.Tiers) }), {
			Size = "Body",
			Font = "Body",
			Text = MUTED,
			On = FILL,
		}, { LayoutOrder = 2 }, names)
		for index, stat in STATS do
			local line = Make.frame({ Name = stat.Key, Size = UDim2.new(1, 0, 0, statHeight), LayoutOrder = 2 + index }, frame)
			Make.list(line, "H", Theme.Space.S, { VerticalAlignment = Enum.VerticalAlignment.Center })
			local glyph = Glyph.new(stat.Glyph, COMPONENT.GlyphSize.Small, Theme.text("InkSoft", FILL))
			glyph.LayoutOrder = 1
			glyph.Parent = line
			local label = Make.label(T.Stats[stat.Key], { Size = "Body", Font = "Body", Text = "InkSoft", On = FILL }, { LayoutOrder = 2 }, line)
			Make.flex(label)
			local better = before ~= nil and row[stat.Key] > before[stat.Key]
			if better then
				local up = Glyph.new("arrow_up", COMPONENT.GlyphSize.Small, Theme.text("TextGood", FILL))
				up.LayoutOrder = 3
				up.Parent = line
			end
			-- On the next card an unchanged value steps back, so the gains read at a glance.
			local same = before ~= nil and not better
			Make.label(statText(stat.Key, row), { Size = "Label", Font = "Heading", Text = if better then "TextGood" elseif same then MUTED else "Ink", On = FILL }, {
				Name = "Value",
				LayoutOrder = 4,
			}, line)
		end
		if not before then
			-- Level with the next card's price row: without it the card ended in an empty band (UI, loop pass 2).
			local foot = Make.frame({ Name = "Actions", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 10 }, frame)
			Make.list(foot, "H", Theme.Space.S, { VerticalAlignment = Enum.VerticalAlignment.Center, HorizontalAlignment = Enum.HorizontalAlignment.Right })
			-- Owned in Mint: in Sand it matched the locked price button beside it (UI, loop pass 3).
			-- The button's own height, so both cards end on one line (UI, loop pass 4).
			keep(Chip.new({ Text = T.Living, Glyph = "check", Fill = MARK, Size = "Action", Parent = foot, LayoutOrder = 1, Name = "Living" }))
		end
		return frame
	end

	local function nextActions(parent: Instance, row: any, cash: number)
		local line = Make.frame({ Name = "Actions", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 10 }, parent)
		Make.list(line, "H", Theme.Space.S, { VerticalAlignment = Enum.VerticalAlignment.Center, HorizontalAlignment = Enum.HorizontalAlignment.Right })
		local rank: number = StateController.get("Rank") or 0
		if rank < row.MinRank then
			keep(Chip.new({ Text = Copy.named(T.NeedRank, { rank = Copy.fillNumber(row.MinRank) }), Glyph = "lock", Fill = WELL, Parent = line, LayoutOrder = 1, Name = "NeedRank" }))
			return
		end
		-- Saved toward the price as a bar, not a red "Need ... more": the warning was the loudest thing on the card (UI, loop pass 2).
		local saved = keep(ProgressBar.new({
			Value = math.min(cash / row.Price, 1),
			Color = "Sun",
			Label = Copy.named(Text.QuestsScreen.Progress, { have = PriceTag.format("Cash", math.min(cash, row.Price)), need = PriceTag.format("Cash", row.Price) }),
			LabelSize = "Body",
			LabelWidth = COMPONENT.HomeSavedWidth,
			Parent = line,
			LayoutOrder = 1,
			Size = UDim2.fromScale(0, 0),
		}))
		Make.flex(saved.Instance)
		table.insert(savings, { Bar = saved, Price = row.Price })
		local tag = keep(PriceTag.new({ Amount = row.Price, Balance = cash, ShortOnly = true }))
		-- A verb on the button: a bare price on a locked pill read as a label, not as the way to move (UI, loop pass 4).
		local button = keep(Button.new({
			Text = Copy.named(T.UpgradeFor, { price = PriceTag.format("Cash", row.Price) }),
			Glyph = PriceTag.glyph("Cash"),
			Variant = "cash",
			Disabled = tag:isShort(),
			Parent = line,
			LayoutOrder = 2,
			Name = "Upgrade",
			OnActivated = function()
				-- Closing lets the player watch the new home go up.
				if request("UpgradeHome", row.Tier) then
					context.close()
				end
			end,
			OnRefused = function()
				tag:refuse()
			end,
		}))
		table.insert(offers, { Tag = tag, Price = row.Price, Button = button })
		firstFocus = firstFocus or button.Instance
	end

	local function renderHome(cash: number)
		local tier: number = StateController.get({ "Home", "Tier" }) or 1
		local row, nextRow = Homes.Tiers[tier], Homes.Tiers[tier + 1]
		local gap = Theme.Space.M
		local width = math.floor((panel:contentWidth() - gap) / 2)
		local cardHeight, wellSize = cardSizes()
		local columns = instanceOwned(Make.frame({ Name = "Cards", Size = UDim2.new(1, 0, 0, cardHeight), LayoutOrder = 1 }, body))
		Make.list(columns, "H", gap)
		homeCard(columns, width, 1, row, nil)
		if nextRow then
			local card = homeCard(columns, width, 2, nextRow, row)
			nextActions(card, nextRow, cash)
			return
		end
		local top = Make.fill(FILL, { Name = "Top", Size = UDim2.fromOffset(width, cardHeight), LayoutOrder = 2 }, columns)
		Make.corner(top, "Medium")
		Make.stroke(top, "Regular", LINE)
		Make.padding(top, Theme.Space.L)
		Make.list(top, "V", Theme.Space.L, { HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center })
		local crown = Make.fill(MARK, { Size = UDim2.fromOffset(wellSize, wellSize), LayoutOrder = 1 }, top)
		Make.corner(crown, "Pill")
		local glyph = Glyph.new("crown", COMPONENT.GlyphSize.Large, Theme.text("Ink", MARK))
		glyph.AnchorPoint = Vector2.new(0.5, 0.5)
		glyph.Position = UDim2.fromScale(0.5, 0.5)
		glyph.Parent = crown
		Make.label(T.Top, { Size = "Label", Font = "Heading", Text = "Ink", On = FILL }, {
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Center,
			LayoutOrder = 2,
		}, top)
	end

	local function currentPaint(): (string, string)
		local home = StateController.get("Home") or {}
		local tier = home.Tier or 1
		if home.Wall and home.Wall ~= "" and home.Trim and home.Trim ~= "" then
			return home.Wall, home.Trim
		end
		local default = HomePalette.TierDefaults[tier] or HomePalette.TierDefaults[1]
		return default.Wall, default.Trim
	end

	local connections: { RBXScriptConnection } = {}

	-- Both palettes fit a phone without scrolling: a fade over a swatch made a solid color read as a gradient (G8.3 Home round 1).
	local function swatchSize(): number
		return if Layers.isSheet() then COMPONENT.HomeSheet.Swatch else COMPONENT.HomeSwatchSize
	end

	local function swatch(parent: Instance, order: number, name: string, colors: { string }, chosen: boolean, onPick: () -> (), locked: boolean?, twoLines: boolean?)
		local size = swatchSize()
		local lines = if twoLines then 2 else 1
		local holder = Make.frame({ Name = name, Size = UDim2.fromOffset(size, size + Theme.Size.Caption * lines + Theme.Space.XS), LayoutOrder = order }, parent)
		local face = Make.frame({ Name = "Face", Size = UDim2.fromOffset(size, size), BackgroundTransparency = 0, BackgroundColor3 = Color3.fromHex(colors[1]) }, holder)
		Make.corner(face, "Medium")
		Make.stroke(face, if chosen then "Heavy" else "Thin", LINE)
		local scale = Make.scale(face)
		if colors[2] then
			local band = Make.frame({
				Name = "Band",
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.fromScale(0, 1),
				Size = UDim2.fromScale(1, 0.38),
				BackgroundTransparency = 0,
				BackgroundColor3 = Color3.fromHex(colors[2]),
			}, face)
			Make.corner(band, "Medium")
		end
		if chosen or locked then
			local badge = Make.fill(FILL, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(COMPONENT.GlyphSize.Medium, COMPONENT.GlyphSize.Medium), ZIndex = 2 }, face)
			Make.corner(badge, "Pill")
			Make.stroke(badge, "Thin", LINE)
			local check = Glyph.new(if chosen then "check" else "lock", COMPONENT.GlyphSize.Small, Theme.text("Ink", FILL))
			check.AnchorPoint = Vector2.new(0.5, 0.5)
			check.Position = UDim2.fromScale(0.5, 0.5)
			check.ZIndex = 3
			check.Parent = badge
		end
		Make.label(name, { Size = "Caption", Font = if chosen then "Heading" else "Body", Text = if chosen then "Ink" else "InkSoft", On = FILL }, {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(0.5, 1),
			AutomaticSize = Enum.AutomaticSize.None,
			-- The name may run past its swatch into the gap: on a phone the chosen bold "Driftwood" was cut short (G8.3 Home round 2).
			Size = UDim2.new(1, Theme.Space.XL, 0, Theme.Size.Caption * lines),
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Top,
			-- Style names are two words ("Midnight Timber"): they take a second line instead of an ellipsis on a phone.
			TextWrapped = twoLines == true,
			TextTruncate = Enum.TextTruncate.AtEnd,
		}, holder)
		-- A phone swatch is narrower than a touch target; its hit reaches into the gap on both sides.
		local hit = Make.hit({ Name = "Hit", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromScale(1, 1), ZIndex = 4 }, holder)
		Make.new("UISizeConstraint", { MinSize = Vector2.new(TOUCH, 0) }, hit)
		Focus.attach(hit, "Medium")
		for _, connection in Motion.pressable(hit, scale) do
			table.insert(connections, connection)
		end
		table.insert(connections, hit.Activated:Connect(function()
			UiSound.play("click")
			onPick()
		end))
		firstFocus = firstFocus or hit
	end

	local function section(order: number, name: string, title: string, count: number, twoLines: boolean?): Frame
		instanceOwned(Make.label(title, { Size = "Label", Font = "Heading", Text = "Ink", On = FILL }, { LayoutOrder = order }, body))
		local size = swatchSize()
		local columns: number = COMPONENT.HomeSwatchColumns
		local gapX = math.floor((panel:contentWidth() - columns * size) / (columns - 1))
		local rows = math.ceil(count / columns)
		local cellHeight = size + Theme.Size.Caption * (if twoLines then 2 else 1) + Theme.Space.XS
		local grid = instanceOwned(Make.frame({ Name = name, Size = UDim2.new(1, 0, 0, rows * cellHeight + (rows - 1) * Theme.Space.M), LayoutOrder = order + 1 }, body))
		Make.new("UIGridLayout", {
			CellSize = UDim2.fromOffset(size, cellHeight),
			CellPadding = UDim2.fromOffset(gapX, Theme.Space.M),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}, grid)
		return grid
	end

	-- Classic wears the owner's paint; a Designer style shows to everyone, and without the pass its swatch opens the Shop.
	local function renderStyles(order: number): string?
		local designer = ShopView.hasPass(StateController, DESIGNER_PASS)
		local offered = ShopView.offered(StateController, DESIGNER_PASS)
		if not designer and not offered then
			return nil
		end
		local chosen = (StateController.get("Home") or {}).Style
		local active: any = nil
		for _, row in Homes.PremiumStyles do
			if designer and row.Id == chosen then
				active = row
			end
		end
		local wall, trim = currentPaint()
		local mine = HomePaint.colors(HomePalette, wall, trim) or { Wall = "", Trim = "", Roof = "" }
		local grid = section(order, "Styles", T.Style, #Homes.PremiumStyles + 1, true)
		swatch(grid, 0, T.Classic, { mine.Wall, mine.Trim }, active == nil, function()
			request("SetHomeStyle", CLASSIC)
		end, false, true)
		for index, row in Homes.PremiumStyles do
			local look = HomePalette.Styles[row.Id]
			swatch(grid, index, row.Name, { look.Wall.Hex, look.Trim.Hex }, active == row, function()
				if designer then
					request("SetHomeStyle", row.Id)
				else
					ShopView.open(DESIGNER_PASS)
				end
			end, not designer, true)
		end
		if active then
			instanceOwned(Make.label(Copy.named(T.StyleOn, { style = active.Name }), { Size = "Body", Font = "Body", Text = "InkSoft", On = FILL }, {
				Name = "StyleOn",
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				TextWrapped = true,
				LayoutOrder = order + 2,
			}, body))
		end
		return if active then active.Id else nil
	end

	local function renderPaint()
		local wall, trim = currentPaint()
		local styled = renderStyles(1) ~= nil
		local wallGrid = section(4, "Walls", T.Walls, #HomePalette.Walls)
		for index, row in HomePalette.Walls do
			swatch(wallGrid, index, row.Name, { row.Hex }, not styled and row.Id == wall, function()
				request("SetHomePaint", row.Id, trim)
			end)
		end
		local trimGrid = section(6, "Trims", T.Trim, #HomePalette.Trims)
		for index, row in HomePalette.Trims do
			swatch(trimGrid, index, row.Name, { row.Hex, row.Roof }, not styled and row.Id == trim, function()
				request("SetHomePaint", wall, row.Id)
			end)
		end
	end

	local function ownsTheme(row: any): boolean
		local home = StateController.get("Home") or {}
		local list = home.OwnedDecor or {}
		return list[row.Id] == true or (row.FreeWithPass ~= nil and ShopView.hasPass(StateController, row.FreeWithPass))
	end

	local function themeRow(order: number, row: any, active: boolean, gems: number)
		local wall, trim = currentPaint()
		local colors = HomePaint.colors(HomePalette, wall, trim) or { Wall = "", Trim = "", Roof = "" }
		local frame = instanceOwned(Make.fill(FILL, { Name = row.Id, Size = UDim2.new(1, 0, 0, COMPONENT.HomeThemeHeight), LayoutOrder = order }, body))
		Make.corner(frame, "Medium")
		Make.stroke(frame, if active then "Regular" else "Thin", LINE)
		Make.padding(frame, Theme.Space.M)
		Make.list(frame, "H", Theme.Space.M, { VerticalAlignment = Enum.VerticalAlignment.Center })
		local dots = Make.fill(WELL, { Size = UDim2.fromOffset(#DOTS * (COMPONENT.HomeThemeDot + Theme.Space.XS) + Theme.Space.S, COMPONENT.HomeThemeHeight - 2 * Theme.Space.M), LayoutOrder = 1 }, frame)
		Make.corner(dots, "Small")
		Make.list(dots, "H", Theme.Space.XS, { VerticalAlignment = Enum.VerticalAlignment.Center, HorizontalAlignment = Enum.HorizontalAlignment.Center })
		local look = HomePalette.Decor[row.Id]
		for index, role in DOTS do
			local value = look[role]
			local hex = (colors :: any)[value] or value
			local dot = Make.frame({ Size = UDim2.fromOffset(COMPONENT.HomeThemeDot, COMPONENT.HomeThemeDot), BackgroundTransparency = 0, BackgroundColor3 = Color3.fromHex(hex), LayoutOrder = index }, dots)
			Make.corner(dot, "Pill")
			Make.stroke(dot, "Thin", LINE)
		end
		local column = Make.frame({ Size = UDim2.fromScale(0, 1), LayoutOrder = 2 }, frame)
		Make.flex(column)
		Make.list(column, "V", Theme.Space.XS, { VerticalAlignment = Enum.VerticalAlignment.Center })
		Make.label(row.Name, { Size = "Label", Font = "Heading", Text = "Ink", On = FILL }, { LayoutOrder = 1 }, column)
		local mine = ownsTheme(row)
		-- The active theme's In use chip already says it is owned.
		local note = if active then nil elseif mine then T.Owned elseif row.FreeWithPass then Copy.named(T.FreeWithPass, { pass = passName(row.FreeWithPass) }) else nil
		if note then
			Make.label(note, { Size = "Body", Font = "Body", Text = MUTED, On = FILL }, { LayoutOrder = 2 }, column)
		end
		if active then
			keep(Chip.new({ Text = T.Active, Glyph = "check", Fill = MARK, Size = "Large", Parent = frame, LayoutOrder = 3, Name = "Active" }))
			return
		end
		if mine then
			local use = keep(Button.new({
				Text = T.Use,
				Variant = "ghost",
				Size = "Small",
				Parent = frame,
				LayoutOrder = 3,
				Name = "Use",
				OnActivated = function()
					request("SetDecor", row.Id)
				end,
			}))
			firstFocus = firstFocus or use.Instance
			return
		end
		local tag = keep(PriceTag.new({ Currency = "Gems", Amount = row.GemPrice, Balance = gems, ShortOnly = true, Parent = frame, LayoutOrder = 3 }))
		local buy = keep(Button.new({
			Text = PriceTag.format("Gems", row.GemPrice),
			Glyph = PriceTag.glyph("Gems"),
			Variant = "gems",
			Size = "Small",
			Width = COMPONENT.RowPriceButtonWidth,
			Disabled = tag:isShort(),
			Parent = frame,
			LayoutOrder = 4,
			Name = "Buy",
			OnActivated = function()
				request("BuyDecor", row.Id)
			end,
			OnRefused = function()
				tag:refuse()
			end,
		}))
		firstFocus = firstFocus or buy.Instance
	end

	-- The quiet Shop link under a tab's rows, right aligned so it never competes with the rows' own buttons.
	local function shopLink(order: number, item: string, text: string, glyphName: string, name: string)
		local line = instanceOwned(Make.frame({ Name = "ShopLink", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order }, body))
		Make.list(line, "H", Theme.Space.S, { HorizontalAlignment = Enum.HorizontalAlignment.Right })
		local link = ShopView.contextButton(StateController, { Item = item, Text = text, Glyph = glyphName, Parent = line, LayoutOrder = 1, Name = name })
		if link then
			keep(link)
		end
	end

	local function renderDecor()
		local active = (StateController.get("Home") or {}).Decor
		local gems: number = StateController.get("Gems") or 0
		for order, row in Homes.DecorThemes do
			themeRow(order, row, row.Id == active, gems)
		end
		shopLink(#Homes.DecorThemes + 1, DESIGNER_PASS, Text.ShopScreen.Context.Designer, "home", "Designer")
	end

	local function renderGate(cash: number)
		for order, id in GATE_UPGRADES do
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
		shopLink(#GATE_UPGRADES + 1, LOCKDOWN_PRODUCT, Text.ShopScreen.Context.Lockdown, "lock", "Lockdown")
	end

	function render()
		for _, object in owned do
			object:Destroy()
		end
		table.clear(owned)
		table.clear(offers)
		table.clear(savings)
		for _, connection in connections do
			connection:Disconnect()
		end
		table.clear(connections)
		firstFocus = nil
		hint.Text = HINTS[tab]
		local cash: number = StateController.get("Cash") or 0
		wallet = nil
		local currency = WALLETS[tab]
		if currency then
			local balance: number = (if currency == "Gems" then StateController.get("Gems") else cash) or 0
			wallet = keep(PriceTag.new({ Currency = currency, Amount = balance, Plain = true, Parent = panel.Slot }))
		end
		if tab == "Home" then
			renderHome(cash)
		elseif tab == "Paint" then
			renderPaint()
		elseif tab == "Decor" then
			renderDecor()
		else
			renderGate(cash)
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
	for _, path in { { "Home" }, { "Upgrades" }, { "Rank" }, { "Gems" }, { "Session", "Passes" }, { "Purchases", "GiftedPasses" }, { "Session", "Policy" } } do
		table.insert(unsubscribe, StateController.observe(path, later))
	end
	-- Cash moves every income tick: only the price tags follow it, so the cards do not rebuild each second.
	table.insert(unsubscribe, StateController.observe({ "Cash" }, function(value: any)
		if type(value) ~= "number" then
			return
		end
		if wallet and WALLETS[tab] == "Cash" then
			wallet:set(value)
		end
		for _, offer in offers do
			UpgradeRow.update(offer, value)
		end
		for _, entry in savings do
			entry.Bar:set(math.min(value / entry.Price, 1))
			entry.Bar:setLabel(Copy.named(Text.QuestsScreen.Progress, { have = PriceTag.format("Cash", math.min(value, entry.Price)), need = PriceTag.format("Cash", entry.Price) }))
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
	Name = "Home",
	build = build,
}

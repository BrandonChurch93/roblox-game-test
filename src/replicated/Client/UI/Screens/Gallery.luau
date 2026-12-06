--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Format = require(Shared.Format)
local Rarities = require(Shared.Config.Rarities) :: any
local Text = require(Shared.Config.Text) :: any
local UI = script.Parent.Parent
local Glyph = require(UI.Glyph)
local Make = require(UI.Make)
local Theme = require(UI.Theme)
local Components = UI.Components
local Badge = require(Components.Badge)
local Banner = require(Components.Banner)
local Button = require(Components.Button)
local Card = require(Components.Card)
local Chip = require(Components.Chip)
local Countdown = require(Components.Countdown)
local IconButton = require(Components.IconButton)
local OddsTable = require(Components.OddsTable)
local Panel = require(Components.Panel)
local PriceTag = require(Components.PriceTag)
local ProgressBar = require(Components.ProgressBar)
local Ring = require(Components.Ring)
local Segmented = require(Components.Segmented)
local Stat = require(Components.Stat)
local Tabs = require(Components.Tabs)
local Toast = require(Components.Toast)
local Tooltip = require(Components.Tooltip)
local Viewport3D = require(Components.Viewport3D)
local Controllers = UI.Parent.Controllers

local T = Text.Gallery
local FILL = "Paper"
local RULE = "Sand"
local COMPONENT = Theme.Component
local SAFE_RARITY = "Uncommon"
local SAFE_RATE = 2
local VARIANTS: { Button.Variant } = { "primary", "cash", "gems", "premium", "danger", "ghost" }
local STATES = { "Idle", "Hover", "Pressed", "Disabled", "Busy" }
local CARD_STATES: { Card.State } = { "Owned", "New", "Locked", "Equipped" }
local CARD_RARITIES = { "Common", "Rare", "Legendary", "Epic" }
local CARD_RATES = { 1, 4, 30, 12 }
local ODDS_RARITIES = { "Rare", "Rare", "Epic", "Epic", "Legendary", "Mythic" }
local ODDS_CHANCES = { 35, 35, 14, 14, 1.8, 0.2 }
local FINISH_CHANCES = { 2.5, 0.25, 0.025 }
local SIZE_CHANCES = { 5, 0.375 }
local SAMPLE_PRICE = 30000
local SAMPLE_BALANCE = 28800
local SAMPLE_GEMS = 600
local SAMPLE_SECONDS = 754
local SAMPLE_LUCK = 1.25
local SAMPLE_TOKENS = 6
local SAMPLE_RATE = 312
local SAMPLE_RATE_GAIN = 40
local SAMPLE_SPEED = 88
local SAMPLE_SPEED_LOSS = 6
local SAMPLE_BADGES = { 3, 12 }
local SAMPLE_BARS = { 0.2, 0.62, 1 }
local SAMPLE_LEVELS = { 4, 12, 20 }
local SAMPLE_RINGS = { 0.25, 0.5, 0.75 }
local SAMPLE_HOLD = 0.6
local SAMPLE_RING_SECONDS = { 0, 42, 95 }

type Owned = { Destroy: (any) -> () }

local function heading(text: string, order: number, parent: Instance): Frame
	local block = Make.frame({ Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order }, parent)
	Make.list(block, "V", Theme.Space.M)
	Make.label(text, { Size = "Title", Font = "Display", Text = "Ink", On = FILL }, { LayoutOrder = -1 }, block)
	Make.fill(RULE, { Name = "Rule", Size = UDim2.new(1, 0, 0, Theme.Stroke.Thin), LayoutOrder = 0 }, block)
	return block
end

local function row(parent: Instance, order: number, gap: number?): Frame
	local frame = Make.frame({ Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order }, parent)
	Make.list(frame, "H", gap or Theme.Space.M)
	return frame
end

local function percent(value: number): string
	return Format.percent(value) .. "%"
end

local function samplePart(model: Model, shape: Enum.PartType, size: Vector3, position: Vector3, role: string): Part
	local part = Instance.new("Part")
	part.Shape = shape
	part.Size = size
	part.Position = position
	part.Color = Theme.color(role)
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.Parent = model
	return part
end

local function ball(model: Model, size: number, position: Vector3, role: string): Part
	return samplePart(model, Enum.PartType.Ball, Vector3.one * size, position, role)
end

-- Stand in pets for the Gallery only, facing -Z like every pet model. Real pets come from the pet builder.
local function sampleBird(body: string, beak: string, neck: number, beakLength: number): Model
	local model = Instance.new("Model")
	model.PrimaryPart = ball(model, 4, Vector3.zero, body)
	local head = 2.6 + neck
	if neck > 0 then
		ball(model, 1.6, Vector3.new(0, 1.6 + neck / 2, -0.8), body)
	end
	ball(model, 3, Vector3.new(0, head, -0.6), body)
	ball(model, 0.5, Vector3.new(-0.7, head + 0.4, -1.9), "Ink")
	ball(model, 0.5, Vector3.new(0.7, head + 0.4, -1.9), "Ink")
	samplePart(model, Enum.PartType.Block, Vector3.new(1.1, 0.5, beakLength), Vector3.new(0, head - 0.2, -1.7 - beakLength / 2), beak)
	return model
end

local function sampleTurtle(): Model
	local model = Instance.new("Model")
	model.PrimaryPart = ball(model, 4.4, Vector3.zero, "MintDeep")
	ball(model, 2.2, Vector3.new(0, 0.2, -2.8), "Mint")
	ball(model, 0.45, Vector3.new(-0.6, 0.6, -3.7), "Ink")
	ball(model, 0.45, Vector3.new(0.6, 0.6, -3.7), "Ink")
	for _, x in { -1.9, 1.9 } do
		for _, z in { -1.3, 1.5 } do
			ball(model, 1.5, Vector3.new(x, -1.5, z), "Mint")
		end
	end
	return model
end

local SAMPLE_MODELS: { (() -> Model)? } = {
	function()
		return sampleBird("Sun", "Warn", 0, 1)
	end,
	sampleTurtle,
	nil,
	function()
		return sampleBird("Sky", "Sun", 1.4, 1.8)
	end,
}

local function build(context: { close: () -> (), args: any })
	local owned: { Owned } = {}
	local function keep<T>(object: T): T
		table.insert(owned, object :: any)
		return object
	end
	local detach: { () -> () } = {}

	local pages: { [string]: Frame } = {}
	local panel
	panel = Panel.new({
		Title = T.Title,
		Glyph = "grid",
		Name = "Gallery",
		Footer = true,
		Tabs = {
			{ Id = "Components", Text = T.Tabs.Components },
			{ Id = "Glyphs", Text = T.Tabs.Glyphs },
		},
		OnTab = function(id: string)
			for name, page in pages do
				page.Visible = name == id
			end
			panel.Body.CanvasPosition = Vector2.zero
		end,
		OnClose = context.close,
	})
	local body = panel.Body
	Make.list(body, "V", 0)
	local inner = panel:contentWidth()
	-- The hover sample is drawn lifted and enlarged, so the columns need more air than a normal row.
	local gutter = Theme.Space.XL
	local column = (inner - (#STATES - 1) * gutter) / #STATES

	local components = Make.frame({ Name = "Components", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y }, body)
	Make.list(components, "V", Theme.Space.XL)
	pages.Components = components

	local buttons = heading(T.Buttons, 1, components)
	local head = row(buttons, 1, gutter)
	for index, state in STATES do
		Make.label(T.States[state], { Size = "Caption", Font = "Heading", Text = "TextMuted", On = FILL }, {
			AutomaticSize = Enum.AutomaticSize.Y,
			Size = UDim2.fromOffset(column, 0),
			TextXAlignment = Enum.TextXAlignment.Center,
			LayoutOrder = index,
		}, head)
	end
	for line, variant in VARIANTS do
		local cells = row(buttons, line + 1, gutter)
		for index, state in STATES do
			local button = keep(Button.new({
				Text = T.Variants[variant],
				Variant = variant,
				Width = column,
				Glyph = if variant == "cash" then "coin" elseif variant == "gems" then "gem" else nil,
				Disabled = state == "Disabled",
				Busy = state == "Busy",
				Parent = cells,
				LayoutOrder = index,
				Name = variant .. state,
			}))
			if state == "Hover" then
				button:pin("hover")
			elseif state == "Pressed" then
				button:pin("pressed")
			end
		end
	end
	local extra = row(buttons, #VARIANTS + 2)
	keep(Button.new({ Text = T.Hold, Variant = "danger", HoldSeconds = COMPONENT.HoldSeconds, Parent = extra, LayoutOrder = 1, Name = "Hold" }))
	local held = keep(Button.new({ Text = T.Hold, Variant = "danger", HoldSeconds = COMPONENT.HoldSeconds, Parent = extra, LayoutOrder = 2, Name = "Held" }))
	held:pin("pressed")
	held:showHold(SAMPLE_HOLD)
	keep(Button.new({ Text = T.SampleSoon, Disabled = true, Parent = extra, LayoutOrder = 3, Name = "Soon" }))
	keep(Button.new({ Text = T.SizeNames.Small, Size = "Small", Parent = extra, LayoutOrder = 4, Name = "Small" }))
	keep(Button.new({ Text = T.SizeNames.Large, Size = "Large", Parent = extra, LayoutOrder = 5, Name = "Large" }))

	local prices = row(heading(T.PriceTags, 2, components), 1)
	keep(PriceTag.new({ Amount = SAMPLE_PRICE, Parent = prices, LayoutOrder = 1 }))
	keep(PriceTag.new({ Amount = SAMPLE_PRICE, Balance = SAMPLE_BALANCE, Parent = prices, LayoutOrder = 2 }))
	keep(PriceTag.new({ Currency = "Gems", Amount = SAMPLE_GEMS, Parent = prices, LayoutOrder = 3 }))
	keep(PriceTag.new({ Currency = "BossTokens", Amount = SAMPLE_TOKENS, Parent = prices, LayoutOrder = 4 }))

	local cardBlock = heading(T.Cards, 3, components)
	local cards = row(cardBlock, 1, Theme.Space.L)
	local cardWidth = (inner - (#T.SamplePets - 1) * Theme.Space.L) / #T.SamplePets
	for index, name in T.SamplePets do
		local card = keep(Card.new({
			Name = name,
			Width = cardWidth,
			Stat = Format.cashRate(CARD_RATES[index]),
			Rarity = CARD_RARITIES[index],
			Caption = CARD_RARITIES[index],
			State = CARD_STATES[index],
			Selected = index == #T.SamplePets,
			Parent = cards,
			LayoutOrder = index,
		}))
		local model = SAMPLE_MODELS[index]
		if model then
			keep(Viewport3D.new({ Model = model(), Turning = false, Parent = card.Preview }))
		else
			local glyph = Glyph.new("lock", COMPONENT.GlyphSize.Huge, Theme.color("TextMuted"))
			glyph.AnchorPoint = Vector2.new(0.5, 0.5)
			glyph.Position = UDim2.fromScale(0.5, 0.5)
			glyph.Parent = card.Preview
		end
	end
	local cards2 = row(cardBlock, 2, Theme.Space.L)
	local safe = keep(Card.new({
		Name = T.SampleSafePet,
		Width = cardWidth,
		Stat = Format.cashRate(SAFE_RATE),
		Rarity = SAFE_RARITY,
		Caption = SAFE_RARITY,
		State = "Safe",
		Parent = cards2,
		LayoutOrder = 1,
	}))
	keep(Viewport3D.new({ Model = sampleBird("TealDeep", "Sun", 0.6, 1.3), Turning = false, Parent = safe.Preview }))
	keep(Card.new({ Name = T.SampleEmpty, Empty = true, Width = cardWidth, Parent = cards2, LayoutOrder = 2 }))

	local switches = row(heading(T.TabsHeading, 4, components), 1, Theme.Space.XXL)
	local tabItems = {}
	for index, name in T.SampleTabs do
		tabItems[index] = { Id = name, Text = name }
	end
	keep(Tabs.new({ Items = tabItems, Parent = switches, LayoutOrder = 1 }))
	local segmentItems = {}
	for index, name in T.SampleSegments do
		segmentItems[index] = { Id = name, Text = name }
	end
	keep(Segmented.new({ Items = segmentItems, Selected = T.SampleSegments[2], Parent = switches, LayoutOrder = 2 }))

	local bars = row(heading(T.Bars, 5, components), 1, Theme.Space.XL)
	local barColumn = Make.frame({ Size = UDim2.fromOffset(2 * column, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1 }, bars)
	Make.list(barColumn, "V", Theme.Space.M)
	for index, value in SAMPLE_BARS do
		keep(ProgressBar.new({
			Value = value,
			Color = if value >= 1 then "Mint" else "Teal",
			Label = Copy.named(T.SampleBar, { level = tostring(SAMPLE_LEVELS[index]) }),
			LabelWidth = COMPONENT.ProgressLabelWidth,
			Parent = barColumn,
			LayoutOrder = index,
		}))
	end
	for index, size in { "Small", "Medium", "Large" } do
		local cell = Make.frame({ AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = index + 1 }, bars)
		Make.list(cell, "V", Theme.Space.XS, { HorizontalAlignment = Enum.HorizontalAlignment.Center })
		local ringSize: number = COMPONENT.RingSize[size]
		local slot = Make.frame({ Size = UDim2.fromOffset(ringSize, COMPONENT.RingSize.Large), LayoutOrder = 1 }, cell)
		local ring = keep(Ring.new({
			Size = ringSize,
			Value = SAMPLE_RINGS[index],
			Fill = FILL,
			Text = if size == "Small" then nil else Format.clock(SAMPLE_RING_SECONDS[index]),
			TextSize = if size == "Large" then "Label" else "Caption",
			Parent = slot,
		}))
		ring.Instance.AnchorPoint = Vector2.new(0.5, 0.5)
		ring.Instance.Position = UDim2.fromScale(0.5, 0.5)
		Make.label(T.SizeNames[size], { Size = "Caption", Font = "Heading", Text = "TextMuted", On = FILL }, { LayoutOrder = 2 }, cell)
	end
	local countdownLabel = Make.label("", { Size = "Body", Font = "Heading", Text = "InkSoft", On = FILL }, { LayoutOrder = 5 }, bars)
	keep(Countdown.new({
		Label = countdownLabel,
		EndsAt = workspace:GetServerTimeNow() + SAMPLE_SECONDS,
		Write = function(clock: string): string
			return Copy.named(T.SampleCountdown, { time = clock })
		end,
	}))

	local notices = heading(T.Notices, 6, components)
	local noticeRow = row(notices, 1, Theme.Space.XL)
	local noticeList = noticeRow:FindFirstChildOfClass("UIListLayout") :: UIListLayout
	noticeList.VerticalAlignment = Enum.VerticalAlignment.Top
	local toastColumn = Make.frame({ Name = "Toasts", AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = 1 }, noticeRow)
	Make.list(toastColumn, "V", Theme.Space.S)
	keep(Toast.new({ Text = T.ToastGood, Tone = "good", Parent = toastColumn, LayoutOrder = 1 }))
	keep(Toast.new({ Text = T.ToastInfo, Tone = "info", Parent = toastColumn, LayoutOrder = 2 }))
	keep(Toast.new({ Text = T.ToastBad, Tone = "bad", Parent = toastColumn, LayoutOrder = 3 }))
	local bannerColumn = Make.frame({ Name = "Banners", AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = 2 }, noticeRow)
	Make.list(bannerColumn, "V", Theme.Space.S)
	keep(Banner.new({ Text = T.BannerAlert, Tone = "alert", Parent = bannerColumn, LayoutOrder = 1 }))
	keep(Banner.new({ Text = T.BannerEvent, Tone = "event", Parent = bannerColumn, LayoutOrder = 2 }))

	local small = heading(T.Small, 7, components)
	local smallRow = row(small, 1, Theme.Space.L)
	for index, glyphName in { "paw", "scroll", "cart" } do
		local button = keep(IconButton.new({ Glyph = glyphName, Fill = if index == 3 then "Sun" else FILL, Parent = smallRow, LayoutOrder = index }))
		if index == 1 then
			keep(Badge.new({ Parent = button.Instance }))
		else
			keep(Badge.new({ Count = SAMPLE_BADGES[index - 1], Parent = button.Instance }))
		end
	end
	keep(IconButton.new({ Glyph = "home", Disabled = true, Parent = smallRow, LayoutOrder = 4 }))
	keep(Stat.new({
		Label = T.SampleStat,
		Value = Format.cashRate(SAMPLE_RATE),
		Delta = Format.cashRate(SAMPLE_RATE_GAIN),
		DeltaSign = 1,
		Parent = smallRow,
		LayoutOrder = 5,
	}))
	keep(Stat.new({
		Label = T.SampleStatDown,
		Value = Copy.named(T.Speed, { speed = tostring(SAMPLE_SPEED) }),
		Delta = Copy.named(T.Speed, { speed = tostring(SAMPLE_SPEED_LOSS) }),
		DeltaSign = -1,
		Parent = smallRow,
		LayoutOrder = 6,
	}))
	local chipRow = row(small, 2, Theme.Space.S)
	for index, id in Rarities.Order do
		keep(Chip.new({ Text = id, Rarity = id, Size = "Medium", Outline = true, Parent = chipRow, LayoutOrder = index }))
	end
	local chipRow2 = row(small, 3, Theme.Space.S)
	keep(Chip.new({ Text = Text.Common.Safe, Glyph = "shield", Fill = "Teal", Size = "Medium", Outline = true, Parent = chipRow2, LayoutOrder = 1 }))
	keep(Chip.new({ Text = Text.Common.New, Fill = "Coral", Size = "Medium", Outline = true, Parent = chipRow2, LayoutOrder = 2 }))
	keep(Chip.new({ Text = Format.clock(SAMPLE_SECONDS), Glyph = "bolt", Fill = "Sun", Size = "Medium", Outline = true, Parent = chipRow2, LayoutOrder = 3 }))
	keep(Chip.new({ Text = Format.clock(SAMPLE_SECONDS / 3), Glyph = "star", Fill = "Violet", Size = "Medium", Outline = true, Parent = chipRow2, LayoutOrder = 4 }))

	local odds = row(components, 8, Theme.Space.XL)
	local oddsList = odds:FindFirstChildOfClass("UIListLayout") :: UIListLayout
	oddsList.VerticalAlignment = Enum.VerticalAlignment.Top
	local unit = (inner - Theme.Space.XL) / 5
	local oddsBlock = heading(T.Odds, 1, odds)
	oddsBlock.Size = UDim2.fromOffset(3 * unit, 0)
	local oddsHolder = Make.frame({ Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1 }, oddsBlock)
	local rows = {}
	for index, name in T.SampleOdds do
		rows[index] = { Name = name, Rarity = ODDS_RARITIES[index], Chance = percent(ODDS_CHANCES[index]) }
	end
	local finishes = {}
	for index, name in T.SampleFinishes do
		finishes[index] = { Name = name, Chance = percent(FINISH_CHANCES[index]) }
	end
	local sizes = {}
	for index, name in T.SampleSizes do
		sizes[index] = { Name = name, Chance = percent(SIZE_CHANCES[index]) }
	end
	keep(OddsTable.new({ Rows = rows, Finish = finishes, Size = sizes, Luck = Copy.fillNumber(SAMPLE_LUCK), Parent = oddsHolder }))
	local stageBlock = heading(T.Viewport, 2, odds)
	stageBlock.Size = UDim2.fromOffset(2 * unit, 0)
	local stageHeight = math.min(2 * unit * COMPONENT.ViewportStageAspect, COMPONENT.ViewportStageMaxHeight)
	local stage = Make.fill("Sand", {
		Name = "Stage",
		Size = UDim2.fromOffset(stageHeight / COMPONENT.ViewportStageAspect, stageHeight),
		LayoutOrder = 1,
	}, stageBlock)
	Make.corner(stage, "Medium")
	Make.stroke(stage, "Regular", "Ink")
	keep(Viewport3D.new({ Model = (SAMPLE_MODELS[1] :: () -> Model)(), Parent = stage }))

	components.Parent = body

	local glyphs = Make.frame({ Name = "Glyphs", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, Visible = false }, body)
	Make.list(glyphs, "V", Theme.Space.XL)
	pages.Glyphs = glyphs
	local ink = Theme.text("Ink", FILL)
	for index, size in Theme.GlyphSheetSizes do
		local block = heading(Copy.named(T.Sizes, { size = tostring(size) }), index, glyphs)
		local sheet = Make.frame({ Name = "Sheet" .. size, Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1 }, block)
		local cell = size + Theme.Space.M
		local perRow = math.floor((inner + Theme.Space.S) / (cell + Theme.Space.S))
		local cellWidth = math.floor((inner - (perRow - 1) * Theme.Space.S) / perRow)
		Make.new("UIGridLayout", {
			CellSize = UDim2.fromOffset(cellWidth, cell),
			CellPadding = UDim2.fromOffset(Theme.Space.S, Theme.Space.S),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}, sheet)
		for order, name in Theme.Glyphs do
			local holder = Make.frame({ Name = name, LayoutOrder = order }, sheet)
			local glyph = Glyph.new(name, size, ink)
			glyph.AnchorPoint = Vector2.new(0.5, 0.5)
			glyph.Position = UDim2.fromScale(0.5, 0.5)
			glyph.Parent = holder
		end
	end

	local footer = panel.Footer :: Frame
	local NotificationController = require(Controllers.NotificationController) :: any
	local UIController = require(Controllers.UIController) :: any
	local hint = Make.label(T.FooterHint, { Size = "Body", Font = "Body", Text = "InkSoft", On = FILL }, {
		AutomaticSize = Enum.AutomaticSize.None,
		Size = UDim2.fromScale(0, 1),
		TextTruncate = Enum.TextTruncate.AtEnd,
		LayoutOrder = 0,
	}, footer)
	Make.flex(hint)
	local tryRow = row(notices, 2)
	local tip = keep(Button.new({ Text = T.Tooltip, Variant = "ghost", Size = "Small", Parent = tryRow, LayoutOrder = 1, Name = "Tip" }))
	table.insert(detach, Tooltip.attach(tip.Hit, T.TooltipText))
	keep(Button.new({
		Text = T.ShowToast,
		Variant = "ghost",
		Size = "Small",
		Parent = tryRow,
		LayoutOrder = 2,
		Name = "ShowToast",
		OnActivated = function()
			NotificationController.toast(T.ToastGood, "good")
		end,
	}))
	keep(Button.new({
		Text = T.ShowBanner,
		Variant = "ghost",
		Size = "Small",
		Parent = tryRow,
		LayoutOrder = 3,
		Name = "ShowBanner",
		OnActivated = function()
			NotificationController.banner(T.BannerEvent, "event")
		end,
	}))
	keep(Button.new({
		Text = T.ModalHold,
		Variant = "ghost",
		Parent = footer,
		LayoutOrder = 4,
		Name = "OpenHold",
		OnActivated = function()
			UIController.confirm({ Title = T.ModalTitle, Body = T.ModalBody, Glyph = "alert", ConfirmText = T.SampleRelease, Danger = true })
		end,
	}))
	keep(Button.new({
		Text = T.Modal,
		Parent = footer,
		LayoutOrder = 5,
		Name = "OpenConfirm",
		OnActivated = function()
			UIController.confirm({ Title = T.ModalTitle, Body = T.ModalBody, Glyph = "info" })
		end,
	}))

	return {
		Panel = panel,
		Destroy = function()
			for _, release in detach do
				release()
			end
			for _, object in owned do
				object:Destroy()
			end
		end,
	}
end

return {
	Name = "Gallery",
	StudioOnly = true,
	build = build,
}

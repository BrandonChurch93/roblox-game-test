--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Net = require(Shared.Net)
local Types = require(Shared.Types)
local VehicleTune = require(Shared.VehicleTune)
local Audio = require(Shared.Config.Audio) :: any
local Cosmetics = require(Shared.Config.VehicleCosmetics) :: any
local Looks = require(Shared.Config.VehicleLooks) :: any
local Physics = require(Shared.Config.VehiclePhysics) :: any
local Text = require(Shared.Config.Text) :: any
local Vehicles = require(Shared.Config.Vehicles) :: any
local UI = script.Parent.Parent
local CarStage = require(UI.CarStage)
local Focus = require(UI.Focus)
local Glyph = require(UI.Glyph)
local Layers = require(UI.Layers)
local Make = require(UI.Make)
local Motion = require(UI.Motion)
local Preview = require(UI.Preview)
local Sfx = require(UI.Sfx)
local Theme = require(UI.Theme)
local UiSound = require(UI.UiSound)
local Components = UI.Components
local Button = require(Components.Button)
local Chip = require(Components.Chip)
local Panel = require(Components.Panel)
local PriceTag = require(Components.PriceTag)
local Controllers = UI.Parent.Controllers

local T = Text.TuneScreen
local COMPONENT = Theme.Component
local GLYPHS = COMPONENT.TuneGlyphs
local GLOW = Looks.Underglow
local SOUND = Physics.Sound
local TOUCH: number = Theme.Layout.TouchTargetMin
local FILL = "Paper"
local WELL = "Sand"
local LINE = "Ink"
local MARK = "Mint"
local MUTED = "TextMuted"
local SOFT = "InkSoft"
local PAINT = "Paint"
local HORN = "Horn"
local TRAIL = "Trail"
local UNDERGLOW = "Underglow"
local FINISH = "Finish"
local RIMS = "Rims"
local VISUAL = Physics.Visual
local RAINBOW_STEPS = 6

type Owned = { Destroy: (any) -> () }

local function rows(slot: string): { any }
	local entry = Looks.TuneSlots[slot]
	return if entry then Cosmetics[entry.Rows] else {}
end

local function rowOf(slot: string, id: string?): any?
	for _, row in rows(slot) do
		if row.Id == id then
			return row
		end
	end
	return nil
end

local function hornKey(id: string): string
	local key = SOUND.HornPrefix .. id
	return if Audio.Tracks[key] then key else SOUND.Horn
end

local widestPaint: number? = nil
local function paintNameWidth(): number
	if widestPaint then
		return widestPaint
	end
	local params = Instance.new("GetTextBoundsParams")
	params.Font = Theme.font("Heading")
	params.Size = Theme.Size.Caption
	params.Width = math.huge
	local widest = 0
	for _, row in Cosmetics.PaintColors do
		params.Text = row.Name
		local ok, bounds = pcall(TextService.GetTextBoundsAsync, TextService, params)
		if ok then
			widest = math.max(widest, math.ceil(bounds.X))
		end
	end
	widestPaint = widest
	return widest
end
task.spawn(paintNameWidth)

local function sizes(): (number, number, number, number, number)
	if Layers.isSheet() then
		local sheet = COMPONENT.TuneSheet
		return sheet.StageWidth, sheet.StageHeight, sheet.Swatch, sheet.RowHeight, sheet.Well
	end
	return COMPONENT.TuneStageWidth, COMPONENT.TuneStageHeight, COMPONENT.TuneSwatchSize, COMPONENT.TuneRowHeight, COMPONENT.TuneWell
end

local function build(context: { close: () -> (), args: any })
	local StateController = require(Controllers.StateController) :: any
	local NotificationController = require(Controllers.NotificationController) :: any

	local sheet = Layers.isSheet()
	local owned: { Owned } = {}
	local unsubscribe: { () -> () } = {}
	local connections: { RBXScriptConnection } = {}
	local asked = if context.args and type(context.args.Car) == "string" then context.args.Car else nil
	local car: string = asked or StateController.get({ "Vehicles", "Active" }) or Vehicles.StarterVehicle
	local carRow = Vehicles.ById[car]
	local carName: string = if carRow then carRow.Name else car
	local tab: string = Looks.TuneOrder[1]
	local preview: string? = nil
	local shownKey: string? = nil
	local shownTab: string? = nil
	local firstFocus: GuiObject? = nil
	local busy = false
	local running = true
	local render: () -> ()
	local stageWidth, stageHeight, swatchSize, rowHeight, wellSize = sizes()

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

	local tabItems = {}
	for _, slot in Looks.TuneOrder do
		table.insert(tabItems, { Id = slot, Text = T.Tabs[slot] })
	end
	local panel
	panel = Panel.new({
		Title = T.Title,
		Glyph = "wrench",
		Name = "Tune",
		Footer = false,
		Width = COMPONENT.TunePanelWidth,
		Height = COMPONENT.TunePanelHeight,
		Tabs = tabItems,
		SelectedTab = tab,
		OnTab = function(id: string)
			tab = id
			preview = nil
			render()
		end,
		OnClose = context.close,
	})
	local body = panel.Body
	body.ScrollingEnabled = false
	body.ScrollBarThickness = 0

	-- The body never scrolls: the options scroll in their own column, so the car beside them stays whole.
	local gap = Theme.Space.L
	local height = panel:contentHeight()
	local columns = Make.frame({ Name = "Columns", Size = UDim2.new(1, 0, 0, height) }, body)
	Make.list(columns, "H", gap)
	local left = Make.frame({ Name = "Car", Size = UDim2.new(0, stageWidth, 1, 0), LayoutOrder = 1 }, columns)
	Make.list(left, "V", Theme.Space.M)
	local look: Types.VehicleLook? = StateController.get({ "Vehicles", "Owned", car })
	local stage = CarStage.new({
		Id = car,
		Size = UDim2.fromOffset(stageWidth, stageHeight),
		Turning = true,
		Look = look,
		Parent = left,
		LayoutOrder = 1,
	})
	-- The item on the stage and its one action sit under the car, so the list beside it only has to be read and pressed (Tune critic, round 1).
	local detail = Make.frame({ Name = "Detail", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2 }, left)
	Make.list(detail, "V", Theme.Space.XS)
	-- The hint stands at the foot of the car's column, level with the list's end, in place of a footer band that held only it (Tune critic, round 2).
	Make.flex(Make.frame({ Name = "Spacer", Size = UDim2.fromScale(1, 0), LayoutOrder = 3 }, left))
	local note = Make.label("", { Size = "Body", Font = "Body", Text = SOFT, On = FILL }, {
		Name = "Note",
		AutomaticSize = Enum.AutomaticSize.Y,
		Size = UDim2.fromScale(1, 0),
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = 4,
	}, left)
	local optionsWidth = panel:contentWidth() - stageWidth - gap
	local holder = Make.frame({ Name = "List", Size = UDim2.new(0, optionsWidth, 1, 0), LayoutOrder = 2 }, columns)
	local options = Make.new("ScrollingFrame", {
		Name = "Options",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = Theme.Space.S,
		ScrollBarImageColor3 = Theme.color(SOFT),
		ScrollBarImageTransparency = COMPONENT.ScrollBarTransparency,
		VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
		Selectable = false,
	}, holder)
	-- The inset keeps a chosen row's heavy outline inside the scroll window's clip.
	Make.padding(options, Theme.Stroke.Heavy)
	Make.list(options, "V", Theme.Space.XS)
	local innerWidth = optionsWidth - 2 * Theme.Stroke.Heavy - Theme.Space.S
	-- A row cut by the window's edge fades out instead of showing a sliver of its border (Tune critic, round 2).
	local fades: { [boolean]: Frame } = {}
	for _, atTop in { true, false } do
		local fade = Make.fill(FILL, {
			Name = if atTop then "FadeTop" else "FadeBottom",
			AnchorPoint = Vector2.new(0, if atTop then 0 else 1),
			Position = UDim2.fromScale(0, if atTop then 0 else 1),
			Size = UDim2.new(1, -Theme.Space.S, 0, COMPONENT.PanelFadeHeight),
			ZIndex = 6,
		}, holder)
		Make.new("UIGradient", {
			Rotation = if atTop then 90 else -90,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0),
				NumberSequenceKeypoint.new(COMPONENT.PanelFadeSolid, 0),
				NumberSequenceKeypoint.new(1, 1),
			}),
		}, fade)
		fades[atTop] = fade
	end
	local function placeFades()
		local hidden = options.AbsoluteCanvasSize.Y - options.AbsoluteWindowSize.Y
		fades[true].Visible = options.CanvasPosition.Y > 0
		fades[false].Visible = options.CanvasPosition.Y < hidden - 1
	end
	placeFades()
	for _, property in { "CanvasPosition", "AbsoluteCanvasSize", "AbsoluteWindowSize" } do
		options:GetPropertyChangedSignal(property):Connect(placeFades)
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

	local function saved(): { [string]: any }
		return StateController.get({ "Vehicles", "Owned", car }) or {}
	end

	local function ownsItem(row: any): boolean
		local entry = Looks.TuneSlots[tab]
		local list = StateController.get({ "Cosmetics", entry.Owned }) or {}
		return row.GemPrice == 0 or list[row.Id] == true
	end

	-- The stage rebuilds its car only when the look it shows changes, so gems and other updates do not restart the turn.
	local function showLook()
		local current = table.clone(saved())
		if preview then
			current[tab] = preview
		end
		local key = table.concat({ current.Paint or "", current.Finish or "", current.Rims or "", current.Underglow or "", current.Horn or "", current.Trail or "" }, "|")
		if key ~= shownKey then
			shownKey = key
			stage:setLook(current :: any)
		end
	end

	local function pressable(hit: GuiButton, scale: UIScale, onPick: () -> ())
		Focus.attach(hit, "Medium")
		for _, connection in Motion.pressable(hit, scale) do
			table.insert(connections, connection)
		end
		table.insert(connections, hit.Activated:Connect(onPick))
	end

	local function swatch(parent: Instance, order: number, row: any, chosen: boolean, run: number)
		local cellHeight = swatchSize + Theme.Size.Caption + Theme.Space.XS
		local holder = Make.frame({ Name = row.Name, Size = UDim2.fromOffset(swatchSize, cellHeight), LayoutOrder = order }, parent)
		local face = Make.frame({ Name = "Face", Size = UDim2.fromOffset(swatchSize, swatchSize), BackgroundTransparency = 0, BackgroundColor3 = Color3.fromHex(row.Color) }, holder)
		Make.corner(face, "Medium")
		Make.stroke(face, if chosen then "Heavy" else "Thin", LINE)
		local scale = Make.scale(face)
		if chosen then
			local badge = Make.fill(FILL, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(COMPONENT.GlyphSize.Medium, COMPONENT.GlyphSize.Medium), ZIndex = 2 }, face)
			Make.corner(badge, "Pill")
			Make.stroke(badge, "Thin", LINE)
			local check = Glyph.new("check", COMPONENT.GlyphSize.Small, Theme.text("Ink", FILL))
			check.AnchorPoint = Vector2.new(0.5, 0.5)
			check.Position = UDim2.fromScale(0.5, 0.5)
			check.ZIndex = 3
			check.Parent = badge
		end
		Make.label(row.Name, { Size = "Caption", Font = if chosen then "Heading" else "Body", Text = if chosen then "Ink" else SOFT, On = FILL }, {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(0.5, 1),
			AutomaticSize = Enum.AutomaticSize.None,
			Size = UDim2.new(1, run, 0, Theme.Size.Caption),
			TextXAlignment = Enum.TextXAlignment.Center,
			TextTruncate = Enum.TextTruncate.AtEnd,
		}, holder)
		-- The press area reaches the touch minimum across the gap, wider than the swatch it covers.
		local hit = Make.hit({
			Name = "Hit",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(math.max(swatchSize, TOUCH), math.max(cellHeight, TOUCH)),
			ZIndex = 4,
		}, holder)
		pressable(hit, scale, function()
			UiSound.play("click")
			if not chosen then
				request("TuneCar", car, PAINT, row.Name)
			end
		end)
		if chosen then
			firstFocus = hit
		end
	end

	local function renderPaint(paint: string?)
		-- A name may run past its swatch by half the gap on each side: the gap is never under the longest name's run, and the grid keeps half a gap at its edges so the outer names stay inside the list's clip (phone captures 1 and 2, round 2).
		local run = math.max(Theme.Space.XL, TOUCH - swatchSize, paintNameWidth() - swatchSize + Theme.Space.S)
		local usable = innerWidth - run
		local columnsCount = math.max(1, math.floor((usable + run) / (swatchSize + run)))
		local gapX = if columnsCount > 1 then math.floor((usable - columnsCount * swatchSize) / (columnsCount - 1)) else 0
		local count = #Cosmetics.PaintColors
		local lines = math.ceil(count / columnsCount)
		local cellHeight = swatchSize + Theme.Size.Caption + Theme.Space.XS
		local grid = instanceOwned(Make.frame({ Name = "Colors", Size = UDim2.new(0, innerWidth, 0, lines * cellHeight + (lines - 1) * Theme.Space.M), LayoutOrder = 1 }, options))
		Make.new("UIGridLayout", {
			CellSize = UDim2.fromOffset(swatchSize, cellHeight),
			CellPadding = UDim2.fromOffset(gapX, Theme.Space.M),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}, grid)
		Make.padding(grid, run / 2, 0, run / 2, 0)
		for index, row in Cosmetics.PaintColors do
			swatch(grid, index, row, row.Name == paint, run)
		end
	end

	local function paintColor(): Color3
		local hex = VehicleTune.paintHex(saved().Paint) or VehicleTune.paintHex(Looks.Cars[car] and Looks.Cars[car].Paint)
		return if hex then Color3.fromHex(hex) else Color3.fromHex(Looks.Colors.Rim)
	end

	local function tint(frame: GuiObject, colors: { Color3 }, rotation: number?)
		local points = {}
		for index, color in colors do
			table.insert(points, ColorSequenceKeypoint.new((index - 1) / math.max(1, #colors - 1), color))
		end
		if #colors == 1 then
			table.insert(points, ColorSequenceKeypoint.new(1, colors[1]))
		end
		frame.BackgroundColor3 = Theme.color(FILL)
		Make.new("UIGradient", { Color = ColorSequence.new(points), Rotation = rotation or 0 }, frame)
	end

	local function rainbowColors(): { Color3 }
		local colors = {}
		for step = 0, RAINBOW_STEPS do
			table.insert(colors, Color3.fromHSV(step / RAINBOW_STEPS, GLOW.RainbowSaturation, 1))
		end
		return colors
	end

	local function disc(parent: GuiObject, diameter: number, color: Color3, z: number): Frame
		local made = Make.frame({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(diameter, diameter),
			BackgroundTransparency = 0,
			BackgroundColor3 = color,
			ZIndex = z,
		}, parent)
		Make.corner(made, "Pill")
		return made
	end

	local function rimIcon(frame: Frame, id: string, size: number)
		local style = Looks.RimStyles[id] or Looks.RimStyles.stock
		local icon = COMPONENT.TuneRimIcon
		local tire = math.floor(size * icon.TireShare + 0.5)
		local reach = math.floor(size * icon.FaceShare + 0.5)
		disc(frame, tire, Color3.fromHex(Looks.Colors.Tire), 2)
		local faceColor = if style.FacePaint then paintColor() elseif style.Face then Color3.fromHex(style.Face) else Color3.fromHex(Looks.Colors.Rim)
		local face = disc(frame, reach, faceColor, 3)
		if style.HubRing then
			Make.new("UIStroke", { Color = Color3.fromHex(style.HubRing), Thickness = icon.RingStroke }, face)
		end
		local spokeColor = Color3.fromHex(style.Color or Looks.Colors.Rim)
		local width = math.max(icon.SpokeMin, math.floor(tire * (style.Width or 0) + 0.5))
		local count = style.Spokes or style.Bars or 0
		for index = 0, count - 1 do
			local turn = if style.Spokes then 360 * index / count + (style.TiltDegrees or 0) else 180 * index / count
			local arm = Make.frame({
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(width, reach),
				Rotation = turn,
				BackgroundTransparency = if style.Spokes then 1 else 0,
				BackgroundColor3 = spokeColor,
				ZIndex = 4,
			}, frame)
			if style.Spokes then
				Make.frame({ Size = UDim2.fromScale(1, 0.5), BackgroundTransparency = 0, BackgroundColor3 = spokeColor, ZIndex = 4 }, arm)
			end
		end
		disc(frame, math.floor(size * icon.HubShare + 0.5), Color3.fromHex(style.HubColor or Looks.Colors.Hub), 5)
	end

	local function finishIcon(frame: Frame, id: string)
		local spec = COMPONENT.TuneFinishWell[id] or {}
		local paint = paintColor()
		if spec.Chrome then
			local rim, hub = Color3.fromHex(Looks.Colors.Rim), Color3.fromHex(Looks.Colors.Hub)
			tint(frame, { rim, hub, rim }, 45)
		elseif spec.Hue then
			local h, s, v = paint:ToHSV()
			tint(frame, { paint:Lerp(Theme.color(FILL), spec.Light or 0), Color3.fromHSV((h + spec.Hue) % 1, s, v) }, 45)
		else
			tint(frame, { paint:Lerp(Theme.color(FILL), spec.Light or 0), paint:Lerp(Theme.color("Shade"), spec.Dark or 0) }, 45)
		end
		if spec.Glow then
			Make.new("UIStroke", { Color = paint:Lerp(Theme.color(FILL), spec.Glow), Thickness = Theme.Stroke.Heavy }, frame)
		else
			Make.stroke(frame, "Thin", LINE)
		end
	end

	local function well(parent: Instance, row: any, size: number): Frame
		local frame = Make.fill(WELL, { Name = "Well", Size = UDim2.fromOffset(size, size), LayoutOrder = 1 }, parent)
		Make.corner(frame, "Small")
		local glow = if tab == UNDERGLOW then GLOW.Colors[row.Id] else nil
		if glow then
			frame.BackgroundColor3 = Color3.fromHex(glow)
			Make.stroke(frame, "Thin", LINE)
			return frame
		end
		if (tab == UNDERGLOW and row.Id == GLOW.Rainbow) or (tab == TRAIL and (Looks.Trails[row.Id] or {}).Rainbow) then
			tint(frame, rainbowColors())
			Make.stroke(frame, "Thin", LINE)
			return frame
		end
		if tab == TRAIL then
			local style = Looks.Trails[row.Id] or {}
			local colors = {}
			for _, hex in style.Colors or VISUAL.FlameColors do
				table.insert(colors, Color3.fromHex(hex))
			end
			tint(frame, colors, 90)
			Make.stroke(frame, "Thin", LINE)
			return frame
		end
		if tab == FINISH then
			finishIcon(frame, row.Id)
			return frame
		end
		if tab == RIMS then
			rimIcon(frame, row.Id, size)
			return frame
		end
		local named = COMPONENT.TuneItemGlyphs[tab]
		local glyph = Glyph.new((named and named[row.Id]) or GLYPHS[tab], COMPONENT.GlyphSize.Medium, Theme.text("Ink", WELL))
		glyph.AnchorPoint = Vector2.new(0.5, 0.5)
		glyph.Position = UDim2.fromScale(0.5, 0.5)
		glyph.Parent = frame
		return frame
	end

	-- A row only says what the item is and where it stands; buying and using happen under the car.
	local function itemRow(order: number, row: any, current: string?)
		local inUse = row.Id == current
		local looked = row.Id == (preview or current)
		local fill = if looked then COMPONENT.DealerSelected else FILL
		local frame = instanceOwned(Make.fill(fill, { Name = row.Id, Size = UDim2.new(0, innerWidth, 0, rowHeight), LayoutOrder = order }, options))
		Make.corner(frame, "Medium")
		Make.stroke(frame, if looked then "Heavy" else "Thin", LINE)
		local scale = Make.scale(frame)
		local content = Make.frame({ Name = "Content", Size = UDim2.fromScale(1, 1) }, frame)
		Make.padding(content, Theme.Space.M)
		Make.list(content, "H", Theme.Space.M, { VerticalAlignment = Enum.VerticalAlignment.Center })
		well(content, row, wellSize)
		local name = Make.label(row.Name, { Size = "Label", Font = "Heading", Text = "Ink", On = fill }, { LayoutOrder = 2, TextXAlignment = Enum.TextXAlignment.Left }, content)
		Make.flex(name)
		if inUse then
			keep(Chip.new({ Text = T.InUse, Glyph = "check", Fill = MARK, Size = "Medium", Parent = content, LayoutOrder = 3, Name = "InUse" }))
		elseif ownsItem(row) then
			Make.label(if row.GemPrice == 0 then T.Free else T.Owned, { Size = "Body", Font = "Body", Text = MUTED, On = fill }, { LayoutOrder = 3, Name = "State" }, content)
		else
			keep(PriceTag.new({ Currency = "Gems", Amount = row.GemPrice, Plain = true, Parent = content, LayoutOrder = 3 }))
		end
		local hit = Make.hit({ Name = "Hit", Size = UDim2.fromScale(1, 1), ZIndex = 4 }, frame)
		pressable(hit, scale, function()
			UiSound.play("click")
			if tab == HORN then
				Sfx.play(hornKey(row.Id), nil, "Ui")
			end
			if preview ~= row.Id then
				preview = row.Id
				render()
			end
		end)
		if looked then
			firstFocus = hit
		end
	end

	local function renderItems(current: string?)
		for order, row in rows(tab) do
			itemRow(order, row, current)
		end
	end

	local function renderDetail(current: string?, gems: number)
		-- A phone has no height for the car's name under the button; the stage above already shows the car.
		if not sheet then
			instanceOwned(Make.label(Copy.named(T.Car, { car = carName }), { Size = "Body", Font = "Body", Text = SOFT, On = FILL }, { Name = "Car", LayoutOrder = 1 }, detail))
		end
		local shown = if tab == PAINT then nil else rowOf(tab, preview or current)
		local title = if tab == PAINT then current else (shown and shown.Name)
		if not title then
			return
		end
		-- One step above the list's figures, so the shown item is what the eye lands on (Tune critic, round 2).
		instanceOwned(Make.label(title, { Size = "Headline", Font = "Heading", Text = "Ink", On = FILL }, { Name = "Item", LayoutOrder = 2 }, detail))
		local line = instanceOwned(Make.frame({ Name = "Action", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 3 }, detail))
		Make.list(line, "H", Theme.Space.S, { VerticalAlignment = Enum.VerticalAlignment.Center })
		Make.padding(line, 0, Theme.Space.S, 0, 0)
		if shown and tab == HORN then
			keep(Button.new({
				Text = T.Play,
				Glyph = "play",
				Variant = "ghost",
				Parent = line,
				LayoutOrder = 1,
				Name = "Play",
				OnActivated = function()
					Sfx.play(hornKey(shown.Id), nil, "Ui")
				end,
			}))
		end
		if tab == PAINT or (shown and shown.Id == current) then
			keep(Chip.new({ Text = T.InUse, Glyph = "check", Fill = MARK, Size = "Action", Parent = line, LayoutOrder = 2, Name = "InUse" }))
			return
		end
		local row = shown :: any
		if ownsItem(row) then
			local use = keep(Button.new({
				Text = T.Use,
				Glyph = "check",
				Variant = "primary",
				Parent = line,
				LayoutOrder = 2,
				Name = "Use",
				OnActivated = function()
					if request("TuneCar", car, tab, row.Id) then
						preview = nil
					end
				end,
			}))
			firstFocus = use.Instance
			return
		end
		local tag = keep(PriceTag.new({ Currency = "Gems", Amount = row.GemPrice, Balance = gems, ShortOnly = true, Parent = detail, LayoutOrder = 4 }))
		local buy = keep(Button.new({
			Text = PriceTag.format("Gems", row.GemPrice),
			Glyph = PriceTag.glyph("Gems"),
			Variant = "gems",
			Width = COMPONENT.RowPriceButtonWidth,
			Disabled = tag:isShort(),
			Parent = line,
			LayoutOrder = 2,
			Name = "Buy",
			OnActivated = function()
				if request("BuyCosmetic", car, tab, row.Id) then
					preview = nil
				end
			end,
			OnRefused = function()
				tag:refuse()
			end,
		}))
		firstFocus = buy.Instance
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
		firstFocus = nil
		if tab ~= shownTab then
			shownTab = tab
			options.CanvasPosition = Vector2.zero
		end
		local gems: number = StateController.get("Gems") or 0
		keep(PriceTag.new({ Currency = "Gems", Amount = gems, Plain = true, Parent = panel.Slot }))
		local nitro = carRow ~= nil and (carRow.NitroSeconds or 0) > 0
		-- A phone keeps only the no-nitro note: its column has no height for a hint as well.
		note.Text = if tab == TRAIL and not nitro then Copy.named(T.NoNitro, { car = carName }) elseif sheet then "" else T.Hints[tab] or ""
		note.Visible = note.Text ~= ""
		local current: string? = saved()[tab]
		if tab == PAINT then
			current = current or (Looks.Cars[car] and Looks.Cars[car].Paint)
			renderPaint(current)
		else
			renderItems(current)
		end
		renderDetail(current, gems)
		showLook()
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
	for _, path in { { "Vehicles" }, { "Cosmetics" }, { "Gems" } } do
		table.insert(unsubscribe, StateController.observe(path, later))
	end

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
			stage:Destroy()
		end,
	}
end

return {
	Name = "Tune",
	build = build,
}

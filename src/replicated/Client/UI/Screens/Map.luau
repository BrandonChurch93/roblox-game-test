--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Districts = require(Shared.Config.Districts) :: any
local Text = require(Shared.Config.Text) :: any
local World = require(Shared.Config.World) :: any
local UI = script.Parent.Parent
local Glyph = require(UI.Glyph)
local Layers = require(UI.Layers)
local Make = require(UI.Make)
local ShopView = require(UI.ShopView)
local Theme = require(UI.Theme)
local UiSound = require(UI.UiSound)
local Button = require(UI.Components.Button)
local Panel = require(UI.Components.Panel)
local Tooltip = require(UI.Components.Tooltip)
local Controllers = UI.Parent.Controllers

local T = Text.Map
local MAP = Theme.Map
local KINDS = MAP.Kinds
local RACE = (require(Shared.Config.Theme) :: any).Race
local HUD = Theme.Hud
local BOUNDS = World.Bounds
local SPAN = Vector2.new(BOUNDS.MaxX - BOUNDS.MinX, BOUNDS.MaxZ - BOUNDS.MinZ)
local WIDTH: number = MAP.CanvasWidth
local HEIGHT = WIDTH * SPAN.Y / SPAN.X
local PER_STUD = WIDTH / SPAN.X
local MIDDLE = Vector2.new(0.5, 0.5)
local CHIP = "Paper"
local FAST_TRAVEL = "fast_travel"

-- Chips sit under the dots: a pin dropped beside a district's name hid under its chip.
local Z = { Land = 1, Roads = 2, Tap = 3, Rings = 4, Chips = 5, Places = 6, Marks = 8, You = 9, Legend = 10 }

local function hint(): string
	return if UserInputService:GetLastInputType() == Enum.UserInputType.Touch then T.Hint else T.HintClick
end

local function toCanvas(x: number, z: number): Vector2
	return Vector2.new((x - BOUNDS.MinX) * PER_STUD, (z - BOUNDS.MinZ) * PER_STUD)
end

-- Scale, not offset: an offset is a whole pixel, which drew a 90 stud ring 2 percent small.
local function at(point: Vector2): UDim2
	return UDim2.fromScale(point.X / WIDTH, point.Y / HEIGHT)
end

local function span(pixels: number): UDim2
	return UDim2.fromScale(pixels / WIDTH, pixels / HEIGHT)
end

local function toWorld(point: Vector2): Vector2
	return Vector2.new(BOUNDS.MinX + point.X / PER_STUD, BOUNDS.MinZ + point.Y / PER_STUD)
end

local function disc(fill: string, glyph: string?, size: number, glyphSize: number, props: Make.Props, parent: Instance): Frame
	local frame = Make.fill(fill, props, parent)
	frame.AnchorPoint = MIDDLE
	frame.Size = UDim2.fromOffset(size, size)
	Make.corner(frame, "Full")
	Make.stroke(frame, "Thin", "Ink")
	if glyph then
		local mark = Glyph.new(glyph, glyphSize, Theme.textOn(fill))
		mark.AnchorPoint = MIDDLE
		mark.Position = UDim2.fromScale(0.5, 0.5)
		mark.Parent = frame
	end
	return frame
end

local function drawLand(canvas: Frame)
	for _, entry in World.Land do
		local look = MAP.Land[entry.Material] or MAP.Land.Grass
		local center: Vector2, size: Vector2, round: UDim
		if entry.Rect then
			local r = entry.Rect
			center = toCanvas((r[1] + r[3]) / 2, (r[2] + r[4]) / 2)
			size = Vector2.new(r[3] - r[1], r[4] - r[2]) * PER_STUD
			local corner: number = entry.CornerRadius or 0
			round = UDim.new(0, corner * PER_STUD)
		elseif entry.Circle then
			local c = entry.Circle
			center = toCanvas(c[1], c[2])
			size = Vector2.new(2, 2) * c[3] * PER_STUD
			round = UDim.new(0.5, 0)
		else
			continue
		end
		local under = Make.fill(MAP.LandUnder, {
			Name = entry.Id,
			AnchorPoint = MIDDLE,
			Position = at(center),
			Size = UDim2.fromScale(size.X / WIDTH, size.Y / HEIGHT),
			ZIndex = Z.Land,
		}, canvas)
		Make.corner(under, round)
		Make.stroke(under, "Thin", MAP.LandStroke, MAP.LandStrokeTransparency)
		local tint = Make.fill(look.Fill, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = look.Transparency, ZIndex = Z.Land }, under)
		Make.corner(tint, round)
	end
end

local function drawRoads(canvas: Frame)
	local kinds: { [string]: boolean } = {}
	for _, kind in MAP.RoadKinds do
		kinds[kind] = true
	end
	-- One group, so two roads that cross do not darken where they overlap.
	local group: CanvasGroup = Make.new("CanvasGroup", {
		Name = "Roads",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		GroupTransparency = MAP.RoadTransparency,
		ZIndex = Z.Roads,
	}, canvas)
	local weight: number = MAP.RoadPixels
	for _, road in World.Roads do
		if road.Kind == "ring" then
			local center = toCanvas(road.Center[1], road.Center[2])
			local ring = Make.frame({
				Name = road.Id,
				AnchorPoint = MIDDLE,
				Position = at(center),
				Size = span(2 * road.Radius * PER_STUD),
			}, group)
			Make.corner(ring, "Full")
			Make.stroke(ring, weight, MAP.Road)
		elseif road.Points and kinds[road.Kind] then
			for index = 1, #road.Points - 1 do
				local a = toCanvas(road.Points[index][1], road.Points[index][2])
				local b = toCanvas(road.Points[index + 1][1], road.Points[index + 1][2])
				local run = b - a
				local piece = Make.fill(MAP.Road, {
					Name = road.Id,
					AnchorPoint = MIDDLE,
					Position = at((a + b) / 2),
					Size = UDim2.fromOffset(run.Magnitude + weight, weight),
					Rotation = math.deg(math.atan2(run.Y, run.X)),
				}, group)
				Make.corner(piece, "Full")
			end
		end
	end
end

local function zoneCenter(zone: any): Vector2
	local fixed = MAP.ZoneLabelAt[zone.Id]
	if fixed then
		return Vector2.new(fixed[1], fixed[2])
	end
	if zone.Rect then
		local r = zone.Rect
		return Vector2.new((r[1] + r[3]) / 2, (r[2] + r[4]) / 2)
	end
	return Vector2.new(zone.Circle[1], zone.Circle[2])
end

local function chipLine(text: string, size: string, font: Theme.FontRole, color: string, parent: Instance, order: number): TextLabel
	return Make.label(text, { Size = size, Font = font, Text = color, On = CHIP }, { LayoutOrder = order }, parent)
end

type Box = { Min: Vector2, Max: Vector2 }
type Chip = { Frame: Frame, Point: Vector2, Below: boolean, Spare: GuiObject? }

local function box(center: Vector2, size: Vector2): Box
	return { Min = center - size / 2, Max = center + size / 2 }
end

type Placed = { At: Vector2, Size: number }

-- A pin that would cover another steps just far enough away along the line between them: a Race flag hid a Station at Harbor Docks (UI, loop pass 3).
local function apart(point: Vector2, size: number, placed: { Placed }): Vector2
	for _ = 1, MAP.PinSpreadTries do
		local moved = false
		for _, other in placed do
			local need = (size + other.Size) / 2 + MAP.PinGap
			local offset = point - other.At
			local distance = offset.Magnitude
			if distance < need then
				local direction = if distance > 1e-3 then offset / distance else Vector2.xAxis
				point = other.At + direction * need
				moved = true
			end
		end
		if not moved then
			break
		end
	end
	return point
end

local function overlap(a: Box, b: Box): number
	local w = math.min(a.Max.X, b.Max.X) - math.max(a.Min.X, b.Min.X)
	local h = math.min(a.Max.Y, b.Max.Y) - math.max(a.Min.Y, b.Min.Y)
	return if w > 0 and h > 0 then w * h else 0
end

-- Each chip takes the nearest spot around its point that covers no dot, legend or earlier chip: a fixed offset put names under the Downtown counters.
local function placeChips(chips: { Chip }, blocked: { Box }, perUnit: number): { string }
	local covering: { string } = {}
	local taken = table.clone(blocked)
	local gap = Vector2.new(MAP.ChipGap, MAP.ChipGap) * 2
	local reach = MAP.Dot / 2 + MAP.ChipGap
	for _, chip in chips do
		local size = chip.Frame.AbsoluteSize / perUnit
		local half = size / 2
		local up, down = Vector2.new(0, -(reach + half.Y)), Vector2.new(0, reach + half.Y)
		local right, left = Vector2.new(reach + half.X, 0), Vector2.new(-(reach + half.X), 0)
		local sides = { up, down, right, left, up + Vector2.new(half.X, 0), up - Vector2.new(half.X, 0), down + Vector2.new(half.X, 0), down - Vector2.new(half.X, 0) }
		if chip.Below then
			sides[1], sides[2] = down, up
		end
		local best, bestCost = chip.Point + sides[1], math.huge
		for try = 0, MAP.ChipTries do
			for _, side in sides do
				local spot = chip.Point + side + side.Unit * try * MAP.ChipStep
				spot = Vector2.new(
					math.clamp(spot.X, half.X + MAP.ChipGap, WIDTH - half.X - MAP.ChipGap),
					math.clamp(spot.Y, half.Y + MAP.ChipGap, HEIGHT - half.Y - MAP.ChipGap)
				)
				local candidate = box(spot, size)
				local cost = 0
				for _, other in taken do
					cost += overlap(candidate, other)
				end
				if cost < bestCost then
					best, bestCost = spot, cost
				end
				if cost == 0 then
					break
				end
			end
			if bestCost == 0 then
				break
			end
		end
		chip.Frame.Position = at(best)
		table.insert(taken, box(best, size + gap))
		if bestCost > 0 then
			table.insert(covering, chip.Frame.Name)
		end
	end
	return covering
end

-- A district's chip says what it is called and, while it is shut, what opens it; a zone without a habitat shows its name only.
local function drawZones(canvas: Frame, isOpen: (string) -> boolean): { Chip }
	local chips: { Chip } = {}
	for _, zone in World.Zones do
		local district = Districts.ById[zone.Id]
		local center = zoneCenter(zone)
		local point = toCanvas(center.X, center.Y)
		local chip = Make.fill(CHIP, {
			Name = "Zone_" .. zone.Id,
			AnchorPoint = MIDDLE,
			Position = at(point),
			AutomaticSize = Enum.AutomaticSize.XY,
			BackgroundTransparency = MAP.ChipTransparency,
			ZIndex = Z.Chips,
		}, canvas)
		local entry: Chip = { Frame = chip, Point = point, Below = MAP.ZoneLabelBelow[zone.Id] == true }
		table.insert(chips, entry)
		Make.corner(chip, "Small")
		Make.stroke(chip, "Thin", "Ink")
		Make.padding(chip, Theme.Space.S, Theme.Space.XS)
		Make.list(chip, "V", 0, { HorizontalAlignment = Enum.HorizontalAlignment.Center })
		if not district then
			chipLine(zone.Name, "Caption", "Heading", "InkSoft", chip, 1)
			continue
		end
		chipLine(zone.Name, "Body", "Heading", "Ink", chip, 1)
		if not isOpen(zone.Id) then
			local row = Make.frame({ LayoutOrder = 2, AutomaticSize = Enum.AutomaticSize.XY }, chip)
			Make.list(row, "H", Theme.Space.XS)
			local lock = Glyph.new("lock", Theme.Component.GlyphSize.Small, Theme.text("TextBad", CHIP))
			lock.LayoutOrder = 1
			lock.Parent = row
			local need = if district.MinRank > 0
				then Copy.named(Text.Gate.NeedRank, { speed = Copy.fillNumber(district.MinCarSpeed), rank = Copy.fillNumber(district.MinRank) })
				else Copy.named(Text.Gate.Need, { speed = Copy.fillNumber(district.MinCarSpeed) })
			Make.label(need, { Size = "Caption", Font = "Heading", Text = "TextBad", On = CHIP }, { LayoutOrder = 2 }, row)
		end
		if district.RecommendedSprintLevel > 0 then
			local line = chipLine(Copy.named(T.Recommended, { level = Copy.fillNumber(district.RecommendedSprintLevel) }), "Caption", "Body", "TextMuted", chip, 3)
			-- A shut district keeps what opens it and lets the Sprint line go when the map is drawn small: three lines a chip buried the pins on a tablet (loop pass 3).
			if not isOpen(zone.Id) then
				entry.Spare = line
			end
		end
	end
	return chips
end

local function drawLegend(canvas: Frame, sheet: boolean): Box
	local cell: { number } = MAP.LegendCell
	local legend: { string } = if sheet then MAP.LegendSheet else MAP.Legend
	local columns: number = if sheet then MAP.LegendColumnsSheet else MAP.LegendColumns
	local rows = math.ceil(#legend / columns)
	local size = Vector2.new(columns * cell[1] + 2 * Theme.Space.S, rows * cell[2] + 2 * Theme.Space.S)
	local card = Make.fill(CHIP, {
		Name = "Legend",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(MAP.LegendCenterShare, 0, 1, -Theme.Space.M),
		Size = UDim2.fromOffset(size.X, size.Y),
		BackgroundTransparency = MAP.ChipTransparency,
		ZIndex = Z.Legend,
	}, canvas)
	Make.corner(card, "Small")
	Make.stroke(card, "Thin", "Ink")
	Make.padding(card, Theme.Space.S)
	Make.new("UIGridLayout", {
		CellSize = UDim2.fromOffset(cell[1], cell[2]),
		CellPadding = UDim2.fromOffset(0, 0),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, card)
	for order, kind in legend do
		local look = KINDS[kind]
		local item = Make.frame({ Name = kind, LayoutOrder = order, ZIndex = Z.Legend }, card)
		Make.list(item, "H", Theme.Space.S)
		local mark = disc(look.Fill, if kind == "You" then "heading" else look.Glyph, MAP.LegendGlyphDot, MAP.LegendGlyph, { LayoutOrder = 1, ZIndex = Z.Legend }, item)
		mark.AnchorPoint = Vector2.zero
		Make.label(T.Legend[kind], { Size = "Caption", Font = "Heading", Text = "Ink", On = CHIP }, { LayoutOrder = 2, ZIndex = Z.Legend }, item)
	end
	return box(Vector2.new(WIDTH * MAP.LegendCenterShare, HEIGHT - Theme.Space.M - size.Y / 2), size + Vector2.new(MAP.ChipGap, MAP.ChipGap) * 2)
end

local function build(context: { close: () -> (), args: any })
	local MinimapController = require(Controllers.MinimapController) :: any
	local VehicleController = require(Controllers.VehicleController) :: any
	local HudController = require(Controllers.HudController) :: any
	local StateController = require(Controllers.StateController) :: any
	local panel = Panel.new({
		Title = T.Title,
		Glyph = "pin",
		Name = "Map",
		Width = MAP.PanelWidth,
		Height = Theme.Layout.PanelMaxHeight,
		Footer = true,
		Fades = false,
		OnClose = context.close,
	})
	local connections: { RBXScriptConnection } = {}
	local untips: { () -> () } = {}
	local alive = true

	local holder = Make.frame({ Name = "Holder", Size = UDim2.new(1, 0, 0, HEIGHT) }, panel.Body)
	local frame = Make.frame({
		Name = "Fit",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromOffset(WIDTH, HEIGHT),
	}, holder)
	local canvas = Make.fill(MAP.Sea, {
		Name = "Canvas",
		Size = UDim2.fromOffset(WIDTH, HEIGHT),
		BackgroundTransparency = MAP.SeaTransparency,
		ClipsDescendants = true,
	}, frame)
	Make.corner(canvas, "Medium")
	Make.stroke(canvas, "Thin", "InkSoft")
	local fit = Make.scale(canvas)
	local centered = false
	-- Counters and taxi stands step back when the map is drawn small: on a tablet they crowded Downtown into a cluster too small to tell apart (loop pass 3).
	local smallDots: { GuiObject } = {}
	-- Measured on screen, not by the fit: a tablet fits the map at the desktop's scale under a smaller screen scale.
	local function placeSmall()
		local crowded = canvas.AbsoluteSize.X / WIDTH < MAP.SmallKindsFromScale
		for _, dot in smallDots do
			dot.Visible = not crowded
		end
		local legend = canvas:FindFirstChild("Legend")
		if legend then
			for kind in MAP.SheetHideKinds do
				local item = legend:FindFirstChild(kind)
				if item and item:IsA("GuiObject") then
					item.Visible = not crowded
				end
			end
			-- Six kinds in three columns: four over two left the key lopsided (loop pass 3).
			local cell: { number } = MAP.LegendCell
			local columns: number = if crowded then MAP.LegendColumnsSheet else MAP.LegendColumns
			local rows = math.ceil((if crowded then #MAP.LegendSheet else #MAP.Legend) / columns)
			if legend:IsA("GuiObject") then
				legend.Size = UDim2.fromOffset(columns * cell[1] + 2 * Theme.Space.S, rows * cell[2] + 2 * Theme.Space.S)
			end
		end
	end
	table.insert(connections, canvas:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeSmall))
	local function resize()
		local window = panel.Body.AbsoluteWindowSize / Layers.scale()
		if window.X <= 0 then
			return
		end
		local room = Vector2.new(window.X - 2 * Theme.Space.XL, window.Y - Theme.Space.L - Theme.Space.XL)
		local scale = math.min(room.X / WIDTH, room.Y / HEIGHT)
		-- On a short phone screen the height fit left the map a third of the panel with labels at 4 to 6 pt (loop pass 1, Map 4):
		-- below this scale it fills the width instead and the body scrolls.
		local scrolls = scale < MAP.FitWidthBelowScale
		if scrolls then
			scale = room.X / WIDTH
		end
		fit.Scale = scale
		frame.Size = UDim2.fromOffset(WIDTH * scale, HEIGHT * scale)
		-- A scrolling frame sizes its children by its window, padding included, so a full width holder ran past the right edge.
		holder.Size = UDim2.fromOffset(room.X, HEIGHT * scale)
		-- A scrolling map opens on the player, so "You" is in view.
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if scrolls and not centered and root and root:IsA("BasePart") then
			centered = true
			local point = toCanvas(root.Position.X, root.Position.Z)
			panel.Body.CanvasPosition = Vector2.new(0, math.max(0, point.Y * scale - window.Y / 2) * Layers.scale())
		end
	end
	table.insert(connections, panel.Body:GetPropertyChangedSignal("AbsoluteWindowSize"):Connect(resize))
	task.defer(resize)

	drawLand(canvas)
	drawRoads(canvas)

	local info = Make.label(hint(), { Size = "Body", Font = "Body", Text = "InkSoft", On = CHIP }, {
		Name = "Info",
		LayoutOrder = 1,
		AutomaticSize = Enum.AutomaticSize.None,
		Size = UDim2.new(1, -(MAP.ClearWidth + Theme.Space.M), 1, 0),
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, panel.Footer)
	local function say(text: string)
		info.Text = text
	end

	local clear = Button.new({
		Text = T.ClearPin,
		Variant = "ghost",
		Size = "Small",
		Glyph = "close",
		Width = MAP.ClearWidth,
		LayoutOrder = 2,
		Name = "ClearPin",
		Parent = panel.Footer,
		OnActivated = function()
			MinimapController.setPin(nil)
			say(hint())
		end,
	})

	local tap = Make.hit({ Name = "Tap", Size = UDim2.fromScale(1, 1), ZIndex = Z.Tap, Selectable = false }, canvas)
	table.insert(connections, tap.Activated:Connect(function(input: InputObject)
		-- An input's position and AbsolutePosition are both measured below the top bar (measured): no inset to add.
		local share = (Vector2.new(input.Position.X, input.Position.Y) - canvas.AbsolutePosition) / canvas.AbsoluteSize
		if share.X < 0 or share.X > 1 or share.Y < 0 or share.Y > 1 then
			return
		end
		UiSound.play("click")
		MinimapController.setPin(toWorld(Vector2.new(share.X * WIDTH, share.Y * HEIGHT)))
		say(T.PinSet)
	end))

	-- On a phone sheet the map shows near half size, so places and the player's dot draw larger to read and to tap (loop pass 1, phone Map 5).
	local sheet = Layers.isSheet()
	local sheetBoost: number = if sheet then MAP.SheetDotScale else 1
	local placesLayer = Make.frame({ Name = "Places", Size = UDim2.fromScale(1, 1), ZIndex = Z.Places }, canvas)
	local blocked: { Box } = {}
	local placed: { Placed } = {}
	for _, item in MinimapController.places() do
		local kind = item.Kind
		-- Counters and taxi stands piled up Downtown at phone size, over the quest flags and the player's dot (loop pass 3, phone Map 5).
		if sheet and MAP.SheetHideKinds[kind] then
			continue
		end
		local fill, glyph = item.Fill, item.Glyph
		local name: string = item.Name
		if kind == "Habitat" and not MinimapController.isOpen(item.District) then
			fill, glyph = KINDS.HabitatLocked.Fill, KINDS.HabitatLocked.Glyph
		elseif kind == "Station" then
			if ShopView.hasPass(StateController, FAST_TRAVEL) then
				name = name .. " · " .. Text.ShopScreen.Travel
			elseif ShopView.offered(StateController, FAST_TRAVEL) then
				name = name .. " · " .. Text.ShopScreen.Context.FastTravel
			end
		elseif kind == "Race" then
			local record = StateController.get({ "Races", item.Id })
			local medal = if type(record) == "table" and type(record.Medal) == "string" and record.Medal ~= "" then record.Medal else nil
			if medal then
				fill, glyph = RACE.MedalFill[medal], RACE.MedalGlyph
				name = name .. " · " .. Copy.named(Text.Races.MapMedal, { medal = Text.Races.Medals[medal] })
			else
				name = name .. " · " .. Text.Races.MapNone
			end
		end
		local small = KINDS[kind].Small == true
		local dotSize = math.floor((if small then MAP.SmallGlyphDot else MAP.Dot) * sheetBoost)
		local glyphSize = math.floor((if small then MAP.SmallGlyph else MAP.Glyph) * sheetBoost)
		local point = toCanvas(item.At.X, item.At.Y)
		-- Counters and taxi stands hide on a small map, so they never push a full pin aside.
		if not small then
			point = apart(point, dotSize, placed)
			table.insert(placed, { At = point, Size = dotSize })
		end
		local width = dotSize + 2 * MAP.ChipGap
		table.insert(blocked, box(point, Vector2.new(width, width)))
		local dot = disc(fill, glyph, dotSize, glyphSize, {
			Name = kind .. "_" .. item.Id,
			Position = at(point),
			ZIndex = if small then Z.Places else Z.Places + 1,
		}, placesLayer)
		if small then
			table.insert(smallDots, dot)
		end
		local hit = Make.hit({ Name = "Hit", Size = UDim2.fromScale(1, 1), ZIndex = Z.Places, Selectable = false }, dot)
		table.insert(untips, Tooltip.attach(hit, name))
		table.insert(connections, hit.Activated:Connect(function()
			UiSound.play("click")
			say(name)
			if kind == "Station" then
				MinimapController.StationChosen:Fire(item.Id)
			end
		end))
	end
	local chips = drawZones(canvas, MinimapController.isOpen)
	for _, chip in chips do
		if chip.Spare then
			table.insert(smallDots, chip.Spare)
		end
	end
	table.insert(blocked, drawLegend(canvas, sheet))
	placeSmall()
	local laidOut = false
	local covering: { string } = {}
	local markBoxes: { Box } = {}
	-- A chip's size is known only once its automatic size has resolved, so the layout waits for it.
	local function layout()
		laidOut = false
		local perUnit = canvas.AbsoluteSize.X / WIDTH
		if perUnit <= 0 then
			return
		end
		for _, chip in chips do
			if chip.Frame.AbsoluteSize.X <= 0 then
				return
			end
		end
		local all = table.clone(blocked)
		table.move(markBoxes, 1, #markBoxes, #all + 1, all)
		covering = placeChips(chips, all, perUnit)
		laidOut = true
	end
	local queued = false
	local function queue()
		if queued then
			return
		end
		queued = true
		task.defer(function()
			queued = false
			if alive then
				layout()
			end
		end)
	end
	for _, chip in chips do
		table.insert(connections, chip.Frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(queue))
	end
	queue()

	local ringsLayer = Make.frame({ Name = "Rings", Size = UDim2.fromScale(1, 1), ZIndex = Z.Rings }, canvas)
	local marksLayer = Make.frame({ Name = "Marks", Size = UDim2.fromScale(1, 1), ZIndex = Z.Marks }, canvas)
	local ringFrames: { Frame } = {}
	local function drawMarks()
		ringsLayer:ClearAllChildren()
		marksLayer:ClearAllChildren()
		table.clear(ringFrames)
		table.clear(markBoxes)
		local function hold(point: Vector2, size: number)
			local width = size + 2 * MAP.ChipGap
			table.insert(markBoxes, box(point, Vector2.new(width, width)))
		end
		-- The car moves while it is driven, so a chip does not step aside for it.
		local function mark(kind: string, where: Vector2?, keepClear: boolean)
			if not where then
				return
			end
			local look = KINDS[kind]
			local point = toCanvas(where.X, where.Y)
			local size = if look.Glyph then MAP.Dot else MAP.SmallDot
			disc(look.Fill, look.Glyph, size, MAP.Glyph, { Name = kind, Position = at(point), ZIndex = Z.Marks }, marksLayer)
			if keepClear then
				hold(point, size)
			end
		end
		mark("Home", MinimapController.home(), true)
		mark("Car", MinimapController.car(), false)
		mark("Goal", HudController.marker(), true)
		mark("Pin", MinimapController.pin(), true)
		local ids = {}
		for id in MinimapController.markers() do
			table.insert(ids, id)
		end
		table.sort(ids)
		for _, id in ids do
			local marker = MinimapController.markers()[id]
			local point = toCanvas(marker.At.X, marker.At.Y)
			disc(marker.Fill, marker.Glyph, MAP.Dot, MAP.Glyph, { Name = "Marker_" .. id, Position = at(point), ZIndex = Z.Marks }, marksLayer)
			hold(point, MAP.Dot)
			if marker.RadiusStuds then
				local ring = Make.frame({
					Name = "Ring_" .. id,
					AnchorPoint = MIDDLE,
					Position = at(point),
					Size = span(math.max(2 * marker.RadiusStuds * PER_STUD, MAP.RingMinPx)),
					BackgroundColor3 = Theme.color(marker.Fill),
					BackgroundTransparency = MAP.RingFillTransparency,
					ZIndex = Z.Rings,
				}, ringsLayer)
				Make.corner(ring, "Full")
				Make.stroke(ring, MAP.RingStroke, marker.Fill)
				table.insert(ringFrames, ring)
			end
		end
		queue()
		local pinned = MinimapController.pin() ~= nil
		clear.Instance.Visible = pinned
		info.Size = UDim2.new(1, if pinned then -(MAP.ClearWidth + Theme.Space.M) else 0, 1, 0)
	end
	drawMarks()
	table.insert(connections, MinimapController.Changed:Connect(drawMarks) :: any)
	table.insert(connections, HudController.MarkerChanged:Connect(drawMarks) :: any)

	local youSize = math.floor(MAP.You * sheetBoost * MAP.SheetYouExtra)
	local you = disc(KINDS.You.Fill, nil, youSize, MAP.Glyph, { Name = "You", ZIndex = Z.You, Visible = false }, canvas)
	local heading: CanvasGroup = Make.new("CanvasGroup", {
		Name = "Heading",
		BackgroundTransparency = 1,
		AnchorPoint = MIDDLE,
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(youSize, youSize),
		ZIndex = Z.You,
	}, you)
	local arrow = Glyph.new("heading", MAP.Glyph + Theme.Space.XS, Theme.textOn(KINDS.You.Fill))
	arrow.AnchorPoint = MIDDLE
	arrow.Position = UDim2.fromScale(0.5, 0.5)
	arrow.Parent = heading
	local function follow()
		local character = Players.LocalPlayer.Character
		local body = character and character:FindFirstChild("HumanoidRootPart")
		if not (body and body:IsA("BasePart")) then
			you.Visible = false
			return
		end
		you.Position = at(toCanvas(body.Position.X, body.Position.Z))
		you.Visible = true
		local camera = workspace.CurrentCamera
		if camera then
			local look = camera.CFrame.LookVector
			heading.Rotation = math.deg(math.atan2(look.X, -look.Z))
		end
	end
	follow()
	task.spawn(function()
		local since = 0
		while alive do
			follow()
			since += HUD.MinimapRefreshSeconds
			if since >= HUD.ClockRefreshSeconds then
				since = 0
				if VehicleController.isDriving() or MinimapController.car() then
					drawMarks()
				end
			end
			task.wait(HUD.MinimapRefreshSeconds)
		end
	end)

	MinimapController.setScreenProbe(function(): { [string]: any }
		local rings = {}
		for _, ring in ringFrames do
			table.insert(rings, { Pixels = ring.AbsoluteSize.X / 2, Name = ring.Name })
		end
		local marks = {}
		for _, child in marksLayer:GetChildren() do
			table.insert(marks, child.Name)
		end
		return {
			PixelsPerStud = canvas.AbsoluteSize.X / SPAN.X,
			Rings = rings,
			Marks = marks,
			Scale = fit.Scale,
			Canvas = { canvas.AbsolutePosition.X, canvas.AbsolutePosition.Y, canvas.AbsoluteSize.X, canvas.AbsoluteSize.Y },
			Info = info.Text,
			ChipsPlaced = laidOut,
			ChipsCovering = covering,
		}
	end)

	return {
		Panel = panel,
		Destroy = function()
			alive = false
			MinimapController.setScreenProbe(nil)
			for _, connection in connections do
				connection:Disconnect()
			end
			for _, untip in untips do
				untip()
			end
			clear:Destroy()
		end,
	}
end

return {
	Name = "Map",
	build = build,
}

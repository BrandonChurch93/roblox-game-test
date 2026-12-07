--!strict
local UI = script.Parent.Parent
local Glyph = require(UI.Glyph)
local Layers = require(UI.Layers)
local Make = require(UI.Make)
local Theme = require(UI.Theme)
local IconButton = require(script.Parent.IconButton)
local Surface = require(script.Parent.Surface)
local Tabs = require(script.Parent.Tabs)

local Panel = {}
Panel.__index = Panel

export type Props = {
	Title: string,
	Glyph: string?,
	Tabs: { Tabs.Item }?,
	SelectedTab: string?,
	OnTab: ((id: string) -> ())?,
	Footer: boolean?,
	Width: number?,
	Height: number?,
	OnClose: (() -> ())?,
	Back: boolean?,
	Parent: Instance?,
	Name: string?,
}

local COMPONENT = Theme.Component
local LAYOUT = Theme.Layout
local FILL = "Paper"
local HEADER = "Sand"
local CLOSE_FILL = "Coral"
local BAR = "InkSoft"

local function size(width: number?, height: number?): (number, number)
	local design = Layers.designSize()
	if Layers.isSheet() then
		local room = design.X - 2 * COMPONENT.PanelSheetSideMargin
		return math.min(width or room, room), design.Y - 2 * COMPONENT.PanelSheetEdgeMargin
	end
	local maxWidth = math.min(width or LAYOUT.PanelMaxWidth, LAYOUT.PanelMaxWidth)
	local maxHeight = math.min(height or LAYOUT.PanelHeight, LAYOUT.PanelMaxHeight)
	return maxWidth, maxHeight
end

function Panel.new(props: Props)
	local width, height = size(props.Width, props.Height)
	local surface = Surface.new({ Width = width, Height = height, Name = props.Name or "Panel" })
	local card = surface.Card
	local edge = Theme.Stroke.Regular
	local side = Theme.Space.XL
	local compact = Layers.isSheet()
	local headerHeight: number = if compact then COMPONENT.PanelSheetHeaderHeight else COMPONENT.PanelHeaderHeight

	local header = Make.fill(HEADER, {
		Name = "Header",
		Position = UDim2.fromOffset(edge, edge),
		Size = UDim2.new(1, -2 * edge, 0, headerHeight),
	}, card)
	Make.corner(header, Theme.radius("Large").Offset - edge)
	Make.fill(HEADER, {
		Name = "Square",
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromScale(1, 0.5),
	}, header)
	Make.fill("Ink", {
		Name = "Rule",
		Position = UDim2.fromOffset(edge, edge + headerHeight),
		Size = UDim2.new(1, -2 * edge, 0, edge),
	}, card)
	local heading = Make.frame({ Name = "Heading", ZIndex = 2 }, header)
	local headingList = Make.list(heading, "H", Theme.Space.M)
	-- A sheet reaches under the engine's own top left buttons, so its title sits in the middle, clear of them.
	local function placeHeading()
		local sheet = Layers.isSheet()
		local reserve = side + COMPONENT.CloseButtonSize
		local left = if sheet then reserve else side
		heading.Position = UDim2.fromOffset(left, 0)
		heading.Size = UDim2.new(1, -(left + reserve), 1, 0)
		headingList.HorizontalAlignment = if sheet then Enum.HorizontalAlignment.Center else Enum.HorizontalAlignment.Left
	end
	placeHeading()
	if props.Glyph then
		local glyph = Glyph.new(props.Glyph, COMPONENT.GlyphSize.Large, Theme.text("Ink", HEADER))
		glyph.LayoutOrder = 1
		glyph.Parent = heading
	end
	local title = Make.label(props.Title, { Size = "Headline", Font = "Display", Text = "Ink", On = HEADER }, { LayoutOrder = 2 }, heading)
	-- A sheet that covers its screen returns to it, so it shows a back arrow, not the close that leaves the screen.
	local back = props.Back == true and compact
	local close = IconButton.new({
		Glyph = if back then "arrow_left" else "close",
		Fill = if back then FILL else CLOSE_FILL,
		Size = COMPONENT.CloseButtonSize,
		Shadow = false,
		Sound = "close",
		Name = "Close",
		Parent = header,
		OnActivated = props.OnClose,
	})
	close.Instance.AnchorPoint = Vector2.new(1, 0.5)
	close.Instance.Position = UDim2.new(1, -Theme.Space.M, 0.5, 0)
	close.Instance.ZIndex = 2

	local top = edge + headerHeight + edge
	local tabs: Tabs.Tabs? = nil
	local slot: Frame? = nil
	if props.Tabs then
		local rowHeight = COMPONENT.TabHeight + Theme.Space.S
		local row = Make.frame({
			Name = "TabRow",
			Position = UDim2.fromOffset(edge, top),
			Size = UDim2.new(1, -2 * edge, 0, rowHeight),
		}, card)
		Make.padding(row, side, Theme.Space.S, side, 0)
		tabs = Tabs.new({ Items = props.Tabs, Selected = props.SelectedTab, OnChanged = props.OnTab, On = FILL, Parent = row })
		slot = Make.frame({
			Name = "Slot",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.fromScale(1, 0.5),
			AutomaticSize = Enum.AutomaticSize.XY,
		}, row)
		top += rowHeight
		Make.fill(HEADER, {
			Name = "TabRule",
			Position = UDim2.fromOffset(edge + side, top),
			Size = UDim2.new(1, -2 * (edge + side), 0, Theme.Stroke.Thin),
		}, card)
		top += Theme.Stroke.Thin
	end

	local bottom = edge
	local footer: Frame? = nil
	if props.Footer then
		local footerHeight: number = if compact then COMPONENT.PanelSheetFooterHeight else COMPONENT.PanelFooterHeight
		local holder = Make.frame({
			Name = "Footer",
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, edge, 1, -edge),
			Size = UDim2.new(1, -2 * edge, 0, footerHeight),
		}, card)
		Make.fill(HEADER, {
			Name = "Rule",
			Position = UDim2.fromOffset(side, 0),
			Size = UDim2.new(1, -2 * side, 0, Theme.Stroke.Thin),
		}, holder)
		footer = Make.frame({ Name = "Content", Size = UDim2.fromScale(1, 1) }, holder)
		Make.padding(footer :: Frame, side, 0)
		Make.list(footer :: Frame, "H", Theme.Space.M, { HorizontalAlignment = Enum.HorizontalAlignment.Right })
		bottom += footerHeight
	end

	local body: ScrollingFrame = Make.new("ScrollingFrame", {
		Name = "Body",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(edge, top),
		Size = UDim2.new(1, -2 * edge, 1, -(top + bottom)),
		CanvasSize = UDim2.fromScale(0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = Theme.Space.S,
		ScrollBarImageColor3 = Theme.color(BAR),
		ScrollBarImageTransparency = COMPONENT.ScrollBarTransparency,
		VerticalScrollBarInset = Enum.ScrollBarInset.None,
		Selectable = false,
	}, card)
	Make.padding(body, side, Theme.Space.L, side, side)
	local fades: { [boolean]: Frame } = {}
	for _, atTop in { true, false } do
		local fade = Make.fill(FILL, {
			Name = if atTop then "FadeTop" else "FadeBottom",
			AnchorPoint = Vector2.new(0, if atTop then 0 else 1),
			Position = if atTop then UDim2.fromOffset(edge, top) else UDim2.new(0, edge, 1, -bottom),
			Size = UDim2.new(1, -2 * edge - 2 * Theme.Space.S, 0, COMPONENT.PanelFadeHeight),
			ZIndex = 3,
		}, card)
		Make.new("UIGradient", {
			Rotation = if atTop then 90 else -90,
			Transparency = NumberSequence.new(0, 1),
		}, fade)
		fades[atTop] = fade
	end
	local function placeFades()
		local hidden = body.AbsoluteCanvasSize.Y - body.AbsoluteWindowSize.Y
		fades[true].Visible = body.CanvasPosition.Y > 0
		fades[false].Visible = body.CanvasPosition.Y < hidden - 1
	end
	placeFades()
	body:GetPropertyChangedSignal("CanvasPosition"):Connect(placeFades)
	body:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(placeFades)
	body:GetPropertyChangedSignal("AbsoluteWindowSize"):Connect(placeFades)

	local self = setmetatable({
		Instance = surface.Instance,
		Surface = surface,
		Card = card,
		Body = body,
		Footer = footer,
		Tabs = tabs,
		Slot = slot,
		Close = close,
		_title = title,
		_width = props.Width,
		_height = props.Height,
		_layout = nil :: any,
	}, Panel)
	self._layout = Layers.Changed:Connect(function()
		local newWidth, newHeight = size(self._width, self._height)
		surface:resize(newWidth, newHeight)
		placeHeading()
	end)
	surface.Instance.Parent = props.Parent
	return self
end

export type Panel = typeof(Panel.new({ Title = "" }))

function Panel.contentWidth(self: Panel): number
	local width = size(self._width, self._height)
	return width - 2 * Theme.Stroke.Regular - 2 * Theme.Space.XL
end

function Panel.setTitle(self: Panel, text: string)
	self._title.Text = text
end

function Panel.Destroy(self: Panel)
	if self._layout then
		self._layout:Disconnect()
		self._layout = nil
	end
	if self.Tabs then
		self.Tabs:Destroy()
	end
	self.Close:Destroy()
	self.Surface:Destroy()
end

return Panel

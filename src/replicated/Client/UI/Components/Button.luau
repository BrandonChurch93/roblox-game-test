--!strict
local RunService = game:GetService("RunService")

local UI = script.Parent.Parent
local Focus = require(UI.Focus)
local Glyph = require(UI.Glyph)
local Make = require(UI.Make)
local Motion = require(UI.Motion)
local Theme = require(UI.Theme)
local UiSound = require(UI.UiSound)
local Ring = require(script.Parent.Ring)

local Button = {}
Button.__index = Button

export type Variant = "primary" | "cash" | "gems" | "premium" | "danger" | "ghost"
export type Size = "Small" | "Medium" | "Large"
export type Look = "idle" | "hover" | "pressed"
export type Props = {
	Text: string?,
	Variant: Variant?,
	Size: Size?,
	Glyph: string?,
	Width: number?,
	Disabled: boolean?,
	Busy: boolean?,
	HoldSeconds: number?,
	OnActivated: (() -> ())?,
	OnRefused: (() -> ())?,
	Sound: UiSound.Name?,
	Parent: Instance?,
	LayoutOrder: number?,
	Name: string?,
}

local COMPONENT = Theme.Component
local FILL: { [string]: string } = {
	primary = "Teal",
	cash = "Mint",
	gems = "Violet",
	premium = "Sun",
	danger = "Coral",
	ghost = "Paper",
}
local PRESSED_GHOST = "Sand"
local DISABLED_FILL = "Sand"
local DISABLED_TEXT = "TextMuted"
local LABEL_SIZE = { Small = "Label", Medium = "Label", Large = "Title" }
local LABEL_FONT: { [string]: Theme.FontRole } = { Small = "Heading", Medium = "Heading", Large = "Display" }
local GLYPH_SIZE = { Small = "Small", Medium = "Medium", Large = "Medium" }
local PAD = { Small = Theme.Space.L, Medium = Theme.Space.XL, Large = Theme.Space.XXL }
local DOTS: number = COMPONENT.BusyDots
local HOLD_RING_WEIGHT: number = COMPONENT.HoldRingWeight
-- A ring cannot be read on the button's gradient, so it sits on a disc and looks like every timer ring.
local HOLD_RING_FILL = "Paper"
local HOLD_RING_TRACK = "Sand"
local HOLD_RING_MARK = "Teal"

local function content(parent: Instance): Frame
	local frame = Make.frame({
		Name = "Content",
		AutomaticSize = Enum.AutomaticSize.XY,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
	}, parent)
	Make.list(frame, "H", Theme.Space.S)
	return frame
end

function Button.new(props: Props)
	local variant: Variant = props.Variant or "primary"
	local size: Size = props.Size or "Medium"
	local height: number = COMPONENT.ButtonHeight[size]
	local pad = PAD[size]
	local touch = Theme.Layout.TouchTargetMin

	local minWidth: number = COMPONENT.ButtonMinWidth[size]
	local root = Make.frame({
		Name = props.Name or "Button",
		Size = UDim2.fromOffset(props.Width or minWidth, height),
		LayoutOrder = props.LayoutOrder or 0,
	})

	local face = Make.frame({
		Name = "Face",
		BackgroundTransparency = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
	}, root)
	Make.corner(face, "Pill")
	local stroke = Make.stroke(face, "Regular", "Ink")
	local shadow = Make.shadow(face)
	local gradient = Make.gradient(face, "Paper", "Paper")
	local scale = Make.scale(face)
	local shine = Make.fill("Paper", {
		Name = "Shine",
		BackgroundTransparency = COMPONENT.ButtonShineTransparency,
		Position = UDim2.fromOffset(COMPONENT.ButtonShineInset * 2, COMPONENT.ButtonShineInset),
		Size = UDim2.new(1, -COMPONENT.ButtonShineInset * 4, COMPONENT.ButtonShineHeight, -COMPONENT.ButtonShineInset),
	}, face)
	Make.corner(shine, "Pill")

	local labelStyle = { Size = LABEL_SIZE[size], Font = LABEL_FONT[size], Color = Theme.textOn(FILL[variant]) }
	local inner = content(face)
	local glyphSize: number = COMPONENT.GlyphSize[GLYPH_SIZE[size]]
	local holdSeconds = props.HoldSeconds
	local ring: Ring.Ring? = nil
	if holdSeconds then
		ring = Ring.new({
			Size = glyphSize,
			Weight = HOLD_RING_WEIGHT,
			Color = HOLD_RING_MARK,
			Track = HOLD_RING_TRACK,
			Fill = HOLD_RING_FILL,
			Parent = inner,
			LayoutOrder = 1,
		})
	end
	local glyph: Frame? = nil
	if props.Glyph then
		glyph = Glyph.new(props.Glyph, glyphSize, labelStyle.Color)
		glyph.LayoutOrder = 2
		glyph.Parent = inner
	end
	local label = Make.label(props.Text or "", labelStyle, { LayoutOrder = 3, Visible = props.Text ~= nil }, inner)

	-- The root's width follows a hidden copy of the content instead of AutomaticSize:
	-- an automatic root grows without end when a scaled child also carries an offset
	-- (measured in Studio), and a width that follows the face would shift on a press.
	local sizer: TextLabel? = nil
	local sizerConnection: RBXScriptConnection? = nil
	if not props.Width then
		local holder = Make.frame({ Name = "Sizer", AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1) }, root)
		Make.padding(holder, pad, 0)
		Make.list(holder, "H", Theme.Space.S)
		local icons = (if ring then 1 else 0) + (if glyph then 1 else 0)
		if icons > 0 then
			Make.frame({ Size = UDim2.fromOffset(icons * glyphSize + (icons - 1) * Theme.Space.S, glyphSize), LayoutOrder = 1 }, holder)
		end
		sizer = Make.label(props.Text or "", labelStyle, { TextTransparency = 1, LayoutOrder = 2, Visible = props.Text ~= nil }, holder)
		local function fit()
			local measured = holder.AbsoluteSize
			if measured.Y > 0 then
				local width = math.max(minWidth, math.floor(measured.X * height / measured.Y + 0.5))
				if root.Size.X.Offset ~= width then
					root.Size = UDim2.fromOffset(width, height)
				end
			end
		end
		sizerConnection = holder:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
		fit()
	end

	local dots = Make.frame({
		Name = "Busy",
		AutomaticSize = Enum.AutomaticSize.XY,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Visible = false,
	}, face)
	Make.list(dots, "H", Theme.Space.S)
	local dotFrames: { Frame } = {}
	for index = 1, DOTS do
		local dot = Make.new("Frame", {
			Size = UDim2.fromOffset(COMPONENT.BusyDotSize, COMPONENT.BusyDotSize),
			BackgroundColor3 = labelStyle.Color,
			BorderSizePixel = 0,
			LayoutOrder = index,
		}, dots)
		Make.corner(dot, "Full")
		table.insert(dotFrames, dot)
	end

	local hit = Make.hit({
		Name = "Hit",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		ZIndex = 2,
	}, root)
	Make.new("UISizeConstraint", { MinSize = Vector2.new(touch, touch) }, hit)
	Focus.attach(hit, "Pill", 1, math.min(1, height / touch))

	local self = setmetatable({
		Instance = root,
		Hit = hit,
		_variant = variant,
		_disabled = props.Disabled == true,
		_busy = false,
		_look = "idle" :: Look,
		_pinned = nil :: Look?,
		_face = face,
		_stroke = stroke,
		_shadow = shadow,
		_gradient = gradient,
		_shine = shine,
		_scale = scale,
		_label = label,
		_sizer = sizer,
		_glyph = glyph,
		_inner = inner,
		_dots = dots,
		_dotFrames = dotFrames,
		_ring = ring,
		_holdSeconds = holdSeconds,
		_holdConnection = nil :: RBXScriptConnection?,
		_busyConnection = nil :: RBXScriptConnection?,
		_onActivated = props.OnActivated,
		_onRefused = props.OnRefused,
		_sound = (props.Sound or "click") :: UiSound.Name,
		_connections = {} :: { RBXScriptConnection },
	}, Button)

	if sizerConnection then
		table.insert(self._connections, sizerConnection)
	end
	self:_wire()
	self:_paint()
	if props.Busy then
		self:setBusy(true)
	end
	root.Parent = props.Parent
	return self
end

export type Button = typeof(Button.new({}))

function Button._paint(self: Button)
	local look: Look = self._pinned or self._look
	local fill = FILL[self._variant]
	local top, bottom, textColor: Color3
	local live = not self._disabled
	if not live then
		-- A waiting ghost keeps its own fill: on a Sand fill a row of them outweighed the one live action beside them.
		local base = if self._variant == "ghost" then fill else DISABLED_FILL
		top, bottom = base, base
		textColor = Theme.text(DISABLED_TEXT, base)
	elseif self._variant == "ghost" then
		top = if look == "pressed" then PRESSED_GHOST else fill
		bottom = top
		textColor = Theme.textOn(top)
	else
		local deep = Theme.deepRole(fill)
		top = if look == "pressed" then deep else fill
		bottom = deep
		textColor = Theme.textOn(fill)
	end
	self._gradient.Color = ColorSequence.new(Theme.color(top), Theme.color(bottom))
	self._stroke.Color = Theme.color(if live then "Ink" else DISABLED_TEXT)
	self._stroke.Thickness = if live then Theme.Stroke.Regular else Theme.Stroke.Thin
	self._shadow.Enabled = live and look ~= "pressed"
	self._shine.Visible = live and self._variant ~= "ghost"
	local hovered = live and look == "hover"
	local lift: number = if hovered then COMPONENT.ButtonHoverLift else 0
	self._shine.BackgroundTransparency = if hovered then COMPONENT.ButtonHoverShineTransparency else COMPONENT.ButtonShineTransparency
	self._shadow.Offset = UDim2.fromOffset(0, Theme.Shadow.OffsetY + lift)
	self._face.Position = UDim2.new(0.5, 0, 0.5, if live and look == "pressed" then COMPONENT.ButtonPressDrop else -lift)
	self._label.TextColor3 = textColor
	local fade: number = if live then 0 else COMPONENT.ButtonDisabledFade
	self._label.TextTransparency = fade
	-- No outline when disabled: a faded outline still read as a live secondary button.
	self._stroke.Transparency = if live then 0 else 1
	if self._glyph then
		Glyph.recolor(self._glyph, textColor)
		for _, item in self._glyph:GetDescendants() do
			if item:IsA("UIStroke") then
				item.Transparency = fade
			elseif item:IsA("TextLabel") then
				item.TextTransparency = fade
			end
		end
	end
	for _, dot in self._dotFrames do
		dot.BackgroundColor3 = textColor
	end
	if self._pinned then
		local motion = Theme.Motion
		self._scale.Scale = if look == "pressed" then motion.PressScale elseif look == "hover" then motion.HoverScale else 1
	end
end

function Button._setLook(self: Button, look: Look)
	if self._look ~= look then
		self._look = look
		self:_paint()
	end
end

function Button._stopHold(self: Button)
	if self._holdConnection then
		self._holdConnection:Disconnect()
		self._holdConnection = nil
	end
	local ring = self._ring
	if ring and ring:get() > 0 then
		local start = ring:get()
		local elapsed = 0
		local connection: RBXScriptConnection
		connection = RunService.RenderStepped:Connect(function(dt: number)
			elapsed += dt
			local left = start * (1 - elapsed / Theme.Motion.Fast)
			ring:set(math.max(left, 0))
			if left <= 0 or self._holdConnection then
				connection:Disconnect()
			end
		end)
	end
end

function Button._fire(self: Button)
	UiSound.play(self._sound)
	if self._onActivated then
		task.spawn(self._onActivated)
	end
end

-- For a staged sample: the ring as it looks part way through a hold.
function Button.showHold(self: Button, share: number)
	if self._ring then
		self._ring:set(share)
	end
end

function Button._startHold(self: Button)
	local ring = self._ring
	local seconds = self._holdSeconds
	if not ring or not seconds or self._holdConnection then
		return
	end
	local elapsed = ring:get() * seconds
	self._holdConnection = RunService.RenderStepped:Connect(function(dt: number)
		elapsed += dt
		ring:set(elapsed / seconds)
		if elapsed >= seconds then
			if self._holdConnection then
				self._holdConnection:Disconnect()
				self._holdConnection = nil
			end
			ring:set(0)
			self:_fire()
		end
	end)
end

function Button._wire(self: Button)
	local hit = self.Hit
	local function usable(): boolean
		return not self._disabled and not self._busy and self._pinned == nil
	end
	for _, connection in Motion.pressable(hit, self._scale, usable) do
		table.insert(self._connections, connection)
	end
	local function isPress(input: InputObject): boolean
		return input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
			or input.KeyCode == Enum.KeyCode.ButtonA
	end
	table.insert(self._connections, hit.MouseEnter:Connect(function()
		if usable() then
			self:_setLook("hover")
		end
	end))
	table.insert(self._connections, hit.MouseLeave:Connect(function()
		self:_setLook("idle")
		self:_stopHold()
	end))
	table.insert(self._connections, hit.InputBegan:Connect(function(input: InputObject)
		if isPress(input) and usable() then
			self:_setLook("pressed")
			self:_startHold()
		end
	end))
	table.insert(self._connections, hit.InputEnded:Connect(function(input: InputObject)
		if isPress(input) then
			self:_setLook("idle")
			self:_stopHold()
		end
	end))
	table.insert(self._connections, hit.Activated:Connect(function()
		if not usable() then
			if self._disabled and self._pinned == nil then
				if self._onRefused then
					self._onRefused()
				else
					UiSound.play("error")
				end
			end
			return
		end
		if not self._holdSeconds then
			self:_fire()
		end
	end))
end

function Button.setText(self: Button, text: string)
	self._label.Text = text
	self._label.Visible = true
	if self._sizer then
		self._sizer.Text = text
		self._sizer.Visible = true
	end
end

function Button.setDisabled(self: Button, disabled: boolean)
	if self._disabled ~= disabled then
		self._disabled = disabled
		self:_stopHold()
		self:_paint()
	end
end

function Button.isDisabled(self: Button): boolean
	return self._disabled
end

function Button.setBusy(self: Button, busy: boolean)
	if self._busy == busy then
		return
	end
	self._busy = busy
	self._inner.Visible = not busy
	self._dots.Visible = busy
	if self._busyConnection then
		self._busyConnection:Disconnect()
		self._busyConnection = nil
	end
	if busy then
		local period = Theme.Motion.PulseSeconds
		local clock = 0
		self._busyConnection = RunService.RenderStepped:Connect(function(dt: number)
			clock += dt
			for index, dot in self._dotFrames do
				local phase = (clock / period - index / (DOTS + 1)) % 1
				dot.BackgroundTransparency = if Motion.isReduced() then 0 else COMPONENT.BusyDotFade * math.abs(phase * 2 - 1)
			end
		end)
	end
end

function Button.isBusy(self: Button): boolean
	return self._busy
end

function Button.pin(self: Button, look: Look?)
	self._pinned = look
	self:_paint()
end

function Button.onActivated(self: Button, handler: () -> ())
	self._onActivated = handler
end

function Button.Destroy(self: Button)
	for _, connection in self._connections do
		connection:Disconnect()
	end
	if self._holdConnection then
		self._holdConnection:Disconnect()
	end
	if self._busyConnection then
		self._busyConnection:Disconnect()
	end
	Motion.stop(self._scale)
	local ring = self.Hit.SelectionImageObject
	if ring then
		ring:Destroy()
	end
	self.Instance:Destroy()
end

return Button

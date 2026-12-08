--!strict
local UI = script.Parent.Parent
local Focus = require(UI.Focus)
local Glyph = require(UI.Glyph)
local Make = require(UI.Make)
local Motion = require(UI.Motion)
local Theme = require(UI.Theme)
local UiSound = require(UI.UiSound)

local IconButton = {}
IconButton.__index = IconButton

export type Props = {
	Glyph: string,
	Size: number?,
	GlyphSize: number?,
	Fill: string?,
	Shadow: boolean?,
	Disabled: boolean?,
	OnActivated: (() -> ())?,
	Sound: UiSound.Name?,
	Parent: Instance?,
	LayoutOrder: number?,
	Name: string?,
}

local COMPONENT = Theme.Component
local DISABLED_FILL = "Mist"
local DISABLED_MARK = "TextMuted"

function IconButton.new(props: Props)
	local size: number = props.Size or COMPONENT.IconButtonSize
	local fill = props.Fill or "Paper"
	local touch = Theme.Layout.TouchTargetMin
	local root = Make.frame({
		Name = props.Name or "IconButton",
		Size = UDim2.fromOffset(size, size),
		LayoutOrder = props.LayoutOrder or 0,
	})
	local face = Make.fill(fill, {
		Name = "Face",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
	}, root)
	Make.corner(face, "Full")
	local stroke = Make.stroke(face, "Regular", "Ink")
	local shadow: UIShadow? = nil
	if props.Shadow ~= false then
		shadow = Make.shadow(face)
	end
	local scale = Make.scale(face)
	local glyphSize: number = props.GlyphSize or math.floor(size * COMPONENT.IconButtonGlyphShare + 0.5)
	local glyph = Glyph.new(props.Glyph, glyphSize, Theme.textOn(fill))
	glyph.AnchorPoint = Vector2.new(0.5, 0.5)
	glyph.Position = UDim2.fromScale(0.5, 0.5)
	glyph.Parent = face

	local hit = Make.hit({
		Name = "Hit",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		ZIndex = 2,
	}, root)
	Make.new("UISizeConstraint", { MinSize = Vector2.new(touch, touch) }, hit)
	local share = math.min(1, size / touch)
	Focus.attach(hit, "Full", share, share)

	local self = setmetatable({
		Instance = root,
		Hit = hit,
		Face = face,
		_fill = fill,
		_stroke = stroke,
		_shadow = shadow,
		_scale = scale,
		_glyph = glyph,
		_disabled = false,
		_blocked = false,
		_onActivated = props.OnActivated,
		_sound = (props.Sound or "click") :: UiSound.Name,
		_connections = {} :: { RBXScriptConnection },
	}, IconButton)

	for _, connection in Motion.pressable(hit, scale, function()
		return not self._disabled and not self._blocked
	end) do
		table.insert(self._connections, connection)
	end
	table.insert(self._connections, hit.Activated:Connect(function()
		if self._disabled or self._blocked then
			UiSound.play("error")
			return
		end
		UiSound.play(self._sound)
		if self._onActivated then
			task.spawn(self._onActivated)
		end
	end))
	if props.Disabled then
		self:setDisabled(true)
	end
	root.Parent = props.Parent
	return self
end

export type IconButton = typeof(IconButton.new({ Glyph = "close" }))

function IconButton.setDisabled(self: IconButton, disabled: boolean)
	self._disabled = disabled
	local fill = if disabled then DISABLED_FILL else self._fill
	self.Face.BackgroundColor3 = Theme.color(fill)
	self._stroke.Color = Theme.color(if disabled then DISABLED_MARK else "Ink")
	Glyph.recolor(self._glyph, if disabled then Theme.color(DISABLED_MARK) else Theme.textOn(fill))
	if self._shadow then
		self._shadow.Enabled = not disabled
	end
end

function IconButton.setBlocked(self: IconButton, blocked: boolean)
	self._blocked = blocked
end

function IconButton.setGlyphShown(self: IconButton, shown: boolean)
	self._glyph.Visible = shown
end

function IconButton.isDisabled(self: IconButton): boolean
	return self._disabled
end

function IconButton.pulse(self: IconButton)
	Motion.pop(self._scale)
end

function IconButton.onActivated(self: IconButton, handler: () -> ())
	self._onActivated = handler
end

function IconButton.Destroy(self: IconButton)
	for _, connection in self._connections do
		connection:Disconnect()
	end
	Motion.stop(self._scale)
	local ring = self.Hit.SelectionImageObject
	if ring then
		ring:Destroy()
	end
	self.Instance:Destroy()
end

return IconButton

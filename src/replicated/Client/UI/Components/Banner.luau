--!strict
local UI = script.Parent.Parent
local Glyph = require(UI.Glyph)
local Make = require(UI.Make)
local Motion = require(UI.Motion)
local Theme = require(UI.Theme)

local Banner = {}
Banner.__index = Banner

export type Tone = "alert" | "event" | "info" | "good"
export type Props = {
	Text: string,
	Tone: Tone?,
	-- false leaves the glyph out, for a banner that brings its own picture.
	Glyph: (string | false)?,
	Parent: Instance?,
	LayoutOrder: number?,
}

local COMPONENT = Theme.Component
local FILL: { [string]: string } = { alert = "Coral", event = "VioletDeep", info = "Ink", good = "Mint" }
local GLYPH: { [string]: string } = { alert = "alert", event = "clock", info = "info", good = "check" }

function Banner.new(props: Props)
	local tone: Tone = props.Tone or "info"
	local fill = FILL[tone]
	local pad = Theme.Space.XL
	local glyphSize: number = COMPONENT.GlyphSize.Medium
	local textColor = Theme.textOn(fill)
	local root: CanvasGroup = Make.new("CanvasGroup", {
		Name = "Banner",
		BackgroundColor3 = Theme.color(fill),
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(0, COMPONENT.BannerHeight),
		AutomaticSize = Enum.AutomaticSize.X,
		GroupTransparency = 1,
		LayoutOrder = props.LayoutOrder or 0,
	})
	Make.corner(root, "Pill")
	Make.stroke(root, "Regular", "Ink")
	Make.padding(root, Theme.Space.L, 0, pad, 0)
	Make.list(root, "H", Theme.Space.M)
	local scale = Make.scale(root)
	if props.Glyph ~= false then
		local glyph = Glyph.new(props.Glyph or GLYPH[tone], glyphSize, textColor)
		glyph.LayoutOrder = 1
		glyph.Parent = root
	end
	local label = Make.label(props.Text, { Size = "Label", Font = "Heading", Color = textColor }, {
		Size = UDim2.fromScale(0, 1),
		AutomaticSize = Enum.AutomaticSize.X,
		TextTruncate = Enum.TextTruncate.AtEnd,
		LayoutOrder = 2,
	}, root)
	local textMax = COMPONENT.BannerMaxWidth - Theme.Space.L - pad - Theme.Space.M - glyphSize
	Make.new("UISizeConstraint", { MaxSize = Vector2.new(textMax, COMPONENT.BannerHeight) }, label)

	local self = setmetatable({ Instance = root, _scale = scale, _label = label, _leaving = false }, Banner)
	root.Parent = props.Parent
	Motion.tween(root, Theme.Motion.Base, { GroupTransparency = 0 })
	Motion.pop(scale)
	return self
end

export type Banner = typeof(Banner.new({ Text = "" }))

function Banner.setText(self: Banner, text: string)
	self._label.Text = text
end

function Banner.dismiss(self: Banner, onDone: (() -> ())?)
	if self._leaving then
		return
	end
	self._leaving = true
	local tween = Motion.tween(self.Instance, Theme.Motion.Fast, { GroupTransparency = 1 })
	tween.Completed:Once(function()
		self:Destroy()
		if onDone then
			onDone()
		end
	end)
end

function Banner.Destroy(self: Banner)
	Motion.stop(self._scale)
	self.Instance:Destroy()
end

return Banner

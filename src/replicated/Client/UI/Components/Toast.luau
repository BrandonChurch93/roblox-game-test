--!strict
local UI = script.Parent.Parent
local Glyph = require(UI.Glyph)
local Make = require(UI.Make)
local Motion = require(UI.Motion)
local Theme = require(UI.Theme)

local Toast = {}
Toast.__index = Toast

export type Tone = "good" | "info" | "bad" | "cash"
export type Props = {
	Text: string,
	Tone: Tone?,
	Glyph: string?,
	Parent: Instance?,
	LayoutOrder: number?,
}

local COMPONENT = Theme.Component
local FILL = "Ink"
local GLYPH: { [string]: string } = { good = "check", info = "info", bad = "alert", cash = "coin" }
local MARK: { [string]: string } = { good = "Mint", info = "Sky", bad = "Coral", cash = "Sun" }

function Toast.new(props: Props)
	local tone: Tone = props.Tone or "info"
	local pad = Theme.Space.XL
	local glyphSize: number = COMPONENT.GlyphSize.Medium
	-- A long line wraps to a second one and the toast grows; truncated, a lost pet's notice dropped its minutes (G10.9 round 2).
	local inset = Theme.Space.XS
	local lineHeight = COMPONENT.ToastHeight - 2 * inset
	local root: CanvasGroup = Make.new("CanvasGroup", {
		Name = "Toast",
		BackgroundColor3 = Theme.color(FILL),
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(0, lineHeight),
		AutomaticSize = Enum.AutomaticSize.XY,
		GroupTransparency = 1,
		LayoutOrder = props.LayoutOrder or 0,
	})
	Make.corner(root, "Pill")
	Make.padding(root, Theme.Space.L, inset, pad, inset)
	Make.list(root, "H", Theme.Space.M, { VerticalAlignment = Enum.VerticalAlignment.Center })
	local scale = Make.scale(root)
	local glyph = Glyph.new(props.Glyph or GLYPH[tone], glyphSize, Theme.color(MARK[tone]))
	glyph.LayoutOrder = 1
	glyph.Parent = root
	local label = Make.label(props.Text, { Size = "Label", Font = "Heading", Text = Theme.textOnRole(FILL), On = FILL }, {
		Size = UDim2.fromOffset(0, lineHeight),
		AutomaticSize = Enum.AutomaticSize.XY,
		TextWrapped = true,
		LayoutOrder = 2,
	}, root)
	local textMax = COMPONENT.ToastMaxWidth - Theme.Space.L - pad - Theme.Space.M - glyphSize
	Make.new("UISizeConstraint", { MaxSize = Vector2.new(textMax, math.huge) }, label)

	local self = setmetatable({ Instance = root, _scale = scale, _leaving = false }, Toast)
	root.Parent = props.Parent
	Motion.tween(root, Theme.Motion.Base, { GroupTransparency = 0 })
	Motion.pop(scale)
	return self
end

export type Toast = typeof(Toast.new({ Text = "" }))

function Toast.dismiss(self: Toast, onDone: (() -> ())?)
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

function Toast.Destroy(self: Toast)
	Motion.stop(self._scale)
	self.Instance:Destroy()
end

return Toast

--!strict
local UI = script.Parent.Parent
local Glyph = require(UI.Glyph)
local Make = require(UI.Make)
local Theme = require(UI.Theme)

local Stat = {}
Stat.__index = Stat

export type Props = {
	Label: string,
	Value: string,
	Delta: string?,
	DeltaSign: number?,
	On: string?,
	Parent: Instance?,
	LayoutOrder: number?,
}

local COMPONENT = Theme.Component
local UP = "arrow_up"
local DOWN = "arrow_down"

function Stat.new(props: Props)
	local fill = props.On or "Paper"
	local root = Make.frame({
		Name = "Stat",
		AutomaticSize = Enum.AutomaticSize.XY,
		LayoutOrder = props.LayoutOrder or 0,
	})
	Make.new("UISizeConstraint", { MinSize = Vector2.new(COMPONENT.StatMinWidth, 0) }, root)
	Make.list(root, "V", 0)
	Make.label(props.Label, { Size = "Caption", Font = "Heading", Text = "TextMuted", On = fill }, { LayoutOrder = 1 }, root)
	local row = Make.frame({ AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = 2 }, root)
	Make.list(row, "H", Theme.Space.S)
	local value = Make.label(props.Value, { Size = "Title", Font = "Numbers", Text = "Ink", On = fill }, { LayoutOrder = 1 }, row)
	local delta = Make.frame({ Name = "Delta", AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = 2, Visible = false }, row)
	Make.list(delta, "H", 0)
	local deltaLabel = Make.label("", { Size = "Body", Font = "Numbers", Text = "TextGood", On = fill }, { LayoutOrder = 2 }, delta)

	local self = setmetatable({
		Instance = root,
		_fill = fill,
		_value = value,
		_delta = delta,
		_deltaLabel = deltaLabel,
		_arrow = nil :: Frame?,
	}, Stat)
	self:setDelta(props.Delta, props.DeltaSign)
	root.Parent = props.Parent
	return self
end

export type Stat = typeof(Stat.new({ Label = "", Value = "" }))

function Stat.set(self: Stat, value: string)
	self._value.Text = value
end

function Stat.setDelta(self: Stat, text: string?, sign: number?)
	if self._arrow then
		self._arrow:Destroy()
		self._arrow = nil
	end
	if not text then
		self._delta.Visible = false
		return
	end
	local rising = (sign or 1) >= 0
	local color = Theme.text(if rising then "TextGood" else "TextBad", self._fill)
	local arrow = Glyph.new(if rising then UP else DOWN, COMPONENT.GlyphSize.Small, color)
	arrow.LayoutOrder = 1
	arrow.Parent = self._delta
	self._arrow = arrow
	self._deltaLabel.Text = text
	self._deltaLabel.TextColor3 = color
	self._delta.Visible = true
end

function Stat.Destroy(self: Stat)
	self.Instance:Destroy()
end

return Stat

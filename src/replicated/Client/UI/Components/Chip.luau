--!strict
local UI = script.Parent.Parent
local Glyph = require(UI.Glyph)
local Make = require(UI.Make)
local Theme = require(UI.Theme)

local Chip = {}
Chip.__index = Chip

export type Size = "Small" | "Medium" | "Large" | "Action"
export type Props = {
	Text: string?,
	Glyph: string?,
	Fill: string?,
	Rarity: string?,
	Size: Size?,
	Outline: boolean?,
	Parent: Instance?,
	LayoutOrder: number?,
	Name: string?,
}

local COMPONENT = Theme.Component
local TEXT_SIZE = { Small = "Caption", Medium = "Body", Large = "Label", Action = "Label" }
local GLYPH_PIXELS = { Small = COMPONENT.GlyphSize.Tiny, Medium = COMPONENT.GlyphSize.Small, Large = COMPONENT.GlyphSize.Medium, Action = COMPONENT.GlyphSize.Medium }
local PAD = { Small = Theme.Space.M, Medium = Theme.Space.M, Large = Theme.Space.L, Action = Theme.Space.L }
-- An Action chip stands in a row of medium buttons as a state, so it takes their height.
local HEIGHT = { Small = COMPONENT.ChipHeight.Small, Medium = COMPONENT.ChipHeight.Medium, Large = COMPONENT.ChipHeight.Large, Action = COMPONENT.ButtonHeight.Medium }
local BUTTON_ONLY_FILL = "Violet"
local CHIP_FILL_FOR_BUTTON_ONLY = "VioletDeep"

function Chip.new(props: Props)
	local size: Size = props.Size or "Small"
	local fillRole = props.Fill or "Sand"
	if fillRole == BUTTON_ONLY_FILL then
		fillRole = CHIP_FILL_FOR_BUTTON_ONLY
	end
	local rarity = props.Rarity
	local fillColor = if rarity then Theme.rarityFill(rarity) else Theme.color(fillRole)
	local textColor = if rarity then Theme.rarityTextOn(rarity) else Theme.textOn(fillRole)

	local root = Make.new("Frame", {
		Name = props.Name or "Chip",
		BackgroundColor3 = fillColor,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(0, HEIGHT[size]),
		AutomaticSize = Enum.AutomaticSize.X,
		LayoutOrder = props.LayoutOrder or 0,
	})
	Make.corner(root, "Pill")
	if props.Outline then
		Make.stroke(root, "Thin", "Ink")
	end
	Make.padding(root, PAD[size], 0)
	Make.list(root, "H", Theme.Space.XS, { HorizontalAlignment = Enum.HorizontalAlignment.Center })

	local glyph: Frame? = nil
	if props.Glyph then
		glyph = Glyph.new(props.Glyph, GLYPH_PIXELS[size], textColor)
		glyph.LayoutOrder = 1
		glyph.Parent = root
	end
	local label = Make.label(props.Text or "", { Size = TEXT_SIZE[size], Font = "Heading", Color = textColor }, {
		LayoutOrder = 2,
		Visible = props.Text ~= nil,
	}, root)

	local self = setmetatable({ Instance = root, _label = label, _glyph = glyph }, Chip)
	root.Parent = props.Parent
	return self
end

export type Chip = typeof(Chip.new({}))

function Chip.setText(self: Chip, text: string)
	self._label.Text = text
	self._label.Visible = true
end

function Chip.Destroy(self: Chip)
	self.Instance:Destroy()
end

return Chip

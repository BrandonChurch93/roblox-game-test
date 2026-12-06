--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Text = require(Shared.Config.Text) :: any
local UI = script.Parent.Parent
local Glyph = require(UI.Glyph)
local Make = require(UI.Make)
local Theme = require(UI.Theme)

local CarryStrip = {}
CarryStrip.__index = CarryStrip

export type Props = { Parent: Instance?, LayoutOrder: number? }
export type Data = { InHand: number, HandCapacity: number, Trunk: number?, TrunkCapacity: number? }

local HUD = Theme.Hud
local COMPONENT = Theme.Component
local STRIP = "Paper"
local HELD = "Sun"
local EMPTY = "Sand"
local EMPTY_GLYPH = "TextMuted"
local DIVIDER = "Sand"
local SLOT_GLYPH = "egg"

function CarryStrip.new(props: Props)
	local root = Make.fill(STRIP, {
		Name = "Carry",
		Size = UDim2.fromOffset(0, HUD.CarryHeight),
		AutomaticSize = Enum.AutomaticSize.X,
		LayoutOrder = props.LayoutOrder or 0,
		Visible = false,
	})
	Make.corner(root, "Pill")
	Make.stroke(root, "Regular", "Ink")
	Make.shadow(root)
	Make.padding(root, Theme.Space.S, 0, Theme.Space.L, 0)
	Make.list(root, "H", Theme.Space.M)
	local eggs = Make.frame({ Name = "Eggs", AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = 1 }, root)
	Make.list(eggs, "H", Theme.Space.XS)
	local hint = Make.label("", { Size = "Label", Font = "Heading", Text = "Ink", On = STRIP }, { Name = "Hint", LayoutOrder = 2 }, root)
	local divider = Make.fill(DIVIDER, {
		Name = "Divider",
		Size = UDim2.fromOffset(Theme.Stroke.Regular, COMPONENT.GlyphSize.Medium),
		LayoutOrder = 3,
	}, root)
	Make.corner(divider, "Pill")
	local trunk = Make.frame({ Name = "Trunk", AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = 4 }, root)
	Make.list(trunk, "H", Theme.Space.S)
	local glyph = Glyph.new("trunk", COMPONENT.GlyphSize.Small, Theme.text("Ink", STRIP))
	glyph.LayoutOrder = 1
	glyph.Parent = trunk
	local count = Make.label("", { Size = "Label", Font = "Numbers", Text = "InkSoft", On = STRIP }, { LayoutOrder = 2 }, trunk)
	local self = setmetatable({ Instance = root, _eggs = eggs, _hint = hint, _divider = divider, _trunk = trunk, _count = count, _key = "" }, CarryStrip)
	root.Parent = props.Parent
	return self
end

export type CarryStrip = typeof(CarryStrip.new({}))

local function slot(held: boolean, order: number, parent: Instance)
	local size = HUD.CarryHeight - 2 * Theme.Space.S
	local fill = if held then HELD else EMPTY
	local badge = Make.fill(fill, { Name = "Slot" .. order, Size = UDim2.fromOffset(size, size), LayoutOrder = order }, parent)
	Make.corner(badge, "Full")
	Make.stroke(badge, "Thin", if held then "Ink" else EMPTY_GLYPH)
	local glyph = Glyph.new(SLOT_GLYPH, COMPONENT.GlyphSize.Medium, Theme.text(if held then "Ink" else EMPTY_GLYPH, if held then HELD else EMPTY))
	glyph.AnchorPoint = Vector2.new(0.5, 0.5)
	glyph.Position = UDim2.fromScale(0.5, 0.5)
	glyph.Parent = badge
end

function CarryStrip.set(self: CarryStrip, data: Data?)
	local hasTrunk = data ~= nil and data.TrunkCapacity ~= nil and data.TrunkCapacity > 0
	if not data or (data.InHand <= 0 and not hasTrunk) then
		self.Instance.Visible = false
		return
	end
	local key = data.InHand .. "/" .. data.HandCapacity
	if key ~= self._key then
		self._key = key
		self._eggs:ClearAllChildren()
		Make.list(self._eggs, "H", Theme.Space.XS)
		for index = 1, data.HandCapacity do
			slot(index <= data.InHand, index, self._eggs)
		end
	end
	self._eggs.Visible = data.HandCapacity > 0
	self._hint.Visible = data.InHand > 0
	self._hint.Text = if data.InHand > 1 then Text.Hud.CarryHintMany else Text.Hud.CarryHint
	self._divider.Visible = hasTrunk and data.HandCapacity > 0
	self._trunk.Visible = hasTrunk
	if hasTrunk then
		self._count.Text = Copy.named(Text.Common.Count, { count = tostring(data.Trunk or 0), capacity = tostring(data.TrunkCapacity) })
	end
	self.Instance.Visible = true
end

function CarryStrip.Destroy(self: CarryStrip)
	self.Instance:Destroy()
end

return CarryStrip

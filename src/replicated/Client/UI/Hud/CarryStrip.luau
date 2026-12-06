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
local STRIP = "Shade"
local HELD = "Sun"
local EMPTY = "TextOnDark"
-- At strip size the cracked egg's zigzag turns into a face; a solid shell reads as an egg and a faint one as a free hand.
local SLOT_GLYPH = "egg_full"
local EMPTY_TRANSPARENCY: number = HUD.CarryEmptyTransparency

function CarryStrip.new(props: Props)
	local root = Make.fill(STRIP, {
		Name = "Carry",
		BackgroundTransparency = Theme.TextStripTransparency,
		Size = UDim2.fromOffset(0, HUD.CarryHeight),
		AutomaticSize = Enum.AutomaticSize.X,
		LayoutOrder = props.LayoutOrder or 0,
		Visible = false,
	})
	Make.corner(root, "Pill")
	Make.padding(root, Theme.Space.L, 0)
	Make.list(root, "H", Theme.Space.L)
	local eggs = Make.frame({ Name = "Eggs", AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = 1 }, root)
	Make.list(eggs, "H", Theme.Space.S)
	local trunk = Make.frame({ Name = "Trunk", AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = 2 }, root)
	Make.list(trunk, "H", Theme.Space.S)
	local glyph = Glyph.new("trunk", Theme.Component.GlyphSize.Small, Theme.text(EMPTY, STRIP))
	glyph.LayoutOrder = 1
	glyph.Parent = trunk
	local count = Make.label("", { Size = "Label", Font = "Numbers", Text = EMPTY, On = STRIP }, { LayoutOrder = 2 }, trunk)
	local self = setmetatable({ Instance = root, _eggs = eggs, _trunk = trunk, _count = count, _key = "" }, CarryStrip)
	root.Parent = props.Parent
	return self
end

export type CarryStrip = typeof(CarryStrip.new({}))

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
		Make.list(self._eggs, "H", Theme.Space.S)
		for index = 1, data.HandCapacity do
			local held = index <= data.InHand
			local glyph = Glyph.new(SLOT_GLYPH, Theme.Component.GlyphSize.Medium, Theme.text(if held then HELD else EMPTY, STRIP))
			glyph.LayoutOrder = index
			if not held then
				local fade: CanvasGroup = Make.new("CanvasGroup", {
					BackgroundTransparency = 1,
					Size = glyph.Size,
					GroupTransparency = EMPTY_TRANSPARENCY,
					LayoutOrder = index,
				}, self._eggs)
				glyph.Parent = fade
			else
				glyph.Parent = self._eggs
			end
		end
	end
	self._eggs.Visible = data.HandCapacity > 0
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

--!strict
-- One upgrade as a row: glyph, name and level, what it does, now and next value, price and Buy or the top level chip.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Formulas = require(Shared.Formulas)
local Text = require(Shared.Config.Text) :: any
local Upgrades = require(Shared.Config.Upgrades) :: any
local UI = script.Parent
local Glyph = require(UI.Glyph)
local Make = require(UI.Make)
local Theme = require(UI.Theme)
local Button = require(UI.Components.Button)
local Chip = require(UI.Components.Chip)
local PriceTag = require(UI.Components.PriceTag)

local UpgradeRow = {}

local T = Text.EggLabScreen
local COMPONENT = Theme.Component
local GLYPHS: { [string]: string } = COMPONENT.UpgradeGlyphs
local FILL = "Paper"
local WELL = "Sand"
local LINE = "Ink"
local MARK = "Mint"
local MUTED = "TextMuted"

export type Offer = { Tag: PriceTag.PriceTag, Price: number, Button: Button.Button }
export type Args = {
	Id: string,
	Level: number,
	Cash: number,
	Order: number,
	Parent: Instance,
	Keep: (any) -> any,
	Offers: { Offer },
	OnBuy: (id: string, level: number) -> (),
}

function UpgradeRow.shown(id: string, value: number): string
	if value <= 0 then
		return T.None
	end
	local line = if value == 1 and T.ValuesOne[id] then T.ValuesOne[id] else T.Values[id]
	return Copy.named(line, { value = Copy.fillNumber(value) })
end

-- Returns the row's Buy button for focus, or nil at the top level.
function UpgradeRow.build(args: Args): GuiObject?
	local id, level = args.Id, args.Level
	local row = Upgrades.ById[id]
	local top = level >= #row.Values
	local height: number = COMPONENT.LabRowHeight
	local frame = Make.fill(FILL, { Name = id, Size = UDim2.new(1, 0, 0, height), LayoutOrder = args.Order }, args.Parent)
	args.Keep({ Destroy = function()
		frame:Destroy()
	end })
	Make.corner(frame, "Medium")
	Make.stroke(frame, "Thin", LINE)
	Make.padding(frame, Theme.Space.M)
	Make.list(frame, "H", Theme.Space.M, { VerticalAlignment = Enum.VerticalAlignment.Center })
	local inner = height - 2 * Theme.Space.M
	local markFill = if level > 0 then MARK else WELL
	local mark = Make.fill(markFill, { Size = UDim2.fromOffset(inner, inner), LayoutOrder = 1 }, frame)
	Make.corner(mark, "Small")
	local glyph = Glyph.new(GLYPHS[id], COMPONENT.GlyphSize.Large, Theme.text("Ink", markFill))
	glyph.AnchorPoint = Vector2.new(0.5, 0.5)
	glyph.Position = UDim2.fromScale(0.5, 0.5)
	glyph.Parent = mark
	local column = Make.frame({ Size = UDim2.fromScale(0, 1), LayoutOrder = 2 }, frame)
	Make.flex(column)
	Make.list(column, "V", Theme.Space.XS, { VerticalAlignment = Enum.VerticalAlignment.Center })
	local titleLine = Make.frame({ Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1 }, column)
	Make.list(titleLine, "H", Theme.Space.S, { VerticalAlignment = Enum.VerticalAlignment.Center })
	Make.label(row.Name, { Size = "Label", Font = "Heading", Text = "Ink", On = FILL }, { LayoutOrder = 1 }, titleLine)
	Make.label(Copy.named(T.Level, { level = Copy.fillNumber(level), max = Copy.fillNumber(#row.Values) }), {
		Size = "Body",
		Font = "Body",
		Text = MUTED,
		On = FILL,
	}, { LayoutOrder = 2 }, titleLine)
	Make.label(T.About[id], { Size = "Body", Font = "Body", Text = "InkSoft", On = FILL }, {
		AutomaticSize = Enum.AutomaticSize.Y,
		Size = UDim2.fromScale(1, 0),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		LayoutOrder = 2,
	}, column)
	local valueLine = Make.frame({ Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 3 }, column)
	Make.list(valueLine, "H", Theme.Space.S, { VerticalAlignment = Enum.VerticalAlignment.Center })
	Make.label(UpgradeRow.shown(id, Formulas.upgradeValue(id, level)), { Size = "Body", Font = "Heading", Text = "Ink", On = FILL }, {
		Name = "Now",
		LayoutOrder = 1,
	}, valueLine)
	if top then
		args.Keep(Chip.new({ Text = T.Top, Glyph = "check", Fill = WELL, Size = "Large", Parent = frame, LayoutOrder = 3, Name = "Top" }))
		return nil
	end
	local arrow = Glyph.new("arrow_right", COMPONENT.GlyphSize.Small, Theme.text("TextGood", FILL))
	arrow.LayoutOrder = 2
	arrow.Parent = valueLine
	Make.label(UpgradeRow.shown(id, Formulas.upgradeValue(id, level + 1)), { Size = "Body", Font = "Heading", Text = "TextGood", On = FILL }, {
		Name = "Next",
		LayoutOrder = 3,
	}, valueLine)
	local price: number = row.Prices[level + 1]
	local tag = args.Keep(PriceTag.new({
		Amount = price,
		Balance = args.Cash,
		ShortOnly = true,
		Parent = frame,
		LayoutOrder = 3,
	}))
	-- The price rides on the button, as on the reference board: a separate pill beside Buy outweighed it (G8.3).
	local button = args.Keep(Button.new({
		Text = PriceTag.format("Cash", price),
		Glyph = PriceTag.glyph("Cash"),
		Variant = "cash",
		Size = "Small",
		Width = COMPONENT.RowPriceButtonWidth,
		Disabled = tag:isShort(),
		Parent = frame,
		LayoutOrder = 4,
		Name = "Buy",
		OnActivated = function()
			args.OnBuy(id, level + 1)
		end,
		OnRefused = function()
			tag:refuse()
		end,
	}))
	table.insert(args.Offers, { Tag = tag, Price = price, Button = button })
	return button.Instance
end

return UpgradeRow

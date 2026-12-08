--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Format = require(Shared.Format)
local Text = require(Shared.Config.Text) :: any
local UI = script.Parent.Parent
local Glyph = require(UI.Glyph)
local Make = require(UI.Make)
local Motion = require(UI.Motion)
local Theme = require(UI.Theme)
local UiSound = require(UI.UiSound)

local PriceTag = {}
PriceTag.__index = PriceTag

export type Currency = "Cash" | "Gems" | "BossTokens" | "FestivalTokens"
export type Props = {
	Currency: Currency?,
	Amount: number,
	Balance: number?,
	MinWidth: number?,
	Plain: boolean?,
	ShortOnly: boolean?,
	Parent: Instance?,
	LayoutOrder: number?,
}

local COMPONENT = Theme.Component
local FILL = "Paper"
local GLYPH: { [string]: string } = { Cash = "coin", Gems = "gem", BossTokens = "token", FestivalTokens = "token" }
local MARK: { [string]: string } = { Cash = "SunDeep", Gems = "VioletDeep", BossTokens = "TealDeep", FestivalTokens = "CoralDeep" }
local SHORT_MARK = "TextMuted"

-- The glyph already names the currency, so the amount carries no "$" of its own.
function PriceTag.format(_currency: Currency, amount: number): string
	return Format.number(amount)
end

function PriceTag.new(props: Props)
	local currency: Currency = props.Currency or "Cash"
	local holder = Make.frame({
		Name = "PriceTag",
		Size = UDim2.fromOffset(0, COMPONENT.PriceTagHeight),
		AutomaticSize = Enum.AutomaticSize.X,
		LayoutOrder = props.LayoutOrder or 0,
	})
	-- A minimum width keeps a column of prices lined up when one of them turns into "Need ... more".
	local root = Make.fill(FILL, {
		Name = "Pill",
		Size = UDim2.new(0, props.MinWidth or 0, 1, 0),
		AutomaticSize = Enum.AutomaticSize.X,
	}, holder)
	Make.corner(root, "Pill")
	local stroke = Make.stroke(root, "Regular", "Ink")
	-- A plain figure has no outline to pad inside, so its right edge sits on the content edge.
	local padding = Make.padding(root, Theme.Space.M, 0, if props.Plain then 0 else Theme.Space.L, 0)
	local list = Make.list(root, "H", Theme.Space.S)
	local glyphSize: number = COMPONENT.GlyphSize.Medium
	local glyph = Glyph.new(GLYPH[currency], glyphSize, Theme.color(MARK[currency]))
	glyph.LayoutOrder = 1
	glyph.Parent = root
	local label = Make.label("", { Size = "Title", Font = "Numbers", Text = "Ink", On = FILL }, { LayoutOrder = 2 }, root)

	local self = setmetatable({
		Instance = holder,
		_pill = root,
		_stroke = stroke,
		_list = list,
		_padding = padding,
		_glyph = glyph,
		_label = label,
		_currency = currency,
		_plain = props.Plain == true,
		_shortOnly = props.ShortOnly == true,
		_short = false,
	}, PriceTag)
	self:set(props.Amount, props.Balance)
	holder.Parent = props.Parent
	return self
end

export type PriceTag = typeof(PriceTag.new({ Amount = 0 }))

function PriceTag.set(self: PriceTag, amount: number, balance: number?)
	local currency = self._currency
	local short = balance ~= nil and balance < amount
	self._short = short
	-- Beside a buy button that shows the price itself, the tag only speaks up to say how much is missing.
	if self._shortOnly then
		self.Instance.Visible = short
	end
	-- Without an outline the figure sits against whatever follows it, so it lines up on the right.
	local bare = short or self._plain
	self._list.HorizontalAlignment = if bare then Enum.HorizontalAlignment.Right else Enum.HorizontalAlignment.Center
	-- With no pill to pad inside, a note left of its column started indented (Tune critic, round 2).
	self._padding.PaddingLeft = UDim.new(0, if bare then 0 else Theme.Space.M)
	if short then
		local missing = Format.numberUp(amount - (balance :: number))
		self._label.Text = Copy.named(Text.Common.NeedMore, { amount = missing })
		self._label.TextSize = Theme.Size.Label
		self._label.TextColor3 = Theme.text("TextBad", FILL)
		-- Short reads as a note, not a control: an outlined pill beside the muted Buy looked tappable and was the loudest thing on screen (G8.3 rounds 2 and 3).
		self._stroke.Enabled = false
		self._pill.BackgroundTransparency = 1
		Glyph.recolor(self._glyph, Theme.color(SHORT_MARK))
	else
		self._label.Text = PriceTag.format(currency, amount)
		self._label.TextSize = Theme.Size.Title
		self._label.TextColor3 = Theme.text("Ink", FILL)
		self._stroke.Enabled = not self._plain
		self._pill.BackgroundTransparency = if self._plain then 1 else 0
		Glyph.recolor(self._glyph, Theme.color(MARK[currency]))
	end
end

function PriceTag.glyph(currency: Currency): string
	return GLYPH[currency]
end

function PriceTag.isShort(self: PriceTag): boolean
	return self._short
end

function PriceTag.refuse(self: PriceTag)
	UiSound.play("error")
	Motion.shake(self._pill)
end

function PriceTag.Destroy(self: PriceTag)
	self.Instance:Destroy()
end

return PriceTag

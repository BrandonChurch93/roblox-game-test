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
	Parent: Instance?,
	LayoutOrder: number?,
}

local COMPONENT = Theme.Component
local FILL = "Paper"
local GLYPH: { [string]: string } = { Cash = "coin", Gems = "gem", BossTokens = "token", FestivalTokens = "token" }
local MARK: { [string]: string } = { Cash = "SunDeep", Gems = "VioletDeep", BossTokens = "TealDeep", FestivalTokens = "CoralDeep" }
local SHORT_MARK = "Danger"

function PriceTag.format(currency: Currency, amount: number): string
	return if currency == "Cash" then Format.cash(amount) else Format.number(amount)
end

function PriceTag.new(props: Props)
	local currency: Currency = props.Currency or "Cash"
	local holder = Make.frame({
		Name = "PriceTag",
		Size = UDim2.fromOffset(0, COMPONENT.PriceTagHeight),
		AutomaticSize = Enum.AutomaticSize.X,
		LayoutOrder = props.LayoutOrder or 0,
	})
	local root = Make.fill(FILL, {
		Name = "Pill",
		Size = UDim2.fromScale(0, 1),
		AutomaticSize = Enum.AutomaticSize.X,
	}, holder)
	Make.corner(root, "Pill")
	local stroke = Make.stroke(root, "Regular", "Ink")
	Make.padding(root, Theme.Space.M, 0, Theme.Space.L, 0)
	Make.list(root, "H", Theme.Space.S)
	local glyphSize: number = COMPONENT.GlyphSize.Medium
	local glyph = Glyph.new(GLYPH[currency], glyphSize, Theme.color(MARK[currency]))
	glyph.LayoutOrder = 1
	glyph.Parent = root
	local label = Make.label("", { Size = "Title", Font = "Numbers", Text = "Ink", On = FILL }, { LayoutOrder = 2 }, root)

	local self = setmetatable({
		Instance = holder,
		_pill = root,
		_stroke = stroke,
		_glyph = glyph,
		_label = label,
		_currency = currency,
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
	if short then
		local missing = PriceTag.format(currency, amount - (balance :: number))
		self._label.Text = Copy.named(Text.Common.NeedMore, { amount = missing })
		self._label.TextSize = Theme.Size.Label
		self._label.TextColor3 = Theme.text("TextBad", FILL)
		self._stroke.Color = Theme.color(SHORT_MARK)
		Glyph.recolor(self._glyph, Theme.color(SHORT_MARK))
	else
		self._label.Text = PriceTag.format(currency, amount)
		self._label.TextSize = Theme.Size.Title
		self._label.TextColor3 = Theme.text("Ink", FILL)
		self._stroke.Color = Theme.color("Ink")
		Glyph.recolor(self._glyph, Theme.color(MARK[currency]))
	end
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

--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Format = require(Shared.Format)
local Text = require(Shared.Config.Text) :: any
local UI = script.Parent.Parent
local Glyph = require(UI.Glyph)
local Make = require(UI.Make)
local Motion = require(UI.Motion)
local Theme = require(UI.Theme)
local IconButton = require(UI.Components.IconButton)

local Wallet = {}
Wallet.__index = Wallet

export type Props = { Parent: Instance?, OnAdd: (() -> ())? }

local HUD = Theme.Hud
local FILL = "Paper"

-- One width for cash, gems and the goal card under them, so the stack reads as one block with one right edge (HUD, loop pass 2).
local function pill(name: string, height: number, order: number, gap: number, parent: Instance): Frame
	local frame = Make.fill(FILL, {
		Name = name,
		Size = UDim2.fromOffset(HUD.StackWidth, height),
		LayoutOrder = order,
	}, parent)
	Make.corner(frame, "Pill")
	Make.stroke(frame, "Regular", "Ink")
	Make.shadow(frame)
	Make.list(frame, "H", gap)
	return frame
end

local function badge(fill: string, size: number, glyphName: string, glyphSize: number, parent: Instance)
	local disc = Make.fill(fill, { Name = "Badge", Size = UDim2.fromOffset(size, size), LayoutOrder = 1 }, parent)
	Make.corner(disc, "Full")
	Make.stroke(disc, "Thin", "Ink")
	local glyph = Glyph.new(glyphName, glyphSize, Theme.textOn(fill))
	glyph.AnchorPoint = Vector2.new(0.5, 0.5)
	glyph.Position = UDim2.fromScale(0.5, 0.5)
	glyph.Parent = disc
end

function Wallet.new(props: Props)
	local root = Make.frame({ Name = "Wallet", AutomaticSize = Enum.AutomaticSize.XY })
	Make.list(root, "V", Theme.Space.M)

	local inset = (HUD.CashHeight - HUD.CoinBadge) / 2
	local cash = pill("Cash", HUD.CashHeight, 1, Theme.Space.L, root)
	Make.padding(cash, inset, 0, Theme.Space.L, 0)
	badge("Sun", HUD.CoinBadge, "coin", Theme.Component.GlyphSize.Medium, cash)
	local lines = Make.frame({ Name = "Lines", AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2 }, cash)
	Make.flex(lines)
	Make.list(lines, "V", 0)
	local amount = Make.label("", { Size = "Headline", Font = "Display", Text = "Ink", On = FILL }, { Name = "Amount", LayoutOrder = 1 }, lines)
	local rate = Make.label("", { Size = "Body", Font = "Numbers", Text = "TextGood", On = FILL }, { Name = "Rate", LayoutOrder = 2, Visible = false }, lines)
	local add = IconButton.new({
		Glyph = "plus",
		Fill = "Mint",
		Size = HUD.PlusSize,
		Shadow = false,
		Name = "Add",
		Parent = cash,
		LayoutOrder = 3,
		OnActivated = props.OnAdd,
	})

	local gemInset = (HUD.GemHeight - HUD.GemBadge) / 2
	local gems = pill("Gems", HUD.GemHeight, 2, Theme.Space.M, root)
	Make.padding(gems, gemInset, 0, Theme.Space.L, 0)
	badge("Violet", HUD.GemBadge, "gem", Theme.Component.GlyphSize.Small, gems)
	local gemAmount = Make.label("", { Size = "Title", Font = "Numbers", Text = "Ink", On = FILL }, { Name = "Amount", LayoutOrder = 2 }, gems)
	Make.flex(gemAmount)

	local self = setmetatable({
		Instance = root,
		Add = add,
		_amount = amount,
		_rate = rate,
		_gems = gemAmount,
		_gemPill = gems,
		_cash = 0,
		_shown = 0,
		_count = nil :: RBXScriptConnection?,
		_first = true,
	}, Wallet)
	self:setCash(0)
	self:setGems(0)
	self._first = true
	root.Parent = props.Parent
	return self
end

export type Wallet = typeof(Wallet.new({}))

function Wallet._stopCount(self: Wallet)
	if self._count then
		self._count:Disconnect()
		self._count = nil
	end
end

function Wallet.setCash(self: Wallet, value: number)
	local from = self._shown
	self._cash = value
	self:_stopCount()
	if self._first or Motion.isReduced() or value <= from then
		self._first = false
		self._shown = value
		self._amount.Text = Format.cash(value)
		return
	end
	local elapsed = 0
	local seconds: number = HUD.CountSeconds
	self._count = RunService.RenderStepped:Connect(function(dt: number)
		elapsed += dt
		local share = math.min(elapsed / seconds, 1)
		local eased = 1 - (1 - share) * (1 - share)
		self._shown = from + (value - from) * eased
		self._amount.Text = Format.cash(math.floor(self._shown))
		if share >= 1 then
			self._shown = value
			self._amount.Text = Format.cash(value)
			self:_stopCount()
		end
	end)
end

function Wallet.setRate(self: Wallet, perSecond: number?)
	if not perSecond or perSecond <= 0 then
		self._rate.Visible = false
		return
	end
	self._rate.Text = Copy.named(Text.Common.Gain, { amount = Format.cashRate(perSecond) })
	self._rate.Visible = true
end

function Wallet.setCompact(self: Wallet, compact: boolean)
	self._gemPill.Visible = not compact
end

function Wallet.setGems(self: Wallet, value: number)
	self._gems.Text = Format.number(value)
end

function Wallet.Destroy(self: Wallet)
	self:_stopCount()
	self.Add:Destroy()
	self.Instance:Destroy()
end

return Wallet

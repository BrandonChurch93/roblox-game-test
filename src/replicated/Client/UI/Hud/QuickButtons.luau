--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Text = require(Shared.Config.Text) :: any
local UI = script.Parent.Parent
local Make = require(UI.Make)
local Theme = require(UI.Theme)
local Glyph = require(UI.Glyph)
local Motion = require(UI.Motion)
local Countdown = require(UI.Components.Countdown)
local IconButton = require(UI.Components.IconButton)
local Ring = require(UI.Components.Ring)
local Tooltip = require(UI.Components.Tooltip)

local QuickButtons = {}
QuickButtons.__index = QuickButtons

export type Props = { Parent: Instance?, OnActivated: (name: string) -> (), Now: (() -> number)? }

type Entry = {
	Name: string,
	Holder: Frame,
	Button: IconButton.IconButton,
	Ring: Ring.Ring,
	Seconds: TextLabel,
	Hint: Frame,
	HintLabel: TextLabel,
	HintGlyph: Frame,
	Hinted: boolean,
	Cooling: boolean,
	Countdown: Countdown.Countdown?,
	Detach: () -> (),
	Shown: boolean,
	Halo: Frame,
	HaloTween: Tween?,
}

local HUD = Theme.Hud
local ITEMS = {
	{ Name = "Bonk", Glyph = "mallet", Fill = "Coral" },
	{ Name = "Valet", Glyph = "key", Fill = "Paper" },
	{ Name = "GoHome", Glyph = "home", Fill = "Paper" },
	{ Name = "GateLock", Glyph = "lock", Fill = "Paper" },
	{ Name = "Reactions", Glyph = "wave", Fill = "Paper" },
}
-- Hidden until the HUD lays them out: Gate Lock shows on your own plot, Reactions only on touch.
local START_HIDDEN: { [string]: boolean } = { GateLock = true, Reactions = true }
local HINT_FILL = "Ink"
local RING = "Teal"
local TRACK = "Sand"

local function refreshHint(entry: Entry)
	local height: number = if entry.Cooling then HUD.CooldownChipSize else HUD.KeyHintSize
	entry.Hint.Size = UDim2.fromOffset(height, height)
	entry.HintLabel.Visible = entry.Hinted
	entry.HintGlyph.Visible = entry.Cooling
	entry.Hint.Visible = entry.Hinted or entry.Cooling
end

function QuickButtons.new(props: Props)
	local size: number = HUD.QuickSize
	local root = Make.frame({ Name = "Quick", Size = UDim2.fromScale(1, 1) })
	local entries: { Entry } = {}
	for index, item in ITEMS do
		local holder = Make.frame({
			Name = item.Name,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(size, size),
			Visible = not START_HIDDEN[item.Name],
		}, root)
		local halo = Make.fill(HUD.AlertHalo.Fill, {
			Name = "Halo",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(size + 2 * HUD.AlertHalo.Px, size + 2 * HUD.AlertHalo.Px),
			BackgroundTransparency = HUD.AlertHalo.High,
			Visible = false,
			ZIndex = 0,
		}, holder)
		Make.corner(halo, "Full")
		local button = IconButton.new({
			Glyph = item.Glyph,
			Fill = item.Fill,
			Size = size,
			Parent = holder,
			Name = "Button",
			OnActivated = function()
				props.OnActivated(item.Name)
			end,
		})
		local ring = Ring.new({
			Size = size - 2 * Theme.Stroke.Regular,
			Weight = HUD.CooldownRingWeight,
			Color = RING,
			Track = TRACK,
			Parent = holder,
		})
		ring.Instance.AnchorPoint = Vector2.new(0.5, 0.5)
		ring.Instance.Position = UDim2.fromScale(0.5, 0.5)
		ring.Instance.Visible = false
		ring.Instance.ZIndex = 3
		local hintSize: number = HUD.KeyHintSize
		local seconds = Make.label("", { Size = "Title", Font = "Numbers", Text = Theme.textOnRole(item.Fill), On = item.Fill }, {
			Name = "Seconds",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			TextXAlignment = Enum.TextXAlignment.Center,
			Visible = false,
			ZIndex = 4,
		}, holder)
		local hint = Make.fill(HINT_FILL, {
			Name = "Hint",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 1),
			Size = UDim2.fromOffset(hintSize, hintSize),
			AutomaticSize = Enum.AutomaticSize.X,
			Visible = false,
			ZIndex = 4,
		}, holder)
		Make.corner(hint, "Small")
		Make.padding(hint, Theme.Space.XS, 0)
		Make.list(hint, "H", Theme.Space.XS, { HorizontalAlignment = Enum.HorizontalAlignment.Center })
		-- A cooling button names itself here: its face holds the seconds.
		local hintGlyph = Glyph.new(item.Glyph, Theme.Component.GlyphSize.Medium, Theme.textOn(HINT_FILL))
		hintGlyph.Visible = false
		hintGlyph.LayoutOrder = 1
		hintGlyph.Parent = hint
		local hintLabel = Make.label("", { Size = "Caption", Font = "Display", Text = Theme.textOnRole(HINT_FILL), On = HINT_FILL }, {
			Size = UDim2.fromScale(0, 1),
			AutomaticSize = Enum.AutomaticSize.X,
			TextXAlignment = Enum.TextXAlignment.Center,
			LayoutOrder = 2,
		}, hint)
		Make.new("UISizeConstraint", { MinSize = Vector2.new(hintSize - 2 * Theme.Space.XS, 0) }, hintLabel)
		local detach = Tooltip.attach(button.Hit, Text.Hud.Quick[item.Name])
		entries[index] = {
			Name = item.Name,
			Holder = holder,
			Button = button,
			Ring = ring,
			Seconds = seconds,
			Hint = hint,
			HintLabel = hintLabel,
			HintGlyph = hintGlyph,
			Hinted = false,
			Cooling = false,
			Countdown = nil,
			Detach = detach,
			Shown = not START_HIDDEN[item.Name],
			Halo = halo,
			HaloTween = nil,
		}
	end
	local self = setmetatable({ Instance = root, _entries = entries, _now = props.Now }, QuickButtons)
	root.Parent = props.Parent
	return self
end

export type QuickButtons = typeof(QuickButtons.new({ OnActivated = function() end }))

function QuickButtons._entry(self: QuickButtons, name: string): Entry
	for _, entry in self._entries do
		if entry.Name == name then
			return entry
		end
	end
	error("QuickButtons: no button named " .. tostring(name), 3)
end

function QuickButtons.setShown(self: QuickButtons, name: string, shown: boolean)
	local entry = self:_entry(name)
	entry.Shown = shown
	entry.Holder.Visible = shown
end

function QuickButtons.shown(self: QuickButtons): { Frame }
	local frames = {}
	for _, entry in self._entries do
		if entry.Shown then
			table.insert(frames, entry.Holder)
		end
	end
	return frames
end

function QuickButtons.setHint(self: QuickButtons, name: string, hint: string?)
	local entry = self:_entry(name)
	entry.Hinted = hint ~= nil
	entry.HintLabel.Text = hint or ""
	refreshHint(entry)
end

function QuickButtons.setCooldown(self: QuickButtons, name: string, endsAt: number?, seconds: number?)
	local entry = self:_entry(name)
	if entry.Countdown then
		entry.Countdown:Destroy()
		entry.Countdown = nil
	end
	local function clear()
		entry.Button:setBlocked(false)
		entry.Button:setGlyphShown(true)
		entry.Ring.Instance.Visible = false
		entry.Seconds.Visible = false
		entry.Cooling = false
		refreshHint(entry)
	end
	if not endsAt or not seconds or seconds <= 0 then
		clear()
		return
	end
	entry.Button:setBlocked(true)
	entry.Button:setGlyphShown(false)
	entry.Ring.Instance.Visible = true
	entry.Seconds.Visible = true
	entry.Cooling = true
	refreshHint(entry)
	entry.Countdown = Countdown.new({
		Label = entry.Seconds,
		EndsAt = endsAt,
		Now = self._now,
		Write = function(clock: string, left: number): string
			return if left >= HUD.CooldownClockFromSeconds then clock else tostring(left)
		end,
		OnTick = function(left: number)
			entry.Ring:set(left / seconds)
		end,
		OnDone = clear,
	})
end

-- A coral halo that breathes around a button the moment calls for (Bonk while your pet is carried off).
function QuickButtons.setAlert(self: QuickButtons, name: string, on: boolean)
	local entry = self:_entry(name)
	if entry.HaloTween then
		entry.HaloTween:Cancel()
		entry.HaloTween = nil
	end
	local halo = HUD.AlertHalo
	entry.Halo.Visible = on
	entry.Halo.BackgroundTransparency = if Motion.isReduced() then halo.Low else halo.High
	if on and not Motion.isReduced() then
		local tween = TweenService:Create(entry.Halo, TweenInfo.new(halo.Seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { BackgroundTransparency = halo.Low })
		tween:Play()
		entry.HaloTween = tween
	end
end

function QuickButtons.hits(self: QuickButtons): { GuiButton }
	local hits: { GuiButton } = {}
	for _, entry in self._entries do
		table.insert(hits, entry.Button.Hit)
	end
	return hits
end

function QuickButtons.Destroy(self: QuickButtons)
	for _, entry in self._entries do
		if entry.Countdown then
			entry.Countdown:Destroy()
		end
		if entry.HaloTween then
			entry.HaloTween:Cancel()
		end
		entry.Detach()
		entry.Ring:Destroy()
		entry.Button:Destroy()
	end
	self.Instance:Destroy()
end

return QuickButtons

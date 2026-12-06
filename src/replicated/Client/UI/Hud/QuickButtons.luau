--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Text = require(Shared.Config.Text) :: any
local UI = script.Parent.Parent
local Make = require(UI.Make)
local Theme = require(UI.Theme)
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
	Wash: Frame,
	Timer: Frame,
	Seconds: TextLabel,
	Hint: Frame,
	HintLabel: TextLabel,
	Hinted: boolean,
	Countdown: Countdown.Countdown?,
	Detach: () -> (),
	Shown: boolean,
}

local HUD = Theme.Hud
local ITEMS = {
	{ Name = "Bonk", Glyph = "mallet", Fill = "Coral" },
	{ Name = "Valet", Glyph = "car", Fill = "Paper" },
	{ Name = "GoHome", Glyph = "home", Fill = "Paper" },
	{ Name = "GateLock", Glyph = "lock", Fill = "Paper" },
}
local HINT_FILL = "Ink"
local TIMER_FILL = "Shade"
local WASH_FILL = "Mist"

function QuickButtons.new(props: Props)
	local size: number = HUD.QuickSize
	local root = Make.frame({ Name = "Quick", Size = UDim2.fromScale(1, 1) })
	local entries: { Entry } = {}
	for index, item in ITEMS do
		local holder = Make.frame({
			Name = item.Name,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(size, size),
			Visible = item.Name ~= "GateLock",
		}, root)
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
		local wash = Make.fill(WASH_FILL, {
			Name = "Wash",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = HUD.CooldownWashTransparency,
			Visible = false,
			ZIndex = 2,
		}, holder)
		Make.corner(wash, "Full")
		local ring = Ring.new({ Size = size, Weight = HUD.CooldownRingWeight, Color = "Teal", NoTrack = true, Parent = holder })
		ring.Instance.Visible = false
		ring.Instance.ZIndex = 3
		local hintSize: number = HUD.KeyHintSize
		local timer = Make.fill(TIMER_FILL, {
			Name = "Timer",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 1),
			Size = UDim2.fromOffset(hintSize, hintSize),
			AutomaticSize = Enum.AutomaticSize.X,
			Visible = false,
			ZIndex = 4,
		}, holder)
		Make.corner(timer, "Pill")
		Make.padding(timer, Theme.Space.S, 0)
		local seconds = Make.label("", { Size = "Caption", Font = "Numbers", Text = Theme.textOnRole(TIMER_FILL), On = TIMER_FILL }, {
			Name = "Seconds",
			Size = UDim2.fromScale(0, 1),
			AutomaticSize = Enum.AutomaticSize.X,
			TextXAlignment = Enum.TextXAlignment.Center,
		}, timer)
		Make.new("UISizeConstraint", { MinSize = Vector2.new(hintSize - 2 * Theme.Space.S, 0) }, seconds)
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
		local hintLabel = Make.label("", { Size = "Caption", Font = "Display", Text = Theme.textOnRole(HINT_FILL), On = HINT_FILL }, {
			Size = UDim2.fromScale(0, 1),
			AutomaticSize = Enum.AutomaticSize.X,
			TextXAlignment = Enum.TextXAlignment.Center,
		}, hint)
		Make.new("UISizeConstraint", { MinSize = Vector2.new(hintSize - 2 * Theme.Space.XS, 0) }, hintLabel)
		local detach = Tooltip.attach(button.Hit, Text.Hud.Quick[item.Name])
		entries[index] = {
			Name = item.Name,
			Holder = holder,
			Button = button,
			Ring = ring,
			Wash = wash,
			Timer = timer,
			Seconds = seconds,
			Hint = hint,
			HintLabel = hintLabel,
			Hinted = false,
			Countdown = nil,
			Detach = detach,
			Shown = item.Name ~= "GateLock",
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
	entry.Hint.Visible = entry.Hinted and not entry.Timer.Visible
	entry.HintLabel.Text = hint or ""
end

function QuickButtons.setCooldown(self: QuickButtons, name: string, endsAt: number?, seconds: number?)
	local entry = self:_entry(name)
	if entry.Countdown then
		entry.Countdown:Destroy()
		entry.Countdown = nil
	end
	local function clear()
		entry.Button:setBlocked(false)
		entry.Wash.Visible = false
		entry.Ring.Instance.Visible = false
		entry.Timer.Visible = false
		entry.Hint.Visible = entry.Hinted
	end
	if not endsAt or not seconds or seconds <= 0 then
		clear()
		return
	end
	entry.Button:setBlocked(true)
	entry.Wash.Visible = true
	entry.Ring.Instance.Visible = true
	entry.Timer.Visible = true
	entry.Hint.Visible = false
	entry.Countdown = Countdown.new({
		Label = entry.Seconds,
		EndsAt = endsAt,
		Now = self._now,
		Write = function(_clock: string, left: number): string
			return tostring(left)
		end,
		OnTick = function(left: number)
			entry.Ring:set(left / seconds)
		end,
		OnDone = clear,
	})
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
		entry.Detach()
		entry.Ring:Destroy()
		entry.Button:Destroy()
	end
	self.Instance:Destroy()
end

return QuickButtons

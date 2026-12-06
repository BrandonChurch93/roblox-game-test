--!strict
local UI = script.Parent.Parent
local Glyph = require(UI.Glyph)
local Make = require(UI.Make)
local Theme = require(UI.Theme)
local Countdown = require(UI.Components.Countdown)
local ProgressBar = require(UI.Components.ProgressBar)

local Tracker = {}
Tracker.__index = Tracker

export type Props = { Parent: Instance?, LayoutOrder: number?, Now: (() -> number)? }
export type Data = {
	Glyph: string,
	Title: string,
	Detail: string?,
	Progress: number?,
	EndsAt: number?,
	Write: ((clock: string) -> string)?,
}

local HUD = Theme.Hud
local FILL = "Paper"
local MARK = "TealDeep"

function Tracker.new(props: Props)
	local pad = Theme.Space.M
	local glyphSize: number = Theme.Component.GlyphSize.Large
	local root = Make.fill(FILL, {
		Name = "Tracker",
		Size = UDim2.fromOffset(HUD.TrackerWidth.Card, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = props.LayoutOrder or 0,
		Visible = false,
	})
	Make.corner(root, "Medium")
	Make.stroke(root, "Regular", "Ink")
	Make.shadow(root)
	Make.padding(root, Theme.Space.L, pad)
	Make.list(root, "V", Theme.Space.S)
	local top = Make.frame({ Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1 }, root)
	Make.list(top, "H", Theme.Space.M)
	local holder = Make.frame({ Name = "Glyph", Size = UDim2.fromOffset(glyphSize, glyphSize), LayoutOrder = 1 }, top)
	local lines = Make.frame({ Size = UDim2.fromScale(0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2 }, top)
	Make.flex(lines)
	Make.list(lines, "V", 0)
	local title = Make.label("", { Size = "Label", Font = "Heading", Text = "Ink", On = FILL }, {
		AutomaticSize = Enum.AutomaticSize.Y,
		Size = UDim2.fromScale(1, 0),
		TextTruncate = Enum.TextTruncate.AtEnd,
		LayoutOrder = 1,
	}, lines)
	local detail = Make.label("", { Size = "Caption", Font = "Body", Text = "InkSoft", On = FILL }, {
		AutomaticSize = Enum.AutomaticSize.Y,
		Size = UDim2.fromScale(1, 0),
		TextTruncate = Enum.TextTruncate.AtEnd,
		LayoutOrder = 2,
	}, lines)
	local clock = Make.label("", { Size = "Title", Font = "Numbers", Text = "Ink", On = FILL }, {
		Size = UDim2.fromOffset(0, glyphSize),
		AutomaticSize = Enum.AutomaticSize.X,
		LayoutOrder = 3,
		Visible = false,
	}, top)
	local bar = ProgressBar.new({ Height = HUD.GoalBarHeight, Parent = root, LayoutOrder = 2 })

	local self = setmetatable({
		Instance = root,
		_now = props.Now,
		_holder = holder,
		_glyph = nil :: Frame?,
		_glyphName = "",
		_title = title,
		_detail = detail,
		_clock = clock,
		_bar = bar,
		_countdown = nil :: Countdown.Countdown?,
	}, Tracker)
	root.Parent = props.Parent
	return self
end

export type Tracker = typeof(Tracker.new({}))

function Tracker.setSheet(self: Tracker, sheet: boolean)
	local width: number = if sheet then HUD.TrackerWidth.Sheet else HUD.TrackerWidth.Card
	self.Instance.Size = UDim2.fromOffset(width, 0)
end

function Tracker.set(self: Tracker, data: Data?)
	if self._countdown then
		self._countdown:Destroy()
		self._countdown = nil
	end
	if not data then
		self.Instance.Visible = false
		return
	end
	if data.Glyph ~= self._glyphName then
		if self._glyph then
			self._glyph:Destroy()
		end
		local glyph = Glyph.new(data.Glyph, Theme.Component.GlyphSize.Large, Theme.color(MARK))
		glyph.Parent = self._holder
		self._glyph = glyph
		self._glyphName = data.Glyph
	end
	self._title.Text = data.Title
	self._detail.Visible = data.Detail ~= nil
	self._detail.Text = data.Detail or ""
	self._clock.Visible = data.EndsAt ~= nil
	if data.EndsAt then
		self._countdown = Countdown.new({ Label = self._clock, EndsAt = data.EndsAt, Now = self._now, Write = data.Write })
	end
	self._bar.Instance.Visible = data.Progress ~= nil
	if data.Progress then
		if self.Instance.Visible then
			self._bar:set(data.Progress)
		else
			self._bar:snap(data.Progress)
		end
	end
	self.Instance.Visible = true
end

function Tracker.Destroy(self: Tracker)
	if self._countdown then
		self._countdown:Destroy()
	end
	self.Instance:Destroy()
end

return Tracker

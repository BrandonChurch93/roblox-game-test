--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Format = require(ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared"):WaitForChild("Format"))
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
	-- A clock that counts up from this server time, to the hundredth: the race timer.
	Since: number?,
	Write: ((clock: string) -> string)?,
}

local function serverNow(): number
	return workspace:GetServerTimeNow()
end

type Look = { Width: number, Glyph: number, PadX: number, PadY: number, Gap: number, Detail: boolean }

local HUD = Theme.Hud
local FILL = "Paper"
local MARK = "TealDeep"
local CARD: Look = {
	Width = HUD.TrackerWidth.Card,
	Glyph = Theme.Component.GlyphSize.Large,
	PadX = Theme.Space.L,
	PadY = Theme.Space.M,
	Gap = Theme.Space.S,
	Detail = true,
}
-- A phone has a third of the height: one line, and the detail waits for a larger screen.
local SHEET: Look = {
	Width = HUD.TrackerWidth.Sheet,
	Glyph = Theme.Component.GlyphSize.Medium,
	PadX = Theme.Space.M,
	PadY = Theme.Space.S,
	Gap = Theme.Space.XS,
	Detail = false,
}

function Tracker.new(props: Props)
	local look = CARD
	local root = Make.fill(FILL, {
		Name = "Tracker",
		Size = UDim2.fromOffset(look.Width, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = props.LayoutOrder or 0,
		Visible = false,
	})
	Make.corner(root, "Medium")
	Make.stroke(root, "Regular", "Ink")
	Make.shadow(root)
	local padding = Make.padding(root, look.PadX, look.PadY)
	local list = Make.list(root, "V", look.Gap)
	local top = Make.frame({ Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1 }, root)
	Make.list(top, "H", Theme.Space.M)
	local holder = Make.frame({ Name = "Glyph", Size = UDim2.fromOffset(look.Glyph, look.Glyph), LayoutOrder = 1 }, top)
	local lines = Make.frame({ Size = UDim2.fromScale(0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2 }, top)
	Make.flex(lines)
	Make.list(lines, "V", 0)
	-- The title is the objective and names a pet and a resident, so a long one wraps rather than losing its end.
	local title = Make.label("", { Size = "Label", Font = "Heading", Text = "Ink", On = FILL }, {
		AutomaticSize = Enum.AutomaticSize.Y,
		Size = UDim2.fromScale(1, 0),
		TextWrapped = true,
		LayoutOrder = 1,
	}, lines)
	local detail = Make.label("", { Size = "Caption", Font = "Body", Text = "InkSoft", On = FILL }, {
		AutomaticSize = Enum.AutomaticSize.Y,
		Size = UDim2.fromScale(1, 0),
		TextTruncate = Enum.TextTruncate.AtEnd,
		LayoutOrder = 2,
	}, lines)
	-- At least the glyph's height, and taller when the clock's own line is: on a phone the glyph is smaller than the text.
	local clock = Make.label("", { Size = "Title", Font = "Numbers", Text = "Ink", On = FILL }, {
		Size = UDim2.fromOffset(0, look.Glyph),
		AutomaticSize = Enum.AutomaticSize.XY,
		LayoutOrder = 3,
		Visible = false,
	}, top)
	local bar = ProgressBar.new({ Height = HUD.GoalBarHeight, Parent = root, LayoutOrder = 2 })

	local self = setmetatable({
		Instance = root,
		_now = props.Now,
		_look = look,
		_padding = padding,
		_list = list,
		_holder = holder,
		_glyph = nil :: Frame?,
		_glyphName = "",
		_title = title,
		_detail = detail,
		_clock = clock,
		_bar = bar,
		_data = nil :: Data?,
		_countdown = nil :: Countdown.Countdown?,
		_ticker = nil :: RBXScriptConnection?,
	}, Tracker)
	root.Parent = props.Parent
	return self
end

export type Tracker = typeof(Tracker.new({}))

function Tracker.setSheet(self: Tracker, sheet: boolean)
	local look = if sheet then SHEET else CARD
	if look == self._look then
		return
	end
	self._look = look
	self.Instance.Size = UDim2.fromOffset(look.Width, 0)
	self._padding.PaddingLeft = UDim.new(0, look.PadX)
	self._padding.PaddingRight = UDim.new(0, look.PadX)
	self._padding.PaddingTop = UDim.new(0, look.PadY)
	self._padding.PaddingBottom = UDim.new(0, look.PadY)
	self._list.Padding = UDim.new(0, look.Gap)
	self._holder.Size = UDim2.fromOffset(look.Glyph, look.Glyph)
	self._clock.Size = UDim2.fromOffset(0, look.Glyph)
	self._glyphName = ""
	if self._data then
		self:set(self._data)
	end
end

function Tracker.set(self: Tracker, data: Data?)
	if self._countdown then
		self._countdown:Destroy()
		self._countdown = nil
	end
	if self._ticker then
		self._ticker:Disconnect()
		self._ticker = nil
	end
	self._data = data
	if not data then
		self.Instance.Visible = false
		return
	end
	local look = self._look
	if data.Glyph ~= self._glyphName then
		if self._glyph then
			self._glyph:Destroy()
		end
		local glyph = Glyph.new(data.Glyph, look.Glyph, Theme.color(MARK))
		glyph.Parent = self._holder
		self._glyph = glyph
		self._glyphName = data.Glyph
	end
	self._title.Text = data.Title
	self._detail.Visible = look.Detail and data.Detail ~= nil
	self._detail.Text = data.Detail or ""
	self._clock.Visible = data.EndsAt ~= nil or data.Since ~= nil
	if data.EndsAt then
		self._countdown = Countdown.new({ Label = self._clock, EndsAt = data.EndsAt, Now = self._now, Write = data.Write })
	elseif data.Since then
		local since = data.Since
		local now = self._now or serverNow
		local clock = self._clock
		local function tick()
			clock.Text = Format.raceTime(now() - since)
		end
		tick()
		self._ticker = RunService.Heartbeat:Connect(tick)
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
	if self._ticker then
		self._ticker:Disconnect()
	end
	self.Instance:Destroy()
end

return Tracker

--!strict
local UI = script.Parent.Parent
local Glyph = require(UI.Glyph)
local Make = require(UI.Make)
local Motion = require(UI.Motion)
local Theme = require(UI.Theme)
local Countdown = require(UI.Components.Countdown)

local EventStrip = {}
EventStrip.__index = EventStrip

-- Gap and QueueMax pace the feed: one line every Gap seconds, at most QueueMax waiting, the oldest dropped.
export type Props = { Parent: Instance?, Now: (() -> number)?, Gap: number?, QueueMax: number? }

type Notice = { Frame: Frame, Token: number }

local HUD = Theme.Hud
local COMPONENT = Theme.Component
local STRIP = "Shade"
local CHIP = "VioletDeep"
local RESULT_GLYPH = "trophy"
local RESULT_GLYPH_ROLE = "Sun"

local function strip(name: string, order: number, textSize: string, font: Theme.FontRole, parent: Instance): (Frame, TextLabel)
	local frame = Make.fill(STRIP, {
		Name = name,
		BackgroundTransparency = Theme.TextStripTransparency,
		Size = UDim2.fromOffset(0, HUD.StripHeight),
		AutomaticSize = Enum.AutomaticSize.X,
		LayoutOrder = order,
		Visible = false,
	}, parent)
	Make.corner(frame, "Pill")
	Make.padding(frame, Theme.Space.L, 0)
	local label = Make.label("", { Size = textSize, Font = font, Text = Theme.textOnRole(STRIP), On = STRIP }, {
		Size = UDim2.fromScale(0, 1),
		AutomaticSize = Enum.AutomaticSize.X,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, frame)
	Make.new("UISizeConstraint", { Name = "Limit", MaxSize = Vector2.new(HUD.StripMaxWidth, HUD.StripHeight) }, label)
	return frame, label
end

function EventStrip.new(props: Props)
	local root = Make.frame({ Name = "EventStrip", AutomaticSize = Enum.AutomaticSize.XY })
	Make.list(root, "V", Theme.Space.S, { HorizontalAlignment = Enum.HorizontalAlignment.Center })

	local chipHeight: number = COMPONENT.ChipHeight.Medium + Theme.Space.XS
	local chip = Make.fill(CHIP, {
		Name = "Warning",
		Size = UDim2.fromOffset(0, chipHeight),
		AutomaticSize = Enum.AutomaticSize.X,
		LayoutOrder = 1,
		Visible = false,
	}, root)
	Make.corner(chip, "Pill")
	Make.stroke(chip, "Thin", "Ink")
	Make.padding(chip, Theme.Space.M, 0, Theme.Space.L, 0)
	Make.list(chip, "H", Theme.Space.S)
	local chipText = Theme.textOn(CHIP)
	local clock = Glyph.new("clock", COMPONENT.GlyphSize.Small, chipText)
	clock.LayoutOrder = 1
	clock.Parent = chip
	local chipLabel = Make.label("", { Size = "Label", Font = "Heading", Color = chipText }, {
		LayoutOrder = 2,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, chip)
	Make.new("UISizeConstraint", { Name = "Limit", MaxSize = Vector2.new(HUD.StripMaxWidth, chipHeight) }, chipLabel)

	local zone, zoneLabel = strip("Zone", 2, "Title", "Display", root)
	zone.Size = UDim2.fromOffset(0, HUD.StripHeight + Theme.Space.M)
	local objective, objectiveLabel = strip("Objective", 3, "Body", "Heading", root)
	-- The result line is the objective strip's shape with a trophy ahead of the words, so an ended event reads apart from a running one.
	local result, resultLabel = strip("Result", 4, "Body", "Heading", root)
	resultLabel.LayoutOrder = 2
	Make.list(result, "H", Theme.Space.S, { VerticalAlignment = Enum.VerticalAlignment.Center })
	local trophy = Glyph.new(RESULT_GLYPH, COMPONENT.GlyphSize.Small, Theme.color(RESULT_GLYPH_ROLE))
	trophy.LayoutOrder = 1
	trophy.Parent = result
	local feed = Make.frame({ Name = "Feed", AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = 5 }, root)
	Make.list(feed, "V", Theme.Space.XS, { HorizontalAlignment = Enum.HorizontalAlignment.Center })

	local self = setmetatable({
		Instance = root,
		_now = props.Now,
		_chip = chip,
		_chipLabel = chipLabel,
		_countdown = nil :: Countdown.Countdown?,
		_zone = zone,
		_zoneLabel = zoneLabel,
		_zoneToken = 0,
		_objective = objective,
		_objectiveLabel = objectiveLabel,
		_result = result,
		_resultLabel = resultLabel,
		_feed = feed,
		_notices = {} :: { Notice },
		_noticeToken = 0,
		_queue = {} :: { string },
		_gap = props.Gap or 0,
		_queueMax = props.QueueMax or math.huge,
		_nextShowAt = 0,
		_draining = false,
		_limits = { zoneLabel, objectiveLabel } :: { TextLabel },
		_resultInset = COMPONENT.GlyphSize.Small + Theme.Space.S,
		_chipInset = COMPONENT.GlyphSize.Small + Theme.Space.S + Theme.Space.M - Theme.Space.L,
		_maxWidth = HUD.StripMaxWidth :: number,
	}, EventStrip)
	root.Parent = props.Parent
	return self
end

export type EventStrip = typeof(EventStrip.new({}))

function EventStrip.setMaxWidth(self: EventStrip, width: number)
	self._maxWidth = math.min(width, HUD.StripMaxWidth) - 2 * Theme.Space.L
	for _, label in self._limits do
		local limit = label:FindFirstChild("Limit") :: UISizeConstraint?
		if limit then
			limit.MaxSize = Vector2.new(self._maxWidth, limit.MaxSize.Y)
		end
	end
	for _, notice in self._notices do
		local limit = notice.Frame:FindFirstChild("Limit", true) :: UISizeConstraint?
		if limit then
			limit.MaxSize = Vector2.new(self._maxWidth, limit.MaxSize.Y)
		end
	end
	local chipLimit = self._chipLabel:FindFirstChild("Limit") :: UISizeConstraint?
	if chipLimit then
		chipLimit.MaxSize = Vector2.new(math.max(0, self._maxWidth - self._chipInset), chipLimit.MaxSize.Y)
	end
	local resultLimit = self._resultLabel:FindFirstChild("Limit") :: UISizeConstraint?
	if resultLimit then
		resultLimit.MaxSize = Vector2.new(math.max(0, self._maxWidth - self._resultInset), resultLimit.MaxSize.Y)
	end
end

function EventStrip.showZone(self: EventStrip, name: string)
	self._zoneToken += 1
	local mine = self._zoneToken
	self._zoneLabel.Text = name
	self._zone.Visible = true
	self._zone.BackgroundTransparency = Theme.TextStripTransparency
	self._zoneLabel.TextTransparency = 0
	task.delay(HUD.ZoneSeconds, function()
		if self._zoneToken ~= mine or self._zone.Parent == nil then
			return
		end
		Motion.tween(self._zoneLabel, Theme.Motion.Base, { TextTransparency = 1 })
		local tween = Motion.tween(self._zone, Theme.Motion.Base, { BackgroundTransparency = 1 })
		tween.Completed:Once(function()
			if self._zoneToken == mine then
				self._zone.Visible = false
			end
		end)
	end)
end

-- write turns the clock text into the full line, so the words stay in Config.
function EventStrip.setWarning(self: EventStrip, endsAt: number?, write: ((clock: string) -> string)?)
	if self._countdown then
		self._countdown:Destroy()
		self._countdown = nil
	end
	if not endsAt then
		self._chip.Visible = false
		return
	end
	self._chip.Visible = true
	self._countdown = Countdown.new({
		Label = self._chipLabel,
		EndsAt = endsAt,
		Now = self._now,
		Write = write,
		OnDone = function()
			self._chip.Visible = false
		end,
	})
end

function EventStrip.setObjective(self: EventStrip, text: string?)
	self._objective.Visible = text ~= nil
	if text then
		self._objectiveLabel.Text = text
	end
end

function EventStrip.setResult(self: EventStrip, text: string?)
	self._result.Visible = text ~= nil
	if text then
		self._resultLabel.Text = text
	end
end

local function show(self: EventStrip, text: string)
	self._noticeToken += 1
	local token = self._noticeToken
	local frame, label = strip("Notice", token, "Body", "Heading", self._feed)
	label.Text = text
	local limit = label:FindFirstChild("Limit") :: UISizeConstraint?
	if limit then
		limit.MaxSize = Vector2.new(self._maxWidth, limit.MaxSize.Y)
	end
	frame.Visible = true
	table.insert(self._notices, { Frame = frame, Token = token })
	while #self._notices > HUD.FeedLines do
		local oldest = table.remove(self._notices, 1) :: Notice
		oldest.Frame:Destroy()
	end
	task.delay(HUD.FeedSeconds, function()
		for index, notice in self._notices do
			if notice.Token == token then
				table.remove(self._notices, index)
				notice.Frame:Destroy()
				break
			end
		end
	end)
end

local function drain(self: EventStrip)
	if self._draining or self.Instance.Parent == nil then
		return
	end
	local wait = self._nextShowAt - os.clock()
	if wait > 0 then
		self._draining = true
		task.delay(wait, function()
			self._draining = false
			drain(self)
		end)
		return
	end
	local text = table.remove(self._queue, 1)
	if not text then
		return
	end
	show(self, text)
	self._nextShowAt = os.clock() + self._gap
	if #self._queue > 0 then
		drain(self)
	end
end

function EventStrip.pushNotice(self: EventStrip, text: string)
	table.insert(self._queue, text)
	while #self._queue > self._queueMax do
		table.remove(self._queue, 1)
	end
	drain(self)
end

export type BoostLine = { Text: string, Thanks: string?, Sent: string?, OnThanks: (() -> ())? }

-- A server boost's announcement: its own line under the feed, held for `BoostAnnounceSeconds`, with a thank you
-- button for everyone but the buyer. A newer announcement replaces it.
function EventStrip.showBoost(self: EventStrip, line: BoostLine)
	local old = self.Instance:FindFirstChild("Boost")
	if old then
		old:Destroy()
	end
	local frame, label = strip("Boost", 6, "Body", "Heading", self.Instance)
	frame.Visible = true
	label.Text = line.Text
	label.LayoutOrder = 1
	local limit = label:FindFirstChild("Limit") :: UISizeConstraint?
	local extra = 0
	Make.list(frame, "H", Theme.Space.M, { VerticalAlignment = Enum.VerticalAlignment.Center })
	if line.OnThanks and line.Thanks then
		local fill = "Sun"
		local buttonHeight = HUD.StripHeight - Theme.Space.XS * 2
		local button = Make.hit({
			Name = "Thanks",
			Size = UDim2.fromOffset(0, buttonHeight),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 0,
			BackgroundColor3 = Theme.color(fill),
			LayoutOrder = 2,
		}, frame)
		Make.corner(button, "Pill")
		Make.padding(button, Theme.Space.M, 0)
		Make.list(button, "H", Theme.Space.XS, { VerticalAlignment = Enum.VerticalAlignment.Center })
		local heart = Glyph.new("heart", COMPONENT.GlyphSize.Small, Theme.textOn(fill))
		heart.LayoutOrder = 1
		heart.Parent = button
		local word = Make.label(line.Thanks, { Size = "Label", Font = "Heading", Color = Theme.textOn(fill) }, { LayoutOrder = 2 }, button)
		local sent = false
		local onThanks = line.OnThanks
		button.Activated:Connect(function()
			if sent then
				return
			end
			sent = true
			word.Text = line.Sent or line.Thanks
			button.BackgroundColor3 = Theme.color("Mint")
			onThanks()
		end)
		extra = Theme.Space.M + 2 * Theme.Space.M + COMPONENT.GlyphSize.Small + Theme.Space.XS + Theme.Size.Label * 4
	end
	if limit then
		limit.MaxSize = Vector2.new(math.max(0, self._maxWidth - extra), limit.MaxSize.Y)
	end
	task.delay(HUD.BoostAnnounceSeconds, function()
		if frame.Parent then
			frame:Destroy()
		end
	end)
end

function EventStrip.queued(self: EventStrip): number
	return #self._queue
end

function EventStrip.Destroy(self: EventStrip)
	if self._countdown then
		self._countdown:Destroy()
	end
	table.clear(self._queue)
	self.Instance:Destroy()
end

return EventStrip

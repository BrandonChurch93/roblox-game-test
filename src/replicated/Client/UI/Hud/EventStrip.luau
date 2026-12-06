--!strict
local UI = script.Parent.Parent
local Glyph = require(UI.Glyph)
local Make = require(UI.Make)
local Motion = require(UI.Motion)
local Theme = require(UI.Theme)
local Countdown = require(UI.Components.Countdown)

local EventStrip = {}
EventStrip.__index = EventStrip

export type Props = { Parent: Instance?, Now: (() -> number)? }

type Notice = { Frame: Frame, Token: number }

local HUD = Theme.Hud
local COMPONENT = Theme.Component
local STRIP = "Shade"
local CHIP = "VioletDeep"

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
	local feed = Make.frame({ Name = "Feed", AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = 4 }, root)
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
		_feed = feed,
		_notices = {} :: { Notice },
		_noticeToken = 0,
		_limits = { zoneLabel, objectiveLabel } :: { TextLabel },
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

function EventStrip.pushNotice(self: EventStrip, text: string)
	self._noticeToken += 1
	local token = self._noticeToken
	local frame, label = strip("Notice", token, "Caption", "Heading", self._feed)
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

function EventStrip.Destroy(self: EventStrip)
	if self._countdown then
		self._countdown:Destroy()
	end
	self.Instance:Destroy()
end

return EventStrip

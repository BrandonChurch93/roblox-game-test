--!strict
local UI = script.Parent.Parent
local Glyph = require(UI.Glyph)
local Make = require(UI.Make)
local Theme = require(UI.Theme)
local Countdown = require(UI.Components.Countdown)

local BoostChips = {}
BoostChips.__index = BoostChips

export type Boost = { Id: string, Glyph: string, Fill: string, EndsAt: number }
export type Props = { Parent: Instance?, Now: (() -> number)? }

type Entry = { Frame: Frame, Countdown: Countdown.Countdown, EndsAt: number }

local HUD = Theme.Hud
local COMPONENT = Theme.Component
local BUTTON_ONLY_FILL = "Violet"
local CHIP_FILL_FOR_BUTTON_ONLY = "VioletDeep"

function BoostChips.new(props: Props)
	local root = Make.frame({ Name = "Boosts", AutomaticSize = Enum.AutomaticSize.XY })
	local list = Make.list(root, "V", Theme.Space.S, { HorizontalAlignment = Enum.HorizontalAlignment.Right })
	local self = setmetatable({
		Instance = root,
		_list = list,
		_now = props.Now,
		_entries = {} :: { [string]: Entry },
	}, BoostChips)
	root.Parent = props.Parent
	return self
end

export type BoostChips = typeof(BoostChips.new({}))

function BoostChips.setDirection(self: BoostChips, direction: "H" | "V")
	self._list.FillDirection = if direction == "H" then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical
	self._list.VerticalAlignment = Enum.VerticalAlignment.Top
	self._list.ItemLineAlignment = if direction == "V" then Enum.ItemLineAlignment.Stretch else Enum.ItemLineAlignment.Automatic
end

function BoostChips._remove(self: BoostChips, id: string)
	local entry = self._entries[id]
	if entry then
		self._entries[id] = nil
		entry.Countdown:Destroy()
		entry.Frame:Destroy()
	end
end

function BoostChips.set(self: BoostChips, boosts: { Boost })
	local wanted: { [string]: boolean } = {}
	for index, boost in boosts do
		if index > HUD.BoostMax then
			break
		end
		wanted[boost.Id] = true
		local existing = self._entries[boost.Id]
		if existing then
			existing.Frame.LayoutOrder = index
			if existing.EndsAt ~= boost.EndsAt then
				existing.EndsAt = boost.EndsAt
				existing.Countdown:setEnd(boost.EndsAt)
			end
			continue
		end
		local fill = if boost.Fill == BUTTON_ONLY_FILL then CHIP_FILL_FOR_BUTTON_ONLY else boost.Fill
		local textColor = Theme.textOn(fill)
		local frame = Make.fill(fill, {
			Name = boost.Id,
			Size = UDim2.fromOffset(0, COMPONENT.ChipHeight.Medium),
			AutomaticSize = Enum.AutomaticSize.X,
			LayoutOrder = index,
		}, self.Instance)
		Make.corner(frame, "Pill")
		Make.stroke(frame, "Thin", "Ink")
		Make.padding(frame, Theme.Space.M, 0)
		Make.list(frame, "H", Theme.Space.XS, { HorizontalAlignment = Enum.HorizontalAlignment.Center })
		local glyph = Glyph.new(boost.Glyph, COMPONENT.GlyphSize.Small, textColor)
		glyph.LayoutOrder = 1
		glyph.Parent = frame
		local label = Make.label("", { Size = "Body", Font = "Numbers", Color = textColor }, { LayoutOrder = 2 }, frame)
		local id = boost.Id
		local countdown = Countdown.new({
			Label = label,
			EndsAt = boost.EndsAt,
			Now = self._now,
			OnDone = function()
				self:_remove(id)
			end,
		})
		self._entries[id] = { Frame = frame, Countdown = countdown, EndsAt = boost.EndsAt }
	end
	for id in self._entries do
		if not wanted[id] then
			self:_remove(id)
		end
	end
end

function BoostChips.count(self: BoostChips): number
	local count = 0
	for _ in self._entries do
		count += 1
	end
	return count
end

function BoostChips.Destroy(self: BoostChips)
	for id in self._entries do
		self:_remove(id)
	end
	self.Instance:Destroy()
end

return BoostChips

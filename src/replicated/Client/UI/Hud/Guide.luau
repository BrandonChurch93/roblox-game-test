--!strict
local UI = script.Parent.Parent
local Glyph = require(UI.Glyph)
local Make = require(UI.Make)
local Motion = require(UI.Motion)
local Theme = require(UI.Theme)

local Guide = {}
Guide.__index = Guide

export type Props = { Parent: Instance?, LayoutOrder: number? }
export type ItemState = "done" | "current" | "next"
export type Item = { Text: string, State: ItemState }
export type Data = { Items: { Item }, Line: string }

local HUD = Theme.Hud
local COMPONENT = Theme.Component
local FILL = "Paper"
local DONE = "Mint"
local NEXT = "Sand"
local MARK = "TealDeep"
local LINE_GLYPH = "pin"
local CHECK_GLYPH = "check"

function Guide.new(props: Props)
	local root = Make.fill(FILL, {
		Name = "Guide",
		Size = UDim2.fromOffset(HUD.TrackerWidth.Card, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = props.LayoutOrder or 0,
		Visible = false,
	})
	Make.corner(root, "Medium")
	Make.stroke(root, "Regular", "Ink")
	Make.shadow(root)
	local padding = Make.padding(root, Theme.Space.L, Theme.Space.M)
	Make.list(root, "V", Theme.Space.S)
	local checklist = Make.frame({
		Name = "Checklist",
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = 1,
	}, root)
	local row = Make.frame({ Name = "Line", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2 }, root)
	Make.list(row, "H", Theme.Space.S, { VerticalAlignment = Enum.VerticalAlignment.Center })
	local pin = Glyph.new(LINE_GLYPH, COMPONENT.GlyphSize.Medium, Theme.color(MARK))
	pin.LayoutOrder = 1
	pin.Parent = row
	local line = Make.label("", { Size = "Label", Font = "Heading", Text = "Ink", On = FILL }, {
		Size = UDim2.fromScale(0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		TextWrapped = true,
		LayoutOrder = 2,
	}, row)
	Make.flex(line)
	local scale = Make.scale(root)
	local self = setmetatable({
		Instance = root,
		_padding = padding,
		_checklist = checklist,
		_line = line,
		_scale = scale,
		_key = "",
		_lineText = "",
	}, Guide)
	root.Parent = props.Parent
	return self
end

export type Guide = typeof(Guide.new({}))

local function mark(state: ItemState, parent: Instance)
	local size: number = HUD.GuideMark
	local fill = if state == "done" then DONE elseif state == "current" then FILL else NEXT
	local disc = Make.fill(fill, { Name = "Mark", Size = UDim2.fromOffset(size, size), LayoutOrder = 1 }, parent)
	Make.corner(disc, "Full")
	if state == "done" then
		Make.stroke(disc, "Thin", "Ink")
		local check = Glyph.new(CHECK_GLYPH, COMPONENT.GlyphSize.Tiny, Theme.text("Ink", DONE))
		check.AnchorPoint = Vector2.new(0.5, 0.5)
		check.Position = UDim2.fromScale(0.5, 0.5)
		check.Parent = disc
	elseif state == "current" then
		Make.stroke(disc, "Heavy", "Teal")
	else
		Make.stroke(disc, "Thin", "TextMuted")
	end
end

local function item(entry: Item, order: number, parent: Instance)
	local holder = Make.frame({ Name = "Item" .. order, AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = order }, parent)
	Make.list(holder, "H", Theme.Space.S, { VerticalAlignment = Enum.VerticalAlignment.Center })
	mark(entry.State, holder)
	local current = entry.State == "current"
	Make.label(entry.Text, {
		Size = "Body",
		Font = if current then "Heading" else "Body",
		Text = if current then "Ink" else "TextMuted",
		On = FILL,
	}, { LayoutOrder = 2 }, holder)
end

function Guide.setSheet(self: Guide, sheet: boolean)
	self.Instance.Size = UDim2.fromOffset(if sheet then HUD.TrackerWidth.Sheet else HUD.TrackerWidth.Card, 0)
	local padX = if sheet then Theme.Space.M else Theme.Space.L
	local padY = if sheet then Theme.Space.S else Theme.Space.M
	self._padding.PaddingLeft = UDim.new(0, padX)
	self._padding.PaddingRight = UDim.new(0, padX)
	self._padding.PaddingTop = UDim.new(0, padY)
	self._padding.PaddingBottom = UDim.new(0, padY)
end

function Guide.set(self: Guide, data: Data?)
	if not data then
		self.Instance.Visible = false
		self._key = ""
		self._lineText = ""
		return
	end
	local parts = {}
	for index, entry in data.Items do
		parts[index] = entry.State .. ":" .. entry.Text
	end
	local key = table.concat(parts, "|")
	if key ~= self._key then
		self._key = key
		self._checklist:ClearAllChildren()
		Make.list(self._checklist, "H", Theme.Space.L, { VerticalAlignment = Enum.VerticalAlignment.Center })
		for index, entry in data.Items do
			item(entry, index, self._checklist)
		end
	end
	local changed = data.Line ~= self._lineText
	self._lineText = data.Line
	self._line.Text = data.Line
	local wasShown = self.Instance.Visible
	self.Instance.Visible = true
	if changed and wasShown and not Motion.isReduced() then
		Motion.pop(self._scale)
	end
end

function Guide.Destroy(self: Guide)
	self.Instance:Destroy()
end

return Guide

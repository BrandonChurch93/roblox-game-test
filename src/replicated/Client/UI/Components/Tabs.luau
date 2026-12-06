--!strict
local UI = script.Parent.Parent
local Focus = require(UI.Focus)
local Make = require(UI.Make)
local Motion = require(UI.Motion)
local Theme = require(UI.Theme)
local UiSound = require(UI.UiSound)

local Tabs = {}
Tabs.__index = Tabs

export type Item = { Id: string, Text: string }
export type Props = {
	Items: { Item },
	Selected: string?,
	OnChanged: ((id: string) -> ())?,
	On: string?,
	Parent: Instance?,
	LayoutOrder: number?,
}

type Entry = { Id: string, Hit: TextButton, Label: TextLabel, Line: Frame }

local COMPONENT = Theme.Component
local ACCENT = "Teal"
local IDLE_TEXT = "TextMuted"
local LIVE_TEXT = "Ink"

function Tabs.new(props: Props)
	local fill = props.On or "Paper"
	local height: number = COMPONENT.TabHeight
	local touch = Theme.Layout.TouchTargetMin
	local root = Make.frame({
		Name = "Tabs",
		Size = UDim2.fromOffset(0, height),
		AutomaticSize = Enum.AutomaticSize.X,
		LayoutOrder = props.LayoutOrder or 0,
	})
	Make.list(root, "H", Theme.Space.XXL)

	local self = setmetatable({
		Instance = root,
		_entries = {} :: { Entry },
		_selected = "",
		_fill = fill,
		_onChanged = props.OnChanged,
		_connections = {} :: { RBXScriptConnection },
	}, Tabs)

	for index, item in props.Items do
		local tab = Make.frame({
			Name = item.Id,
			Size = UDim2.fromScale(0, 1),
			AutomaticSize = Enum.AutomaticSize.X,
			LayoutOrder = index,
		}, root)
		Make.label(item.Text, { Size = "Title", Font = "Heading", Text = LIVE_TEXT, On = fill }, {
			Name = "Sizer",
			TextTransparency = 1,
			Size = UDim2.fromScale(0, 1),
			AutomaticSize = Enum.AutomaticSize.X,
		}, tab)
		local label = Make.label(item.Text, { Size = "Title", Font = "Body", Text = IDLE_TEXT, On = fill }, {
			AutomaticSize = Enum.AutomaticSize.None,
			Size = UDim2.fromScale(1, 1),
			TextXAlignment = Enum.TextXAlignment.Center,
		}, tab)
		local line = Make.fill(ACCENT, {
			Name = "Line",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(0.5, 1),
			Size = UDim2.new(0, 0, 0, COMPONENT.TabUnderline),
			Visible = false,
		}, tab)
		Make.corner(line, "Pill")
		local hit = Make.hit({
			Name = "Hit",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1),
			ZIndex = 2,
		}, tab)
		Make.new("UISizeConstraint", { MinSize = Vector2.new(touch, touch) }, hit)
		Focus.attach(hit, "Small", 1, math.min(1, height / touch))
		local entry: Entry = { Id = item.Id, Hit = hit, Label = label, Line = line }
		table.insert(self._entries, entry)
		table.insert(self._connections, hit.Activated:Connect(function()
			self:choose(item.Id)
		end))
	end

	self:select(props.Selected or props.Items[1].Id, true)
	root.Parent = props.Parent
	return self
end

export type Tabs = typeof(Tabs.new({ Items = { { Id = "", Text = "" } } }))

function Tabs.select(self: Tabs, id: string, instant: boolean?)
	self._selected = id
	for _, entry in self._entries do
		local live = entry.Id == id
		entry.Label.FontFace = Theme.font(if live then "Heading" else "Body")
		entry.Label.TextColor3 = Theme.text(if live then LIVE_TEXT else IDLE_TEXT, self._fill)
		local full = UDim2.new(1, 0, 0, COMPONENT.TabUnderline)
		if live then
			entry.Line.Visible = true
			if instant or Motion.isReduced() then
				entry.Line.Size = full
			else
				entry.Line.Size = UDim2.new(0, 0, 0, COMPONENT.TabUnderline)
				Motion.tween(entry.Line, Theme.Motion.Base, { Size = full })
			end
		else
			entry.Line.Visible = false
		end
	end
end

function Tabs.choose(self: Tabs, id: string)
	if self._selected == id then
		return
	end
	for _, entry in self._entries do
		if entry.Id == id then
			UiSound.play("tab")
			self:select(id)
			if self._onChanged then
				task.spawn(self._onChanged, id)
			end
			return
		end
	end
	error("Tabs: no tab named " .. tostring(id), 2)
end

function Tabs.selected(self: Tabs): string
	return self._selected
end

function Tabs.setText(self: Tabs, id: string, text: string)
	for _, entry in self._entries do
		if entry.Id == id then
			entry.Label.Text = text
			local sizer = (entry.Label.Parent :: Instance):FindFirstChild("Sizer") :: TextLabel?
			if sizer then
				sizer.Text = text
			end
		end
	end
end

function Tabs.hits(self: Tabs): { TextButton }
	local hits = {}
	for _, entry in self._entries do
		table.insert(hits, entry.Hit)
	end
	return hits
end

function Tabs.Destroy(self: Tabs)
	for _, connection in self._connections do
		connection:Disconnect()
	end
	self.Instance:Destroy()
end

return Tabs

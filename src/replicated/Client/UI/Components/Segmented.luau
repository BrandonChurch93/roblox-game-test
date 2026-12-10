--!strict
local UI = script.Parent.Parent
local Focus = require(UI.Focus)
local Make = require(UI.Make)
local Theme = require(UI.Theme)
local UiSound = require(UI.UiSound)

local Segmented = {}
Segmented.__index = Segmented

export type Item = { Id: string, Text: string }
export type Props = {
	Items: { Item },
	Selected: string?,
	OnChanged: ((id: string) -> ())?,
	Parent: Instance?,
	LayoutOrder: number?,
	Fill: boolean?,
}

type Entry = { Id: string, Hit: TextButton, Label: TextLabel, Thumb: Frame, Holder: Frame, Padding: UIPadding }

local COMPONENT = Theme.Component
local TRACK = "Sand"
local THUMB = "Teal"

local function room(parent: GuiObject, scale: number): number
	local width = parent.AbsoluteSize.X
	local bar = if parent:IsA("ScrollingFrame") then parent.ScrollBarThickness else 0
	local padding = parent:FindFirstChildOfClass("UIPadding")
	if not padding then
		return width / scale - bar
	end
	local sides = (padding.PaddingLeft.Offset + padding.PaddingRight.Offset) * scale + (padding.PaddingLeft.Scale + padding.PaddingRight.Scale) * width
	return (width - sides) / scale - bar
end

function Segmented.new(props: Props)
	local height: number = COMPONENT.SegmentHeight
	local touch = Theme.Layout.TouchTargetMin
	local inset = Theme.Space.XS
	-- Fill: the bar spans its parent, so it shares the edges of the rows under it (leaderboards, loop pass 2). Each cell is its
	-- label plus an equal share of the spare room: equal cells put a long name against its neighbor (loop pass 3).
	local fill = props.Fill == true
	local root = Make.fill(TRACK, {
		Name = "Segmented",
		Size = if fill then UDim2.new(1, 0, 0, height) else UDim2.fromOffset(0, height),
		AutomaticSize = if fill then Enum.AutomaticSize.None else Enum.AutomaticSize.X,
		LayoutOrder = props.LayoutOrder or 0,
	})
	Make.corner(root, "Pill")
	Make.stroke(root, "Thin", "Ink")
	Make.padding(root, inset)
	Make.list(root, "H", Theme.Space.XS)

	local self = setmetatable({
		Instance = root,
		_entries = {} :: { Entry },
		_selected = "",
		_onChanged = props.OnChanged,
		_connections = {} :: { RBXScriptConnection },
	}, Segmented)

	local inner = height - 2 * inset
	local widest: number = Theme.Space.L
	local tightest: number = Theme.Space.S
	local pad = widest
	local entries = self._entries

	-- TextBounds is in screen pixels and the layout in design units under the screen's scale.
	local function scaleOf(label: TextLabel): number
		local shown = label.AbsoluteSize.Y
		return if shown > 0 then shown / inner else 1
	end

	local function fit(entry: Entry)
		entry.Padding.PaddingLeft = UDim.new(0, pad)
		entry.Padding.PaddingRight = UDim.new(0, pad)
		entry.Holder.Size = UDim2.new(0, math.ceil(entry.Label.TextBounds.X / scaleOf(entry.Label)) + 2 * pad, 1, 0)
	end

	-- A row wider than the room it is given gives up side padding first, so five boards fit a phone.
	-- Measured, not summed: each segment is wider than its holder by the hit and its focus ring.
	local function squeeze()
		if fill then
			return
		end
		local parent = root.Parent
		local first = entries[1]
		if not (first and parent and parent:IsA("GuiObject")) or root.AbsoluteSize.X <= 0 then
			return
		end
		local scale = scaleOf(first.Label)
		local spare = room(parent, scale) - root.AbsoluteSize.X / scale
		local step = 2 * #entries
		local shift = if spare < 0 then -math.ceil(-spare / step) else math.floor(spare / step)
		local nextPad = math.clamp(pad + shift, tightest, widest)
		if nextPad ~= pad then
			pad = nextPad
			for _, entry in entries do
				fit(entry)
			end
		end
	end

	for index, item in props.Items do
		local segment = Make.frame({
			Name = item.Id,
			Size = UDim2.fromScale(0, 1),
			AutomaticSize = if fill then Enum.AutomaticSize.None else Enum.AutomaticSize.X,
			LayoutOrder = index,
		}, root)
		if fill then
			Make.flex(segment, Enum.UIFlexMode.Grow)
		end
		local thumb = Make.fill(THUMB, { Name = "Thumb", Size = UDim2.fromScale(1, 1), Visible = false }, segment)
		Make.corner(thumb, "Pill")
		Make.stroke(thumb, "Thin", "Ink")
		-- The holder takes its width from the label's measured text: sized by nested automatic sizes, the last segment
		-- of a short row settled before its label and lost its right padding (admin panel, Phase 13).
		local holder = Make.frame({ Size = UDim2.fromScale(if fill then 1 else 0, 1) }, segment)
		local padding = Make.padding(holder, if fill then tightest else pad, 0)
		local label = Make.label(item.Text, { Size = "Body", Font = "Heading", Text = "InkSoft", On = TRACK }, {
			Size = UDim2.fromScale(1, 1),
			AutomaticSize = Enum.AutomaticSize.None,
			TextXAlignment = Enum.TextXAlignment.Center,
		}, holder)
		local hit = Make.hit({
			Name = "Hit",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1),
			ZIndex = 2,
		}, segment)
		Make.new("UISizeConstraint", { MinSize = Vector2.new(touch, touch) }, hit)
		Focus.attach(hit, "Pill", 1, math.min(1, inner / touch))
		local entry: Entry = { Id = item.Id, Hit = hit, Label = label, Thumb = thumb, Holder = holder, Padding = padding }
		table.insert(entries, entry)
		if fill then
			local function widen()
				segment.Size = UDim2.new(0, math.ceil(label.TextBounds.X / scaleOf(label)) + 2 * tightest, 1, 0)
			end
			widen()
			table.insert(self._connections, label:GetPropertyChangedSignal("TextBounds"):Connect(widen))
			table.insert(self._connections, label:GetPropertyChangedSignal("AbsoluteSize"):Connect(widen))
		else
			local function refit()
				fit(entry)
				squeeze()
			end
			refit()
			table.insert(self._connections, label:GetPropertyChangedSignal("TextBounds"):Connect(refit))
			table.insert(self._connections, label:GetPropertyChangedSignal("AbsoluteSize"):Connect(refit))
		end
		table.insert(self._connections, hit.Activated:Connect(function()
			if self._selected ~= item.Id then
				UiSound.play("tab")
				self:select(item.Id)
				if self._onChanged then
					task.spawn(self._onChanged, item.Id)
				end
			end
		end))
	end

	self:select(props.Selected or props.Items[1].Id)
	root.Parent = props.Parent
	local parent = props.Parent
	if not fill and parent and parent:IsA("GuiObject") then
		table.insert(self._connections, parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(squeeze))
	end
	if not fill then
		table.insert(self._connections, root:GetPropertyChangedSignal("AbsoluteSize"):Connect(squeeze))
	end
	squeeze()
	return self
end

export type Segmented = typeof(Segmented.new({ Items = { { Id = "", Text = "" } } }))

function Segmented.select(self: Segmented, id: string)
	self._selected = id
	for _, entry in self._entries do
		local live = entry.Id == id
		entry.Thumb.Visible = live
		entry.Label.TextColor3 = if live then Theme.text("Ink", THUMB) else Theme.text("InkSoft", TRACK)
	end
end

function Segmented.selected(self: Segmented): string
	return self._selected
end

function Segmented.hits(self: Segmented): { TextButton }
	local hits = {}
	for _, entry in self._entries do
		table.insert(hits, entry.Hit)
	end
	return hits
end

function Segmented.Destroy(self: Segmented)
	for _, connection in self._connections do
		connection:Disconnect()
	end
	self.Instance:Destroy()
end

return Segmented

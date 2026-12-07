--!strict
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local UI = script.Parent.Parent
local Focus = require(UI.Focus)
local Make = require(UI.Make)
local Theme = require(UI.Theme)
local UiSound = require(UI.UiSound)

local Slider = {}
Slider.__index = Slider

export type Props = {
	Text: string,
	Value: number,
	Min: number,
	Max: number,
	Step: number,
	Show: (value: number) -> string,
	OnChanged: ((value: number) -> ())?,
	Parent: Instance?,
	LayoutOrder: number?,
	Name: string?,
	Inline: boolean?,
}

local COMPONENT = Theme.Component
local FILL = "Paper"
local TRACK = "Sand"
local DONE = "Teal"
local KNOB = "Paper"
local DRAG_INPUTS = {
	[Enum.UserInputType.MouseButton1] = true,
	[Enum.UserInputType.Touch] = true,
}
local MOVE_INPUTS = {
	[Enum.UserInputType.MouseMovement] = true,
	[Enum.UserInputType.Touch] = true,
}
local NUDGE = {
	[Enum.KeyCode.Left] = -1,
	[Enum.KeyCode.Right] = 1,
	[Enum.KeyCode.DPadLeft] = -1,
	[Enum.KeyCode.DPadRight] = 1,
}

function Slider.new(props: Props)
	local trackHeight: number = COMPONENT.SliderTrackHeight
	local knobSize: number = COMPONENT.SliderKnobSize
	local touch = Theme.Layout.TouchTargetMin
	-- Inline puts name, track and value on one row: stacked, three volumes took most of a panel.
	local inline = props.Inline == true
	local root = Make.frame({
		Name = props.Name or "Slider",
		Size = UDim2.new(1, 0, 0, if inline then touch else 0),
		AutomaticSize = if inline then Enum.AutomaticSize.None else Enum.AutomaticSize.Y,
		LayoutOrder = props.LayoutOrder or 0,
	})
	local top: Frame = root
	if inline then
		Make.list(root, "H", Theme.Space.L)
	else
		Make.list(root, "V", Theme.Space.XS)
		top = Make.frame({ Name = "Top", Size = UDim2.new(1, 0, 0, Theme.Size.Label), LayoutOrder = 1 }, root)
	end
	local name = Make.label(props.Text, { Size = "Label", Font = "Heading", Text = "Ink", On = FILL }, { Size = UDim2.fromScale(0, 1) }, top)
	local readout = Make.label("", { Size = "Label", Font = "Numbers", Text = "InkSoft", On = FILL }, {
		Name = "Value",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.fromScale(0, 1),
		TextXAlignment = Enum.TextXAlignment.Right,
	}, top)
	if inline then
		name.AutomaticSize = Enum.AutomaticSize.None
		name.Size = UDim2.new(0, COMPONENT.SliderLabelWidth, 1, 0)
		name.LayoutOrder = 1
		readout.AutomaticSize = Enum.AutomaticSize.None
		readout.Size = UDim2.new(0, COMPONENT.SliderValueWidth, 1, 0)
		-- Left, against the track's end: right aligned, a short value floated off and the row read as three pieces.
		readout.TextXAlignment = Enum.TextXAlignment.Left
		readout.LayoutOrder = 3
	end

	local hit = Make.hit({ Name = "Hit", Size = UDim2.new(if inline then 0 else 1, 0, 0, touch), LayoutOrder = 2 }, root)
	if inline then
		Make.flex(hit)
	end
	-- The track runs the whole row and the knob travels inside it: ending at the knob's centre, the track left the knob hanging past its end at 0 and 100.
	local track = Make.fill(TRACK, {
		Name = "Track",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.new(1, 0, 0, trackHeight),
	}, hit)
	Make.corner(track, "Pill")
	Make.stroke(track, "Thin", "Ink")
	local done = Make.fill(DONE, { Name = "Done", Size = UDim2.fromScale(0, 1) }, track)
	Make.corner(done, "Pill")
	local knob = Make.fill(KNOB, {
		Name = "Knob",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromOffset(knobSize, knobSize),
		ZIndex = 2,
	}, hit)
	Make.corner(knob, "Full")
	-- No drop shadow: under a round knob it read as the knob sitting off its track.
	Make.stroke(knob, "Regular", "Ink")
	Focus.attach(hit, "Pill")

	local self = setmetatable({
		Instance = root,
		Hit = hit,
		_props = props,
		_track = track,
		_done = done,
		_knob = knob,
		_readout = readout,
		_value = props.Value,
		_knobSize = knobSize,
		_dragging = false,
		_connections = {} :: { RBXScriptConnection },
	}, Slider)

	local function fromScreen(x: number): number
		local share = math.clamp((x - track.AbsolutePosition.X - knobSize / 2) / math.max(track.AbsoluteSize.X - knobSize, 1), 0, 1)
		return props.Min + share * (props.Max - props.Min)
	end
	local function commit()
		if props.OnChanged then
			task.spawn(props.OnChanged, self._value)
		end
	end
	table.insert(self._connections, hit.InputBegan:Connect(function(input: InputObject)
		if DRAG_INPUTS[input.UserInputType] then
			self._dragging = true
			self:set(fromScreen(input.Position.X))
		end
	end))
	table.insert(self._connections, UserInputService.InputChanged:Connect(function(input: InputObject)
		if self._dragging and MOVE_INPUTS[input.UserInputType] then
			self:set(fromScreen(input.Position.X))
		end
	end))
	table.insert(self._connections, UserInputService.InputEnded:Connect(function(input: InputObject)
		if self._dragging and DRAG_INPUTS[input.UserInputType] then
			self._dragging = false
			UiSound.play("click")
			commit()
		end
	end))
	table.insert(self._connections, UserInputService.InputBegan:Connect(function(input: InputObject)
		local nudge = NUDGE[input.KeyCode]
		if nudge and GuiService.SelectedObject == hit then
			local before = self._value
			self:set(before + nudge * props.Step)
			if self._value ~= before then
				UiSound.play("click")
				commit()
			end
		end
	end))
	self:set(props.Value)
	root.Parent = props.Parent
	return self
end

export type Slider = typeof(Slider.new({ Text = "", Value = 0, Min = 0, Max = 1, Step = 1, Show = tostring }))

function Slider.set(self: Slider, value: number)
	local props = self._props
	local stepped = math.round((value - props.Min) / props.Step) * props.Step + props.Min
	self._value = math.clamp(stepped, props.Min, props.Max)
	local share = (self._value - props.Min) / math.max(props.Max - props.Min, 1e-6)
	self._done.Size = UDim2.new(share, self._knobSize * (0.5 - share), 1, 0)
	self._knob.Position = UDim2.new(share, self._knobSize * (0.5 - share), 0.5, 0)
	self._readout.Text = props.Show(self._value)
end

function Slider.value(self: Slider): number
	return self._value
end

function Slider.Destroy(self: Slider)
	for _, connection in self._connections do
		connection:Disconnect()
	end
	local ring = self.Hit.SelectionImageObject
	if ring then
		ring:Destroy()
	end
	self.Instance:Destroy()
end

return Slider

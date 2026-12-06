--!strict
local UI = script.Parent.Parent
local Make = require(UI.Make)
local Theme = require(UI.Theme)

local Ring = {}
Ring.__index = Ring

export type Props = {
	Size: number,
	Weight: number?,
	Color: string?,
	Track: string?,
	NoTrack: boolean?,
	Fill: string?,
	Value: number?,
	Text: string?,
	TextSize: string?,
	Parent: Instance?,
	LayoutOrder: number?,
}

export type Ring = typeof(setmetatable({} :: {
	Instance: Frame,
	_right: UIGradient,
	_left: UIGradient,
	_rightClip: Frame,
	_leftClip: Frame,
	_seam: Frame,
	_track: UIStroke?,
	_label: TextLabel?,
	_value: number,
}, Ring))

local HALF_TURN = 180
local FULL_TURN = 360
local STEP = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0),
	NumberSequenceKeypoint.new(0.5, 0),
	NumberSequenceKeypoint.new(0.501, 1),
	NumberSequenceKeypoint.new(1, 1),
})

local function half(root: Frame, isRight: boolean, weight: number, role: string): (UIGradient, Frame)
	local clip = Make.frame({
		ClipsDescendants = true,
		Size = UDim2.fromScale(0.5, 1),
		Position = UDim2.fromScale(if isRight then 0.5 else 0, 0),
	}, root)
	local circle = Make.frame({ Size = UDim2.fromScale(2, 1), Position = UDim2.fromScale(if isRight then -1 else 0, 0) }, clip)
	Make.corner(circle, "Full")
	local stroke = Make.stroke(circle, weight, role)
	return Make.new("UIGradient", { Transparency = STEP, Rotation = if isRight then 0 else HALF_TURN }, stroke), clip
end

-- The two halves meet on a line that rarely lands on a whole pixel, which leaves a hairline of track at the bottom.
local function seamCover(root: Frame, weight: number, role: string): Frame
	local dot = Make.fill(role, {
		Name = "Seam",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 1, -weight / 2),
		Size = UDim2.fromOffset(weight, weight),
		Visible = false,
	}, root)
	Make.corner(dot, "Full")
	return dot
end

function Ring.new(props: Props): Ring
	local weight = props.Weight or Theme.Component.RingWeight
	local root = Make.frame({
		Name = "Ring",
		Size = UDim2.fromOffset(props.Size, props.Size),
		LayoutOrder = props.LayoutOrder or 0,
	})
	local fillRole = props.Fill
	if fillRole then
		local disc = Make.fill(fillRole, { Size = UDim2.fromScale(1, 1) }, root)
		Make.corner(disc, "Full")
	end
	local trackStroke: UIStroke? = nil
	if not props.NoTrack then
		local track = Make.frame({ Size = UDim2.fromScale(1, 1) }, root)
		Make.corner(track, "Full")
		trackStroke = Make.stroke(track, weight, props.Track or "Sand")
	end
	local color = props.Color or "Teal"
	local right, rightClip = half(root, true, weight, color)
	local left, leftClip = half(root, false, weight, color)
	local self = setmetatable({
		Instance = root,
		_right = right,
		_left = left,
		_rightClip = rightClip,
		_leftClip = leftClip,
		_seam = seamCover(root, weight, color),
		_track = trackStroke,
		_label = nil :: TextLabel?,
		_value = 0,
	}, Ring)
	if props.Text then
		self._label = Make.label(props.Text, { Size = props.TextSize or "Caption", Font = "Numbers", Text = "Ink", On = fillRole or "Paper" }, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			TextXAlignment = Enum.TextXAlignment.Center,
		}, root)
	end
	self:set(props.Value or 0)
	root.Parent = props.Parent
	return self
end

function Ring.set(self: Ring, value: number)
	local clamped = math.clamp(value, 0, 1)
	self._value = clamped
	local degrees = clamped * FULL_TURN
	self._right.Rotation = math.min(degrees, HALF_TURN)
	self._left.Rotation = math.max(degrees, HALF_TURN)
	self._rightClip.Visible = degrees > 0
	self._leftClip.Visible = degrees > HALF_TURN
	self._seam.Visible = degrees > HALF_TURN
end

function Ring.get(self: Ring): number
	return self._value
end

function Ring.setColor(self: Ring, role: string)
	local color = Theme.color(role);
	(self._right.Parent :: UIStroke).Color = color;
	(self._left.Parent :: UIStroke).Color = color
	self._seam.BackgroundColor3 = color
end

function Ring.setTrack(self: Ring, role: string)
	if self._track then
		self._track.Color = Theme.color(role)
	end
end

function Ring.setText(self: Ring, text: string)
	if self._label then
		self._label.Text = text
	end
end

function Ring.Destroy(self: Ring)
	self.Instance:Destroy()
end

return Ring

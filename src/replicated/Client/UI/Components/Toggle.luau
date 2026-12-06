--!strict
local UI = script.Parent.Parent
local Focus = require(UI.Focus)
local Make = require(UI.Make)
local Motion = require(UI.Motion)
local Theme = require(UI.Theme)
local UiSound = require(UI.UiSound)

local Toggle = {}
Toggle.__index = Toggle

export type Props = {
	Text: string,
	On: boolean?,
	OnChanged: ((on: boolean) -> ())?,
	Parent: Instance?,
	LayoutOrder: number?,
	Name: string?,
}

local COMPONENT = Theme.Component
local FILL = "Paper"
local TRACK_ON = "Teal"
local TRACK_OFF = "Mist"
local KNOB = "Paper"

function Toggle.new(props: Props)
	local width: number = COMPONENT.ToggleWidth
	local height: number = COMPONENT.ToggleHeight
	local inset: number = COMPONENT.ToggleKnobInset
	local knobSize = height - 2 * inset
	local touch = Theme.Layout.TouchTargetMin
	local root = Make.frame({
		Name = props.Name or "Toggle",
		Size = UDim2.fromOffset(0, touch),
		AutomaticSize = Enum.AutomaticSize.X,
		LayoutOrder = props.LayoutOrder or 0,
	})
	Make.list(root, "H", Theme.Space.M)
	local track = Make.fill(TRACK_OFF, { Name = "Track", Size = UDim2.fromOffset(width, height), LayoutOrder = 1 }, root)
	Make.corner(track, "Pill")
	Make.stroke(track, "Thin", "Ink")
	local knob = Make.fill(KNOB, {
		Name = "Knob",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, inset, 0.5, 0),
		Size = UDim2.fromOffset(knobSize, knobSize),
	}, track)
	Make.corner(knob, "Pill")
	Make.stroke(knob, "Thin", "Ink")
	Make.label(props.Text, { Size = "Label", Font = "Heading", Text = "Ink", On = FILL }, { LayoutOrder = 2 }, root)
	local hit = Make.hit({ Name = "Hit", Size = UDim2.fromScale(1, 1), ZIndex = 2 }, root)
	Focus.attach(hit, "Pill")

	local self = setmetatable({
		Instance = root,
		Hit = hit,
		_track = track,
		_knob = knob,
		_on = false,
		_inset = inset,
		_travel = width - knobSize - inset,
		_onChanged = props.OnChanged,
		_connection = nil :: RBXScriptConnection?,
	}, Toggle)
	self._connection = hit.Activated:Connect(function()
		UiSound.play("click")
		self:set(not self._on)
		if self._onChanged then
			task.spawn(self._onChanged, self._on)
		end
	end)
	self:set(props.On == true, true)
	root.Parent = props.Parent
	return self
end

export type Toggle = typeof(Toggle.new({ Text = "" }))

function Toggle.set(self: Toggle, on: boolean, instant: boolean?)
	self._on = on
	local goal = UDim2.new(0, if on then self._travel else self._inset, 0.5, 0)
	local fill = Theme.color(if on then TRACK_ON else TRACK_OFF)
	if instant then
		self._knob.Position = goal
		self._track.BackgroundColor3 = fill
	else
		Motion.tween(self._knob, Theme.Motion.Fast, { Position = goal })
		Motion.tween(self._track, Theme.Motion.Fast, { BackgroundColor3 = fill })
	end
end

function Toggle.isOn(self: Toggle): boolean
	return self._on
end

function Toggle.Destroy(self: Toggle)
	if self._connection then
		self._connection:Disconnect()
	end
	local ring = self.Hit.SelectionImageObject
	if ring then
		ring:Destroy()
	end
	self.Instance:Destroy()
end

return Toggle

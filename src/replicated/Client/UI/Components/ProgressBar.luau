--!strict
local UI = script.Parent.Parent
local Make = require(UI.Make)
local Motion = require(UI.Motion)
local Theme = require(UI.Theme)

local ProgressBar = {}
ProgressBar.__index = ProgressBar

export type Props = {
	Value: number?,
	Color: string?,
	Height: number?,
	Label: string?,
	LabelWidth: number?,
	LabelSize: string?,
	Parent: Instance?,
	LayoutOrder: number?,
	Size: UDim2?,
}

local COMPONENT = Theme.Component
local TRACK = "Sand"
local SHINE_SHARE: number = COMPONENT.ProgressShineShare
local SHINE_TRANSPARENCY: number = COMPONENT.ProgressShineTransparency

function ProgressBar.new(props: Props)
	local height: number = props.Height or COMPONENT.ProgressHeight
	local root = Make.frame({
		Name = "ProgressBar",
		Size = props.Size or UDim2.new(1, 0, 0, height),
		LayoutOrder = props.LayoutOrder or 0,
	})
	Make.list(root, "H", Theme.Space.M)
	local track = Make.fill(TRACK, { Name = "Track", Size = UDim2.new(1, 0, 0, height), LayoutOrder = 1 }, root)
	Make.corner(track, "Pill")
	Make.stroke(track, "Thin", "Ink")
	Make.flex(track)
	local inset = Theme.Stroke.Thin
	local well = Make.frame({
		Position = UDim2.fromOffset(inset, inset),
		Size = UDim2.new(1, -2 * inset, 1, -2 * inset),
		ClipsDescendants = true,
	}, track)
	Make.corner(well, "Pill")
	local fill = Make.fill(props.Color or "Teal", { Name = "Fill", Size = UDim2.fromScale(0, 1) }, well)
	Make.corner(fill, "Pill")
	local shine = Make.fill("Paper", {
		Name = "Shine",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(SHINE_SHARE, 1),
		Position = UDim2.fromScale(-SHINE_SHARE, 0),
	}, fill)
	Make.corner(shine, "Pill")
	local label: TextLabel? = nil
	if props.Label then
		label = Make.label(props.Label, { Size = props.LabelSize or "Caption", Font = "Heading", Text = "InkSoft", On = "Paper" }, { LayoutOrder = 2 }, root)
		if props.LabelWidth then
			label.AutomaticSize = Enum.AutomaticSize.None
			label.Size = UDim2.new(0, props.LabelWidth, 1, 0)
			label.TextXAlignment = Enum.TextXAlignment.Left
		end
	end
	local self = setmetatable({ Instance = root, _fill = fill, _shine = shine, _label = label, _value = 0 }, ProgressBar)
	self:snap(props.Value or 0)
	root.Parent = props.Parent
	return self
end

export type ProgressBar = typeof(ProgressBar.new({}))

function ProgressBar.snap(self: ProgressBar, value: number)
	self._value = math.clamp(value, 0, 1)
	self._fill.Size = UDim2.fromScale(self._value, 1)
end

function ProgressBar.set(self: ProgressBar, value: number)
	local clamped = math.clamp(value, 0, 1)
	if clamped == self._value then
		return
	end
	self._value = clamped
	Motion.tween(self._fill, Theme.Motion.Base, { Size = UDim2.fromScale(clamped, 1) })
	if not Motion.isReduced() then
		local shine = self._shine
		shine.Position = UDim2.fromScale(-SHINE_SHARE, 0)
		shine.BackgroundTransparency = SHINE_TRANSPARENCY
		local sweep = Motion.tween(shine, Theme.Motion.ShineSeconds, { Position = UDim2.fromScale(1, 0) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		sweep.Completed:Once(function()
			shine.BackgroundTransparency = 1
		end)
	end
end

function ProgressBar.setColor(self: ProgressBar, role: string)
	self._fill.BackgroundColor3 = Theme.color(role)
end

function ProgressBar.get(self: ProgressBar): number
	return self._value
end

function ProgressBar.setLabel(self: ProgressBar, text: string)
	if self._label then
		self._label.Text = text
	end
end

function ProgressBar.Destroy(self: ProgressBar)
	self.Instance:Destroy()
end

return ProgressBar

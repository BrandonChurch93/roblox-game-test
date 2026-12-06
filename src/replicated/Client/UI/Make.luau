--!strict
local Theme = require(script.Parent.Theme)

local Make = {}

export type Props = { [string]: any }
export type LabelStyle = {
	Size: string?,
	Font: Theme.FontRole?,
	Text: string?,
	On: string?,
	Color: Color3?,
}

local FULL = UDim.new(0.5, 0)
local VERTICAL = 90

local function apply(instance: Instance, props: Props?)
	if props then
		for key, value in props do
			(instance :: any)[key] = value
		end
	end
end

function Make.new(className: string, props: Props?, parent: Instance?): any
	local instance = Instance.new(className)
	apply(instance, props)
	if parent then
		instance.Parent = parent
	end
	return instance
end

function Make.frame(props: Props?, parent: Instance?): Frame
	local frame = Instance.new("Frame")
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	apply(frame, props)
	if parent then
		frame.Parent = parent
	end
	return frame
end

function Make.fill(role: string, props: Props?, parent: Instance?): Frame
	local frame = Instance.new("Frame")
	frame.BackgroundColor3 = Theme.color(role)
	frame.BorderSizePixel = 0
	apply(frame, props)
	if parent then
		frame.Parent = parent
	end
	return frame
end

function Make.radius(radius: string | number | UDim): UDim
	if typeof(radius) == "UDim" then
		return radius
	elseif type(radius) == "number" then
		return UDim.new(0, radius)
	elseif radius == "Full" then
		return FULL
	end
	return Theme.radius(radius :: string)
end

function Make.corner(target: Instance, radius: string | number | UDim): UICorner
	local corner = Instance.new("UICorner")
	corner.CornerRadius = Make.radius(radius)
	corner.Parent = target
	return corner
end

function Make.stroke(target: Instance, weight: string | number, role: string?, transparency: number?): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = if type(weight) == "number" then weight else Theme.Stroke[weight]
	stroke.Color = Theme.color(role or "Ink")
	stroke.Transparency = transparency or 0
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.BorderStrokePosition = Enum.BorderStrokePosition.Inner
	stroke.LineJoinMode = Enum.LineJoinMode.Round
	stroke.Parent = target
	return stroke
end

function Make.shadow(target: Instance, offsetY: number?): UIShadow
	local shadow = Instance.new("UIShadow")
	shadow.Offset = UDim2.fromOffset(0, offsetY or Theme.Shadow.OffsetY)
	shadow.Color = Theme.color("Shade")
	shadow.Transparency = Theme.Shadow.Transparency
	shadow.BlurRadius = UDim.new(0, Theme.Shadow.Blur)
	shadow.Parent = target
	return shadow
end

function Make.gradient(target: GuiObject, topRole: string, bottomRole: string): UIGradient
	target.BackgroundColor3 = Theme.gradientBase()
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = VERTICAL
	gradient.Color = ColorSequence.new(Theme.color(topRole), Theme.color(bottomRole))
	gradient.Parent = target
	return gradient
end

function Make.padding(target: Instance, left: number, top: number?, right: number?, bottom: number?): UIPadding
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, left)
	padding.PaddingTop = UDim.new(0, top or left)
	padding.PaddingRight = UDim.new(0, right or left)
	padding.PaddingBottom = UDim.new(0, bottom or top or left)
	padding.Parent = target
	return padding
end

function Make.list(target: Instance, direction: "H" | "V", gap: number, props: Props?): UIListLayout
	local list = Instance.new("UIListLayout")
	list.FillDirection = if direction == "H" then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical
	list.Padding = UDim.new(0, gap)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.VerticalAlignment = if direction == "H" then Enum.VerticalAlignment.Center else Enum.VerticalAlignment.Top
	apply(list, props)
	list.Parent = target
	return list
end

function Make.label(text: string, style: LabelStyle?, props: Props?, parent: Instance?): TextLabel
	local look: LabelStyle = style or {}
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.AutomaticSize = Enum.AutomaticSize.XY
	label.Text = text
	label.TextSize = Theme.Size[look.Size or "Body"]
	label.FontFace = Theme.font(look.Font or "Body")
	label.TextColor3 = look.Color or Theme.text(look.Text or "Ink", look.On or "Paper")
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextYAlignment = Enum.TextYAlignment.Center
	apply(label, props)
	if parent then
		label.Parent = parent
	end
	return label
end

function Make.hit(props: Props?, parent: Instance?): TextButton
	local button = Instance.new("TextButton")
	button.BackgroundTransparency = 1
	button.BorderSizePixel = 0
	button.Text = ""
	button.AutoButtonColor = false
	button.Selectable = true
	apply(button, props)
	if parent then
		button.Parent = parent
	end
	return button
end

function Make.scale(target: Instance, value: number?): UIScale
	local scale = Instance.new("UIScale")
	scale.Scale = value or 1
	scale.Parent = target
	return scale
end

function Make.flex(target: Instance, mode: Enum.UIFlexMode?): UIFlexItem
	local item = Instance.new("UIFlexItem")
	item.FlexMode = mode or Enum.UIFlexMode.Fill
	item.Parent = target
	return item
end

return Make

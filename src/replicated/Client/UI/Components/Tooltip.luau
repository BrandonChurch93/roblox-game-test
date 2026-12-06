--!strict
local UI = script.Parent.Parent
local Layers = require(UI.Layers)
local Make = require(UI.Make)
local Theme = require(UI.Theme)

local Tooltip = {}

local COMPONENT = Theme.Component
local FILL = "Ink"

local tip: Frame? = nil
local tipLabel: TextLabel? = nil
local owner: GuiObject? = nil
local token = 0

local function build(): (Frame, TextLabel)
	local frame = Make.fill(FILL, {
		Name = "Tooltip",
		AnchorPoint = Vector2.new(0.5, 1),
		AutomaticSize = Enum.AutomaticSize.XY,
		Visible = false,
		ZIndex = 10,
	}, Layers.root("Overlays"))
	Make.corner(frame, "Small")
	Make.padding(frame, Theme.Space.M, Theme.Space.S)
	local label = Make.label("", { Size = "Body", Font = "Body", Text = Theme.textOnRole(FILL), On = FILL }, {
		TextWrapped = true,
	}, frame)
	Make.new("UISizeConstraint", { MaxSize = Vector2.new(COMPONENT.TooltipMaxWidth, math.huge) }, label)
	return frame, label
end

local function place(frame: Frame, target: GuiObject)
	local root = Layers.root("Overlays")
	local scale = Layers.scale()
	local design = Layers.designSize()
	local margin = Theme.Layout.HudMargin
	local gap = Theme.Space.S
	local origin = (target.AbsolutePosition - root.AbsolutePosition) / scale
	local size = target.AbsoluteSize / scale
	local own = frame.AbsoluteSize / scale
	local half = own.X / 2
	local x = math.clamp(origin.X + size.X / 2, margin + half, math.max(margin + half, design.X - margin - half))
	local above = origin.Y - gap
	if above - own.Y < margin then
		frame.AnchorPoint = Vector2.new(0.5, 0)
		frame.Position = UDim2.fromOffset(x, origin.Y + size.Y + gap)
	else
		frame.AnchorPoint = Vector2.new(0.5, 1)
		frame.Position = UDim2.fromOffset(x, above)
	end
end

function Tooltip.show(target: GuiObject, text: string)
	if not tip then
		tip, tipLabel = build()
	end
	local frame = tip :: Frame
	owner = target;
	(tipLabel :: TextLabel).Text = text
	place(frame, target)
	frame.Visible = true
	task.defer(function()
		if owner == target and frame.Visible then
			place(frame, target)
		end
	end)
end

function Tooltip.hide(target: GuiObject?)
	if target and owner ~= target then
		return
	end
	owner = nil
	token += 1
	if tip then
		tip.Visible = false
	end
end

function Tooltip.isShown(): boolean
	return tip ~= nil and tip.Visible
end

function Tooltip.attach(hit: GuiObject, text: string | () -> string): () -> ()
	local function arm()
		token += 1
		local mine = token
		task.delay(COMPONENT.TooltipDelaySeconds, function()
			if token == mine and hit.Parent ~= nil then
				Tooltip.show(hit, if type(text) == "string" then text else text())
			end
		end)
	end
	local function disarm()
		if owner == hit then
			Tooltip.hide(hit)
		else
			token += 1
		end
	end
	local connections = {
		hit.MouseEnter:Connect(arm),
		hit.MouseLeave:Connect(disarm),
		hit.InputBegan:Connect(function(input: InputObject)
			if input.UserInputType == Enum.UserInputType.Touch then
				arm()
			end
		end),
		hit.InputEnded:Connect(function(input: InputObject)
			if input.UserInputType == Enum.UserInputType.Touch then
				disarm()
			end
		end),
		hit.SelectionGained:Connect(arm),
		hit.SelectionLost:Connect(disarm),
		hit.AncestryChanged:Connect(function(_, parent: Instance?)
			if parent == nil then
				disarm()
			end
		end),
	}
	return function()
		disarm()
		for _, connection in connections do
			connection:Disconnect()
		end
	end
end

return Tooltip

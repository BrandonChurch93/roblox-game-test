--!strict
local UI = script.Parent.Parent
local Focus = require(UI.Focus)
local Make = require(UI.Make)
local Motion = require(UI.Motion)
local Theme = require(UI.Theme)
local Ring = require(UI.Components.Ring)

local Prompt = {}
Prompt.__index = Prompt

export type Props = { Parent: Instance?, LayoutOrder: number?, OnPressed: (() -> ())?, OnReleased: (() -> ())? }
export type Data = { Text: string, Hint: string?, Hold: boolean? }

local HUD = Theme.Hud
local FILL = "Paper"
local KEY_FILL = "Ink"
local DOT_SHARE: number = HUD.PromptDotShare

function Prompt.new(props: Props)
	local height: number = HUD.PromptHeight
	local ringSize: number = HUD.PromptRing
	local inset = (height - ringSize) / 2
	local root = Make.frame({
		Name = "Prompt",
		Size = UDim2.fromOffset(0, height),
		AutomaticSize = Enum.AutomaticSize.X,
		LayoutOrder = props.LayoutOrder or 0,
		Visible = false,
	})
	Make.new("UISizeConstraint", { MinSize = Vector2.new(HUD.PromptMinWidth, height) }, root)
	local face = Make.fill(FILL, { Name = "Face", Size = UDim2.fromOffset(0, height), AutomaticSize = Enum.AutomaticSize.X }, root)
	Make.new("UISizeConstraint", { MinSize = Vector2.new(HUD.PromptMinWidth, height) }, face)
	Make.corner(face, "Pill")
	Make.stroke(face, "Regular", "Ink")
	Make.shadow(face)
	Make.padding(face, inset, 0, Theme.Space.XL, 0)
	Make.list(face, "H", Theme.Space.M)
	local scale = Make.scale(face)

	local ring = Ring.new({ Size = ringSize, Weight = Theme.Component.HoldRingWeight + 1, Color = "Teal", Track = "Sand", Parent = face, LayoutOrder = 1 })
	local keySize = ringSize - 4 * Theme.Component.HoldRingWeight
	local key = Make.fill(KEY_FILL, {
		Name = "Key",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(keySize, keySize),
	}, ring.Instance)
	Make.corner(key, "Full")
	local keyLabel = Make.label("", { Size = "Caption", Font = "Display", Text = Theme.textOnRole(KEY_FILL), On = KEY_FILL }, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		TextXAlignment = Enum.TextXAlignment.Center,
	}, key)
	local dot = Make.fill(FILL, {
		Name = "Tap",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(DOT_SHARE, DOT_SHARE),
		Visible = false,
	}, key)
	Make.corner(dot, "Full")
	local label = Make.label("", { Size = "Title", Font = "Display", Text = "Ink", On = FILL }, { LayoutOrder = 2 }, face)

	local hit = Make.hit({ Name = "Hit", Size = UDim2.fromScale(1, 1), ZIndex = 2 }, root)
	Make.new("UISizeConstraint", { MinSize = Vector2.new(Theme.Layout.TouchTargetMin, Theme.Layout.TouchTargetMin) }, hit)
	Focus.attach(hit, "Pill", 1, math.min(1, height / Theme.Layout.TouchTargetMin))

	local self = setmetatable({
		Instance = root,
		Hit = hit,
		Ring = ring,
		_scale = scale,
		_label = label,
		_keyLabel = keyLabel,
		_dot = dot,
		_connections = Motion.pressable(hit, scale),
	}, Prompt)
	local function isPress(input: InputObject): boolean
		return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
	end
	table.insert(self._connections, hit.InputBegan:Connect(function(input: InputObject)
		if isPress(input) and props.OnPressed then
			props.OnPressed()
		end
	end))
	table.insert(self._connections, hit.InputEnded:Connect(function(input: InputObject)
		if isPress(input) and props.OnReleased then
			props.OnReleased()
		end
	end))
	root.Parent = props.Parent
	return self
end

export type Prompt = typeof(Prompt.new({}))

function Prompt.set(self: Prompt, data: Data?)
	if not data then
		self.Instance.Visible = false
		self.Ring:set(0)
		return
	end
	self._label.Text = data.Text
	self._keyLabel.Text = data.Hint or ""
	self._keyLabel.Visible = data.Hint ~= nil
	self._dot.Visible = data.Hint == nil
	if not self.Instance.Visible then
		self.Instance.Visible = true
		Motion.pop(self._scale)
	end
end

function Prompt.setHold(self: Prompt, share: number)
	self.Ring:set(share)
end

function Prompt.Destroy(self: Prompt)
	for _, connection in self._connections do
		connection:Disconnect()
	end
	Motion.stop(self._scale)
	local ring = self.Hit.SelectionImageObject
	if ring then
		ring:Destroy()
	end
	self.Ring:Destroy()
	self.Instance:Destroy()
end

return Prompt

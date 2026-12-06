--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Text = require(Shared.Config.Text) :: any
local UI = script.Parent.Parent
local Focus = require(UI.Focus)
local Make = require(UI.Make)
local Motion = require(UI.Motion)
local Theme = require(UI.Theme)
local UiSound = require(UI.UiSound)
local Chip = require(script.Parent.Chip)

local Card = {}
Card.__index = Card

export type State = "Owned" | "Equipped" | "Locked" | "New"
export type Props = {
	Name: string,
	Stat: string?,
	Rarity: string?,
	Caption: string?,
	State: State?,
	Selected: boolean?,
	Width: number?,
	Height: number?,
	PreviewHeight: number?,
	OnActivated: (() -> ())?,
	Parent: Instance?,
	LayoutOrder: number?,
}

local COMPONENT = Theme.Component
local FILL = "Paper"
local WELL = "Sand"
local STATE_FILL: { [string]: string } = { Owned = "Mint", Equipped = "Teal", Locked = "Ink", New = "Coral" }
local SELECTED = "Teal"

function Card.new(props: Props)
	local width: number = props.Width or COMPONENT.CardWidth
	local height: number = props.Height or COMPONENT.CardHeight
	local pad = Theme.Space.M
	local root = Make.frame({
		Name = "Card",
		Size = UDim2.fromOffset(width, height),
		LayoutOrder = props.LayoutOrder or 0,
	})
	local face = Make.fill(FILL, {
		Name = "Face",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
	}, root)
	Make.corner(face, "Medium")
	local stroke = Make.stroke(face, "Regular", "Ink")
	Make.shadow(face)
	local scale = Make.scale(face)
	Make.padding(face, pad)
	Make.list(face, "V", Theme.Space.S)

	local well = Make.fill(WELL, {
		Name = "Preview",
		Size = UDim2.new(1, 0, 0, props.PreviewHeight or COMPONENT.CardPreviewHeight),
		LayoutOrder = 1,
	}, face)
	Make.corner(well, "Small")

	local bar = Make.new("Frame", {
		Name = "Rarity",
		Size = UDim2.new(1, 0, 0, COMPONENT.RarityBarHeight),
		BackgroundColor3 = if props.Rarity then Theme.rarityFill(props.Rarity) else Theme.color(WELL),
		BorderSizePixel = 0,
		LayoutOrder = 2,
	}, face)
	Make.corner(bar, "Pill")

	local lines = Make.frame({ Name = "Lines", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 3 }, face)
	Make.list(lines, "V", 0)
	local top = Make.frame({ Size = UDim2.new(1, 0, 0, Theme.Size.Label + Theme.Space.XS), LayoutOrder = 1 }, lines)
	Make.list(top, "H", Theme.Space.S)
	local name = Make.label(props.Name, { Size = "Label", Font = "Heading", Text = "Ink", On = FILL }, {
		AutomaticSize = Enum.AutomaticSize.None,
		Size = UDim2.fromScale(0, 1),
		TextTruncate = Enum.TextTruncate.AtEnd,
		LayoutOrder = 1,
	}, top)
	Make.flex(name)
	local stat = Make.label(props.Stat or "", { Size = "Label", Font = "Numbers", Text = "TextGood", On = FILL }, {
		Size = UDim2.fromScale(0, 1),
		AutomaticSize = Enum.AutomaticSize.X,
		LayoutOrder = 2,
		Visible = props.Stat ~= nil,
	}, top)
	local caption = Make.label(props.Caption or "", { Size = "Caption", Font = "Body", Text = "InkSoft", On = FILL }, {
		LayoutOrder = 2,
		Visible = props.Caption ~= nil,
	}, lines)

	local hit = Make.hit({ Name = "Hit", Size = UDim2.fromScale(1, 1), ZIndex = 2 }, root)
	Focus.attach(hit, "Medium")

	local self = setmetatable({
		Instance = root,
		Hit = hit,
		Preview = well,
		_stroke = stroke,
		_scale = scale,
		_name = name,
		_stat = stat,
		_caption = caption,
		_badge = nil :: Chip.Chip?,
		_onActivated = props.OnActivated,
		_connections = {} :: { RBXScriptConnection },
	}, Card)

	for _, connection in Motion.pressable(hit, scale) do
		table.insert(self._connections, connection)
	end
	table.insert(self._connections, hit.Activated:Connect(function()
		UiSound.play("click")
		if self._onActivated then
			task.spawn(self._onActivated)
		end
	end))
	self:setState(props.State)
	self:setSelected(props.Selected == true)
	root.Parent = props.Parent
	return self
end

export type Card = typeof(Card.new({ Name = "" }))

function Card.setState(self: Card, state: State?)
	if self._badge then
		self._badge:Destroy()
		self._badge = nil
	end
	if state then
		local badge = Chip.new({ Text = Text.Common[state], Fill = STATE_FILL[state], Outline = true, Parent = self.Preview, Name = "State" })
		badge.Instance.AnchorPoint = Vector2.new(1, 0)
		badge.Instance.Position = UDim2.new(1, -Theme.Space.XS, 0, Theme.Space.XS)
		self._badge = badge
	end
end

function Card.setSelected(self: Card, selected: boolean)
	self._stroke.Color = Theme.color(if selected then SELECTED else "Ink")
	self._stroke.Thickness = if selected then Theme.Stroke.Heavy else Theme.Stroke.Regular
end

function Card.setStat(self: Card, text: string)
	self._stat.Text = text
	self._stat.Visible = true
end

function Card.onActivated(self: Card, handler: () -> ())
	self._onActivated = handler
end

function Card.Destroy(self: Card)
	for _, connection in self._connections do
		connection:Disconnect()
	end
	Motion.stop(self._scale)
	local ring = self.Hit.SelectionImageObject
	if ring then
		ring:Destroy()
	end
	self.Instance:Destroy()
end

return Card

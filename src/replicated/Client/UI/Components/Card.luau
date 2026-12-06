--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Text = require(Shared.Config.Text) :: any
local Rarities = require(Shared.Config.Rarities) :: any
local UI = script.Parent.Parent
local Focus = require(UI.Focus)
local Glyph = require(UI.Glyph)
local Make = require(UI.Make)
local Motion = require(UI.Motion)
local Theme = require(UI.Theme)
local UiSound = require(UI.UiSound)
local Chip = require(script.Parent.Chip)

local Card = {}
Card.__index = Card

export type State = "Owned" | "Equipped" | "Locked" | "New" | "Safe" | "Favorite"
export type Tag = { Text: string, Fill: string, Gradient: { string }? }
export type Props = {
	Name: string,
	Empty: boolean?,
	Stat: string?,
	Rarity: string?,
	Caption: string?,
	Tags: { Tag }?,
	TagBand: boolean?,
	Finish: string?,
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
local STATE_FILL: { [string]: string } = { Owned = "Mint", Equipped = "Teal", Locked = "Ink", New = "Coral", Safe = "Teal", Favorite = "Coral" }
local STATE_GLYPH: { [string]: string } = { Safe = "shield", Favorite = "heart" }
local SELECTED = "Teal"
local EMPTY_FILL = "Sand"
local EMPTY_TEXT = "TextMuted"
local EMPTY_GLYPH = "plus"

local function emptyCard(props: Props, root: Frame, width: number)
	local face = Make.fill(EMPTY_FILL, {
		Name = "Face",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
	}, root)
	Make.corner(face, "Medium")
	local stroke = Make.stroke(face, "Thin", EMPTY_TEXT)
	local scale = Make.scale(face)
	local column = Make.frame({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(width - 2 * Theme.Space.M, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
	}, face)
	Make.list(column, "V", Theme.Space.S, { HorizontalAlignment = Enum.HorizontalAlignment.Center })
	local glyph = Glyph.new(EMPTY_GLYPH, COMPONENT.GlyphSize.Huge, Theme.text(EMPTY_TEXT, EMPTY_FILL))
	glyph.LayoutOrder = 1
	glyph.Parent = column
	local name = Make.label(props.Name, { Size = "Body", Font = "Heading", Text = EMPTY_TEXT, On = EMPTY_FILL }, {
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Center,
		LayoutOrder = 2,
	}, column)
	return face, stroke, scale, name
end

-- A gradient multiplies the frame's own color, so the frame is set to Paper and the tokens are blended toward Paper in the keys.
local function blend(frame: GuiObject, roles: { string }, mix: number)
	local paper = Theme.color("Paper")
	local keys: { ColorSequenceKeypoint } = {}
	for index, role in roles do
		local at = if #roles == 1 then 0 else (index - 1) / (#roles - 1)
		table.insert(keys, ColorSequenceKeypoint.new(at, paper:Lerp(Theme.color(role), mix)))
	end
	if #keys == 1 then
		table.insert(keys, ColorSequenceKeypoint.new(1, keys[1].Value))
	end
	frame.BackgroundColor3 = paper
	Make.new("UIGradient", { Color = ColorSequence.new(keys), Rotation = COMPONENT.FinishWellRotation }, frame)
end

local function fullCard(props: Props, root: Frame)
	local pad = Theme.Space.M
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
	local finishWell = if props.Finish then COMPONENT.FinishWell[props.Finish] else nil
	if finishWell then
		blend(well, finishWell, COMPONENT.FinishWellMix)
		Make.new("UIStroke", { Color = Theme.color(finishWell[1]), Thickness = Theme.Stroke.Regular, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, well)
	elseif props.Rarity then
		well.BackgroundColor3 = Theme.color(WELL):Lerp(Theme.rarityFill(props.Rarity), COMPONENT.WellRarityMix)
	end
	local chips: { Chip.Chip } = {}
	local stage = well
	local tagged = props.Tags ~= nil and #props.Tags > 0
	-- Every card in a grid keeps the band, tagged or not, so all pets draw at one size.
	if tagged or props.TagBand then
		local band: number = COMPONENT.CardTagBand
		stage = Make.frame({ Name = "Stage", Position = UDim2.fromOffset(0, band), Size = UDim2.new(1, 0, 1, -band) }, well)
	end
	if props.Tags and tagged then
		local row = Make.frame({
			Name = "Tags",
			Position = UDim2.fromOffset(Theme.Space.XS, Theme.Space.XS),
			AutomaticSize = Enum.AutomaticSize.XY,
			ZIndex = 2,
		}, well)
		Make.list(row, "H", Theme.Space.XS)
		for index, tag in props.Tags do
			local chip = Chip.new({ Text = tag.Text, Fill = tag.Fill, Outline = true, Parent = row, LayoutOrder = index, Name = tag.Text })
			if tag.Gradient then
				blend(chip.Instance, tag.Gradient, COMPONENT.TagGradientMix)
			end
			table.insert(chips, chip)
		end
	end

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
		TextScaled = true,
		LayoutOrder = 1,
	}, top)
	Make.new("UITextSizeConstraint", { MinTextSize = Theme.Size.Caption, MaxTextSize = Theme.Size.Label }, name)
	Make.flex(name)
	local under = Make.frame({ Name = "Under", Size = UDim2.new(1, 0, 0, Theme.Size.Label + Theme.Space.XS), LayoutOrder = 2 }, lines)
	Make.list(under, "H", Theme.Space.S, { VerticalAlignment = Enum.VerticalAlignment.Center })
	local caption = Make.label(props.Caption or "", { Size = "Caption", Font = "Body", Text = "InkSoft", On = FILL }, {
		AutomaticSize = Enum.AutomaticSize.None,
		Size = UDim2.fromScale(0, 1),
		TextTruncate = Enum.TextTruncate.AtEnd,
		LayoutOrder = 1,
		Visible = props.Caption ~= nil,
	}, under)
	Make.flex(caption)
	local stat = Make.label(props.Stat or "", { Size = "Label", Font = "Numbers", Text = "TextGood", On = FILL }, {
		Size = UDim2.fromScale(0, 1),
		AutomaticSize = Enum.AutomaticSize.X,
		LayoutOrder = 2,
		Visible = props.Stat ~= nil,
	}, under)
	return face, stroke, scale, name, well, stat, caption, chips, stage
end

function Card.new(props: Props)
	local width: number = props.Width or COMPONENT.CardWidth
	local height: number = props.Height or COMPONENT.CardHeight
	local empty = props.Empty == true
	local root = Make.frame({
		Name = "Card",
		Size = UDim2.fromOffset(width, height),
		LayoutOrder = props.LayoutOrder or 0,
	})
	local face: Frame, stroke: UIStroke, scale: UIScale, name: TextLabel
	local well: Frame, stat: TextLabel, caption: TextLabel
	local tags: { Chip.Chip } = {}
	local stage: Frame
	if empty then
		face, stroke, scale, name = emptyCard(props, root, width)
		well, stat, caption, stage = face, name, name, face
	else
		face, stroke, scale, name, well, stat, caption, tags, stage = fullCard(props, root)
	end

	local hit = Make.hit({ Name = "Hit", Size = UDim2.fromScale(1, 1), ZIndex = 2 }, root)
	Focus.attach(hit, "Medium")

	local self = setmetatable({
		Instance = root,
		Hit = hit,
		Preview = stage,
		_well = well,
		_empty = empty,
		_stroke = stroke,
		_scale = scale,
		_name = name,
		_stat = stat,
		_caption = caption,
		_outline = if props.Rarity and not empty and (Rarities.ById[props.Rarity].Order :: number) >= COMPONENT.RarityOutlineFrom
			then Theme.rarityFill(props.Rarity)
			else Theme.color("Ink"),
		_badge = nil :: Chip.Chip?,
		_tags = tags,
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
	if state and not self._empty then
		local badge = Chip.new({
			Text = Text.Common[state],
			Glyph = STATE_GLYPH[state],
			Fill = STATE_FILL[state],
			Outline = true,
			Parent = self._well,
			Name = "State",
		})
		badge.Instance.AnchorPoint = Vector2.new(1, 0)
		badge.Instance.Position = UDim2.new(1, -Theme.Space.XS, 0, Theme.Space.XS)
		self._badge = badge
	end
end

function Card.setSelected(self: Card, selected: boolean)
	if self._empty then
		return
	end
	self._stroke.Color = if selected then Theme.color(SELECTED) else self._outline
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
	for _, chip in self._tags do
		chip:Destroy()
	end
	if self._badge then
		self._badge:Destroy()
		self._badge = nil
	end
	local ring = self.Hit.SelectionImageObject
	if ring then
		ring:Destroy()
	end
	self.Instance:Destroy()
end

return Card

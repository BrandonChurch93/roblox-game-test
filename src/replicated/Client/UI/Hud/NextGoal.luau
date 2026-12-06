--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Text = require(Shared.Config.Text) :: any
local UI = script.Parent.Parent
local Focus = require(UI.Focus)
local Glyph = require(UI.Glyph)
local Make = require(UI.Make)
local Motion = require(UI.Motion)
local Theme = require(UI.Theme)
local UiSound = require(UI.UiSound)
local ProgressBar = require(UI.Components.ProgressBar)

local NextGoal = {}
NextGoal.__index = NextGoal

export type Props = { Parent: Instance?, OnActivated: (() -> ())?, LayoutOrder: number? }
export type Goal = { Thing: string, Price: string, Progress: number, Glyph: string? }

local HUD = Theme.Hud
local FILL = "Paper"
local MARK = "TealDeep"

function NextGoal.new(props: Props)
	local glyphSize: number = Theme.Component.GlyphSize.Small
	local pad = Theme.Space.M
	local height = 2 * pad + glyphSize + Theme.Space.S + HUD.GoalBarHeight
	local root = Make.frame({
		Name = "NextGoal",
		Size = UDim2.fromOffset(HUD.GoalWidth, height),
		LayoutOrder = props.LayoutOrder or 0,
		Visible = false,
	})
	local face = Make.fill(FILL, {
		Name = "Face",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
	}, root)
	Make.corner(face, "Medium")
	Make.stroke(face, "Regular", "Ink")
	Make.shadow(face)
	local scale = Make.scale(face)
	Make.padding(face, pad)
	Make.list(face, "V", Theme.Space.S)
	local top = Make.frame({ Size = UDim2.new(1, 0, 0, glyphSize), LayoutOrder = 1 }, face)
	Make.list(top, "H", Theme.Space.S)
	local holder = Make.frame({ Name = "Glyph", Size = UDim2.fromOffset(glyphSize, glyphSize), LayoutOrder = 1 }, top)
	local label = Make.label("", { Size = "Body", Font = "Heading", Text = "Ink", On = FILL }, {
		AutomaticSize = Enum.AutomaticSize.None,
		Size = UDim2.fromScale(0, 1),
		TextTruncate = Enum.TextTruncate.AtEnd,
		LayoutOrder = 2,
	}, top)
	Make.flex(label)
	local bar = ProgressBar.new({ Height = HUD.GoalBarHeight, Parent = face, LayoutOrder = 2 })

	local hit = Make.hit({ Name = "Hit", Size = UDim2.fromScale(1, 1), ZIndex = 2 }, root)
	Focus.attach(hit, "Medium")

	local self = setmetatable({
		Instance = root,
		Hit = hit,
		_scale = scale,
		_holder = holder,
		_glyph = nil :: Frame?,
		_glyphName = "",
		_label = label,
		_bar = bar,
		_connections = Motion.pressable(hit, scale),
	}, NextGoal)
	table.insert(self._connections, hit.Activated:Connect(function()
		UiSound.play("click")
		if props.OnActivated then
			task.spawn(props.OnActivated)
		end
	end))
	root.Parent = props.Parent
	return self
end

export type NextGoal = typeof(NextGoal.new({}))

function NextGoal.set(self: NextGoal, goal: Goal?)
	if not goal then
		self.Instance.Visible = false
		return
	end
	local glyphName = goal.Glyph or "flag"
	if glyphName ~= self._glyphName then
		if self._glyph then
			self._glyph:Destroy()
		end
		local glyph = Glyph.new(glyphName, Theme.Component.GlyphSize.Small, Theme.color(MARK))
		glyph.Parent = self._holder
		self._glyph = glyph
		self._glyphName = glyphName
	end
	self._label.Text = Copy.named(Text.Hud.NextGoal, { thing = goal.Thing, price = goal.Price })
	if self.Instance.Visible then
		self._bar:set(goal.Progress)
	else
		self._bar:snap(goal.Progress)
	end
	self.Instance.Visible = true
end

function NextGoal.Destroy(self: NextGoal)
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

return NextGoal

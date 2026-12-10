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
export type Goal = { Thing: string, Price: string, Progress: number, Place: string? }

local HUD = Theme.Hud
local FILL = "Paper"
local MARK = "TealDeep"
local BAR = "Teal"
local READY = "Mint"
local TEXT = "Ink"
local READY_TEXT = "TextGood"

function NextGoal.new(props: Props)
	local glyphSize: number = Theme.Component.GlyphSize.Medium
	local pad = Theme.Space.M
	local height = 2 * pad + glyphSize + Theme.Space.S + HUD.GoalBarHeight
	-- The card takes the wallet's width: fitted to its line, the cash, gem and goal right edges ran ragged (HUD, loop pass 2).
	local root = Make.frame({
		Name = "NextGoal",
		AutomaticSize = Enum.AutomaticSize.XY,
		LayoutOrder = props.LayoutOrder or 0,
		Visible = false,
	})
	local face = Make.fill(FILL, {
		Name = "Face",
		Size = UDim2.fromOffset(HUD.StackWidth, height),
		AutomaticSize = Enum.AutomaticSize.Y,
	}, root)
	Make.corner(face, "Medium")
	Make.stroke(face, "Regular", "Ink")
	Make.shadow(face)
	local scale = Make.scale(face)
	Make.padding(face, pad)
	Make.list(face, "V", Theme.Space.S)
	local top = Make.frame({ Size = UDim2.fromOffset(0, glyphSize), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 1 }, face)
	Make.list(top, "H", Theme.Space.S)
	local flag = Glyph.new("flag", glyphSize, Theme.color(MARK))
	flag.LayoutOrder = 1
	flag.Parent = top
	local label = Make.label("", { Size = "Label", Font = "Heading", Text = TEXT, On = FILL }, {
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, glyphSize),
		TextTruncate = Enum.TextTruncate.AtEnd,
		LayoutOrder = 2,
	}, top)
	Make.new("UISizeConstraint", { MaxSize = Vector2.new(HUD.StackWidth - 2 * pad - glyphSize - Theme.Space.S, math.huge) }, label)
	local place = Make.label("", { Size = "Body", Font = "Body", Text = "InkSoft", On = FILL }, {
		AutomaticSize = Enum.AutomaticSize.XY,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Visible = false,
		LayoutOrder = 2,
	}, face)
	Make.new("UISizeConstraint", { MaxSize = Vector2.new(HUD.StackWidth - 2 * pad, math.huge) }, place)
	local bar = ProgressBar.new({ Height = HUD.GoalBarHeight, Color = BAR, Parent = face, LayoutOrder = 3 })

	local hit = Make.hit({ Name = "Hit", Size = UDim2.fromScale(1, 1), ZIndex = 2 }, root)
	Focus.attach(hit, "Medium")

	local self = setmetatable({
		Instance = root,
		Hit = hit,
		_ready = false,
		_scale = scale,
		_label = label,
		_place = place,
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
	-- Affordable: a full Teal bar under "Next" read as a stale state, so the bar turns Mint, the line says it is ready and the chip pops once.
	local ready = goal.Progress >= 1
	if ready ~= self._ready then
		self._ready = ready
		self._bar:setColor(if ready then READY else BAR)
		self._label.TextColor3 = Theme.text(if ready then READY_TEXT else TEXT, FILL)
		if ready and self.Instance.Visible then
			Motion.pop(self._scale)
		end
	end
	self._label.Text = Copy.named(if ready then Text.Hud.NextGoalReady else Text.Hud.NextGoal, { thing = goal.Thing, price = goal.Price })
	self._place.Text = goal.Place or ""
	self._place.Visible = goal.Place ~= nil
	if self.Instance.Visible then
		self._bar:set(goal.Progress)
	else
		self._bar:snap(goal.Progress)
	end
	self.Instance.Visible = true
end

function NextGoal.pop(self: NextGoal)
	if self.Instance.Visible then
		Motion.pop(self._scale)
	end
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

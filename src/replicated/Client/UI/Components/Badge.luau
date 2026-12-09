--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Format = require(Shared.Format)
local UI = script.Parent.Parent
local Make = require(UI.Make)
local Motion = require(UI.Motion)
local Theme = require(UI.Theme)

local Badge = {}
Badge.__index = Badge

export type Props = { Count: number?, Parent: Instance?, Corner: boolean? }

local COMPONENT = Theme.Component
local FILL = "Coral"
local DOT = -2
local UNSET = -1

function Badge.new(props: Props)
	local root = Make.fill(FILL, {
		Name = "Badge",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = if props.Corner == false then UDim2.fromScale(0.5, 0.5) else UDim2.new(1, -Theme.Space.S, 0, Theme.Space.S),
		ZIndex = 3,
	})
	Make.corner(root, "Pill")
	Make.stroke(root, "Thin", "Ink")
	local scale = Make.scale(root)
	local label = Make.label("", { Size = "Caption", Font = "Heading", Text = Theme.textOnRole(FILL), On = FILL }, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		TextXAlignment = Enum.TextXAlignment.Center,
	}, root)
	local self = setmetatable({ Instance = root, _label = label, _scale = scale, _count = UNSET }, Badge)
	self:set(props.Count)
	root.Parent = props.Parent
	return self
end

export type Badge = typeof(Badge.new({}))

function Badge.set(self: Badge, count: number?)
	local value = count or DOT
	if value == self._count then
		return
	end
	local grew = value > self._count and self._count >= 0
	self._count = value
	local root = self.Instance
	root.Visible = count == nil or value > 0
	if count == nil then
		root.Size = UDim2.fromOffset(COMPONENT.BadgeDotSize, COMPONENT.BadgeDotSize)
		self._label.Visible = false
	else
		local text = Format.number(value)
		local extra = math.max(0, #text - 1) * Theme.Space.S
		root.Size = UDim2.fromOffset(COMPONENT.BadgeSize + extra, COMPONENT.BadgeSize)
		self._label.Text = text
		self._label.Visible = true
	end
	if grew then
		Motion.pop(self._scale)
	end
end

-- A word in place of the count ("New"). It never pops: the Shop button must not pulse. Nil goes back to the count.
function Badge.setWord(self: Badge, word: string?)
	local root = self.Instance
	local list = root:FindFirstChild("WordList")
	local padding = root:FindFirstChild("WordPadding")
	if word == nil then
		if list then
			list:Destroy()
		end
		if padding then
			padding:Destroy()
		end
		root.AutomaticSize = Enum.AutomaticSize.None
		local count = self._count
		self._count = UNSET
		self:set(if count == DOT then nil else math.max(count, 0))
		return
	end
	if not list then
		Make.list(root, "H", 0, {
			Name = "WordList",
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
		})
	end
	if not padding then
		Make.padding(root, Theme.Space.S, 0).Name = "WordPadding"
	end
	root.Visible = true
	root.Size = UDim2.fromOffset(0, COMPONENT.BadgeSize)
	root.AutomaticSize = Enum.AutomaticSize.X
	self._label.Text = word
	self._label.Visible = true
end

function Badge.Destroy(self: Badge)
	Motion.stop(self._scale)
	self.Instance:Destroy()
end

return Badge

--!strict
local UI = script.Parent.Parent
local Make = require(UI.Make)
local Motion = require(UI.Motion)
local Theme = require(UI.Theme)

local Surface = {}
Surface.__index = Surface

export type Props = {
	Width: number,
	Height: number?,
	Name: string?,
	Parent: Instance?,
}

local FILL = "Paper"

-- The card sits inside a larger see-through group, so the whole card, its outline
-- and its drop fade as one picture and the drop is not cut off at the group's edge.
function Surface.new(props: Props)
	local bleed = Theme.Shadow.OffsetY + Theme.Space.S
	local fixed = props.Height ~= nil
	local wrap: CanvasGroup = Make.new("CanvasGroup", {
		Name = props.Name or "Surface",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(props.Width + 2 * bleed, if fixed then (props.Height :: number) + 2 * bleed else 0),
		AutomaticSize = if fixed then Enum.AutomaticSize.None else Enum.AutomaticSize.Y,
	})
	Make.padding(wrap, bleed)
	local card = Make.fill(FILL, {
		Name = "Card",
		Size = if fixed then UDim2.fromScale(1, 1) else UDim2.fromScale(1, 0),
		AutomaticSize = if fixed then Enum.AutomaticSize.None else Enum.AutomaticSize.Y,
		Active = true,
	}, wrap)
	Make.corner(card, "Large")
	Make.stroke(card, "Regular", "Ink")
	Make.shadow(card)
	local self = setmetatable({ Instance = wrap, Card = card, _bleed = bleed, _rest = wrap.Position, _open = false }, Surface)
	wrap.Parent = props.Parent
	return self
end

export type Surface = typeof(Surface.new({ Width = 0 }))

function Surface.resize(self: Surface, width: number, height: number)
	self.Instance.Size = UDim2.fromOffset(width + 2 * self._bleed, height + 2 * self._bleed)
end

function Surface.setRest(self: Surface, position: UDim2)
	self._rest = position
	self.Instance.Position = position
end

function Surface.moveTo(self: Surface, position: UDim2)
	self._rest = position
	if self._open then
		Motion.tween(self.Instance, Theme.Motion.Base, { Position = position })
	else
		self.Instance.Position = position
	end
end

function Surface.enter(self: Surface)
	self._open = true
	Motion.enter(self.Instance, self.Instance, self._rest)
end

function Surface.leave(self: Surface, onDone: () -> ())
	self._open = false
	Motion.leave(self.Instance, self.Instance, self._rest, onDone)
end

function Surface.Destroy(self: Surface)
	self.Instance:Destroy()
end

return Surface

--!strict
local Make = require(script.Parent.Make)
local Theme = require(script.Parent.Theme)

local Focus = {}

local GAP: number = Theme.Component.FocusRingGap
local WEIGHT: number = Theme.Stroke.Heavy
local RING_ROLE = "Sky"

-- The ring is drawn around the selected button. A hit area can be larger than
-- what is drawn, so the ring takes the drawn share of it on each axis.
function Focus.attach(hit: GuiButton, radius: string | number | UDim, xShare: number?, yShare: number?): Frame
	local reach = GAP + WEIGHT
	local ring = Make.frame({
		Name = "FocusRing",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(xShare or 1, 2 * reach, yShare or 1, 2 * reach),
	})
	local corner = Make.radius(radius)
	Make.corner(ring, if corner.Scale > 0 then corner else UDim.new(0, corner.Offset + reach))
	Make.stroke(ring, WEIGHT, RING_ROLE)
	hit.Selectable = true
	hit.SelectionImageObject = ring
	return ring
end

function Focus.has(hit: GuiObject): boolean
	return hit.Selectable and hit.SelectionImageObject ~= nil
end

return Focus

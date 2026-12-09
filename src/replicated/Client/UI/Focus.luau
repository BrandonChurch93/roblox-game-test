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
	local xs, ys = xShare or 1, yShare or 1
	-- A selection image ignores AnchorPoint: an anchored center put the ring's corner on the button's center.
	local ring = Make.frame({
		Name = "FocusRing",
		Position = UDim2.new((1 - xs) / 2, -reach, (1 - ys) / 2, -reach),
		Size = UDim2.new(xs, 2 * reach, ys, 2 * reach),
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

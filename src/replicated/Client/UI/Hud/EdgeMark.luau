--!strict
local UI = script.Parent.Parent
local Glyph = require(UI.Glyph)
local Make = require(UI.Make)
local Theme = require(UI.Theme)

local EdgeMark = {}
EdgeMark.__index = EdgeMark

export type Props = { Parent: Instance?, Fill: string, Glyph: string, Name: string? }

local LOOK = Theme.Hud.EdgeMark
local POINTER = "pointer"

function EdgeMark.new(props: Props)
	local size: number = LOOK.SizePx
	local reach = size + 2 * (LOOK.PointerPx + LOOK.PointerGapPx)
	local root = Make.frame({
		Name = props.Name or "EdgeMark",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(size, size),
		Visible = false,
	}, props.Parent)
	-- A CanvasGroup turns its glyph children with it; a plain Frame's Rotation leaves them upright.
	local orbit: CanvasGroup = Make.new("CanvasGroup", {
		Name = "Orbit",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(reach, reach),
	}, root)
	local pointer = Glyph.new(POINTER, LOOK.PointerPx, Theme.color(props.Fill))
	pointer.AnchorPoint = Vector2.new(0.5, 0)
	pointer.Position = UDim2.fromScale(0.5, 0)
	pointer.Parent = orbit
	local disc = Make.fill(props.Fill, { Name = "Disc", Size = UDim2.fromScale(1, 1) }, root)
	Make.corner(disc, "Full")
	Make.stroke(disc, "Regular", "Ink")
	local icon = Glyph.new(props.Glyph, LOOK.GlyphPx, Theme.textOn(props.Fill))
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.5)
	icon.Parent = disc
	return setmetatable({ Instance = root, _orbit = orbit }, EdgeMark)
end

export type EdgeMark = typeof(EdgeMark.new({ Fill = "Sun", Glyph = "pin" }))

-- Slides along its own edge past every shown item, to the nearer side that stays on screen: pinned on them, the mark covered the guide card (G6.1 five minutes round 5), pushed left past it, the home button (grab round 8), and on a side edge it sat on the wallet (Phase 7 night pass).
local function clear(at: Vector2, origin: Vector2, bounds: Vector2, inset: number, avoid: { GuiObject }, scale: number): Vector2
	local reach = (LOOK.SizePx / 2 + LOOK.PointerPx + LOOK.MarginPx) * scale
	local alongY = at.X <= inset + 0.5 or at.X >= bounds.X - inset - 0.5
	local best: Vector2? = nil
	for _, way in { -1, 1 } do
		local spot = at
		for _ = 0, #avoid do
			local moved = false
			for _, item in avoid do
				local size = item.AbsoluteSize
				if item.Visible and size.X > 0 then
					local corner = item.AbsolutePosition - origin
					local far = corner + size
					if spot.X > corner.X - reach and spot.X < far.X + reach and spot.Y > corner.Y - reach and spot.Y < far.Y + reach then
						if alongY then
							spot = Vector2.new(spot.X, if way < 0 then corner.Y - reach else far.Y + reach)
						else
							spot = Vector2.new(if way < 0 then corner.X - reach else far.X + reach, spot.Y)
						end
						moved = true
					end
				end
			end
			if not moved then
				break
			end
		end
		local free = if alongY then spot.Y >= inset and spot.Y <= bounds.Y - inset else spot.X >= inset and spot.X <= bounds.X - inset
		if free and (best == nil or (spot - at).Magnitude < (best - at).Magnitude) then
			best = spot
		end
	end
	return best or at
end

-- Shown only while the point is off screen or behind the camera, pinned to the edge of `area` on the line toward it.
function EdgeMark.point(self: EdgeMark, world: Vector3?, area: GuiObject, avoid: { GuiObject }?)
	local camera = workspace.CurrentCamera
	if not world or not camera then
		self.Instance.Visible = false
		return
	end
	local screen, onScreen = camera:WorldToScreenPoint(world)
	local origin = area.AbsolutePosition
	local bounds = area.AbsoluteSize
	-- Everything here is in screen pixels; the HUD's UIScale (0.62 on a phone) applies to the offset written back, so it is divided out.
	local scale = if self.Instance.AbsoluteSize.X > 0 then self.Instance.AbsoluteSize.X / LOOK.SizePx else 1
	local inset = (LOOK.MarginPx + LOOK.SizePx / 2 + LOOK.PointerPx) * scale
	local spot = Vector2.new(screen.X, screen.Y) - origin
	if onScreen and screen.Z > 0 and spot.X > inset and spot.Y > inset and spot.X < bounds.X - inset and spot.Y < bounds.Y - inset then
		self.Instance.Visible = false
		return
	end
	local center = bounds / 2
	-- From camera space, not the projection: a point near the camera plane projects to infinity, and infinity times zero put the mark in the corner.
	local relative = camera.CFrame:PointToObjectSpace(world)
	local way = Vector2.new(relative.X, -relative.Y)
	if way.Magnitude < 1e-3 then
		way = Vector2.new(0, 1)
	end
	local half = center - Vector2.new(inset, inset)
	local stretch = math.min(half.X / math.max(math.abs(way.X), 1e-3), half.Y / math.max(math.abs(way.Y), 1e-3))
	local at = center + way * stretch
	if avoid then
		at = clear(at, origin, bounds, inset, avoid, scale)
	end
	self.Instance.Position = UDim2.fromOffset(at.X / scale, at.Y / scale)
	self._orbit.Rotation = math.deg(math.atan2(way.X, -way.Y))
	self.Instance.Visible = true
end

function EdgeMark.Destroy(self: EdgeMark)
	self.Instance:Destroy()
end

return EdgeMark

--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Text = require(Shared.Config.Text) :: any
local UI = script.Parent.Parent
local Glyph = require(UI.Glyph)
local Make = require(UI.Make)
local Theme = require(UI.Theme)
local Ring = require(UI.Components.Ring)

local Minimap = {}
Minimap.__index = Minimap

-- In map units, as for dots: a ring has Center and Radius, any other road a line of Points.
export type Road = { Points: { Vector2 }?, Center: Vector2?, Radius: number? }
export type Props = { Size: number, Roads: { Road }?, Parent: Instance? }

local HUD = Theme.Hud
local DAY = "Sun"
local NIGHT = "Violet"
local BASE = "Paper"
local LAND = "Mint"
local MARK = "Sky"
local ROAD = "InkSoft"
local ARROW = "heading"

export type Dot = { Fill: string, X: number, Y: number }

function Minimap.new(props: Props)
	local size = props.Size
	local edge = Theme.Stroke.Regular
	local band: number = HUD.MinimapRing
	local root = Make.fill("Ink", { Name = "Minimap", Size = UDim2.fromOffset(size, size) })
	Make.corner(root, "Full")
	Make.shadow(root)
	local ringSize = size - 2 * edge
	local holder = Make.frame({ Position = UDim2.fromOffset(edge, edge), Size = UDim2.fromOffset(ringSize, ringSize) }, root)
	local under = Ring.new({ Size = ringSize, Weight = band, Color = NIGHT, Track = DAY, Parent = holder })
	local over = Ring.new({ Size = ringSize, Weight = band, Color = DAY, NoTrack = true, Parent = holder })
	local inset = edge + band
	local map = Make.fill(BASE, {
		Name = "Map",
		Position = UDim2.fromOffset(inset, inset),
		Size = UDim2.fromOffset(size - 2 * inset, size - 2 * inset),
		ClipsDescendants = true,
	}, root)
	Make.corner(map, "Full")
	Make.stroke(map, "Thin", "Ink")
	local land = Make.fill(LAND, {
		Name = "Land",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = HUD.MinimapLandTransparency,
	}, map)
	Make.corner(land, "Full")
	-- One group, so two roads that cross do not darken where they overlap.
	local roads: CanvasGroup = Make.new("CanvasGroup", {
		Name = "Roads",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		GroupTransparency = HUD.MinimapRoadTransparency,
	}, map)
	Make.corner(roads, "Full")
	local zoom: number = HUD.MinimapZoom
	local pan = Make.frame({
		Name = "Pan",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(zoom, zoom),
	}, roads)
	local road: number = HUD.MinimapRoad
	local middle = Vector2.new(0.5, 0.5)
	for _, line in props.Roads or {} do
		local center, radius, points = line.Center, line.Radius, line.Points
		if center and radius then
			local ring = Make.frame({
				Name = "Ring",
				AnchorPoint = middle,
				Position = UDim2.fromScale(0.5 + center.X / 2, 0.5 + center.Y / 2),
				Size = UDim2.fromScale(radius, radius),
			}, pan)
			Make.corner(ring, "Full")
			Make.stroke(ring, road, ROAD)
		elseif points then
			for index = 1, #points - 1 do
				local a = middle + points[index] / 2
				local b = middle + points[index + 1] / 2
				local span = b - a
				local piece = Make.fill(ROAD, {
					Name = "Road",
					AnchorPoint = middle,
					Position = UDim2.fromScale((a.X + b.X) / 2, (a.Y + b.Y) / 2),
					Size = UDim2.new(span.Magnitude, road, 0, road),
					Rotation = math.deg(math.atan2(span.Y, span.X)),
				}, pan)
				Make.corner(piece, "Full")
			end
		end
	end
	local dots = Make.frame({ Name = "Dots", Size = UDim2.fromScale(1, 1), ZIndex = 2 }, map)
	-- A dot resting on the rim at north slid under the letter, so the letter sits on its own disc above the dots.
	local northSize: number = Theme.Component.GlyphSize.Small
	local north = Make.fill(BASE, {
		Name = "North",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, Theme.Space.XS),
		Size = UDim2.fromOffset(northSize, northSize),
		ZIndex = 3,
	}, map)
	Make.corner(north, "Full")
	Make.label(Text.Hud.North, { Size = "Caption", Font = "Display", Text = "Ink", On = BASE }, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		TextXAlignment = Enum.TextXAlignment.Center,
	}, north)
	local arrowSize: number = HUD.MinimapArrow
	local marker = Make.fill(MARK, {
		Name = "You",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(arrowSize, arrowSize),
		ZIndex = 3,
	}, map)
	Make.corner(marker, "Full")
	Make.stroke(marker, "Thin", "Ink")
	local glyphSize: number = Theme.Component.GlyphSize.Medium
	local heading: CanvasGroup = Make.new("CanvasGroup", {
		Name = "Heading",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(glyphSize, glyphSize),
	}, marker)
	local arrow = Glyph.new(ARROW, glyphSize, Theme.textOn(MARK))
	arrow.Parent = heading

	local half = (size - 2 * inset) / 2
	local self = setmetatable({
		Instance = root,
		Map = map,
		Marker = marker,
		_dots = dots,
		_pan = pan,
		_heading = heading,
		_mapSize = size - 2 * inset,
		_northReach = (half - Theme.Space.XS - northSize / 2) / half,
		_northClear = ((northSize + HUD.MinimapDot) / 2 + Theme.Space.L) / half,
		_marks = {} :: { { Frame: Frame, Point: Vector2 } },
		_player = Vector2.zero,
		_under = under,
		_over = over,
		_night = false,
	}, Minimap)
	self:setClock(0, 1)
	root.Parent = props.Parent
	return self
end

export type Minimap = typeof(Minimap.new({ Size = 0 }))

-- The ring is the whole day and night cycle with now at the top, read clockwise:
-- the Sun arc is daylight still to come, the Violet arc is the night.
function Minimap.setClock(self: Minimap, cycleShare: number, dayShare: number)
	local night = cycleShare >= dayShare
	if night ~= self._night then
		self._night = night
		self._under:setTrack(if night then NIGHT else DAY)
		self._under:setColor(if night then DAY else NIGHT)
		self._over:setColor(if night then NIGHT else DAY)
	end
	if night then
		self._under:set(1 - cycleShare + dayShare)
		self._over:set(1 - cycleShare)
	else
		self._under:set(1 - cycleShare)
		self._over:set(dayShare - cycleShare)
	end
end

-- The view follows the player at MinimapZoom; a dot outside the view rests on the rim, pointing the way to it.
-- A dot under the player's marker hides: peeking out, it read as a cap on the arrow.
-- A dot near the N turns about the middle until it clears the letter: on top of it, it read as part of the badge.
function Minimap._place(self: Minimap)
	local zoom: number = HUD.MinimapZoom
	local reach: number = HUD.MinimapDotReach
	local covered = (HUD.MinimapArrow + HUD.MinimapDot) / self._mapSize
	local north, clear = self._northReach, self._northClear
	local northAt = Vector2.new(0, -north)
	for _, mark in self._marks do
		local offset = (mark.Point - self._player) * zoom
		if offset.Magnitude > reach then
			offset = offset.Unit * reach
		end
		local radius = offset.Magnitude
		if radius > 0 and (offset - northAt).Magnitude < clear then
			local cosine = math.clamp((radius * radius + north * north - clear * clear) / (2 * radius * north), -1, 1)
			local turned = math.acos(cosine) * (if offset.X < 0 then -1 else 1)
			offset = Vector2.new(math.sin(turned), -math.cos(turned)) * radius
		end
		mark.Frame.Position = UDim2.fromScale(0.5 + offset.X / 2, 0.5 + offset.Y / 2)
		mark.Frame.Visible = offset.Magnitude >= covered
	end
end

-- X and Y run from -1 to 1 across the whole town, north up.
function Minimap.setDots(self: Minimap, dots: { Dot }?)
	self._dots:ClearAllChildren()
	table.clear(self._marks)
	local size: number = HUD.MinimapDot
	for index, dot in dots or {} do
		local mark = Make.fill(dot.Fill, {
			Name = "Dot" .. index,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(size, size),
		}, self._dots)
		Make.corner(mark, "Full")
		Make.stroke(mark, "Thin", "Ink")
		table.insert(self._marks, { Frame = mark, Point = Vector2.new(dot.X, dot.Y) })
	end
	self:_place()
end

-- X and Y as for dots. The marker stays in the middle and the map moves under it.
function Minimap.setPlayer(self: Minimap, x: number, y: number)
	local zoom: number = HUD.MinimapZoom
	self._player = Vector2.new(x, y)
	self._pan.Position = UDim2.fromScale(0.5 - x * zoom / 2, 0.5 - y * zoom / 2)
	self:_place()
end

function Minimap.setHeading(self: Minimap, degrees: number)
	self._heading.Rotation = degrees
end

function Minimap.Destroy(self: Minimap)
	self._under:Destroy()
	self._over:Destroy()
	self.Instance:Destroy()
end

return Minimap

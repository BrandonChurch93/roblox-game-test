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

export type Props = { Size: number, Parent: Instance? }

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
	local road: number = HUD.MinimapRoad
	for _, turn in { 0, 90 } do
		Make.fill(ROAD, {
			Name = "Road",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(1, 0, 0, road),
			Rotation = turn,
		}, roads)
	end
	local loop = Make.frame({
		Name = "Loop",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(HUD.MinimapLoopShare, HUD.MinimapLoopShare),
	}, roads)
	Make.corner(loop, "Full")
	Make.stroke(loop, road, ROAD)
	local dots = Make.frame({ Name = "Dots", Size = UDim2.fromScale(1, 1), ZIndex = 2 }, map)
	Make.label(Text.Hud.North, { Size = "Caption", Font = "Display", Text = "Ink", On = BASE }, {
		Name = "North",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, Theme.Space.S),
		ZIndex = 3,
	}, map)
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
	local arrow = Glyph.new(ARROW, Theme.Component.GlyphSize.Small, Theme.textOn(MARK))
	arrow.AnchorPoint = Vector2.new(0.5, 0.5)
	arrow.Position = UDim2.fromScale(0.5, 0.5)
	arrow.Parent = marker

	local self = setmetatable({
		Instance = root,
		Map = map,
		Marker = marker,
		_dots = dots,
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

-- X and Y run from -1 to 1 across the map, north up, scaled by the dot reach. A dot past the rim rests on it.
function Minimap.setDots(self: Minimap, dots: { Dot }?)
	self._dots:ClearAllChildren()
	local size: number = HUD.MinimapDot
	local reach: number = HUD.MinimapDotReach
	for index, dot in dots or {} do
		local offset = Vector2.new(dot.X, dot.Y)
		if offset.Magnitude > 1 then
			offset = offset.Unit
		end
		local mark = Make.fill(dot.Fill, {
			Name = "Dot" .. index,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5 + offset.X * reach / 2, 0.5 + offset.Y * reach / 2),
			Size = UDim2.fromOffset(size, size),
		}, self._dots)
		Make.corner(mark, "Full")
		Make.stroke(mark, "Thin", "Ink")
	end
end

-- X and Y as for dots. Past the rim the marker rests on it.
function Minimap.setPlayer(self: Minimap, x: number, y: number)
	local reach: number = HUD.MinimapDotReach
	local offset = Vector2.new(x, y)
	if offset.Magnitude > reach then
		offset = offset.Unit * reach
	end
	self.Marker.Position = UDim2.fromScale(0.5 + offset.X / 2, 0.5 + offset.Y / 2)
end

function Minimap.setHeading(self: Minimap, degrees: number)
	self.Marker.Rotation = degrees
end

function Minimap.Destroy(self: Minimap)
	self._under:Destroy()
	self._over:Destroy()
	self.Instance:Destroy()
end

return Minimap

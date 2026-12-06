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
local LAND = "Sand"
local MARK = "Sky"
local GRID = "InkSoft"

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
	local map = Make.fill(LAND, {
		Name = "Map",
		Position = UDim2.fromOffset(inset, inset),
		Size = UDim2.fromOffset(size - 2 * inset, size - 2 * inset),
		ClipsDescendants = true,
	}, root)
	Make.corner(map, "Full")
	Make.stroke(map, "Thin", "Ink")
	for _, turn in { 0, 90 } do
		Make.fill(GRID, {
			Name = "Cross",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(1, 0, 0, Theme.Stroke.Thin),
			Rotation = turn,
			BackgroundTransparency = HUD.MinimapGridTransparency,
		}, map)
	end
	local reach = Make.frame({
		Name = "Reach",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.5, 0.5),
	}, map)
	Make.corner(reach, "Full")
	Make.stroke(reach, "Thin", GRID, HUD.MinimapGridTransparency)
	Make.label(Text.Hud.North, { Size = "Caption", Font = "Display", Text = "Ink", On = LAND }, {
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
	local arrow = Glyph.new("arrow_up", Theme.Component.GlyphSize.Small, Theme.textOn(MARK))
	arrow.AnchorPoint = Vector2.new(0.5, 0.5)
	arrow.Position = UDim2.fromScale(0.5, 0.5)
	arrow.Parent = marker

	local self = setmetatable({
		Instance = root,
		Map = map,
		Marker = marker,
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

function Minimap.setHeading(self: Minimap, degrees: number)
	self.Marker.Rotation = degrees
end

function Minimap.Destroy(self: Minimap)
	self._under:Destroy()
	self._over:Destroy()
	self.Instance:Destroy()
end

return Minimap

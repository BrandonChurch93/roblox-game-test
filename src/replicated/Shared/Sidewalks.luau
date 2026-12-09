--!strict
-- The paths pedestrians walk, from Config/Life.Pedestrians.Walks and the built roads: a loop round a block on the
-- middle of its sidewalks, a circle on a ring road's inner sidewalk, or a line along a deck walked out and back.
-- Pure: AmbientLife and the tests use it.
local Sidewalks = {}

local ARC_PIECES = 6
local LINE_STEP_STUDS = 4
local RING_STEP_STUDS = 8

export type Walk = {
	Index: number,
	Kind: string,
	Zone: string?,
	Points: { Vector3 },
	-- Distance along the path at each point.
	Along: { number },
	Length: number,
	Closed: boolean,
	-- Offsets across the path a walker may take: any value between them on a block, one of them on a line.
	Offsets: { number },
	Center: Vector3,
	Reach: number,
}

local function deckOf(decks: { any }, id: string): any
	for _, deck in decks do
		if deck.Id == id and deck.Shape == "rect" then
			return deck
		end
	end
	error(`Sidewalks: no built road {id}`, 0)
end

local function finish(walk: Walk)
	local along = { 0 }
	local total = 0
	local points = walk.Points
	local count = #points
	local last = if walk.Closed then count else count - 1
	for index = 1, last do
		local a, b = points[index], points[index % count + 1]
		total += (b - a).Magnitude
		along[index + 1] = total
	end
	walk.Along = along
	walk.Length = total
	local sum = Vector3.zero
	for _, point in points do
		sum += point
	end
	walk.Center = sum / count
	local reach = 0
	for _, point in points do
		reach = math.max(reach, (point - walk.Center).Magnitude)
	end
	walk.Reach = reach
end

-- A rectangle with rounded corners, counterclockwise seen from above, starting on its low z side.
local function roundedRect(x0: number, z0: number, x1: number, z1: number, y: number, radius: number): { Vector3 }
	local points: { Vector3 } = {}
	local corners = {
		{ x1 - radius, z0 + radius, -90 },
		{ x1 - radius, z1 - radius, 0 },
		{ x0 + radius, z1 - radius, 90 },
		{ x0 + radius, z0 + radius, 180 },
	}
	for _, corner in corners do
		for piece = 0, ARC_PIECES do
			local angle = math.rad(corner[3] + 90 * piece / ARC_PIECES)
			table.insert(points, Vector3.new(corner[1] + math.cos(angle) * radius, y, corner[2] + math.sin(angle) * radius))
		end
	end
	return points
end

-- A circle on a ring road's inner sidewalk, turning the same way as a block's loop so its curb is on the same side.
local function innerCircle(road: any, curb: number, middle: number, y: number, step: number): { Vector3 }
	local radius = road.Radius - road.Width / 2 - curb - middle
	local count = math.max(12, math.ceil(2 * math.pi * radius / step))
	local points: { Vector3 } = {}
	for index = 0, count - 1 do
		local angle = 2 * math.pi * index / count
		table.insert(points, Vector3.new(road.Center[1] + math.cos(angle) * radius, y, road.Center[2] + math.sin(angle) * radius))
	end
	return points
end

local function ringOf(world: any, id: string): any
	for _, row in world.Roads do
		if row.Id == id and row.Kind == "ring" then
			return row
		end
	end
	error(`Sidewalks: no ring road {id}`, 0)
end

function Sidewalks.build(world: any, plan: any, layout: any, config: any, zones: any): { Walk }
	local ids: { string } = {}
	for _, row in plan.Roads do
		table.insert(ids, row.Id)
	end
	local decks = layout.decks(world, ids, plan.PointLimits)
	local levels = layout.levels(world)
	local curb = world.RoadBuild.CurbWidthStuds
	local inset = config.WalkInsetStuds
	local middle = (inset[1] + inset[2]) / 2
	local spread = (inset[2] - inset[1]) / 2
	local walks: { Walk } = {}
	for _, row in config.Walks do
		local walk: Walk = {
			Index = #walks + 1,
			Kind = row.Kind,
			Zone = nil,
			Points = {},
			Along = {},
			Length = 0,
			Closed = row.Kind ~= "line",
			Offsets = {},
			Center = Vector3.zero,
			Reach = 0,
		}
		if row.Kind == "block" then
			local xa, xb = deckOf(decks, row.X[1]), deckOf(decks, row.X[2])
			local za, zb = deckOf(decks, row.Z[1]), deckOf(decks, row.Z[2])
			if xa.Mid > xb.Mid then
				xa, xb = xb, xa
			end
			if za.Mid > zb.Mid then
				za, zb = zb, za
			end
			local x0 = xa.Mid + xa.Half + curb + middle
			local x1 = xb.Mid - xb.Half - curb - middle
			local z0 = za.Mid + za.Half + curb + middle
			local z1 = zb.Mid - zb.Half - curb - middle
			walk.Points = roundedRect(x0, z0, x1, z1, levels.WalkTop, config.CornerRadiusStuds)
			walk.Offsets = { -spread, spread }
		elseif row.Kind == "ring" then
			walk.Points = innerCircle(ringOf(world, row.Road), curb, middle, levels.WalkTop, RING_STEP_STUDS)
			walk.Offsets = { -spread, spread }
		else
			local deck = deckOf(decks, row.Road)
			local t = row.From
			while true do
				local x, z = layout.point(deck, t, 0)
				table.insert(walk.Points, Vector3.new(x, levels.DeckTop + layout.pointY(deck, x, z), z))
				if t >= row.To then
					break
				end
				t = math.min(t + LINE_STEP_STUDS, row.To)
			end
			walk.Offsets = table.clone(row.Offsets)
		end
		finish(walk)
		walk.Zone = zones.at(world.Zones, walk.Center.X, walk.Center.Y, walk.Center.Z)
		table.insert(walks, walk)
	end
	return walks
end

-- The point and the direction of travel at a distance along a walk, with the offset across it applied.
function Sidewalks.at(walk: Walk, distance: number, offset: number): (Vector3, Vector3)
	local points, along = walk.Points, walk.Along
	local count = #points
	local s = if walk.Closed then distance % walk.Length else math.clamp(distance, 0, walk.Length)
	local segments = if walk.Closed then count else count - 1
	local low, high = 1, segments
	while low < high do
		local mid = (low + high + 1) // 2
		if along[mid] <= s then
			low = mid
		else
			high = mid - 1
		end
	end
	local a, b = points[low], points[low % count + 1]
	local span = along[low + 1] - along[low]
	local share = if span > 0 then (s - along[low]) / span else 0
	local direction = b - a
	local flat = Vector3.new(direction.X, 0, direction.Z)
	local forward = if flat.Magnitude > 1e-6 then flat.Unit else Vector3.zAxis
	local across = Vector3.new(-forward.Z, 0, forward.X)
	return a:Lerp(b, share) + across * offset, forward
end

-- The distance from a point to the nearest point of a walk's bounding circle.
function Sidewalks.distance(walk: Walk, point: Vector3): number
	return math.max(0, (Vector3.new(point.X, walk.Center.Y, point.Z) - walk.Center).Magnitude - walk.Reach)
end

return Sidewalks

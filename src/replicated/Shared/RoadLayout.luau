--!strict
-- Where the built roads lie: decks, junctions, sidewalk strips, curb corners, the terrain cut.
-- Pure, requires nothing: the generators, the tests and the client's traffic all use it.
local RoadLayout = {}

local EPSILON = 0.01
local FAR = 1e9
local RING_TOUCH_STUDS = 1

export type Deck = {
	Id: string,
	Kind: string,
	Shape: string,
	Axis: string,
	T0: number,
	T1: number,
	Mid: number,
	Half: number,
	Built0: number,
	Built1: number,
	CX: number,
	CZ: number,
	Radius: number,
	Inner: number,
	Outer: number,
	RingLow: Deck?,
	RingHigh: Deck?,
	End0: EndCorner?,
	End1: EndCorner?,
	Points: { { number } }?,
}

-- Where a deck's end meets the end of a crossing deck: the side of the outer corner and how far the crossing deck reaches past the end.
export type EndCorner = { Side: number, Reach: number }

export type Junction = {
	From: number,
	To: number,
	Low: boolean,
	High: boolean,
	-- Where the road on each side meets the deck: two roads across from each other can differ in width.
	LowFrom: number,
	LowTo: number,
	HighFrom: number,
	HighTo: number,
	ZebraLow: { number }?,
	ZebraHigh: { number }?,
	Ring: boolean,
	Strip: number,
	RingCenter: number,
}

export type Corner = {
	Center: { number },
	From: { number },
	To: { number },
	Patch: { number },
	Road: string,
}

export type Mouth = { BearingDeg: number, HalfDeg: number, LineHalfDeg: number, Deck: Deck }

local STRAIGHT_KINDS = { street = true, boulevard = true, hill = true, pier = true, runway = true }

-- limits: for a road built only in part, how many of its points the build has reached.
function RoadLayout.decks(world: any, ids: { string }, limits: { [string]: number }?): { Deck }
	local overlap = world.RoadBuild.JunctionOverlapStuds
	local list: { Deck } = {}
	for _, id in ids do
		local road: any = nil
		for _, row in world.Roads do
			if row.Id == id then
				road = row
				break
			end
		end
		assert(road, `RoadLayout: no road {id} in World.Roads`)
		local half = road.Width / 2
		if road.Kind == "ring" then
			table.insert(list, {
				Id = id,
				Kind = road.Kind,
				Shape = "ring",
				Axis = "",
				T0 = 0,
				T1 = 0,
				Mid = 0,
				Half = half,
				Built0 = 0,
				Built1 = 0,
				CX = road.Center[1],
				CZ = road.Center[2],
				Radius = road.Radius,
				Inner = road.Radius - half,
				Outer = road.Radius + half,
			})
		elseif STRAIGHT_KINDS[road.Kind] then
			local points = road.Points
			local last = math.min(#points, if limits and limits[id] then limits[id] else #points)
			local index = 1
			while index < last do
				local a = points[index]
				local stop = index + 1
				local alongX = a[2] == points[stop][2]
				assert(alongX or a[1] == points[stop][1], `RoadLayout: {id} is not axis aligned`)
				-- Points in one line (the pier's ramp) make one deck, so no junction is found between its own pieces.
				while stop < last do
					local following = points[stop + 1]
					if (alongX and following[2] == a[2]) or (not alongX and following[1] == a[1]) then
						stop += 1
					else
						break
					end
				end
				local b = points[stop]
				index = stop
				local t0 = if alongX then math.min(a[1], b[1]) else math.min(a[2], b[2])
				local t1 = if alongX then math.max(a[1], b[1]) else math.max(a[2], b[2])
				table.insert(list, {
					Id = id,
					Kind = road.Kind,
					Shape = "rect",
					Axis = if alongX then "x" else "z",
					T0 = t0,
					T1 = t1,
					Mid = if alongX then a[2] else a[1],
					Half = half,
					Built0 = t0,
					Built1 = t1,
					CX = 0,
					CZ = 0,
					Radius = 0,
					Inner = 0,
					Outer = 0,
					Points = if road.Kind == "pier" then road.Points else nil,
				})
			end
		end
	end
	for _, deck in list do
		if deck.Shape ~= "rect" then
			continue
		end
		for _, ring in list do
			if ring.Shape ~= "ring" then
				continue
			end
			local ringT = if deck.Axis == "x" then ring.CX else ring.CZ
			local ringL = if deck.Axis == "x" then ring.CZ else ring.CX
			if math.abs(deck.Mid - ringL) > EPSILON then
				continue
			end
			if math.abs(math.abs(deck.T0 - ringT) - ring.Outer) <= RING_TOUCH_STUDS and deck.T0 > ringT then
				deck.RingLow = ring
				deck.Built0 = deck.T0 - overlap
			elseif math.abs(math.abs(deck.T1 - ringT) - ring.Outer) <= RING_TOUCH_STUDS and deck.T1 < ringT then
				deck.RingHigh = ring
				deck.Built1 = deck.T1 + overlap
			end
		end
	end
	-- Two roads that end on each other's centerline leave the outer square of the corner open; both decks reach across it.
	for _, deck in list do
		if deck.Shape ~= "rect" then
			continue
		end
		for _, lowEnd in { true, false } do
			local endT = if lowEnd then deck.T0 else deck.T1
			local ex, ez = RoadLayout.point(deck, endT, 0)
			for _, other in list do
				if other == deck or other.Shape ~= "rect" or other.Axis == deck.Axis then
					continue
				end
				local along = if other.Axis == "x" then ex else ez
				local across = if other.Axis == "x" then ez else ex
				if math.abs(across - other.Mid) > EPSILON then
					continue
				end
				local atLow = math.abs(along - other.T0) <= EPSILON
				if not atLow and math.abs(along - other.T1) > EPSILON then
					continue
				end
				local corner: EndCorner = { Side = if atLow then -1 else 1, Reach = other.Half }
				if lowEnd then
					deck.End0 = corner
					deck.Built0 = math.min(deck.Built0, deck.T0 - other.Half)
				else
					deck.End1 = corner
					deck.Built1 = math.max(deck.Built1, deck.T1 + other.Half)
				end
			end
		end
	end
	return list
end

function RoadLayout.rect(deck: Deck, built: boolean?): (number, number, number, number)
	local t0 = if built then deck.Built0 else deck.T0
	local t1 = if built then deck.Built1 else deck.T1
	if deck.Axis == "x" then
		return t0, deck.Mid - deck.Half, t1, deck.Mid + deck.Half
	end
	return deck.Mid - deck.Half, t0, deck.Mid + deck.Half, t1
end

function RoadLayout.bounds(deck: Deck, margin: number): (number, number, number, number)
	if deck.Shape == "ring" then
		local reach = deck.Outer + margin
		return deck.CX - reach, deck.CZ - reach, deck.CX + reach, deck.CZ + reach
	end
	local x0, z0, x1, z1 = RoadLayout.rect(deck)
	return x0 - margin, z0 - margin, x1 + margin, z1 + margin
end

-- A point given along the deck (t) and across it (offset from the centerline).
function RoadLayout.point(deck: Deck, t: number, offset: number): (number, number)
	if deck.Axis == "x" then
		return t, deck.Mid + offset
	end
	return deck.Mid + offset, t
end

-- Which side of the centerline is the right hand side for traffic that travels toward larger t.
function RoadLayout.rightOfPlus(deck: Deck): number
	return if deck.Axis == "x" then 1 else -1
end

-- The lanes of one direction, as distances from the centerline: inner edge, outer edge.
function RoadLayout.lanes(world: any, deck: Deck): (number, number)
	if deck.Kind == "boulevard" then
		return world.MedianWidth / 2, world.MedianWidth / 2 + world.LaneWidth
	end
	return 0, world.LaneWidth
end

-- Distance outside the deck's footprint. Zero or less inside.
function RoadLayout.outside(deck: Deck, x: number, z: number, built: boolean?): number
	if deck.Shape == "ring" then
		local dx, dz = x - deck.CX, z - deck.CZ
		return math.abs(math.sqrt(dx * dx + dz * dz) - deck.Radius) - deck.Half
	end
	local x0, z0, x1, z1 = RoadLayout.rect(deck, built)
	local dx = math.max(x0 - x, x - x1)
	local dz = math.max(z0 - z, z - z1)
	if dx <= 0 and dz <= 0 then
		return math.max(dx, dz)
	end
	local ox, oz = math.max(dx, 0), math.max(dz, 0)
	return math.sqrt(ox * ox + oz * oz)
end

-- How far the ground is lowered at a point so the decks sit one curb below the sidewalks.
-- The heights every street shares: sidewalks flush with lawns, the deck one curb lower.
function RoadLayout.levels(world: any): { [string]: number }
	local build = world.RoadBuild
	local walkTop = world.GroundY + build.SidewalkLiftStuds
	local deckTop = walkTop - world.CurbHeight
	return {
		WalkTop = walkTop,
		DeckTop = deckTop,
		CurbTop = walkTop + build.CurbLipStuds,
		MarkTop = deckTop + world.MarkingThicknessStuds,
		WalkThickness = build.SidewalkThicknessStuds,
		CurbThickness = build.SidewalkThicknessStuds + build.CurbLipStuds,
	}
end

-- The height of a deck's points at the place along it nearest (x, z); 0 for a deck whose points carry no height.
function RoadLayout.pointY(deck: Deck, x: number, z: number): number
	local points = deck.Points
	if not points or not points[1][3] then
		return 0
	end
	local t = if deck.Axis == "x" then x else z
	local function along(point: { number }): number
		return if deck.Axis == "x" then point[1] else point[2]
	end
	local nearest, best = points[1][3], math.huge
	for index = 1, #points - 1 do
		local a, b = points[index], points[index + 1]
		local ta, tb = along(a), along(b)
		local lo, hi = math.min(ta, tb), math.max(ta, tb)
		if t >= lo and t <= hi and hi > lo then
			return a[3] + (b[3] - a[3]) * (t - ta) / (tb - ta)
		end
		for _, point in { a, b } do
			local gap = math.abs(t - along(point))
			if gap < best then
				nearest, best = point[3], gap
			end
		end
	end
	return nearest
end

function RoadLayout.cutAt(world: any, decks: { Deck }, x: number, z: number): number
	local build = world.RoadBuild
	local cut, full, finish = build.TerrainCutStuds, build.TerrainCutFullStuds, build.TerrainCutEndStuds
	local depth, near = 0, 0
	for _, deck in decks do
		-- A raised deck clears the ground by itself; cutting under the pier sank the beach below the water.
		if RoadLayout.pointY(deck, x, z) - world.GroundY >= build.TerrainCutRaisedStuds then
			continue
		end
		local distance = RoadLayout.outside(deck, x, z, true)
		if distance <= full then
			return cut
		end
		if distance <= finish then
			near += 1
		end
		if distance < finish then
			depth = math.max(depth, cut * (finish - distance) / (finish - full))
		end
	end
	if near >= 2 then
		return cut
	end
	return depth
end

function RoadLayout.subtract(from: number, to: number, cuts: { { number } }): { { number } }
	table.sort(cuts, function(a, b)
		return a[1] < b[1]
	end)
	local kept: { { number } } = {}
	local cursor = from
	for _, cut in cuts do
		if cut[1] > cursor + EPSILON then
			table.insert(kept, { cursor, math.min(cut[1], to) })
		end
		cursor = math.max(cursor, cut[2])
		if cursor >= to then
			break
		end
	end
	if cursor < to - EPSILON then
		table.insert(kept, { cursor, to })
	end
	return kept
end

function RoadLayout.junctions(world: any, decks: { Deck }, deck: Deck): { Junction }
	local build = world.RoadBuild
	local radius = world.CurbCornerRadius
	local inset, length = build.ZebraInsetStuds, build.ZebraLengthStuds
	local low, high = deck.Mid - deck.Half, deck.Mid + deck.Half
	local list: { Junction } = {}
	for _, other in decks do
		if other == deck or other.Shape ~= "rect" then
			continue
		end
		local x0, z0, x1, z1 = RoadLayout.rect(other)
		local e0, e1, l0, l1 = z0, z1, x0, x1
		if deck.Axis == "x" then
			e0, e1, l0, l1 = x0, x1, z0, z1
		end
		if e1 < deck.T0 - EPSILON or e0 > deck.T1 + EPSILON or l1 < low - EPSILON or l0 > high + EPSILON then
			continue
		end
		local isLow, isHigh = l0 < low - EPSILON, l1 > high + EPSILON
		-- Two roads that meet this one at the same place from opposite sides are one crossing.
		local same: Junction? = nil
		for _, found in list do
			if e0 < found.To - EPSILON and e1 > found.From + EPSILON then
				same = found
			end
		end
		if same then
			if isLow then
				same.LowFrom = if same.Low then math.min(same.LowFrom, e0) else e0
				same.LowTo = if same.Low then math.max(same.LowTo, e1) else e1
				same.Low = true
			end
			if isHigh then
				same.HighFrom = if same.High then math.min(same.HighFrom, e0) else e0
				same.HighTo = if same.High then math.max(same.HighTo, e1) else e1
				same.High = true
			end
			same.From = math.min(same.From, e0)
			same.To = math.max(same.To, e1)
			continue
		end
		table.insert(list, {
			From = e0,
			To = e1,
			Low = isLow,
			High = isHigh,
			LowFrom = e0,
			LowTo = e1,
			HighFrom = e0,
			HighTo = e1,
			ZebraLow = nil,
			ZebraHigh = nil,
			Ring = false,
			Strip = 0,
			RingCenter = 0,
		})
	end
	for _, junction in list do
		junction.ZebraLow = if junction.From > deck.T0 + EPSILON then { junction.From - inset - length, junction.From - inset } else nil
		junction.ZebraHigh = if junction.To < deck.T1 - EPSILON then { junction.To + inset, junction.To + inset + length } else nil
	end
	local back = build.RingMouthZebraBackStuds
	local function ringEnd(ring: Deck?, lowEnd: boolean)
		if not ring then
			return
		end
		local ringT = if deck.Axis == "x" then ring.CX else ring.CZ
		local along = math.sqrt((ring.Outer + radius) ^ 2 - (deck.Half + radius) ^ 2)
		if lowEnd then
			local strip = ringT + along
			table.insert(list, {
				From = -FAR,
				To = strip - radius,
				Low = true,
				High = true,
				LowFrom = -FAR,
				LowTo = strip - radius,
				HighFrom = -FAR,
				HighTo = strip - radius,
				ZebraLow = nil,
				ZebraHigh = { strip - back, strip - back + length },
				Ring = true,
				Strip = strip,
				RingCenter = ringT,
			})
		else
			local strip = ringT - along
			table.insert(list, {
				From = strip + radius,
				To = FAR,
				Low = true,
				High = true,
				LowFrom = strip + radius,
				LowTo = FAR,
				HighFrom = strip + radius,
				HighTo = FAR,
				ZebraLow = { strip + back - length, strip + back },
				ZebraHigh = nil,
				Ring = true,
				Strip = strip,
				RingCenter = ringT,
			})
		end
	end
	ringEnd(deck.RingLow, true)
	ringEnd(deck.RingHigh, false)
	table.sort(list, function(a, b)
		return a.From < b.From
	end)
	return list
end

-- Where a circle crosses the band of a deck's side between two offsets: the stretch along the deck, or nil.
function RoadLayout.chord(deck: Deck, side: number, near: number, far: number, x: number, z: number, radius: number): { number }?
	local t = if deck.Axis == "x" then x else z
	local across = (if deck.Axis == "x" then z else x) - deck.Mid
	local lo, hi = math.min(side * near, side * far), math.max(side * near, side * far)
	local gap = math.max(lo - across, 0, across - hi)
	if gap >= radius then
		return nil
	end
	local reach = math.sqrt(radius * radius - gap * gap)
	return { t - reach, t + reach }
end

-- The stretches of sidewalk along each side: [-1] the side of smaller offset, [1] the other.
-- Holes are the level pads where a far road leaves this one: the sidewalk stops around each.
function RoadLayout.strips(world: any, deck: Deck, junctions: { Junction }, holes: { { X: number, Z: number, Radius: number } }?): { [number]: { { number } } }
	local radius = world.CurbCornerRadius
	local result: { [number]: { { number } } } = {}
	for _, side in { -1, 1 } do
		local cuts: { { number } } = {}
		for _, junction in junctions do
			if side < 0 and junction.Low then
				table.insert(cuts, { junction.LowFrom - radius, junction.LowTo + radius })
			elseif side > 0 and junction.High then
				table.insert(cuts, { junction.HighFrom - radius, junction.HighTo + radius })
			end
		end
		for _, hole in holes or {} do
			local stretch = RoadLayout.chord(deck, side, deck.Half, deck.Half + world.SidewalkWidth, hole.X, hole.Z, hole.Radius + world.PathBuild.MouthExtraStuds)
			if stretch then
				table.insert(cuts, stretch)
			end
		end
		result[side] = RoadLayout.subtract(deck.T0, deck.T1, cuts)
	end
	return result
end

-- The stretches where lane lines run: clear of every crossing and stop bar.
function RoadLayout.clear(world: any, deck: Deck, junctions: { Junction }): { { number } }
	local build = world.RoadBuild
	local margin = build.StopBarGapStuds + build.StopBarWidthStuds + build.ZebraInsetStuds
	local cuts: { { number } } = {}
	for _, junction in junctions do
		local zebraLow, zebraHigh = junction.ZebraLow, junction.ZebraHigh
		table.insert(cuts, {
			if zebraLow then zebraLow[1] - margin else junction.From,
			if zebraHigh then zebraHigh[2] + margin else junction.To,
		})
	end
	return RoadLayout.subtract(deck.T0, deck.T1, cuts)
end

function RoadLayout.corners(world: any, decks: { Deck }): { Corner }
	local radius = world.CurbCornerRadius
	local overlap = world.RoadBuild.JunctionOverlapStuds
	local seen: { [string]: boolean } = {}
	local list: { Corner } = {}

	local function push(deck: Deck, centerT: number, centerO: number, from: { number }, to: { number }, patch: { number })
		local cx, cz = RoadLayout.point(deck, centerT, centerO)
		local key = `{math.round(cx * 10)}:{math.round(cz * 10)}`
		if seen[key] then
			return
		end
		seen[key] = true
		local ax, az = RoadLayout.point(deck, patch[1], patch[2])
		local bx, bz = RoadLayout.point(deck, patch[3], patch[4])
		local swap = deck.Axis ~= "x"
		table.insert(list, {
			Center = { cx, cz },
			From = if swap then { from[2], from[1] } else from,
			To = if swap then { to[2], to[1] } else to,
			Patch = { math.min(ax, bx), math.min(az, bz), math.max(ax, bx), math.max(az, bz) },
			Road = deck.Id,
		})
	end

	for _, deck in decks do
		if deck.Shape ~= "rect" then
			continue
		end
		for _, junction in RoadLayout.junctions(world, decks, deck) do
			for _, side in { -1, 1 } do
				if (side < 0 and not junction.Low) or (side > 0 and not junction.High) then
					continue
				end
				local edge = side * deck.Half
				if junction.Ring then
					local strip = junction.Strip
					local toward = if strip > junction.RingCenter then -1 else 1
					local ring = (if toward < 0 then deck.RingLow else deck.RingHigh) :: Deck
					local reachT = junction.RingCenter - toward * (ring.Outer - overlap)
					local dt, dl = junction.RingCenter - strip, -side * (deck.Half + radius)
					local length = math.sqrt(dt * dt + dl * dl)
					push(
						deck,
						strip,
						edge + side * radius,
						{ 0, -side },
						{ dt / length, dl / length },
						{ strip, edge, reachT, edge + side * radius }
					)
				else
					local from = if side < 0 then junction.LowFrom else junction.HighFrom
					local to = if side < 0 then junction.LowTo else junction.HighTo
					if junction.ZebraLow then
						push(deck, from - radius, edge + side * radius, { 0, -side }, { 1, 0 }, { from - radius, edge, from, edge + side * radius })
					end
					if junction.ZebraHigh then
						push(deck, to + radius, edge + side * radius, { 0, -side }, { -1, 0 }, { to, edge, to + radius, edge + side * radius })
					end
				end
			end
		end
	end
	return list
end

function RoadLayout.mouths(world: any, decks: { Deck }, ring: Deck): { Mouth }
	local radius = world.CurbCornerRadius
	local list: { Mouth } = {}
	for _, deck in decks do
		local lowEnd = deck.RingLow == ring
		if not lowEnd and deck.RingHigh ~= ring then
			continue
		end
		local sign = if lowEnd then 1 else -1
		local dx, dz = 0, sign
		if deck.Axis == "x" then
			dx, dz = sign, 0
		end
		table.insert(list, {
			BearingDeg = math.deg(math.atan2(dx, -dz)) % 360,
			HalfDeg = math.deg(math.asin((deck.Half + radius) / (ring.Outer + radius))),
			LineHalfDeg = math.deg(math.asin(deck.Half / ring.Outer)),
			Deck = deck,
		})
	end
	table.sort(list, function(a, b)
		return a.BearingDeg < b.BearingDeg
	end)
	return list
end

-- What is left of the full circle after cutting `half` degrees to each side of every bearing.
function RoadLayout.arcs(cuts: { { number } }): { { number } }
	local flat: { { number } } = {}
	for _, cut in cuts do
		local from, to = cut[1] - cut[2], cut[1] + cut[2]
		if from < 0 then
			table.insert(flat, { 0, to })
			table.insert(flat, { from + 360, 360 })
		elseif to > 360 then
			table.insert(flat, { from, 360 })
			table.insert(flat, { 0, to - 360 })
		else
			table.insert(flat, { from, to })
		end
	end
	local kept = RoadLayout.subtract(0, 360, flat)
	local count = #kept
	if count > 1 and kept[1][1] <= EPSILON and kept[count][2] >= 360 - EPSILON then
		kept[1][1] = kept[count][1] - 360
		kept[count] = nil
	end
	return kept
end

return RoadLayout

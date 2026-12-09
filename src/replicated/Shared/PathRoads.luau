--!strict
-- Roads that are not axis-aligned streets: the bridges, Redwood Road past its flat piece, the landing link and Caldera Road.
-- Each is a centerline sampled every few studs with its height, heading and bank. Pure, requires nothing:
-- the generators, the terrain, the gates, the races and the tests all read the same samples.
local PathRoads = {}

export type Sample = { X: number, Z: number, Y: number, S: number, DX: number, DZ: number, Bank: number, Turn: number }
export type Path = {
	Id: string,
	Kind: string,
	Zone: string,
	Half: number,
	Samples: { Sample },
	Length: number,
	Ends: { string },
	Cells: { [string]: { number } },
	Bounds: { number },
	Grid: number,
	Reach: number,
}
export type Located = { Offset: number, S: number, Y: number, Bank: number, Index: number, Share: number, Beyond: number }
export type Hole = { X: number, Z: number, Radius: number, Y: number, Road: string, CutOnly: boolean }
export type Notch = { Center: { number }, Bearing: number, From: number, To: number, Half: number, Y: number }

local function roadOf(world: any, id: string): any
	for _, row in world.Roads do
		if row.Id == id then
			return row
		end
	end
	error(`PathRoads: no road {id} in World.Roads`, 0)
end

-- Turns a vector clockwise seen from above (toward larger bearings) by an angle in radians.
local function rotate(x: number, z: number, angle: number): (number, number)
	local c, s = math.cos(angle), math.sin(angle)
	return x * c - z * s, x * s + z * c
end

type Point = { X: number, Z: number, DX: number, DZ: number, Turn: number }

-- The horizontal line of a polyline road: straight legs joined by circular bends.
-- Returns the points and, for each road vertex the path passes, the index of the point nearest it.
local function polyline(world: any, road: any, from: number): ({ Point }, { [number]: number })
	local build = world.PathBuild
	local points = road.Points
	local count = #points
	local dirs: { { number } } = {}
	local lens: { number } = {}
	for index = 1, count - 1 do
		local dx, dz = points[index + 1][1] - points[index][1], points[index + 1][2] - points[index][2]
		local length = math.sqrt(dx * dx + dz * dz)
		dirs[index] = { dx / length, dz / length }
		lens[index] = length
	end
	local want = build.BendRadiusStuds[road.Kind] or 0
	local tangent: { [number]: number } = {}
	local turn: { [number]: number } = {}
	local radius: { [number]: number } = {}
	for index = 2, count - 1 do
		local a, b = dirs[index - 1], dirs[index]
		local dot = math.clamp(a[1] * b[1] + a[2] * b[2], -1, 1)
		local cross = a[1] * b[2] - a[2] * b[1]
		local theta = math.acos(dot)
		if theta < 1e-4 then
			tangent[index], turn[index], radius[index] = 0, 0, math.huge
			continue
		end
		local before = lens[index - 1] * (if index - 1 > 1 then 0.5 else 1)
		local after = lens[index] * (if index + 1 < count then 0.5 else 1)
		local t = math.min(want * math.tan(theta / 2), before, after)
		tangent[index] = t
		turn[index] = if cross >= 0 then theta else -theta
		radius[index] = t / math.tan(theta / 2)
		if road.Kind == "hill" then
			assert(radius[index] >= world.HillBendRadius - 1e-6, `PathRoads: {road.Id} bend {index} is tighter than HillBendRadius`)
		end
	end

	local step = build.SampleStuds
	local out: { Point } = {}
	local marks: { [number]: number } = {}
	local function push(x: number, z: number, dx: number, dz: number, bend: number)
		local last = out[#out]
		if last and math.abs(last.X - x) < 1e-6 and math.abs(last.Z - z) < 1e-6 then
			return
		end
		table.insert(out, { X = x, Z = z, DX = dx, DZ = dz, Turn = bend })
	end
	local function line(ax: number, az: number, bx: number, bz: number, dx: number, dz: number)
		local length = math.sqrt((bx - ax) ^ 2 + (bz - az) ^ 2)
		local pieces = math.max(1, math.ceil(length / step))
		for k = 0, pieces do
			local share = k / pieces
			push(ax + (bx - ax) * share, az + (bz - az) * share, dx, dz, 0)
		end
	end
	local function arc(index: number)
		local v = points[index]
		local a, b = dirs[index - 1], dirs[index]
		local t, r, angle = tangent[index], radius[index], turn[index]
		if t <= 0 then
			push(v[1], v[2], b[1], b[2], 0)
			marks[index] = #out
			return
		end
		local ex, ez = v[1] - a[1] * t, v[2] - a[2] * t
		local side = if angle > 0 then 1 else -1
		local nx, nz = -a[2] * side, a[1] * side
		local cx, cz = ex + nx * r, ez + nz * r
		local vx, vz = ex - cx, ez - cz
		local pieces = math.max(2, math.ceil(math.abs(angle) * r / step))
		for k = 0, pieces do
			local share = k / pieces
			local px, pz = rotate(vx, vz, angle * share)
			local hx, hz = rotate(a[1], a[2], angle * share)
			push(cx + px, cz + pz, hx, hz, side)
			if k == math.floor(pieces / 2) then
				marks[index] = #out
			end
		end
	end

	local sx, sz
	if from > 1 then
		local a = dirs[from - 1]
		sx, sz = points[from][1] - a[1] * tangent[from], points[from][2] - a[2] * tangent[from]
	else
		sx, sz = points[1][1], points[1][2]
		push(sx, sz, dirs[1][1], dirs[1][2], 0)
		marks[1] = 1
	end
	for index = from, count - 1 do
		if index > 1 then
			arc(index)
		end
		local d = dirs[index]
		local ax, az = points[index][1] + d[1] * (tangent[index] or 0), points[index][2] + d[2] * (tangent[index] or 0)
		if index == 1 then
			ax, az = sx, sz
		end
		local nextT = if index + 1 < count then tangent[index + 1] else 0
		local bx, bz = points[index + 1][1] - d[1] * nextT, points[index + 1][2] - d[2] * nextT
		line(ax, az, bx, bz, d[1], d[2])
	end
	marks[count] = #out
	return out, marks
end

-- Height along the path: straight between the road's points, with a parabolic curve at every change of grade.
-- A path that joins level ground keeps a short level stub at that end, so its first curve starts level.
local function profile(world: any, controls: { { number } }, length: number): (number) -> number
	local half = world.PathBuild.VerticalCurveStuds / 2
	local list = table.clone(controls)
	local function stub(atStart: boolean)
		local edge = if atStart then list[1] else list[#list]
		local inner = if atStart then list[2] else list[#list - 1]
		if not inner or math.abs(inner[2] - edge[2]) < 1e-6 then
			return
		end
		local gap = math.abs(inner[1] - edge[1])
		local s = if atStart then edge[1] + math.min(half, gap / 3) else edge[1] - math.min(half, gap / 3)
		table.insert(list, if atStart then 2 else #list, { s, edge[2] })
	end
	stub(true)
	stub(false)
	local count = #list
	local grades: { number } = {}
	for index = 1, count - 1 do
		local span = list[index + 1][1] - list[index][1]
		grades[index] = if span > 1e-6 then (list[index + 1][2] - list[index][2]) / span else 0
	end
	local curves: { [number]: number } = {}
	for index = 2, count - 1 do
		curves[index] = math.min(half, (list[index][1] - list[index - 1][1]) / 2, (list[index + 1][1] - list[index][1]) / 2)
	end
	local function straight(index: number, s: number): number
		return list[index][2] + grades[index] * (s - list[index][1])
	end
	return function(s: number): number
		s = math.clamp(s, 0, length)
		for index = 2, count - 1 do
			local h = curves[index]
			local at = list[index][1]
			if h > 0 and s >= at - h and s <= at + h then
				local u = s - (at - h)
				return straight(index - 1, at - h) + grades[index - 1] * u + (grades[index] - grades[index - 1]) * u * u / (4 * h)
			end
		end
		for index = 1, count - 1 do
			if s <= list[index + 1][1] or index == count - 1 then
				return straight(index, s)
			end
		end
		return list[count][2]
	end
end

local function finish(world: any, id: string, kind: string, zone: string, half: number, points: { Point }, heights: (number, number) -> number): Path
	local build = world.PathBuild
	local samples: { Sample } = {}
	local s = 0
	for index, point in points do
		if index > 1 then
			local previous = points[index - 1]
			s += math.sqrt((point.X - previous.X) ^ 2 + (point.Z - previous.Z) ^ 2)
		end
		table.insert(samples, { X = point.X, Z = point.Z, Y = 0, S = s, DX = point.DX, DZ = point.DZ, Bank = 0, Turn = point.Turn })
	end
	for index, sample in samples do
		sample.Y = heights(sample.S, index)
	end
	local ends = build.Ends[id] or { "pad", "pad" }
	local function under(ending: string): number
		return if ending == "pad" then half + build.PadExtraStuds elseif ending == "notch" then build.Notch.RadiusStuds else 0
	end
	local level0, level1 = under(ends[1]), s - under(ends[2])
	if kind == "hill" then
		local window = math.max(1, math.floor(build.BankRampStuds / build.SampleStuds / 2))
		local raw: { number } = {}
		for index, sample in samples do
			raw[index] = sample.Turn * build.BankDeg
		end
		for index, sample in samples do
			local total, n = 0, 0
			for k = math.max(1, index - window), math.min(#samples, index + window) do
				total += raw[k]
				n += 1
			end
			-- Every path end meets a level deck, pad or notch, so the bank eases in from zero at that surface's edge.
			sample.Bank = total / n * math.clamp(math.min(sample.S - level0, level1 - sample.S) / build.BankRampStuds, 0, 1)
		end
	end
	local grid, reach = build.GridStuds, build.ReachStuds
	local cells: { [string]: { number } } = {}
	local x0, z0, x1, z1 = math.huge, math.huge, -math.huge, -math.huge
	for index = 1, #samples - 1 do
		local a, b = samples[index], samples[index + 1]
		local ax0, ax1 = math.min(a.X, b.X) - reach, math.max(a.X, b.X) + reach
		local az0, az1 = math.min(a.Z, b.Z) - reach, math.max(a.Z, b.Z) + reach
		x0, z0, x1, z1 = math.min(x0, ax0), math.min(z0, az0), math.max(x1, ax1), math.max(z1, az1)
		for cx = math.floor(ax0 / grid), math.floor(ax1 / grid) do
			for cz = math.floor(az0 / grid), math.floor(az1 / grid) do
				local key = `{cx}:{cz}`
				local list = cells[key]
				if not list then
					list = {}
					cells[key] = list
				end
				table.insert(list, index)
			end
		end
	end
	return {
		Id = id,
		Kind = kind,
		Zone = zone,
		Half = half,
		Samples = samples,
		Length = s,
		Ends = ends,
		Cells = cells,
		Bounds = { x0, z0, x1, z1 },
		Grid = grid,
		Reach = reach,
	}
end

local function spiral(world: any, road: any, zone: string): Path
	local build = world.PathBuild
	local total = road.Turns * 2 * math.pi * (if road.Clockwise then 1 else -1)
	local cx, cz = road.Center[1], road.Center[2]
	local function at(f: number): (number, number)
		local r = road.StartRadius + (road.EndRadius - road.StartRadius) * f
		local b = math.rad(road.StartBearingDeg) + total * f
		return cx + r * math.sin(b), cz - r * math.cos(b)
	end
	-- The radius changes along the spiral, so even steps in angle give uneven steps on the ground: space by measured length.
	local fine = math.ceil(math.abs(total) * math.max(road.StartRadius, road.EndRadius) / build.SampleStuds) * 16
	local lengths: { number } = { 0 }
	local px, pz = at(0)
	for k = 1, fine do
		local x, z = at(k / fine)
		lengths[k + 1] = lengths[k] + math.sqrt((x - px) ^ 2 + (z - pz) ^ 2)
		px, pz = x, z
	end
	local pieces = math.ceil(lengths[fine + 1] / build.SampleStuds)
	local cursor = 1
	local function share(want: number): number
		while cursor < fine and lengths[cursor + 1] < want do
			cursor += 1
		end
		local a, b = lengths[cursor], lengths[cursor + 1]
		local u = if b > a then math.clamp((want - a) / (b - a), 0, 1) else 0
		return (cursor - 1 + u) / fine
	end
	local points: { Point } = {}
	local fs: { number } = {}
	local side = if road.Clockwise then 1 else -1
	for k = 0, pieces do
		local f = if k == pieces then 1 else share(lengths[fine + 1] * k / pieces)
		local x, z = at(f)
		local ax, az = at(math.max(0, f - 0.5 / pieces))
		local bx, bz = at(math.min(1, f + 0.5 / pieces))
		local length = math.sqrt((bx - ax) ^ 2 + (bz - az) ^ 2)
		table.insert(points, { X = x, Z = z, DX = (bx - ax) / length, DZ = (bz - az) / length, Turn = side })
		table.insert(fs, f)
	end
	local ss: { number } = { 0 }
	for index = 2, #points do
		ss[index] = ss[index - 1] + math.sqrt((points[index].X - points[index - 1].X) ^ 2 + (points[index].Z - points[index - 1].Z) ^ 2)
	end
	local function fAt(s: number): number
		for index = 2, #ss do
			if ss[index] >= s then
				local u = (s - ss[index - 1]) / (ss[index] - ss[index - 1])
				return fs[index - 1] + (fs[index] - fs[index - 1]) * u
			end
		end
		return 1
	end
	-- The climb is even in angle, as the map sets it. The notch's channel turns off the road's last stretch into the rim,
	-- so the climb tops out early and a vertical curve brings the road level for that stretch.
	local half = build.VerticalCurveStuds / 2
	local corner = ss[#ss] - build.Notch.LevelStuds - half
	local fCorner = fAt(corner)
	local function climb(f: number): number
		return road.StartY + (road.EndY - road.StartY) * math.min(1, f / fCorner)
	end
	local y0 = climb(fAt(corner - half))
	local grade = (road.EndY - y0) / half
	return finish(world, road.Id, road.Kind, zone, road.Width / 2, points, function(s: number, index: number): number
		if s <= corner - half then
			return climb(fs[index])
		elseif s >= corner + half then
			return road.EndY
		end
		local u = s - (corner - half)
		return y0 + grade * u - grade * u * u / (4 * half)
	end)
end

local function fromPoints(world: any, road: any, zone: string, from: number): Path
	local points, marks = polyline(world, road, from)
	local s: { number } = { 0 }
	for index = 2, #points do
		s[index] = s[index - 1] + math.sqrt((points[index].X - points[index - 1].X) ^ 2 + (points[index].Z - points[index - 1].Z) ^ 2)
	end
	local length = s[#s]
	local controls: { { number } } = {}
	local raw = road.Points
	if from > 1 then
		local a, b = raw[from - 1], raw[from]
		local legLength = math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
		local back = math.sqrt((points[1].X - a[1]) ^ 2 + (points[1].Z - a[2]) ^ 2)
		table.insert(controls, { 0, (a[3] or 0) + ((b[3] or 0) - (a[3] or 0)) * back / legLength })
	end
	for index = from, #raw do
		local mark = marks[index]
		if mark then
			local at = if index == #raw then length elseif index == 1 then 0 else s[mark]
			table.insert(controls, { at, raw[index][3] or 0 })
		end
	end
	local heights = profile(world, controls, length)
	return finish(world, road.Id, road.Kind, zone, road.Width / 2, points, function(at: number, _index: number): number
		return heights(at)
	end)
end

-- Every path the plan builds, by road id.
function PathRoads.build(world: any, plan: any): { [string]: Path }
	local paths: { [string]: Path } = {}
	for _, row in plan.Paths or {} do
		local road = roadOf(world, row.Id)
		local options = world.PathBuild.Paths[row.Id] or {}
		if road.Kind == "spiral" then
			paths[row.Id] = spiral(world, road, row.Zone)
		else
			paths[row.Id] = fromPoints(world, road, row.Zone, options.From or 1)
		end
	end
	return paths
end

-- The nearest place on the centerline to (x, z): signed offset (positive to the right of travel), distance along,
-- height and bank there. Beyond is how far past either end the point lies (0 when beside the path). Nil when farther than Reach.
function PathRoads.locate(path: Path, x: number, z: number): Located?
	local list = path.Cells[`{math.floor(x / path.Grid)}:{math.floor(z / path.Grid)}`]
	if not list then
		return nil
	end
	local samples = path.Samples
	local bestD, bestIndex, bestShare, bestAlong, bestLength = math.huge, 0, 0, 0, 1
	for _, index in list do
		local a, b = samples[index], samples[index + 1]
		local ux, uz = b.X - a.X, b.Z - a.Z
		local length = math.sqrt(ux * ux + uz * uz)
		if length < 1e-9 then
			continue
		end
		ux, uz = ux / length, uz / length
		local vx, vz = x - a.X, z - a.Z
		local along = vx * ux + vz * uz
		local clamped = math.clamp(along, 0, length)
		local px, pz = a.X + ux * clamped, a.Z + uz * clamped
		local d = (x - px) ^ 2 + (z - pz) ^ 2
		if d < bestD then
			bestD, bestIndex, bestShare, bestAlong, bestLength = d, index, clamped / length, along, length
		end
	end
	if bestIndex == 0 then
		return nil
	end
	local a, b = samples[bestIndex], samples[bestIndex + 1]
	local ux, uz = (b.X - a.X) / bestLength, (b.Z - a.Z) / bestLength
	local offset = (x - a.X) * -uz + (z - a.Z) * ux
	if math.sqrt(bestD) > path.Reach then
		return nil
	end
	local beyond = 0
	if bestIndex == 1 and bestAlong < 0 then
		beyond = -bestAlong
	elseif bestIndex == #samples - 1 and bestAlong > bestLength then
		beyond = bestAlong - bestLength
	end
	return {
		Offset = offset,
		S = a.S + (b.S - a.S) * bestShare,
		Y = a.Y + (b.Y - a.Y) * bestShare,
		Bank = a.Bank + (b.Bank - a.Bank) * bestShare,
		Index = bestIndex,
		Share = bestShare,
		Beyond = beyond,
	}
end

-- A point and frame on the path at distance s: position on the centerline at road height, and the level heading.
function PathRoads.at(path: Path, s: number): Sample
	local samples = path.Samples
	s = math.clamp(s, 0, path.Length)
	local lo, hi = 1, #samples
	while hi - lo > 1 do
		local mid = (lo + hi) // 2
		if samples[mid].S <= s then
			lo = mid
		else
			hi = mid
		end
	end
	local a, b = samples[lo], samples[hi]
	local share = if b.S > a.S then (s - a.S) / (b.S - a.S) else 0
	local dx, dz = a.DX + (b.DX - a.DX) * share, a.DZ + (b.DZ - a.DZ) * share
	local length = math.sqrt(dx * dx + dz * dz)
	return {
		X = a.X + (b.X - a.X) * share,
		Z = a.Z + (b.Z - a.Z) * share,
		Y = a.Y + (b.Y - a.Y) * share,
		S = s,
		DX = dx / length,
		DZ = dz / length,
		Bank = a.Bank + (b.Bank - a.Bank) * share,
		Turn = a.Turn,
	}
end

-- A road that is a deck in part and a path after it: the deck stops where the path's first bend begins, so the two never overlap.
function PathRoads.clip(decks: { any }, paths: { [string]: Path })
	for _, deck in decks do
		local path = paths[deck.Id]
		if not path or deck.Shape ~= "rect" then
			continue
		end
		local first = path.Samples[1]
		local t = if deck.Axis == "x" then first.X else first.Z
		if math.abs(t - deck.T0) < math.abs(t - deck.T1) then
			deck.T0, deck.Built0 = t, t
		else
			deck.T1, deck.Built1 = t, t
		end
	end
end

-- Where a path's ends lay a level pad over another road: the pad's center, radius and road height.
function PathRoads.holes(world: any, paths: { [string]: Path }): { Hole }
	local build = world.PathBuild
	local list: { Hole } = {}
	for id, path in paths do
		for index, kind in path.Ends do
			if kind == "pad" or kind == "notch" then
				local sample = if index == 1 then path.Samples[1] else path.Samples[#path.Samples]
				local radius = if kind == "notch" then build.Notch.RadiusStuds else path.Half + build.PadExtraStuds
				table.insert(list, { X = sample.X, Z = sample.Z, Radius = radius, Y = sample.Y, Road = id, CutOnly = kind == "notch" })
			end
		end
	end
	table.sort(list, function(a, b)
		return if a.Road == b.Road then a.X < b.X else a.Road < b.Road
	end)
	return list
end

-- The notch: a level channel from Caldera Road's end through the rim to the crater's edge, in the polar frame of the cone.
function PathRoads.notch(world: any, paths: { [string]: Path }): Notch?
	local path = paths.ember_spiral
	if not path then
		return nil
	end
	local road = roadOf(world, "ember_spiral")
	local config = world.PathBuild.Notch
	local crater: any = nil
	for _, entry in world.Land do
		if entry.Id == config.Land then
			crater = entry
		end
	end
	assert(crater, `PathRoads: no land {config.Land}`)
	local last = path.Samples[#path.Samples]
	local cx, cz = road.Center[1], road.Center[2]
	local bearing = math.deg(math.atan2(last.X - cx, -(last.Z - cz))) % 360
	local reach = math.sqrt((last.X - cx) ^ 2 + (last.Z - cz) ^ 2)
	return { Center = { cx, cz }, Bearing = bearing, From = crater.CraterRadius, To = reach, Half = config.WidthStuds / 2, Y = last.Y }
end

-- A point in the notch's frame: distance from the cone's center along the notch's bearing, and across it.
function PathRoads.inNotch(notch: Notch, x: number, z: number): (number, number)
	local b = math.rad(notch.Bearing)
	local dx, dz = x - notch.Center[1], z - notch.Center[2]
	local along = dx * math.sin(b) - dz * math.cos(b)
	local across = dx * math.cos(b) + dz * math.sin(b)
	return along, across
end

-- The built ground at a point near the paths, given the ground the land would have there.
-- Redwood Road is cut into the slope and filled below, level across its width, then banked back to the land.
-- Caldera Road sits on a shelf: the ground under it is level, and its walls hold the cut and the drop.
-- A bridge end that is close to the ground is filled up under it; where a deck rises off the ground nothing changes.
-- The notch is cut through the rim to the road's height; it never fills.
function PathRoads.ground(world: any, paths: { [string]: Path }, holes: { Hole }, notch: Notch?, x: number, z: number, natural: number): number
	local build = world.PathBuild
	local cut = world.RoadBuild.TerrainCutStuds
	local margin = world.RoadCutMarginStuds
	local slope = world.BankSlope
	local best: Located? = nil
	local bestPath: Path? = nil
	local bestGap = math.huge
	for _, path in paths do
		local b = path.Bounds
		if x < b[1] or x > b[3] or z < b[2] or z > b[4] then
			continue
		end
		local found = PathRoads.locate(path, x, z)
		if found and found.Beyond <= 0 then
			local gap = math.abs(found.Offset) - path.Half
			if gap < bestGap then
				best, bestPath, bestGap = found, path, gap
			end
		end
	end
	local height = natural
	if best and bestPath then
		local y = best.Y
		local kind = bestPath.Kind
		local under = y - build.UnderCutStuds
		local edge = y - build.EdgeDropStuds
		if kind == "hill" or kind == "link" then
			if bestGap <= 0 then
				height = under
			elseif bestGap <= margin then
				height = edge
			else
				local reach = (bestGap - margin) * slope
				height = math.clamp(natural, edge - reach, edge + reach)
			end
		elseif kind == "spiral" then
			if bestGap <= 0 then
				height = under
			elseif bestGap <= build.Spiral.CutBandStuds then
				height = y - cut
			end
		elseif kind == "bridge" then
			local center = under
			if bestGap <= 0 then
				if natural > center or center - natural <= build.EmbankMaxStuds then
					height = center
				end
			elseif natural < center and center - natural <= build.EmbankMaxStuds then
				height = math.max(natural, center - bestGap * slope)
			end
		end
	end
	for _, hole in holes do
		local d = math.sqrt((x - hole.X) ^ 2 + (z - hole.Z) ^ 2)
		if d <= hole.Radius then
			height = if hole.CutOnly then math.min(height, hole.Y - cut) else hole.Y - cut
		end
	end
	if notch then
		local along, across = PathRoads.inNotch(notch, x, z)
		if along >= notch.From and along <= notch.To and math.abs(across) <= notch.Half then
			height = math.min(height, notch.Y - cut)
		end
	end
	return height
end

return PathRoads

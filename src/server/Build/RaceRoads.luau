--!strict
-- The roads under a race route, shared by BuildRaces and BuildRaceLines so the arches, checkpoints and the recorded line agree.
-- A straight leg may run over several roads in a row (Bridge Blitz: Shoreline Drive, the bridge, Terminal Road); a route with
-- RaceBuild.Routes[id].Path follows that path road's built centerline instead of straight legs (Hill Climb on Redwood Road).
local RaceRoads = {}

local EPSILON = 1e-6

local function flat(x: number, z: number): Vector3
	return Vector3.new(x, 0, z)
end

-- Where the road's straight centerline lies along the leg a -> b, as distances along the leg; nil when it is not on the leg's line.
local function cover(row: any, a: Vector3, axis: Vector3, tolerance: number): (number?, number?)
	local points = row.Points
	if not points or #points < 2 or row.Kind == "hill" or row.Kind == "spiral" then
		return nil, nil
	end
	local lo, hi = math.huge, -math.huge
	for _, p in points do
		local v = flat(p[1], p[2]) - a
		local t = v:Dot(axis)
		if (v - axis * t).Magnitude > tolerance then
			return nil, nil
		end
		lo, hi = math.min(lo, t), math.max(hi, t)
	end
	return lo, hi
end

-- The roads that together carry the straight leg a -> b, in order along it, and the narrowest of them.
-- Errors when any stretch of the leg lies on no road.
function RaceRoads.leg(world: any, a: Vector3, b: Vector3): { Roads: { any }, Width: number, Kind: string }
	local length = (b - a).Magnitude
	local axis = (b - a).Unit
	local found: { { row: any, lo: number, hi: number } } = {}
	for _, row in world.Roads do
		local lo, hi = cover(row, a, axis, 1)
		if lo and hi and hi > 1 and lo < length - 1 then
			table.insert(found, { row = row, lo = lo, hi = hi })
		end
	end
	table.sort(found, function(x, y)
		return x.lo < y.lo
	end)
	local reached = 0
	local roads: { any } = {}
	local width = math.huge
	for _, item in found do
		if item.lo > reached + 1 then
			break
		end
		if item.hi > reached then
			reached = item.hi
			table.insert(roads, item.row)
			width = math.min(width, item.row.Width)
		end
	end
	if reached < length - 1 or #roads == 0 then
		error(`RaceRoads: no road carries the leg from {a} to {b} past {math.floor(reached)} of {math.floor(length)} studs`, 0)
	end
	return { Roads = roads, Width = width, Kind = roads[1].Kind }
end

-- The stretch of a path road a route runs: from StartInsetStuds to EndInsetStuds before its end, as distances along the path.
function RaceRoads.span(path: any, extra: any): (number, number)
	return extra.StartInsetStuds, path.Length - (extra.EndInsetStuds or 0)
end

-- A level point on the path's centerline at distance s and the level direction of travel there.
function RaceRoads.frame(PathRoads: any, path: any, s: number): (Vector3, Vector3)
	local sample = PathRoads.at(path, s)
	local travel = Vector3.new(sample.DX, 0, sample.DZ)
	if travel.Magnitude < EPSILON then
		travel = Vector3.xAxis
	end
	return flat(sample.X, sample.Z), travel.Unit
end

return RaceRoads

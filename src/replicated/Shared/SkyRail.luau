--!strict
-- The Sky Launch rail (World.Roads, Kind "rail") as one smooth curve through its points, sampled by arc length.
-- Pure: the rail's generator and the launch service read the same samples.
local SkyRail = {}

export type Rail = { Samples: { Vector3 }, Lengths: { number }, Length: number }

local function catmull(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: number): Vector3
	local t2, t3 = t * t, t * t * t
	return (p1 * 2 + (p2 - p0) * t + (p0 * 2 - p1 * 5 + p2 * 4 - p3) * t2 + (p1 * 3 - p0 - p2 * 3 + p3) * t3) * 0.5
end

function SkyRail.build(world: any, id: string, perSegment: number): Rail
	local row
	for _, road in world.Roads do
		if road.Id == id then
			row = road
		end
	end
	assert(row, `SkyRail: no road {id}`)
	local points: { Vector3 } = {}
	for _, p in row.Points do
		table.insert(points, Vector3.new(p[1], p[3] or 0, p[2]))
	end
	local n = #points
	assert(n >= 2, "SkyRail: a rail needs two points")
	local function point(index: number): Vector3
		if index < 1 then
			return points[1] * 2 - points[2]
		elseif index > n then
			return points[n] * 2 - points[n - 1]
		end
		return points[index]
	end
	local samples: { Vector3 } = { points[1] }
	for k = 1, n - 1 do
		for step = 1, perSegment do
			table.insert(samples, catmull(point(k - 1), point(k), point(k + 1), point(k + 2), step / perSegment))
		end
	end
	local lengths: { number } = { 0 }
	for k = 2, #samples do
		lengths[k] = lengths[k - 1] + (samples[k] - samples[k - 1]).Magnitude
	end
	return { Samples = samples, Lengths = lengths, Length = lengths[#lengths] }
end

-- The point and heading at a share (0 to 1) of the rail's length.
function SkyRail.at(rail: Rail, share: number): (Vector3, Vector3)
	local s = math.clamp(share, 0, 1) * rail.Length
	local lengths = rail.Lengths
	local lo, hi = 1, #lengths
	while hi - lo > 1 do
		local mid = (lo + hi) // 2
		if lengths[mid] <= s then
			lo = mid
		else
			hi = mid
		end
	end
	local a, b = rail.Samples[lo], rail.Samples[hi]
	local span = lengths[hi] - lengths[lo]
	local t = if span > 0 then (s - lengths[lo]) / span else 0
	local direction = b - a
	return a:Lerp(b, t), if direction.Magnitude > 1e-6 then direction.Unit else Vector3.xAxis
end

return SkyRail

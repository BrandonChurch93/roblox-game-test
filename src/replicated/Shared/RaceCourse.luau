--!strict
-- Race geometry shared by the server, the client and the tests: checkpoint crossings, medals, recorded lines.
local Races = require(script.Parent.Config.Races) :: any

local RaceCourse = {}

export type Gate = { Index: number, Finish: boolean, Frame: CFrame, Size: Vector3, Travel: Vector3 }
export type Run = { Expected: number, Lap: number, Laps: number, Count: number, Closed: boolean }
export type Event = { Kind: string, Index: number, Share: number }
export type Line = { Points: { Vector3 }, Lengths: { number }, Total: number }

local EPSILON = 1e-9

local function slab(p: number, v: number, h: number, t0: number, t1: number): (number, number)
	if math.abs(v) < EPSILON then
		if math.abs(p) > h then
			return 1, 0
		end
		return t0, t1
	end
	local s0, s1 = (-h - p) / v, (h - p) / v
	if s0 > s1 then
		s0, s1 = s1, s0
	end
	return math.max(t0, s0), math.min(t1, s1)
end

local function inside(p: Vector3, half: Vector3): boolean
	return math.abs(p.X) <= half.X and math.abs(p.Y) <= half.Y and math.abs(p.Z) <= half.Z
end

-- The share of the way from a to b at which the segment enters the box, or nil when it misses the box or starts inside it.
function RaceCourse.entry(frame: CFrame, size: Vector3, a: Vector3, b: Vector3): number?
	local la, lb = frame:PointToObjectSpace(a), frame:PointToObjectSpace(b)
	local half = size / 2
	if inside(la, half) then
		return nil
	end
	local d = lb - la
	local t0, t1 = 0, 1
	t0, t1 = slab(la.X, d.X, half.X, t0, t1)
	t0, t1 = slab(la.Y, d.Y, half.Y, t0, t1)
	t0, t1 = slab(la.Z, d.Z, half.Z, t0, t1)
	if t0 > t1 then
		return nil
	end
	return t0
end

-- A box counts only for a car moving along its road, either way: a car crossing on another road passes through it.
function RaceCourse.along(travel: Vector3, a: Vector3, b: Vector3): boolean
	local move = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
	if move.Magnitude < EPSILON then
		return false
	end
	return math.abs(move.Unit:Dot(travel)) >= Races.HeadingDot
end

-- Moves a run along by one step of the car from a to b. Returns what happened, in order.
-- On a closed route the start line is the finish: a car on it at the start of a lap is starting that lap, not finishing.
function RaceCourse.step(run: Run, gates: { Gate }, a: Vector3, b: Vector3): { Event }
	local hits: { { Gate: Gate, Share: number } } = {}
	for _, gate in gates do
		local share = RaceCourse.entry(gate.Frame, gate.Size, a, b)
		if share and RaceCourse.along(gate.Travel, a, b) then
			table.insert(hits, { Gate = gate, Share = share })
		end
	end
	table.sort(hits, function(x, y)
		if x.Share == y.Share then
			return x.Gate.Index < y.Gate.Index
		end
		return x.Share < y.Share
	end)
	local events: { Event } = {}
	for _, hit in hits do
		local gate = hit.Gate
		if gate.Index == run.Expected then
			if gate.Finish then
				if run.Lap < run.Laps then
					run.Lap += 1
					run.Expected = 1
					table.insert(events, { Kind = "lap", Index = gate.Index, Share = hit.Share })
				else
					table.insert(events, { Kind = "finish", Index = gate.Index, Share = hit.Share })
					return events
				end
			else
				run.Expected += 1
				table.insert(events, { Kind = "checkpoint", Index = gate.Index, Share = hit.Share })
			end
		elseif gate.Index > run.Expected and not (gate.Finish and run.Closed and run.Expected == 1) then
			table.insert(events, { Kind = "missed", Index = gate.Index, Share = hit.Share })
			return events
		end
	end
	return events
end

-- Medals from the best down: the one a time earns, or nil.
function RaceCourse.medalOrder(): { string }
	local order: { string } = {}
	for medal in Races.MedalPace do
		table.insert(order, medal)
	end
	table.sort(order, function(x, y)
		return Races.MedalPace[x] > Races.MedalPace[y]
	end)
	return order
end

function RaceCourse.medal(seconds: number, medalSeconds: { [string]: number }): string?
	for _, medal in RaceCourse.medalOrder() do
		if seconds <= medalSeconds[medal] then
			return medal
		end
	end
	return nil
end

-- The medals a time earns: its own and every one below it.
function RaceCourse.medalsEarned(medal: string?): { string }
	local list: { string } = {}
	if not medal then
		return list
	end
	local pace = Races.MedalPace[medal]
	for _, other in RaceCourse.medalOrder() do
		if Races.MedalPace[other] <= pace then
			table.insert(list, other)
		end
	end
	return list
end

function RaceCourse.isBetter(medal: string?, than: string?): boolean
	if not medal then
		return false
	end
	if not than then
		return true
	end
	return Races.MedalPace[medal] > Races.MedalPace[than]
end

function RaceCourse.line(samples: { { number } }): Line
	local points: { Vector3 } = {}
	local lengths: { number } = {}
	local total = 0
	for index, sample in samples do
		local point = Vector3.new(sample[1], sample[2], sample[3])
		if index > 1 then
			total += (point - points[index - 1]).Magnitude
		end
		points[index] = point
		lengths[index] = total
	end
	return { Points = points, Lengths = lengths, Total = total }
end

local function segmentAt(line: Line, distance: number): number
	local lengths = line.Lengths
	local low, high = 1, #lengths - 1
	while low < high do
		local mid = (low + high + 1) // 2
		if lengths[mid] <= distance then
			low = mid
		else
			high = mid - 1
		end
	end
	return low
end

-- The point and the way along the line at a distance from its first sample, held to the line's ends.
function RaceCourse.at(line: Line, distance: number): (Vector3, Vector3)
	local points = line.Points
	if #points < 2 then
		return points[1] or Vector3.zero, -Vector3.zAxis
	end
	local d = math.clamp(distance, 0, line.Total)
	local index = segmentAt(line, d)
	local a, b = points[index], points[index + 1]
	local span = line.Lengths[index + 1] - line.Lengths[index]
	local share = if span > EPSILON then (d - line.Lengths[index]) / span else 0
	local way = b - a
	return a + way * share, if way.Magnitude > EPSILON then way.Unit else -Vector3.zAxis
end

-- A rival's distance along one lap at a time since the start: an even pace from where it stood to the finish of the last lap.
function RaceCourse.rivalDistance(line: Line, laps: number, aheadStuds: number, elapsed: number, finishSeconds: number): (number, number, boolean)
	local whole = line.Total * laps
	local share = math.clamp(elapsed / finishSeconds, 0, 1)
	local covered = aheadStuds + (whole - aheadStuds) * share
	if share >= 1 then
		return line.Total, laps, true
	end
	local lap = math.min(laps, math.floor(covered / line.Total) + 1)
	return covered - (lap - 1) * line.Total, lap, false
end

-- The distance along the line nearest a point, looked for only within a window round the last known distance so a line that runs back past itself never jumps.
function RaceCourse.project(line: Line, point: Vector3, near: number, window: number): number
	local points = line.Points
	if #points < 2 then
		return 0
	end
	local first = segmentAt(line, math.max(0, near - window))
	local last = segmentAt(line, math.min(line.Total, near + window))
	local best, bestGap = near, math.huge
	for index = first, last do
		local a, b = points[index], points[index + 1]
		local way = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
		local length = way.Magnitude
		local t = 0
		if length > EPSILON then
			t = math.clamp(Vector3.new(point.X - a.X, 0, point.Z - a.Z):Dot(way) / (length * length), 0, 1)
		end
		local spot = a + (b - a) * t
		local gap = Vector3.new(point.X - spot.X, 0, point.Z - spot.Z).Magnitude
		if gap < bestGap then
			bestGap = gap
			best = line.Lengths[index] + (line.Lengths[index + 1] - line.Lengths[index]) * t
		end
	end
	return best
end

return RaceCourse

--!strict
-- Records Config/RaceLines: one lap of each built route as samples along the middle of its travel lane.
-- It changes nothing in the place. Step "record" returns the module's text, step "check" runs the three ray check of GA11.16.
local CollectionService = game:GetService("CollectionService")

type Ctx = { load: (ModuleScript) -> any }
type Args = { Step: string, Route: string? }

local EPSILON = 1e-6
local GAP_TOLERANCE = 1e-3
-- A little under one step, so the ground's small bumps between evenly spaced samples keep every gap within SampleStuds.
local RESPACE_SHARE = 0.98
local RAY_DROP = 400
local SKIP_TAGS = { "SpeedGate", "RaceStart", "RaceCheckpoint", "SewerGrate" }

local function modules(ctx: Ctx)
	local Shared = game.ReplicatedStorage.Source.Shared
	return {
		World = ctx.load(Shared.Config.World),
		Races = ctx.load(Shared.Config.Races),
		Looks = ctx.load(Shared.Config.VehicleLooks),
		RaceRoads = ctx.load(game.ServerScriptService.Source.Build.RaceRoads),
		PathRoads = ctx.load(Shared.PathRoads),
		Plan = ctx.load(Shared.RoadPlan),
	}
end

local function flat(x: number, z: number): Vector3
	return Vector3.new(x, 0, z)
end

local function rightOf(travel: Vector3): Vector3
	return Vector3.new(-travel.Z, 0, travel.X)
end

local function laneOffset(m: any, road: any): number
	local rivals = m.Races.Rivals
	return rivals.LaneOffsetStuds + (if road.Kind == "boulevard" then m.World.MedianWidth / 2 else 0)
end

local function deckParams(): RaycastParams
	local params = RaycastParams.new()
	params.IncludeInstances = CollectionService:GetTagged("RoadDeck")
	return params
end

local function deckY(params: RaycastParams, at: Vector3): number?
	local hit = workspace:Raycast(Vector3.new(at.X, 200, at.Z), Vector3.new(0, -RAY_DROP, 0), params)
	return hit and hit.Position.Y
end

-- Flat points no more than `step` apart along a straight piece, the first left out.
local function straight(into: { Vector3 }, from: Vector3, to: Vector3, step: number)
	local length = (to - from).Magnitude
	local count = math.max(1, math.ceil(length / step - EPSILON))
	for k = 1, count do
		table.insert(into, from:Lerp(to, k / count))
	end
end

-- An arc of radius r from the end of one lane line onto the next, the first point left out.
local function corner(into: { Vector3 }, inTravel: Vector3, outTravel: Vector3, meet: Vector3, radius: number, step: number): Vector3
	local cross = inTravel.X * outTravel.Z - inTravel.Z * outTravel.X
	local turn = math.acos(math.clamp(inTravel:Dot(outTravel), -1, 1))
	assert(turn < math.rad(179), "BuildRaceLines: a route turns back on itself at a corner")
	if turn < EPSILON then
		return meet
	end
	local reach = radius * math.tan(turn / 2)
	local enter = meet - inTravel * reach
	local leave = meet + outTravel * reach
	local side = if cross > 0 then rightOf(inTravel) else -rightOf(inTravel)
	local center = enter + side * radius
	local from = enter - center
	local to = leave - center
	local sweep = math.atan2(from.X * to.Z - from.Z * to.X, from:Dot(to))
	local arc = math.abs(sweep) * radius
	local count = math.max(2, math.ceil(arc / step))
	table.insert(into, enter)
	for k = 1, count do
		local angle = sweep * k / count
		local c, s = math.cos(angle), math.sin(angle)
		table.insert(into, center + Vector3.new(from.X * c - from.Z * s, 0, from.X * s + from.Z * c))
	end
	return leave
end

local function pointsLine(m: any, route: any, extra: any): { Vector3 }
	local rivals = m.Races.Rivals
	local step = rivals.SampleStuds
	local points: { Vector3 } = {}
	for _, p in route.Points do
		table.insert(points, flat(p[1], p[2]))
	end
	local closed = (points[#points] - points[1]).Magnitude < 1
	local count = #points - 1
	local travels: { Vector3 } = {}
	local offsets: { number } = {}
	for index = 1, count do
		travels[index] = (points[index + 1] - points[index]).Unit
		offsets[index] = laneOffset(m, m.RaceRoads.leg(m.World, points[index], points[index + 1]))
	end
	local function lanePoint(index: number, at: Vector3): Vector3
		return at + rightOf(travels[index]) * offsets[index]
	end
	local startAt = points[1] + travels[1] * extra.StartInsetStuds
	local out: { Vector3 } = { lanePoint(1, startAt) }
	local from = out[1]
	for index = 1, count - 1 do
		local a, b = travels[index], travels[index + 1]
		local turn = a:Dot(b)
		if turn > 1 - EPSILON then
			continue
		end
		-- Where the two lane lines meet.
		local inLine = lanePoint(index, points[index + 1])
		local outLine = lanePoint(index + 1, points[index + 1])
		local gap = outLine - inLine
		local t = (gap.X * b.Z - gap.Z * b.X) / (a.X * b.Z - a.Z * b.X)
		local meet = inLine + a * t
		local enter = meet - a * (rivals.CornerRadiusStuds * math.tan(math.acos(math.clamp(turn, -1, 1)) / 2))
		straight(out, from, enter, step)
		local arc: { Vector3 } = {}
		from = corner(arc, a, b, meet, rivals.CornerRadiusStuds, step)
		for k = 2, #arc do
			table.insert(out, arc[k])
		end
	end
	local finish: Vector3
	if closed then
		local lastTravel = travels[count]
		local laneStart = lanePoint(count, points[count])
		finish = laneStart + lastTravel * (startAt - laneStart):Dot(lastTravel)
	else
		finish = lanePoint(count, points[count + 1]) - travels[count] * rivals.EndInsetStuds
	end
	straight(out, from, finish, step)
	return out
end

-- The travel lane of a path road: the centerline's points every SampleStuds, moved the lane offset to the right of travel.
local function pathLine(m: any, extra: any): { Vector3 }
	local rivals = m.Races.Rivals
	local path = m.PathRoads.build(m.World, m.Plan)[extra.Path]
	assert(path, `BuildRaceLines: {extra.Path} is not a built path`)
	local from, to = m.RaceRoads.span(path, extra)
	to -= rivals.EndInsetStuds
	local count = math.max(1, math.ceil((to - from) / rivals.SampleStuds - EPSILON))
	local out: { Vector3 } = {}
	for k = 0, count do
		local at, travel = m.RaceRoads.frame(m.PathRoads, path, from + (to - from) * k / count)
		table.insert(out, at + rightOf(travel) * rivals.LaneOffsetStuds)
	end
	return out
end

local function ringLine(m: any, route: any, extra: any): { Vector3 }
	local rivals = m.Races.Rivals
	local ring = route.Ring
	local sense = if extra.Counterclockwise then -1 else 1
	local laneRadius = ring.Radius - sense * rivals.LaneOffsetStuds
	local center = flat(ring.Center[1], ring.Center[2])
	local count = math.ceil(2 * math.pi * laneRadius / rivals.SampleStuds)
	local out: { Vector3 } = {}
	for k = 0, count do
		local bearing = math.rad(extra.StartBearingDeg + sense * 360 * k / count)
		table.insert(out, center + Vector3.new(math.sin(bearing), 0, -math.cos(bearing)) * laneRadius)
	end
	return out
end

local function routeOf(m: any, id: string): any
	for _, row in m.Races.Routes do
		if row.Id == id then
			return row
		end
	end
	error(`BuildRaceLines: no route {id}`, 0)
end

local function builtRoutes(m: any, only: string?): { string }
	local list: { string } = {}
	for _, route in m.Races.Routes do
		if m.World.RaceBuild.Routes[route.Id] and (not only or only == route.Id) then
			table.insert(list, route.Id)
		end
	end
	return list
end

local function sampleRoute(m: any, id: string): ({ { number } }, { string })
	local route = routeOf(m, id)
	local extra = m.World.RaceBuild.Routes[id]
	local flatLine = if route.Ring then ringLine(m, route, extra) elseif extra.Path then pathLine(m, extra) else pointsLine(m, route, extra)
	local params = deckParams()
	local samples: { { number } } = {}
	local misses: { string } = {}
	local step = m.Races.Rivals.SampleStuds
	local function sample(list: { Vector3 }): ({ { number } }, { string }, number)
		local out: { { number } } = {}
		local missed: { string } = {}
		local longest = 0
		for _, point in list do
			local y = deckY(params, point)
			if not y then
				table.insert(missed, string.format("%.1f, %.1f", point.X, point.Z))
				y = 0
			end
			local last = out[#out]
			if last then
				longest = math.max(longest, Vector3.new(point.X - last[1], (y :: number) - last[2], point.Z - last[3]).Magnitude)
			end
			table.insert(out, { point.X, y :: number, point.Z })
		end
		return out, missed, longest
	end
	local samples, misses, longest = sample(flatLine)
	if longest <= step + GAP_TOLERANCE then
		return samples, misses
	end
	-- Steps are laid out flat, and on a climb the rise stretches them past SampleStuds: space the line again evenly along its slope.
	local along = { 0 }
	for index = 2, #samples do
		local a, b = samples[index - 1], samples[index]
		along[index] = along[index - 1] + Vector3.new(b[1] - a[1], b[2] - a[2], b[3] - a[3]).Magnitude
	end
	local total = along[#along]
	local count = math.ceil(total / (step * RESPACE_SHARE))
	local even: { Vector3 } = {}
	local segment = 2
	for k = 0, count do
		local s = total * k / count
		while segment < #samples and along[segment] < s do
			segment += 1
		end
		local span = along[segment] - along[segment - 1]
		local share = if span > 0 then math.clamp((s - along[segment - 1]) / span, 0, 1) else 0
		table.insert(even, flatLine[segment - 1]:Lerp(flatLine[segment], share))
	end
	local evenSamples, evenMisses = sample(even)
	return evenSamples, evenMisses
end

local function number(n: number): string
	local text = string.format("%.2f", n)
	text = string.gsub(text, "0+$", "")
	text = string.gsub(text, "%.$", "")
	return if text == "-0" then "0" else text
end

local function record(m: any, only: string?): { [string]: any }
	local lines: { string } = {
		"--!nonstrict",
		"-- Generated by Build/BuildRaceLines from Config/Races, Config/World and the built road decks. Never edit by hand.",
		"-- One lap of each route as samples { x, y, z } along the middle of its travel lane, from the start arch to the finish.",
		"return {",
	}
	local report: { [string]: any } = {}
	for _, id in builtRoutes(m, only) do
		local samples, misses = sampleRoute(m, id)
		local longest = 0
		for index = 2, #samples do
			local a, b = samples[index - 1], samples[index]
			longest = math.max(longest, Vector3.new(b[1] - a[1], b[2] - a[2], b[3] - a[3]).Magnitude)
		end
		report[id] = { Samples = #samples, Misses = misses, LongestGap = longest }
		table.insert(lines, `\t{id} = \{`)
		for _, sample in samples do
			table.insert(lines, `\t\t\{ {number(sample[1])}, {number(sample[2])}, {number(sample[3])} \},`)
		end
		table.insert(lines, "\t},")
	end
	table.insert(lines, "}")
	return { Text = table.concat(lines, "\n") .. "\n", Report = report }
end

local function widestHalf(m: any): number
	local widest = 0
	for _, body in m.Looks.Bodies do
		local size = body.Size or body.SizeStuds
		if type(size) == "table" and type(size[1]) == "number" then
			widest = math.max(widest, size[2] or size[1])
		end
	end
	return widest / 2
end

-- GA11.16, the lines: three rays down at every sample; the first hit of each is a road deck, the middle one at the sample's height.
local function check(m: any, lines: any, halfWidth: number?): { [string]: any }
	local rivals = m.Races.Rivals
	local half = halfWidth or widestHalf(m)
	local params = RaycastParams.new()
	params.RespectCanCollide = true
	local skip: { Instance } = {}
	for _, tag in SKIP_TAGS do
		for _, item in CollectionService:GetTagged(tag) do
			table.insert(skip, item)
		end
	end
	params.ExcludeInstances = skip
	local report: { [string]: any } = { HalfWidth = half }
	for _, id in builtRoutes(m, nil) do
		local samples = lines[id]
		if not samples then
			report[id] = { Missing = true }
			continue
		end
		local misses: { string } = {}
		local longest = 0
		for index, sample in samples do
			local at = Vector3.new(sample[1], sample[2], sample[3])
			local nextSample = samples[index + 1] or samples[index - 1]
			local way = Vector3.new(nextSample[1] - sample[1], 0, nextSample[3] - sample[3])
			if index > 1 then
				local before = samples[index - 1]
				longest = math.max(longest, (at - Vector3.new(before[1], before[2], before[3])).Magnitude)
			end
			local across = if way.Magnitude > EPSILON then rightOf(way.Unit) else Vector3.xAxis
			for side = -1, 1 do
				local from = at + across * (half * side) + Vector3.yAxis * rivals.ClearHeightStuds
				local hit = workspace:Raycast(from, Vector3.new(0, -RAY_DROP, 0), params)
				local good = hit ~= nil and hit.Instance:HasTag("RoadDeck")
				if good and side == 0 then
					good = math.abs((hit :: RaycastResult).Position.Y - at.Y) <= rivals.SurfaceToleranceStuds
				end
				if not good then
					table.insert(misses, string.format("%d %s %s", index, if side == 0 then "mid" else (if side < 0 then "left" else "right"), if hit then hit.Instance:GetFullName() else "nothing"))
				end
			end
		end
		report[id] = { Samples = #samples, Misses = misses, LongestGap = longest }
	end
	return report
end

local function run(ctx: Ctx, args: Args?): { [string]: any }
	local m = modules(ctx)
	local step = if args then args.Step else "record"
	if step == "check" then
		local lines = ctx.load(game.ReplicatedStorage.Source.Shared.Config.RaceLines)
		return check(m, lines, nil)
	end
	return record(m, args and args.Route)
end

return { run = run }

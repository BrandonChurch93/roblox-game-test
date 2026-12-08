--!strict
-- The lanes the client's traffic drives, worked out from the built roads: crossings, stop bars, the paths through a
-- junction, U-turns where a road ends, and the parking spots along the curbs. Pure: AmbientLife and the tests use it.
local TrafficLanes = {}

local EPSILON = 0.01
-- A road must run on past a junction this far for a car to leave the junction along it.
local EXIT_MIN_STUDS = 10

type Deck = any

export type Member = { Deck: Deck, T: number, Road: Road? }
export type Node = { Key: string, X: number, Z: number, Members: { Member } }
export type Crossing = { Node: Node, T: number, Reach: number }
export type Road = {
	Index: number,
	Id: string,
	Kind: string,
	Deck: Deck,
	Axis: string,
	Mid: number,
	Half: number,
	T0: number,
	T1: number,
	Lane: number,
	Right: number,
	Crossings: { Crossing },
	-- Where a car going each way turns back, as the t of the stop bar or the dead end; nil where a junction ends the road.
	Turn: { [number]: number },
	-- True where that turn has a painted stop bar (a ring road's mouth).
	TurnBar: { [number]: boolean },
}
export type Exit = { Road: Road, Dir: number, Straight: boolean }
export type Graph = {
	Roads: { Road },
	Nodes: { Node },
	Decks: { Deck },
	World: any,
	Layout: any,
	-- From a junction's edge back to the far side of its stop bar.
	StopBack: number,
}
export type Spot = { X: number, Z: number, T: number, Yaw: number, Road: Road, Side: number, CurbOffset: number }

local function sortByT(list: { Crossing })
	table.sort(list, function(a, b)
		return a.T < b.T
	end)
end

function TrafficLanes.build(world: any, plan: any, layout: any, kinds: { [string]: boolean }, deadEndClear: number): Graph
	local build = world.RoadBuild
	local ids: { string } = {}
	for _, row in plan.Roads do
		table.insert(ids, row.Id)
	end
	local decks = layout.decks(world, ids, plan.PointLimits)
	local rects: { Deck } = {}
	for _, deck in decks do
		if deck.Shape == "rect" then
			table.insert(rects, deck)
		end
	end

	local roads: { Road } = {}
	local roadOf: { [Deck]: Road } = {}
	for _, deck in rects do
		if kinds[deck.Kind] then
			local inner, outer = layout.lanes(world, deck)
			local road: Road = {
				Index = #roads + 1,
				Id = deck.Id,
				Kind = deck.Kind,
				Deck = deck,
				Axis = deck.Axis,
				Mid = deck.Mid,
				Half = deck.Half,
				T0 = deck.T0,
				T1 = deck.T1,
				Lane = (inner + outer) / 2,
				Right = layout.rightOfPlus(deck),
				Crossings = {},
				Turn = {},
				TurnBar = {},
			}
			table.insert(roads, road)
			roadOf[deck] = road
		end
	end

	local nodes: { Node } = {}
	local byKey: { [string]: Node } = {}
	local function member(node: Node, deck: Deck, t: number)
		for _, existing in node.Members do
			if existing.Deck == deck then
				return
			end
		end
		table.insert(node.Members, { Deck = deck, T = t, Road = roadOf[deck] })
	end
	for _, a in rects do
		if a.Axis ~= "x" then
			continue
		end
		for _, b in rects do
			if b.Axis ~= "z" then
				continue
			end
			local alongA, alongB = b.Mid, a.Mid
			local meets = alongA >= a.T0 - b.Half - EPSILON
				and alongA <= a.T1 + b.Half + EPSILON
				and alongB >= b.T0 - a.Half - EPSILON
				and alongB <= b.T1 + a.Half + EPSILON
			if not meets or not (roadOf[a] or roadOf[b]) then
				continue
			end
			local x, z = b.Mid, a.Mid
			local key = `{math.round(x)}:{math.round(z)}`
			local node = byKey[key]
			if not node then
				node = { Key = key, X = x, Z = z, Members = {} }
				byKey[key] = node
				table.insert(nodes, node)
			end
			member(node, a, alongA)
			member(node, b, alongB)
		end
	end
	table.sort(nodes, function(p, q)
		return p.Key < q.Key
	end)

	for _, node in nodes do
		for _, entry in node.Members do
			local road = entry.Road
			if not road then
				continue
			end
			local reach = 0
			for _, other in node.Members do
				if other.Deck.Axis ~= road.Axis then
					reach = math.max(reach, other.Deck.Half)
				end
			end
			table.insert(road.Crossings, { Node = node, T = entry.T, Reach = reach })
		end
	end

	local gap, bar = build.StopBarGapStuds, build.StopBarWidthStuds
	for _, road in roads do
		sortByT(road.Crossings)
		local first, last = road.Crossings[1], road.Crossings[#road.Crossings]
		local junctions = layout.junctions(world, decks, road.Deck)
		for _, dir in { 1, -1 } do
			local beyond = if dir > 0 then (if last then road.T1 - (last.T + last.Reach) else math.huge) else (if first then (first.T - first.Reach) - road.T0 else math.huge)
			if beyond <= EXIT_MIN_STUDS then
				continue
			end
			local ring = if dir > 0 then road.Deck.RingHigh else road.Deck.RingLow
			if ring then
				for _, junction in junctions do
					if not junction.Ring then
						continue
					end
					if dir > 0 and junction.ZebraLow then
						road.Turn[dir] = junction.ZebraLow[1] - gap - bar
						road.TurnBar[dir] = true
					elseif dir < 0 and junction.ZebraHigh then
						road.Turn[dir] = junction.ZebraHigh[2] + gap + bar
						road.TurnBar[dir] = true
					end
				end
			end
			if not road.Turn[dir] then
				road.Turn[dir] = if dir > 0 then road.T1 - deadEndClear else road.T0 + deadEndClear
				road.TurnBar[dir] = false
			end
		end
	end

	return {
		Roads = roads,
		Nodes = nodes,
		Decks = decks,
		World = world,
		Layout = layout,
		StopBack = build.ZebraInsetStuds + build.ZebraLengthStuds + gap + bar,
	}
end

-- A point on the lane of a road going dir, at t along it.
function TrafficLanes.lanePoint(graph: Graph, road: Road, dir: number, t: number): Vector2
	local x, z = graph.Layout.point(road.Deck, t, road.Right * dir * road.Lane)
	return Vector2.new(x, z)
end

-- The yaw of travel along a road going dir, with 0 looking toward -z as CFrame.lookAt does.
function TrafficLanes.heading(road: Road, dir: number): Vector2
	if road.Axis == "x" then
		return Vector2.new(dir, 0)
	end
	return Vector2.new(0, dir)
end

-- The next crossing ahead of t on a road going dir and the t of its stop bar's far edge; nil and the turn point
-- when the road turns back first.
function TrafficLanes.ahead(graph: Graph, road: Road, dir: number, t: number): (Crossing?, number?)
	local best: Crossing? = nil
	for _, crossing in road.Crossings do
		local edge = crossing.T - dir * crossing.Reach
		if (edge - t) * dir > EPSILON and (not best or (crossing.T - best.T) * dir < 0) then
			best = crossing
		end
	end
	if best then
		return best, best.T - dir * (best.Reach + graph.StopBack)
	end
	return nil, road.Turn[dir]
end

function TrafficLanes.crossingOf(road: Road, node: Node): Crossing?
	for _, crossing in road.Crossings do
		if crossing.Node == node then
			return crossing
		end
	end
	return nil
end

-- Where a car arriving at a junction on a road going dir may leave it: never straight back.
function TrafficLanes.exits(node: Node, from: Road, fromDir: number): { Exit }
	local list: { Exit } = {}
	for _, entry in node.Members do
		local road = entry.Road
		if not road then
			continue
		end
		local crossing = TrafficLanes.crossingOf(road, node) :: Crossing
		for _, dir in { 1, -1 } do
			if road == from and dir == -fromDir then
				continue
			end
			local room = if dir > 0 then road.T1 - (crossing.T + crossing.Reach) else (crossing.T - crossing.Reach) - road.T0
			if room > EXIT_MIN_STUDS then
				table.insert(list, { Road = road, Dir = dir, Straight = road.Axis == from.Axis and dir == fromDir })
			end
		end
	end
	return list
end

local function bezier2(a: Vector2, b: Vector2, c: Vector2, s: number): Vector2
	local u = 1 - s
	return a * (u * u) + b * (2 * u * s) + c * (s * s)
end

local function bezier3(a: Vector2, b: Vector2, c: Vector2, d: Vector2, s: number): Vector2
	local u = 1 - s
	return a * (u * u * u) + b * (3 * u * u * s) + c * (3 * u * s * s) + d * (s * s * s)
end

local function steps(length: number, step: number): number
	return math.max(2, math.ceil(length / step))
end

-- The path through a junction from the near edge on one lane to the far edge on another, and the t on the new road
-- where it ends.
function TrafficLanes.through(graph: Graph, node: Node, from: Road, fromDir: number, exit: Exit, step: number): ({ Vector2 }, number)
	local a = TrafficLanes.crossingOf(from, node) :: Crossing
	local b = TrafficLanes.crossingOf(exit.Road, node) :: Crossing
	local start = TrafficLanes.lanePoint(graph, from, fromDir, a.T - fromDir * a.Reach)
	local endT = b.T + exit.Dir * b.Reach
	local finish = TrafficLanes.lanePoint(graph, exit.Road, exit.Dir, endT)
	if exit.Road.Axis == from.Axis then
		return { start, finish }, endT
	end
	local fromAcross = from.Mid + from.Right * fromDir * from.Lane
	local toAcross = exit.Road.Mid + exit.Road.Right * exit.Dir * exit.Road.Lane
	local corner = if from.Axis == "x" then Vector2.new(toAcross, fromAcross) else Vector2.new(fromAcross, toAcross)
	local count = steps((corner - start).Magnitude + (finish - corner).Magnitude, step)
	local points: { Vector2 } = {}
	for index = 0, count do
		table.insert(points, bezier2(start, corner, finish, index / count))
	end
	return points, endT
end

-- A U-turn that starts at t on a road going dir and ends on the other lane at the same t; it reaches past t by the
-- lane's offset.
function TrafficLanes.uturn(graph: Graph, road: Road, dir: number, t: number, step: number): { Vector2 }
	local reach = road.Lane * 4 / 3
	local a = TrafficLanes.lanePoint(graph, road, dir, t)
	local b = TrafficLanes.lanePoint(graph, road, dir, t + dir * reach)
	local c = TrafficLanes.lanePoint(graph, road, -dir, t + dir * reach)
	local d = TrafficLanes.lanePoint(graph, road, -dir, t)
	local count = steps(math.pi * road.Lane, step)
	local points: { Vector2 } = {}
	for index = 0, count do
		table.insert(points, bezier3(a, b, c, d, index / count))
	end
	return points
end

-- Where a U-turn starts for a turn point: half the lane's offset back, so the turn's far side sits half the offset past it.
function TrafficLanes.uturnStart(road: Road, dir: number): number
	return (road.Turn[dir] :: number) - dir * road.Lane / 2
end

-- Stretches of a road a car may be put down on: clear of junctions by clear and short of the turn points.
function TrafficLanes.open(road: Road, dir: number, clear: number): { { number } }
	local cuts: { { number } } = {}
	for _, crossing in road.Crossings do
		table.insert(cuts, { crossing.T - crossing.Reach - clear, crossing.T + crossing.Reach + clear })
	end
	local from, to = road.T0, road.T1
	local turnUp, turnDown = road.Turn[1], road.Turn[-1]
	if turnUp then
		to = math.min(to, turnUp - clear)
	end
	if turnDown then
		from = math.max(from, turnDown + clear)
	end
	table.sort(cuts, function(p, q)
		return p[1] < q[1]
	end)
	local kept: { { number } } = {}
	local cursor = from
	for _, cut in cuts do
		if cut[1] > cursor then
			table.insert(kept, { cursor, math.min(cut[1], to) })
		end
		cursor = math.max(cursor, cut[2])
		if cursor >= to then
			break
		end
	end
	if cursor < to then
		table.insert(kept, { cursor, to })
	end
	local result: { { number } } = {}
	for _, stretch in kept do
		if stretch[2] - stretch[1] > EPSILON then
			table.insert(result, stretch)
		end
	end
	return result
end

local function hash(x: number, z: number, seed: number): number
	local value = math.sin(x * 12.9898 + z * 78.233 + seed * 37.719) * 43758.5453
	return value - math.floor(value)
end

-- Parking spots along the curbs of the given road kinds. A spot's position is where the curb face meets the gutter;
-- the car stands inward of it by half its width. A car on side s faces the way traffic on that side drives.
function TrafficLanes.parking(graph: Graph, config: any, kinds: { [string]: boolean }, avoid: { { number } }, keepClear: { [string]: { { number } } }, lines: { { { number } } }): { Spot }
	local spots: { Spot } = {}
	for _, road in graph.Roads do
		if not kinds[road.Kind] then
			continue
		end
		for _, side in { -1, 1 } do
			local dir = side * road.Right
			local curb = side * (road.Half - config.CurbGapStuds)
			for _, stretch in TrafficLanes.open(road, dir, config.JunctionClearStuds) do
				local t = stretch[1] + config.SpacingStuds / 2
				while t <= stretch[2] - config.SpacingStuds / 2 do
					local x, z = graph.Layout.point(road.Deck, t, curb)
					local keep = hash(x, z, config.Seed) < config.FillShare
					for _, point in avoid do
						if keep and (Vector2.new(x, z) - Vector2.new(point[1], point[2])).Magnitude < config.TaxiClearStuds then
							keep = false
						end
					end
					for _, rect in keepClear[road.Id] or {} do
						local reach = config.SpacingStuds / 2
						if keep and x >= rect[1] - reach and x <= rect[3] + reach and z >= rect[2] - reach and z <= rect[4] + reach then
							keep = false
						end
					end
					if keep then
						local cx, cz = graph.Layout.point(road.Deck, t, curb - side * config.RaceClearStuds)
						for _, line in lines do
							for _, sample in line do
								if keep and (Vector2.new(sample[1], sample[3]) - Vector2.new(cx, cz)).Magnitude < config.SpacingStuds / 2 then
									keep = false
								end
							end
						end
					end
					if keep then
						local heading = TrafficLanes.heading(road, dir)
						table.insert(spots, {
							X = x,
							Z = z,
							T = t,
							Yaw = math.atan2(-heading.X, -heading.Y),
							Road = road,
							Side = side,
							CurbOffset = curb,
						})
					end
					t += config.SpacingStuds
				end
			end
		end
	end
	return spots
end

return TrafficLanes

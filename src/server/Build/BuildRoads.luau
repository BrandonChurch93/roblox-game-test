--!strict
type Ctx = { load: (ModuleScript) -> any }
type Args = { Step: string, Road: string? }
type Deck = any

local BUILDER = "BuildRoads"

local function modules(ctx: Ctx)
	local Shared = game.ReplicatedStorage.Source.Shared
	local Build = game.ServerScriptService.Source.Build
	local m = {
		World = ctx.load(Shared.Config.World),
		Palette = ctx.load(Shared.Config.WorldPalette),
		Lighting = ctx.load(Shared.Config.Lighting),
		Budgets = ctx.load(Shared.Config.Budgets),
		PlotFrame = ctx.load(Shared.PlotFrame),
		Kit = ctx.load(Build.Kit),
		Layout = ctx.load(Shared.RoadLayout),
		Plan = ctx.load(Shared.RoadPlan),
		Props = ctx.load(Build.Props),
		Ground = ctx.load(Build.Ground),
		PathRoads = ctx.load(Shared.PathRoads),
		Decks = {} :: { Deck },
		Zones = {} :: { [string]: string },
		Holes = {} :: { any },
	}
	local ids: { string } = {}
	for _, row in m.Plan.Roads do
		table.insert(ids, row.Id)
		m.Zones[row.Id] = row.Zone
	end
	m.Decks = m.Layout.decks(m.World, ids, m.Plan.PointLimits)
	local paths = m.PathRoads.build(m.World, m.Plan)
	m.PathRoads.clip(m.Decks, paths)
	m.Holes = m.PathRoads.holes(m.World, paths)
	return m
end

local function inHole(m: any, deck: Deck, side: number, from: number, to: number): boolean
	local lo, hi = math.min(from, to), math.max(from, to)
	for _, hole in m.Holes do
		local stretch = m.Layout.chord(deck, side, deck.Half, deck.Half + m.World.SidewalkWidth, hole.X, hole.Z, hole.Radius + m.World.PathBuild.MouthExtraStuds)
		if stretch and stretch[1] < hi and stretch[2] > lo then
			return true
		end
	end
	return false
end

local function pieces(from: number, to: number, longest: number): { { number } }
	local count = math.max(1, math.ceil((to - from) / longest - 1e-6))
	local each = (to - from) / count
	local list: { { number } } = {}
	for index = 1, count do
		table.insert(list, { from + (index - 1) * each, from + index * each })
	end
	return list
end

local function spread(from: number, to: number, spacing: number, shift: number?): { number }
	local length = to - from
	if length < 0 then
		return {}
	end
	local count = math.floor(length / spacing) + 1
	local start = from + (length - (count - 1) * spacing) / 2 + (shift or 0)
	local list: { number } = {}
	for index = 0, count - 1 do
		local at = start + index * spacing
		if at <= to + 1e-6 then
			table.insert(list, at)
		end
	end
	return list
end

local function paint(m: any, props: { [string]: any }): { [string]: any }
	props.Name = props.Name or "Marking"
	props.Color = m.Palette.LanePaint
	props.Decor = true
	props.CastShadow = false
	return props
end

-- A level box on a straight road: from t0 to t1 along it, from offset o0 to o1 across it.
local function span(m: any, deck: Deck, t0: number, t1: number, o0: number, o1: number, top: number, thickness: number, props: { [string]: any }): Part
	local ax, az = m.Layout.point(deck, t0, o0)
	local bx, bz = m.Layout.point(deck, t1, o1)
	return m.Kit.slab(ax, az, bx, bz, top, thickness, props)
end

local function inPlotCorridor(m: any, x: number, z: number, clear: number, frontage: boolean?, yard: boolean?): boolean
	local World = m.World
	local layout = World.PlotLayout
	local gateHalf = World.RoadBuild.GateCorridorHalfStuds
	local reach = World.PlotInnerRadius - World.ParkRadius
	for _, plot in World.Plots do
		local localX, localZ = m.PlotFrame.toLocal(plot, x, z)
		if localZ > -reach and localZ < layout.Driveway[4] then
			if localX >= layout.Driveway[1] - clear and localX <= layout.Driveway[3] + clear then
				return true
			end
			if math.abs(localX - layout.FrontGate[1]) <= gateHalf + clear then
				return true
			end
			-- A lamp between the driveway and the gate stood dead center in front of the home in every yard shot.
			if frontage and localX >= layout.Driveway[1] - clear and localX <= layout.FrontGate[1] + gateHalf + clear then
				return true
			end
			-- A verge palm crossed the showcase stands in every street view of a home.
			if yard and localX >= layout.ShowcaseYard[1] and localX <= layout.ShowcaseYard[3] + clear then
				return true
			end
		end
	end
	return false
end

-- Verge palms stand on the seams between neighboring plots: anywhere else on a frontage one crossed a driveway or the showcase stands.
local function plotSeams(World: any): { number }
	local angles = {}
	for _, plot in World.Plots do
		table.insert(angles, plot.AngleDeg)
	end
	table.sort(angles)
	local seams = {}
	for index, angle in angles do
		local following = if index == #angles then angles[1] + 360 else angles[index + 1]
		table.insert(seams, ((angle + following) / 2) % 360)
	end
	return seams
end

local function keptClear(World: any, id: string, x: number, z: number): boolean
	for _, road in World.Roads do
		if road.Id == id then
			for _, rect in road.KeepClear or {} do
				if x >= rect[1] and x <= rect[3] and z >= rect[2] and z <= rect[4] then
					return true
				end
			end
		end
	end
	return false
end

-- Runway and taxiway paint: edge lines, a dashed or solid center line, threshold bars, and low edge lights. No crossings.
local function runwayMarks(m: any, deck: Deck, junctions: { any }, marks: Instance)
	local World, Layout, Palette = m.World, m.Layout, m.Palette
	local config = World.RoadBuild.Runway
	local level = Layout.levels(World)
	local thickness = World.MarkingThicknessStuds
	local half = deck.Half
	local wide = half * 2 >= config.WideStuds
	local color = if wide then Palette.LanePaint else Palette.TaxiLine
	local function mark(name: string, t0: number, t1: number, o0: number, o1: number)
		span(m, deck, t0, t1, o0, o1, level.MarkTop, thickness, { Name = name, Color = color, Decor = true, CastShadow = false, Parent = marks })
	end
	local cuts: { { number } } = {}
	for _, junction in junctions do
		table.insert(cuts, { junction.From, junction.To })
	end
	local clear = Layout.subtract(deck.T0, deck.T1, cuts)
	local edge = half - config.EdgeInsetStuds
	local line = config.CenterWidthStuds
	for _, stretch in clear do
		for _, piece in pieces(stretch[1], stretch[2], World.RoadBuild.SectionStuds) do
			for _, side in { -1, 1 } do
				mark("EdgeLine", piece[1], piece[2], side * edge - line / 2, side * edge + line / 2)
			end
			if not wide then
				mark("CenterLine", piece[1], piece[2], -line / 2, line / 2)
			end
		end
		if wide then
			local dash = config.CenterDashStuds
			local dashes = spread(stretch[1] + dash / 2 + config.Threshold.ClearStuds, stretch[2] - dash / 2 - config.Threshold.ClearStuds, dash + config.CenterGapStuds)
			local cl = config.CenterLight
			for index, at in dashes do
				mark("CenterDash", at - dash / 2, at + dash / 2, -line / 2, line / 2)
				if index < #dashes then
					local x, z = Layout.point(deck, at + dash / 2 + config.CenterGapStuds / 2, 0)
					m.Kit.column(Vector3.new(x, level.MarkTop, z), cl.Studs[2], cl.Studs[1], { Name = "CenterLight", Color = Palette.RunwayLight, Material = Enum.Material.Neon, Decor = true, CastShadow = false, Parent = marks })
				end
			end
		end
		if not wide and stretch[2] < deck.T1 - 1 then
			local hold = config.Hold
			local at = stretch[2] - hold.BackStuds
			local step = hold.LineStuds + hold.GapStuds
			for k = 0, 3 do
				local t0 = at + k * step
				if k < 2 then
					mark("HoldBar", t0, t0 + hold.LineStuds, -edge, edge)
				else
					for _, o in spread(-edge + hold.DashStuds / 2, edge - hold.DashStuds / 2, hold.DashStuds + hold.DashGapStuds) do
						mark("HoldDash", t0, t0 + hold.LineStuds, o - hold.DashStuds / 2, o + hold.DashStuds / 2)
					end
				end
			end
		end
		local lightEvery = config.LightEveryStuds
		local lightColor = if wide then Palette.RunwayLight else Palette.TaxiLight
		for index, at in spread(stretch[1] + lightEvery / 2, stretch[2] - lightEvery / 2, lightEvery) do
			for _, side in { -1, 1 } do
				local x, z = Layout.point(deck, at, side * (half - config.LightOutStuds))
				m.Kit.column(Vector3.new(x, level.DeckTop, z), config.LightStuds[2], config.LightStuds[1], {
					Name = "EdgeLight",
					Color = lightColor,
					Material = Enum.Material.Neon,
					Decor = true,
					CastShadow = false,
					Parent = marks,
				})
			end
			if index % 40 == 0 then
				task.wait()
			end
		end
	end
	local threshold = config.Threshold
	for _, ending in config.ThresholdEnds[deck.Id] or {} do
		local from = if ending == 1 then deck.T0 + threshold.SetbackStuds else deck.T1 - threshold.SetbackStuds - threshold.LengthStuds
		local width = (edge * 2 - threshold.MarginStuds * 2) / (threshold.Stripes * 2 - 1)
		for index = 0, threshold.Stripes - 1 do
			local o0 = -edge + threshold.MarginStuds + index * 2 * width
			mark("Threshold", from, from + threshold.LengthStuds, o0, o0 + width)
		end
		local inward = if ending == 1 then 1 else -1
		local start = if ending == 1 then deck.T0 else deck.T1
		local function bar(name: string, near: number, length: number, inner: number, across: number)
			local a, b = start + inward * near, start + inward * (near + length)
			for _, side in { -1, 1 } do
				mark(name, math.min(a, b), math.max(a, b), math.min(side * inner, side * (inner + across)), math.max(side * inner, side * (inner + across)))
			end
		end
		local aim = config.Aiming
		bar("AimingPoint", aim.FromStuds, aim.LengthStuds, aim.OffsetStuds, aim.WidthStuds)
		local td = config.Touchdown
		for pair = 0, td.Pairs - 1 do
			for b = 0, math.max(1, td.Bars - pair) - 1 do
				bar("Touchdown", td.FromStuds + pair * td.EveryStuds, td.LengthStuds, td.OffsetStuds + b * (td.WidthStuds + td.GapStuds), td.WidthStuds)
			end
		end
	end
end

local function straight(m: any, id: string)
	local World, Kit, Layout, Palette = m.World, m.Kit, m.Layout, m.Palette
	local build = World.RoadBuild
	local level = Layout.levels(World)
	local kit = Kit.new(`{BUILDER}:{id}`)
	local removed = kit:clear()
	local zone = m.Zones[id]
	local roads = kit:model(id, nil)
	local marks = kit:model(id .. "_Markings", nil)
	local propsFolder = Kit.folder(zone, "Props")
	local natureFolder = Kit.folder(zone, "Nature")
	local thickness = World.MarkingThicknessStuds
	local section = build.SectionStuds
	local lamps, palms = 0, 0

	for _, deck in m.Decks do
		if deck.Id ~= id or deck.Shape ~= "rect" then
			continue
		end
		local half = deck.Half
		local junctions = Layout.junctions(World, m.Decks, deck)
		local strips = Layout.strips(World, deck, junctions, m.Holes)
		local laneInner, laneOuter = Layout.lanes(World, deck)
		local right = Layout.rightOfPlus(deck)

		for _, piece in pieces(deck.Built0, deck.Built1, section) do
			span(m, deck, piece[1], piece[2], -half, half, level.DeckTop, build.DeckThicknessStuds, {
				Name = "Deck",
				Color = Palette.Asphalt,
				Tag = build.DeckTag,
				Parent = roads,
			})
		end

		for _, side in { -1, 1 } do
			if not build.SidewalkKinds[deck.Kind] then
				break
			end
			local curbIn, curbOut = side * half, side * (half + build.CurbWidthStuds)
			local walkOut = side * (half + World.SidewalkWidth)
			for _, ending in { { deck.End0, deck.T0, -1 }, { deck.End1, deck.T1, 1 } } do
				local corner = ending[1]
				if corner and corner.Side == side and not inHole(m, deck, side, ending[2], ending[2] + ending[3] * (corner.Reach + World.SidewalkWidth)) then
					local at, toward = ending[2], ending[3]
					span(m, deck, at, at + toward * corner.Reach, curbIn, curbOut, level.CurbTop, level.CurbThickness, {
						Name = "Curb",
						Color = Palette.Curb,
						Parent = roads,
					})
					span(m, deck, at, at + toward * (corner.Reach + World.SidewalkWidth), curbOut, walkOut, level.WalkTop, level.WalkThickness, {
						Name = "Sidewalk",
						Color = Palette.Sidewalk,
						Parent = roads,
					})
				end
			end
			for _, strip in strips[side] do
				for _, piece in pieces(strip[1], strip[2], section) do
					span(m, deck, piece[1], piece[2], curbIn, curbOut, level.CurbTop, level.CurbThickness, {
						Name = "Curb",
						Color = Palette.Curb,
						Parent = roads,
					})
					span(m, deck, piece[1], piece[2], curbOut, walkOut, level.WalkTop, level.WalkThickness, {
						Name = "Sidewalk",
						Color = Palette.Sidewalk,
						Parent = roads,
					})
				end
				local lampOffset = side * (half + build.CurbWidthStuds + build.LampSetbackStuds)
				local stagger = if side > 0 then World.BlockLampSpacing / 2 else 0
				local spots = spread(strip[1] + build.LampJunctionClearStuds, strip[2] - build.LampJunctionClearStuds, World.BlockLampSpacing)
				for index, at in spots do
					local shifted = at + stagger
					if shifted > strip[2] - build.LampJunctionClearStuds then
						if #spots > 1 then
							continue
						end
						shifted = at
					end
					local x, z = Layout.point(deck, shifted, lampOffset)
					if keptClear(World, id, x, z) then
						continue
					end
					local tx, tz = Layout.point(deck, shifted, 0)
					local bearing = math.deg(math.atan2(tx - x, -(tz - z)))
					lamps += 1
					m.Props.lamp(m, kit, `Lamp_{id}_{lamps}`, Vector3.new(x, level.WalkTop, z), bearing, propsFolder)
					if index % 20 == 0 then
						task.wait()
					end
				end
			end
		end

		if deck.Kind == "boulevard" then
			local nose = World.MedianWidth / 2
			local inlay = nose - build.MedianInlayInsetStuds
			local inlayTop = level.WalkTop + build.MedianInlayLiftStuds
			local cuts: { { number } } = {}
			for _, junction in junctions do
				table.insert(cuts, { junction.From - build.MedianBreakStuds, junction.To + build.MedianBreakStuds })
			end
			for _, island in Layout.subtract(deck.T0, deck.T1, cuts) do
				local from, to = island[1] + nose, island[2] - nose
				if to - from < nose then
					continue
				end
				for _, piece in pieces(from, to, section) do
					span(m, deck, piece[1], piece[2], -nose, nose, level.CurbTop, level.CurbThickness, {
						Name = "Median",
						Color = Palette.Curb,
						Parent = roads,
					})
					span(m, deck, piece[1], piece[2], -inlay, inlay, inlayTop, level.CurbThickness, {
						Name = "MedianLawn",
						Color = Palette.Terrain.Grass,
						Parent = roads,
					})
				end
				for _, at in { from, to } do
					local x, z = Layout.point(deck, at, 0)
					Kit.disc(x, z, nose, level.CurbTop, level.CurbThickness, {
						Name = "MedianNose",
						Color = Palette.Curb,
						Parent = roads,
					})
					Kit.disc(x, z, inlay, inlayTop, level.CurbThickness, {
						Name = "MedianLawn",
						Color = Palette.Terrain.Grass,
						Parent = roads,
					})
				end
				for index, at in spread(from + build.TreeJunctionClearStuds, to - build.TreeJunctionClearStuds, World.TreeSpacing) do
					local x, z = Layout.point(deck, at, 0)
					if keptClear(World, id, x, z) then
						continue
					end
					palms += 1
					m.Props.palm(m, kit, `Palm_{id}_{palms}`, Vector3.new(x, inlayTop, z), math.round(x * 31 + z * 17), natureFolder)
					if index % 10 == 0 then
						task.wait()
					end
				end
			end
		end

		if deck.Kind == "runway" then
			runwayMarks(m, deck, junctions, marks)
			task.wait()
			continue
		end

		local clear = Layout.clear(World, deck, junctions)
		for _, stretch in clear do
			for _, piece in pieces(stretch[1], stretch[2], section) do
				for _, side in { -1, 1 } do
					local at = side * laneOuter
					span(m, deck, piece[1], piece[2], at - build.LineWidthStuds / 2, at + build.LineWidthStuds / 2, level.MarkTop, thickness, paint(m, { Name = "EdgeLine", Parent = marks }))
				end
			end
			if deck.Kind ~= "boulevard" then
				local stride = build.DashLengthStuds + build.DashGapStuds
				for _, at in spread(stretch[1] + build.DashLengthStuds / 2, stretch[2] - build.DashLengthStuds / 2, stride) do
					span(
						m,
						deck,
						at - build.DashLengthStuds / 2,
						at + build.DashLengthStuds / 2,
						-build.LineWidthStuds / 2,
						build.LineWidthStuds / 2,
						level.MarkTop,
						thickness,
						paint(m, { Name = "CenterDash", Parent = marks })
					)
				end
			end
		end

		local stripe = build.ZebraStripeStuds
		local stripeStride = stripe + build.ZebraGapStuds
		local function zebra(band: { number })
			for _, at in spread(-half + build.ZebraInsetStuds + stripe / 2, half - build.ZebraInsetStuds - stripe / 2, stripeStride) do
				span(m, deck, band[1], band[2], at - stripe / 2, at + stripe / 2, level.MarkTop, thickness, paint(m, { Name = "Zebra", Parent = marks }))
			end
		end
		local function approach(band: { number }, direction: number)
			zebra(band)
			local laneSide = right * direction
			local edge = if direction > 0 then band[1] else band[2]
			local barNear = edge - direction * build.StopBarGapStuds
			local barFar = barNear - direction * build.StopBarWidthStuds
			span(m, deck, barNear, barFar, laneSide * laneInner, laneSide * laneOuter, level.MarkTop, thickness, paint(m, { Name = "StopBar", Parent = marks }))
			if deck.Kind == "boulevard" then
				local tipT = barFar - direction * build.ArrowSetbackStuds
				local footT = tipT - direction * build.ArrowHeadLengthStuds
				local tailT = tipT - direction * build.ArrowLengthStuds
				local lane = laneSide * (laneInner + laneOuter) / 2
				span(m, deck, tailT, footT, lane - build.ArrowShaftStuds / 2, lane + build.ArrowShaftStuds / 2, level.MarkTop, thickness, paint(m, { Name = "Arrow", Parent = marks }))
				local ax, az = Layout.point(deck, tipT, lane)
				local fx, fz = Layout.point(deck, footT, lane)
				local y = level.MarkTop - thickness / 2
				Kit.triangle(Vector3.new(ax, y, az), Vector3.new(fx, y, fz), build.ArrowHeadStuds / 2, thickness, paint(m, { Name = "Arrow", Parent = marks }))
			end
		end
		for _, junction in junctions do
			if junction.ZebraLow then
				approach(junction.ZebraLow, 1)
			end
			if junction.ZebraHigh then
				approach(junction.ZebraHigh, -1)
			end
		end
		task.wait()
	end

	roads.Parent = Kit.folder(zone, "Roads")
	marks.Parent = Kit.folder(zone, "Roads")
	local report = kit:report()
	report.Step = "road"
	report.Road = id
	report.Removed = removed
	report.Lamps = lamps
	report.Palms = palms
	return report
end

local function ring(m: any, id: string)
	local World, Kit, Layout, Palette = m.World, m.Kit, m.Layout, m.Palette
	local build = World.RoadBuild
	local level = Layout.levels(World)
	local kit = Kit.new(`{BUILDER}:{id}`)
	local removed = kit:clear()
	local zone = m.Zones[id]
	local roads = kit:model(id, nil)
	local marks = kit:model(id .. "_Markings", nil)
	local propsFolder = Kit.folder(zone, "Props")
	local natureFolder = Kit.folder(zone, "Nature")
	local thickness = World.MarkingThicknessStuds
	local lamps, palms = 0, 0

	local deck: Deck = nil
	for _, candidate in m.Decks do
		if candidate.Id == id and candidate.Shape == "ring" then
			deck = candidate
		end
	end
	assert(deck, `BuildRoads: {id} is not a ring`)
	local settings = build.Rings[id]
	assert(settings, `BuildRoads: no RoadBuild.Rings entry for {id}`)
	local center = Vector3.new(deck.CX, 0, deck.CZ)

	local function sector(parent: Instance, inner: number, outer: number, fromDeg: number, toDeg: number, top: number, height: number, props: { [string]: any })
		local count = math.max(1, math.ceil((toDeg - fromDeg) / build.RingSegmentDeg - 1e-6))
		local each = (toDeg - fromDeg) / count
		for index = 1, count do
			local direction = Kit.direction(fromDeg + (index - 0.5) * each)
			local middle = center + direction * ((inner + outer) / 2) + Vector3.yAxis * (top - height / 2)
			local copy = table.clone(props)
			copy.Size = Vector3.new(2 * outer * math.tan(math.rad(each / 2)), height, outer - inner)
			copy.CFrame = CFrame.lookAt(middle, middle + direction)
			copy.Parent = parent
			Kit.part(copy)
		end
	end
	local function tile(parent: Instance, radius: number, bearingDeg: number, along: number, across: number, props: { [string]: any })
		local direction = Kit.direction(bearingDeg)
		local middle = center + direction * radius + Vector3.yAxis * (level.MarkTop - thickness / 2)
		props.Size = Vector3.new(along, thickness, across)
		props.CFrame = CFrame.lookAt(middle, middle + direction)
		props.Parent = parent
		Kit.part(props)
	end

	local curb, walk = build.CurbWidthStuds, World.SidewalkWidth
	local walkColor = if settings.Sidewalk then m.Props.colorOf(Palette, settings.Sidewalk) else Palette.Sidewalk
	local curbColor = if settings.Curb then m.Props.colorOf(Palette, settings.Curb) else Palette.Curb
	sector(roads, deck.Inner, deck.Outer, 0, 360, level.DeckTop, build.DeckThicknessStuds, { Name = "Deck", Color = Palette.Asphalt, Tag = build.DeckTag })
	sector(roads, deck.Inner - curb, deck.Inner, 0, 360, level.CurbTop, level.CurbThickness, { Name = "Curb", Color = curbColor })
	sector(roads, deck.Inner - walk, deck.Inner - curb, 0, 360, level.WalkTop, level.WalkThickness, { Name = "Sidewalk", Color = walkColor })
	task.wait()

	local mouths = Layout.mouths(World, m.Decks, deck)
	local mouthCuts: { { number } } = {}
	local lineCuts: { { number } } = {}
	for _, mouth in mouths do
		table.insert(mouthCuts, { mouth.BearingDeg, mouth.HalfDeg })
		table.insert(lineCuts, { mouth.BearingDeg, mouth.LineHalfDeg })
	end
	-- A far road's pad over the ring cuts the outer sidewalk and edge line round it.
	for _, hole in m.Holes do
		local dx, dz = hole.X - deck.CX, hole.Z - deck.CZ
		local distance = math.sqrt(dx * dx + dz * dz)
		local reach = hole.Radius + World.PathBuild.MouthExtraStuds
		if math.abs(distance - deck.Outer) < reach + walk then
			local bearing = math.deg(math.atan2(dx, -dz)) % 360
			table.insert(mouthCuts, { bearing, math.deg(math.asin(math.min(1, reach / deck.Outer))) })
			table.insert(lineCuts, { bearing, math.deg(math.asin(math.min(1, hole.Radius / deck.Outer))) })
		end
	end
	local outerArcs = Layout.arcs(mouthCuts)
	for _, arc in outerArcs do
		sector(roads, deck.Outer, deck.Outer + curb, arc[1], arc[2], level.CurbTop, level.CurbThickness, { Name = "Curb", Color = curbColor })
		sector(roads, deck.Outer + curb, deck.Outer + walk, arc[1], arc[2], level.WalkTop, level.WalkThickness, { Name = "Sidewalk", Color = walkColor })
	end
	task.wait()

	local crossingHalf = build.ZebraLengthStuds / 2 + build.StopBarGapStuds + build.StopBarWidthStuds + build.ZebraInsetStuds
	local crossingCuts: { { number } } = {}
	for _, bearing in settings.CrossingBearingsDeg do
		table.insert(crossingCuts, { bearing, math.deg(crossingHalf / deck.Radius) })
		table.insert(lineCuts, { bearing, math.deg(crossingHalf / deck.Radius) })
	end
	local line = build.LineWidthStuds
	for _, arc in Layout.arcs(crossingCuts) do
		local inner = deck.Radius - World.LaneWidth
		sector(marks, inner - line / 2, inner + line / 2, arc[1], arc[2], level.MarkTop, thickness, paint(m, { Name = "EdgeLine" }))
		local stride = math.deg((build.DashLengthStuds + build.DashGapStuds) / deck.Radius)
		local dashHalf = math.deg(build.DashLengthStuds / 2 / deck.Radius)
		for _, at in spread(arc[1] + dashHalf, arc[2] - dashHalf, stride) do
			tile(marks, deck.Radius, at, build.DashLengthStuds, line, paint(m, { Name = "CenterDash" }))
		end
	end
	for _, arc in Layout.arcs(lineCuts) do
		local outer = deck.Radius + World.LaneWidth
		sector(marks, outer - line / 2, outer + line / 2, arc[1], arc[2], level.MarkTop, thickness, paint(m, { Name = "EdgeLine" }))
	end
	local stripe = build.ZebraStripeStuds
	for _, bearing in settings.CrossingBearingsDeg do
		for _, radius in spread(deck.Inner + build.ZebraInsetStuds + stripe / 2, deck.Outer - build.ZebraInsetStuds - stripe / 2, stripe + build.ZebraGapStuds) do
			tile(marks, radius, bearing, build.ZebraLengthStuds, stripe, paint(m, { Name = "Zebra" }))
		end
		local reach = build.ZebraLengthStuds / 2 + build.StopBarGapStuds + build.StopBarWidthStuds / 2
		local innerLane = deck.Radius - World.LaneWidth / 2
		local outerLane = deck.Radius + World.LaneWidth / 2
		tile(marks, innerLane, bearing - math.deg(reach / innerLane), build.StopBarWidthStuds, World.LaneWidth, paint(m, { Name = "StopBar" }))
		tile(marks, outerLane, bearing + math.deg(reach / outerLane), build.StopBarWidthStuds, World.LaneWidth, paint(m, { Name = "StopBar" }))
	end
	task.wait()

	local function place(radius: number, bearingDeg: number, clear: number, frontage: boolean?, yard: boolean?): number?
		for _, nudge in { 0, 1.5, -1.5, 3, -3, 4.5, -4.5 } do
			local direction = Kit.direction(bearingDeg + nudge)
			local at = center + direction * radius
			if not inPlotCorridor(m, at.X, at.Z, clear, frontage, yard) then
				return bearingDeg + nudge
			end
		end
		return nil
	end

	local innerRadius = deck.Inner - curb - build.LampSetbackStuds
	local innerCount = math.max(1, math.floor(2 * math.pi * innerRadius / World.BlockLampSpacing))
	for index = 1, innerCount do
		local bearing = (index - 0.5) * 360 / innerCount
		local at = center + Kit.direction(bearing) * innerRadius + Vector3.yAxis * level.WalkTop
		lamps += 1
		m.Props.lamp(m, kit, `Lamp_{id}_{lamps}`, at, bearing, propsFolder)
	end
	task.wait()
	local outerRadius = deck.Outer + curb + build.LampSetbackStuds
	for _, arc in outerArcs do
		local clearDeg = math.deg(build.LampJunctionClearStuds / outerRadius)
		local strideDeg = math.deg(World.BlockLampSpacing / outerRadius)
		for _, wanted in spread(arc[1] + clearDeg, arc[2] - clearDeg, strideDeg) do
			local bearing = place(outerRadius, wanted, build.LampJunctionClearStuds / 2, true)
			if bearing then
				local at = center + Kit.direction(bearing) * outerRadius + Vector3.yAxis * level.WalkTop
				lamps += 1
				m.Props.lamp(m, kit, `Lamp_{id}_{lamps}`, at, bearing + 180, propsFolder)
			end
		end
		local treeRadius = settings.TreeRadius
		if not treeRadius then
			continue
		end
		local treeClear = math.deg(build.TreeJunctionClearStuds / treeRadius)
		local treeStride = math.deg(World.TreeSpacing / treeRadius)
		for _, wanted in spread(arc[1] + treeClear, arc[2] - treeClear, treeStride) do
			local bearing = place(treeRadius, wanted, build.LoopTreeClearStuds, nil, true)
			if bearing then
				local at = center + Kit.direction(bearing) * treeRadius
				palms += 1
				m.Props.palm(m, kit, `Palm_{id}_{palms}`, Vector3.new(at.X, World.GroundY, at.Z), math.round(at.X * 31 + at.Z * 17), natureFolder)
			end
		end
		for _, seam in if settings.PlotSeams then plotSeams(World) else {} do
			for _, bearing in { seam - 360, seam, seam + 360 } do
				if bearing >= arc[1] + treeClear and bearing <= arc[2] - treeClear then
					local at = center + Kit.direction(bearing) * treeRadius
					palms += 1
					m.Props.palm(m, kit, `Palm_{id}_{palms}`, Vector3.new(at.X, World.GroundY, at.Z), math.round(at.X * 31 + at.Z * 17), natureFolder)
				end
			end
		end
		task.wait()
	end

	roads.Parent = Kit.folder(zone, "Roads")
	marks.Parent = Kit.folder(zone, "Roads")
	local report = kit:report()
	report.Step = "road"
	report.Road = id
	report.Removed = removed
	report.Lamps = lamps
	report.Palms = palms
	return report
end

local function corners(m: any)
	local World, Kit, Layout, Palette = m.World, m.Kit, m.Layout, m.Palette
	local build = World.RoadBuild
	local level = Layout.levels(World)
	local kit = Kit.new(`{BUILDER}:corners`)
	local removed = kit:clear()
	local radius = World.CurbCornerRadius
	local models: { [string]: Model } = {}
	local count = 0
	for _, corner in Layout.corners(World, m.Decks) do
		local zone = m.Zones[corner.Road]
		local model = models[zone]
		if not model then
			model = kit:model("Corners", nil)
			models[zone] = model
		end
		local patch = corner.Patch
		Kit.slab(patch[1], patch[2], patch[3], patch[4], level.DeckTop, build.DeckThicknessStuds, {
			Name = "Deck",
			Color = Palette.Asphalt,
			Tag = build.DeckTag,
			Parent = model,
		})
		local from, to = corner.From, corner.To
		local start = math.atan2(from[2], from[1])
		local sweep = math.atan2(from[1] * to[2] - from[2] * to[1], from[1] * to[1] + from[2] * to[2])
		local each = sweep / build.CornerArcPieces
		local middleRadius = radius - build.CurbWidthStuds / 2
		local overlap = math.rad(build.CornerOverlapDeg) * math.sign(sweep)
		local fanEach = (sweep + overlap * 2) / build.CornerArcPieces
		local hub = Vector3.new(corner.Center[1], level.WalkTop - level.WalkThickness / 2, corner.Center[2])
		for index = 1, build.CornerArcPieces do
			local angle = start - overlap + (index - 0.5) * fanEach
			local direction = Vector3.new(math.cos(angle), 0, math.sin(angle))
			Kit.triangle(hub, hub + direction * middleRadius, middleRadius * math.tan(math.abs(fanEach) / 2), level.WalkThickness, {
				Name = "Sidewalk",
				Color = Palette.Sidewalk,
				Parent = model,
			})
		end
		for index = 1, build.CornerArcPieces do
			local angle = start + (index - 0.5) * each
			local direction = Vector3.new(math.cos(angle), 0, math.sin(angle))
			local middle = Vector3.new(corner.Center[1], level.CurbTop - level.CurbThickness / 2, corner.Center[2]) + direction * middleRadius
			Kit.part({
				Name = "Curb",
				Size = Vector3.new(2 * radius * math.tan(math.abs(each) / 2), level.CurbThickness, build.CurbWidthStuds),
				CFrame = CFrame.lookAt(middle, middle + direction),
				Color = Palette.Curb,
				Parent = model,
			})
		end
		count += 1
	end
	for zone, model in models do
		model.Parent = Kit.folder(zone, "Roads")
	end
	local report = kit:report()
	report.Step = "corners"
	report.Removed = removed
	report.Corners = count
	return report
end

-- The pier: planks on piles, from street level up its ramp to the raised deck and the square pier head.
local function pier(m: any, id: string)
	local World, Kit, Layout, Palette = m.World, m.Kit, m.Layout, m.Palette
	local build, config = World.RoadBuild, World.PierBuild
	local level = Layout.levels(World)
	local kit = Kit.new(`{BUILDER}:{id}`)
	local removed = kit:clear()
	local zone = m.Zones[id]
	local model = Kit.static(kit:model(id, nil))
	local propsFolder = Kit.folder(zone, "Props")
	local deck: Deck = nil
	for _, candidate in m.Decks do
		if candidate.Id == id then
			deck = candidate
		end
	end
	assert(deck and deck.Points, `BuildRoads: {id} is not a pier`)
	local half = deck.Half
	local points = deck.Points :: { { number } }
	local thickness = config.DeckThicknessStuds
	local head: any = nil
	for _, row in World.Landmarks do
		if row.Id == config.HeadLandmark then
			head = row
		end
	end
	assert(head, "BuildRoads: no pier head landmark")
	local lamps, piles = 0, 0

	local function along(point: { number }): number
		return if deck.Axis == "x" then point[1] else point[2]
	end
	local function topAt(t: number): number
		for index = 1, #points - 1 do
			local a, b = points[index], points[index + 1]
			local ta, tb = along(a), along(b)
			if t >= math.min(ta, tb) - 1e-6 and t <= math.max(ta, tb) + 1e-6 then
				local share = if tb == ta then 0 else (t - ta) / (tb - ta)
				return level.DeckTop + a[3] + (b[3] - a[3]) * share
			end
		end
		return level.DeckTop + points[#points][3]
	end
	local function at(t: number, offset: number, y: number): Vector3
		local x, z = Layout.point(deck, t, offset)
		return Vector3.new(x, y, z)
	end
	local function plank(name: string, props: { [string]: any }): { [string]: any }
		props.Name = name
		props.Color = Palette.Wood
		props.Material = Enum.Material.WoodPlanks
		props.Parent = model
		return props
	end
	local function sloped(a: Vector3, b: Vector3, width: number, height: number, props: { [string]: any }): Part
		local up = CFrame.lookAt(a, b).UpVector
		return Kit.beam(a - up * (height / 2), b - up * (height / 2), width, height, props)
	end

	for index = 1, #points - 1 do
		local ta, tb = along(points[index]), along(points[index + 1])
		local ya, yb = topAt(ta), topAt(tb)
		if math.abs(ya - yb) < 1e-6 then
			for _, piece in pieces(math.min(ta, tb), math.max(ta, tb), build.SectionStuds) do
				span(m, deck, piece[1], piece[2], -half, half, ya, thickness, plank("Deck", { Tag = build.DeckTag }))
			end
		else
			sloped(at(ta, 0, ya), at(tb, 0, yb), half * 2, thickness, plank("Deck", { Tag = build.DeckTag }))
		end
	end
	task.wait()

	local headTop = level.DeckTop + head.Y
	local hx, hz = head.Position[1], head.Position[2]
	local hw, hd = head.Size[1] / 2, head.Size[2] / 2
	Kit.slab(hx - hw, hz - hd, hx + hw, hz + hd, headTop, thickness, plank("HeadDeck", { Tag = build.DeckTag }))

	local railFrom = along(points[config.Rail.FromPoint])
	local railTo = along(points[#points])
	local rail = config.Rail
	local function railRun(a: Vector3, b: Vector3)
		for _, height in rail.HeightsStuds do
			Kit.beam(a + Vector3.yAxis * height, b + Vector3.yAxis * height, rail.RailStuds[1], rail.RailStuds[2], {
				Name = "Rail",
				Color = Palette.BuildingWhite,
				Parent = model,
			})
		end
	end
	local function post(base: Vector3)
		Kit.column(base, rail.HeightsStuds[#rail.HeightsStuds] + rail.RailStuds[2] / 2, rail.PostStuds, {
			Name = "RailPost",
			Color = Palette.BuildingWhite,
			Parent = model,
		})
	end
	for _, side in { -1, 1 } do
		local offset = side * (half - rail.InsetStuds)
		for index = config.Rail.FromPoint, #points - 1 do
			local ta, tb = along(points[index]), along(points[index + 1])
			railRun(at(ta, offset, topAt(ta)), at(tb, offset, topAt(tb)))
		end
		local count = math.max(1, math.floor((railTo - railFrom) / rail.PostEveryStuds))
		for step = 0, count do
			local t = railFrom + (railTo - railFrom) * step / count
			post(at(t, offset, topAt(t)))
		end
		local fascia = config.Fascia
		for index = config.Rail.FromPoint, #points - 1 do
			local ta, tb = along(points[index]), along(points[index + 1])
			local out = side * (half + fascia[1] / 2)
			sloped(at(ta, out, topAt(ta)), at(tb, out, topAt(tb)), fascia[1], fascia[2], {
				Name = "Fascia",
				Color = Palette.BuildingWhite,
				CastShadow = false,
				Parent = model,
			})
		end
	end

	local inset = rail.InsetStuds
	local corners = {
		Vector3.new(hx - hw + inset, headTop, hz - hd + inset),
		Vector3.new(hx + hw - inset, headTop, hz - hd + inset),
		Vector3.new(hx + hw - inset, headTop, hz + hd - inset),
		Vector3.new(hx - hw + inset, headTop, hz + hd - inset),
	}
	local joinAt = at(railTo, 0, headTop)
	for index = 1, 4 do
		local a, b = corners[index], corners[index % 4 + 1]
		local direction = (b - a).Unit
		local toJoin = joinAt - a
		local sideways = toJoin - direction * toJoin:Dot(direction)
		local runs: { { Vector3 } } = { { a, b } }
		if sideways.Magnitude < inset * 2 then
			local middle = a + direction * toJoin:Dot(direction)
			runs = { { a, middle - direction * half }, { middle + direction * half, b } }
		end
		for _, run in runs do
			railRun(run[1], run[2])
			local length = (run[2] - run[1]).Magnitude
			local count = math.max(1, math.floor(length / rail.PostEveryStuds))
			for step = 0, count do
				post(run[1]:Lerp(run[2], step / count))
			end
		end
	end
	task.wait()

	local function pile(x: number, z: number, top: number)
		local ground = m.Ground.surfaceAt(World, x, z)
		local bottom = ground - config.PileSinkStuds
		if top - ground < config.PileMinClearStuds then
			return
		end
		Kit.column(Vector3.new(x, bottom, z), top - bottom, config.PileDiameterStuds, {
			Name = "Pile",
			Color = Palette.PalmTrunk,
			Material = Enum.Material.Wood,
			Parent = model,
		})
		piles += 1
	end
	local pileFrom, pileTo = along(points[config.Rail.FromPoint]), railTo
	local pileCount = math.max(1, math.floor((pileTo - pileFrom) / config.PileEveryStuds))
	for step = 0, pileCount do
		local t = pileFrom + (pileTo - pileFrom) * step / pileCount
		local bottom = topAt(t) - thickness
		for _, side in { -1, 1 } do
			local x, z = Layout.point(deck, t, side * (half - config.PileInsetStuds))
			pile(x, z, bottom)
		end
		local ax, az = Layout.point(deck, t, -half)
		local bx, bz = Layout.point(deck, t, half)
		if bottom - m.Ground.surfaceAt(World, (ax + bx) / 2, (az + bz) / 2) >= config.PileMinClearStuds then
			Kit.beam(Vector3.new(ax, bottom - config.CapBeamStuds / 2, az), Vector3.new(bx, bottom - config.CapBeamStuds / 2, bz), config.CapBeamStuds, config.CapBeamStuds, {
				Name = "CapBeam",
				Color = Palette.PalmTrunk,
				Material = Enum.Material.Wood,
				CastShadow = false,
				Parent = model,
			})
		end
	end
	local headBottom = headTop - thickness
	for x = hx - hw + config.PileInsetStuds, hx + hw - config.PileInsetStuds + 1e-6, config.HeadPileEveryStuds do
		for z = hz - hd + config.PileInsetStuds, hz + hd - config.PileInsetStuds + 1e-6, config.HeadPileEveryStuds do
			pile(x, z, headBottom)
		end
	end
	task.wait()

	local levelFrom = along(points[#points - 1])
	local posts: { { t: number, side: number, at: Vector3 } } = {}
	for _, side in { -1, 1 } do
		local offset = side * (half - config.LampInsetStuds)
		local stagger = if side > 0 then World.BlockLampSpacing / 2 else 0
		for _, t in spread(levelFrom + stagger, railTo, World.BlockLampSpacing) do
			local x, z = Layout.point(deck, t, offset)
			local cx, cz = Layout.point(deck, t, 0)
			lamps += 1
			m.Props.lamp(m, kit, `Lamp_{id}_{lamps}`, Vector3.new(x, topAt(t), z), math.deg(math.atan2(cx - x, -(cz - z))), propsFolder)
			table.insert(posts, { t = t, side = side, at = Vector3.new(x, topAt(t), z) })
		end
	end
	local dressing = config.Dressing
	local dressed = kit:model(`{id}_Dressing`, propsFolder)
	local palette = function(path: string): string
		return m.Props.colorOf(Palette, path)
	end
	for _, lamp in posts do
		local side = -lamp.side
		local x, z = Layout.point(deck, lamp.t, side * (half - dressing.BenchInsetStuds))
		local cx, cz = Layout.point(deck, lamp.t, 0)
		local seat = Vector3.new(x, topAt(lamp.t), z)
		local outward = Vector3.new(x - cx, 0, z - cz).Unit
		m.Props.bench(m, dressed, CFrame.lookAt(seat, seat + outward))
		local bx, bz = Layout.point(deck, lamp.t + dressing.BinStepStuds, side * (half - dressing.BenchInsetStuds))
		m.Props.bin(m, dressed, Vector3.new(bx, topAt(lamp.t), bz))
	end
	table.sort(posts, function(a, b)
		return a.t < b.t
	end)
	local bunting = dressing.Bunting
	for index = 1, #posts - 1 do
		local a, b = posts[index], posts[index + 1]
		if a.side ~= b.side then
			m.Props.pennants(m, dressed, a.at + Vector3.yAxis * bunting.AttachStuds, b.at + Vector3.yAxis * bunting.AttachStuds, bunting, palette)
		end
	end
	for index, corner in corners do
		local toward = Vector3.new(hx, corner.Y, hz) - corner
		lamps += 1
		local base = corner + toward.Unit * (config.LampInsetStuds - inset) * math.sqrt(2)
		m.Props.lamp(m, kit, `Lamp_{id}_head_{index}`, base, math.deg(math.atan2(toward.X, -toward.Z)), propsFolder)
	end

	model.Parent = Kit.folder(zone, "Roads")
	local report = kit:report()
	report.Step = "road"
	report.Road = id
	report.Removed = removed
	report.Lamps = lamps
	report.Piles = piles
	return report
end

local function steps(ctx: Ctx): { Args }
	local Plan = ctx.load(game.ReplicatedStorage.Source.Shared.RoadPlan)
	local list: { Args } = {}
	for _, row in Plan.Roads do
		table.insert(list, { Step = "road", Road = row.Id })
	end
	table.insert(list, { Step = "corners" })
	return list
end

local function run(ctx: Ctx, args: Args?)
	local m = modules(ctx)
	assert(args, "BuildRoads: give a step")
	if args.Step == "corners" then
		return corners(m)
	elseif args.Step == "road" then
		local id = args.Road :: string
		for _, deck in m.Decks do
			if deck.Id == id then
				if deck.Kind == "pier" then
					return pier(m, id)
				end
				return if deck.Shape == "ring" then ring(m, id) else straight(m, id)
			end
		end
		error(`BuildRoads: {id} is not in Shared/RoadPlan`, 0)
	end
	error("BuildRoads: unknown step " .. tostring(args.Step), 0)
end

return { run = run, steps = steps }

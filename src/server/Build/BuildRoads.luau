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
		Layout = ctx.load(Build.RoadLayout),
		Plan = ctx.load(Build.Plan),
		Props = ctx.load(Build.Props),
		Decks = {} :: { Deck },
		Zones = {} :: { [string]: string },
	}
	local ids: { string } = {}
	for _, row in m.Plan.Roads do
		table.insert(ids, row.Id)
		m.Zones[row.Id] = row.Zone
	end
	m.Decks = m.Layout.decks(m.World, ids)
	return m
end

local function levels(World: any)
	local build = World.RoadBuild
	local walkTop = World.GroundY + build.SidewalkLiftStuds
	local deckTop = walkTop - World.CurbHeight
	return {
		WalkTop = walkTop,
		DeckTop = deckTop,
		CurbTop = walkTop + build.CurbLipStuds,
		MarkTop = deckTop + World.MarkingThicknessStuds,
		WalkThickness = build.SidewalkThicknessStuds,
		CurbThickness = build.SidewalkThicknessStuds + build.CurbLipStuds,
	}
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

local function inPlotCorridor(m: any, x: number, z: number, clear: number): boolean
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
		end
	end
	return false
end

local function straight(m: any, id: string)
	local World, Kit, Layout, Palette = m.World, m.Kit, m.Layout, m.Palette
	local build = World.RoadBuild
	local level = levels(World)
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
		local strips = Layout.strips(World, deck, junctions)
		local laneInner, laneOuter = Layout.lanes(World, deck)
		local right = Layout.rightOfPlus(deck)

		for _, piece in pieces(deck.Built0, deck.Built1, section) do
			span(m, deck, piece[1], piece[2], -half, half, level.DeckTop, build.DeckThicknessStuds, {
				Name = "Deck",
				Color = Palette.Asphalt,
				Parent = roads,
			})
		end

		for _, side in { -1, 1 } do
			local curbIn, curbOut = side * half, side * (half + build.CurbWidthStuds)
			local walkOut = side * (half + World.SidewalkWidth)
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
					palms += 1
					m.Props.palm(m, kit, `Palm_{id}_{palms}`, Vector3.new(x, inlayTop, z), math.round(x * 31 + z * 17), natureFolder)
					if index % 10 == 0 then
						task.wait()
					end
				end
			end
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
	local level = levels(World)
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
	sector(roads, deck.Inner, deck.Outer, 0, 360, level.DeckTop, build.DeckThicknessStuds, { Name = "Deck", Color = Palette.Asphalt })
	sector(roads, deck.Inner - curb, deck.Inner, 0, 360, level.CurbTop, level.CurbThickness, { Name = "Curb", Color = Palette.Curb })
	sector(roads, deck.Inner - walk, deck.Inner - curb, 0, 360, level.WalkTop, level.WalkThickness, { Name = "Sidewalk", Color = Palette.Sidewalk })
	task.wait()

	local mouths = Layout.mouths(World, m.Decks, deck)
	local mouthCuts: { { number } } = {}
	local lineCuts: { { number } } = {}
	for _, mouth in mouths do
		table.insert(mouthCuts, { mouth.BearingDeg, mouth.HalfDeg })
		table.insert(lineCuts, { mouth.BearingDeg, mouth.LineHalfDeg })
	end
	local outerArcs = Layout.arcs(mouthCuts)
	for _, arc in outerArcs do
		sector(roads, deck.Outer, deck.Outer + curb, arc[1], arc[2], level.CurbTop, level.CurbThickness, { Name = "Curb", Color = Palette.Curb })
		sector(roads, deck.Outer + curb, deck.Outer + walk, arc[1], arc[2], level.WalkTop, level.WalkThickness, { Name = "Sidewalk", Color = Palette.Sidewalk })
	end
	task.wait()

	local crossingHalf = build.ZebraLengthStuds / 2 + build.StopBarGapStuds + build.StopBarWidthStuds + build.ZebraInsetStuds
	local crossingCuts: { { number } } = {}
	for _, bearing in build.RingCrossingBearingsDeg do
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
	for _, bearing in build.RingCrossingBearingsDeg do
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

	local function place(radius: number, bearingDeg: number, clear: number): number?
		for _, nudge in { 0, 1.5, -1.5, 3, -3, 4.5, -4.5 } do
			local direction = Kit.direction(bearingDeg + nudge)
			local at = center + direction * radius
			if not inPlotCorridor(m, at.X, at.Z, clear) then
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
			local bearing = place(outerRadius, wanted, build.LampJunctionClearStuds / 2)
			if bearing then
				local at = center + Kit.direction(bearing) * outerRadius + Vector3.yAxis * level.WalkTop
				lamps += 1
				m.Props.lamp(m, kit, `Lamp_{id}_{lamps}`, at, bearing + 180, propsFolder)
			end
		end
		local treeRadius = build.LoopTreeRadius
		local treeClear = math.deg(build.TreeJunctionClearStuds / treeRadius)
		local treeStride = math.deg(World.TreeSpacing / treeRadius)
		for _, wanted in spread(arc[1] + treeClear, arc[2] - treeClear, treeStride) do
			local bearing = place(treeRadius, wanted, build.LoopTreeClearStuds)
			if bearing then
				local at = center + Kit.direction(bearing) * treeRadius
				palms += 1
				m.Props.palm(m, kit, `Palm_{id}_{palms}`, Vector3.new(at.X, World.GroundY, at.Z), math.round(at.X * 31 + at.Z * 17), natureFolder)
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
	local level = levels(World)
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

local function steps(ctx: Ctx): { Args }
	local Plan = ctx.load(game.ServerScriptService.Source.Build.Plan)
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
				return if deck.Shape == "ring" then ring(m, id) else straight(m, id)
			end
		end
		error(`BuildRoads: {id} is not in Build/Plan`, 0)
	end
	error("BuildRoads: unknown step " .. tostring(args.Step), 0)
end

return { run = run, steps = steps }

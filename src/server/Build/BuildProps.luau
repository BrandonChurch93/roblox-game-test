--!strict
type Ctx = { load: (ModuleScript) -> any }
type Args = { Step: string, Zone: string }

local BUILDER = "BuildProps"
local UP = Vector3.yAxis

local function modules(ctx: Ctx)
	local Shared = game.ReplicatedStorage.Source.Shared
	local Build = game.ServerScriptService.Source.Build
	return {
		World = ctx.load(Shared.Config.World),
		Palette = ctx.load(Shared.Config.WorldPalette),
		Lighting = ctx.load(Shared.Config.Lighting),
		Districts = ctx.load(Shared.Config.Districts),
		Kit = ctx.load(Build.Kit),
		Layout = ctx.load(Shared.RoadLayout),
		Props = ctx.load(Build.Props),
	}
end

local function chord(radius: number, degrees: number): number
	return 2 * radius * math.tan(math.rad(degrees) / 2)
end

local function onRing(m: any, radius: number, bearingDeg: number, y: number): Vector3
	local c = m.World.LoopCenter
	return Vector3.new(c[1], y, c[2]) + m.Kit.direction(bearingDeg) * radius
end

local function paths(m: any, kit: any, folder: Instance, top: number)
	local World, Kit, Palette = m.World, m.Kit, m.Palette
	local config = World.Green.Paths
	local thickness = World.ParkProps.PavingThicknessStuds
	local model = Kit.static(kit:model("Paths", nil))
	local inner, outer = config.RingInnerStuds, config.RingOuterStuds
	local middle = (inner + outer) / 2
	for bearing = 0, 360 - config.RingSegmentDeg, config.RingSegmentDeg do
		local at = onRing(m, middle, bearing + config.RingSegmentDeg / 2, top - thickness / 2)
		Kit.part({
			Name = "RingPath",
			Size = Vector3.new(chord(outer, config.RingSegmentDeg), thickness, outer - inner),
			CFrame = Kit.facing(at, bearing + config.RingSegmentDeg / 2),
			Color = Palette.PathGravel,
			CastShadow = false,
			Parent = model,
		})
	end
	for _, spoke in config.Spokes do
		local bearing, width = spoke[1], spoke[2]
		Kit.beam(onRing(m, config.SpokeFromStuds, bearing, top - thickness / 2), onRing(m, config.SpokeToStuds, bearing, top - thickness / 2), width, thickness, {
			Name = "Spoke",
			Color = Palette.PathGravel,
			CastShadow = false,
			Parent = model,
		})
		local tip = onRing(m, config.SpokeFromStuds, bearing, 0)
		Kit.disc(tip.X, tip.Z, width / 2, top, thickness, { Name = "SpokeEnd", Color = Palette.PathGravel, CastShadow = false, Parent = model })
	end
	local band = World.Green.Bandstand
	Kit.beam(
		onRing(m, outer - 1, band.BearingDeg, top - thickness / 2),
		onRing(m, band.RadiusStuds - band.StepStuds[1] / 2 + 1, band.BearingDeg, top - thickness / 2),
		config.SpurWidthStuds,
		thickness,
		{ Name = "Spur", Color = Palette.PathGravel, CastShadow = false, Parent = model }
	)

	local edge = config.Edge
	local edgeY = top + edge.LiftStuds / 2
	local crossings = table.clone(config.Spokes)
	table.insert(crossings, { band.BearingDeg, config.SpurWidthStuds })
	local function crossed(radius: number, bearing: number, list: { { number } }): boolean
		for _, row in list do
			local gap = math.abs((bearing - row[1] + 180) % 360 - 180)
			if math.rad(gap) * radius < row[2] / 2 + edge.WidthStuds then
				return true
			end
		end
		return false
	end
	for _, radius in { inner + edge.WidthStuds / 2, outer - edge.WidthStuds / 2 } do
		local list = if radius < middle then config.Spokes else crossings
		for bearing = 0, 360 - config.RingSegmentDeg, config.RingSegmentDeg do
			local center = bearing + config.RingSegmentDeg / 2
			if crossed(radius, center, list) then
				continue
			end
			Kit.part({
				Name = "PathEdge",
				Size = Vector3.new(chord(radius + edge.WidthStuds / 2, config.RingSegmentDeg), edge.LiftStuds, edge.WidthStuds),
				CFrame = Kit.facing(onRing(m, radius, center, edgeY), center),
				Color = Palette.PathEdge,
				Decor = true,
				CastShadow = false,
				Parent = model,
			})
		end
	end
	for _, spoke in config.Spokes do
		local bearing, width = spoke[1], spoke[2]
		local side = Kit.direction(bearing + 90) * (width / 2 - edge.WidthStuds / 2)
		for _, span in { { config.SpokeFromStuds, inner }, { outer, config.SpokeToStuds } } do
			for _, sign in { -1, 1 } do
				Kit.beam(onRing(m, span[1], bearing, edgeY) + side * sign, onRing(m, span[2], bearing, edgeY) + side * sign, edge.WidthStuds, edge.LiftStuds, {
					Name = "PathEdge",
					Color = Palette.PathEdge,
					Decor = true,
					CastShadow = false,
					Parent = model,
				})
			end
		end
	end
	model.Parent = folder
end

local function bandstand(m: any, kit: any, folder: Instance, ground: number)
	local World, Kit, Palette = m.World, m.Kit, m.Palette
	local c = World.Green.Bandstand
	local accent = m.Districts.ById.green.Palette.Accent
	local model = Kit.static(kit:model("Bandstand", nil))
	local center = onRing(m, c.RadiusStuds, c.BearingDeg, ground)
	local inward = c.BearingDeg + 180
	local step = Kit.column(center - UP * 0.3, c.StepStuds[2] + 0.3, c.StepStuds[1], { Name = "Step", Color = Palette.Stone, Parent = model })
	Kit.column(center, c.DeckStuds[2], c.DeckStuds[1], { Name = "Deck", Color = Palette.Wood, Parent = model })
	local deckTop = ground + c.DeckStuds[2]
	local ring = c.DeckStuds[1] / 2 - c.PostInsetStuds
	local corners: { Vector3 } = {}
	for index = 1, c.Posts do
		local bearing = inward + (index - 0.5) * 360 / c.Posts
		local foot = Vector3.new(center.X, deckTop, center.Z) + Kit.direction(bearing) * ring
		table.insert(corners, foot)
		Kit.column(foot, c.PostHeightStuds, c.PostStuds, { Name = "Post", Color = Palette.BuildingWhite, Parent = model })
	end
	for index = 1, c.Posts do
		if index == c.Posts then
			continue
		end
		local a, b = corners[index], corners[index + 1]
		for _, height in c.RailHeightsStuds do
			Kit.beam(a + UP * height, b + UP * height, c.RailStuds, c.RailStuds, { Name = "Rail", Color = Palette.BuildingWhite, Decor = true, CastShadow = false, Parent = model })
		end
	end
	local y = deckTop + c.PostHeightStuds
	for index, tier in c.Roof do
		Kit.column(Vector3.new(center.X, y, center.Z), tier[2], tier[1], {
			Name = "Roof",
			Color = if index % 2 == 1 then accent else Palette.BuildingWhite,
			CastShadow = index == 1,
			Parent = model,
		})
		y += tier[2]
	end
	Kit.ball(Vector3.new(center.X, y + c.FinialStuds * 0.3, center.Z), c.FinialStuds, { Name = "Finial", Color = accent, Decor = true, CastShadow = false, Parent = model })
	local lamp = Kit.group("Lamp", model)
	local bulb = Kit.ball(Vector3.new(center.X, deckTop + c.PostHeightStuds - c.LampDropStuds, center.Z), World.ParkProps.Lantern.GlobeStuds, {
		Name = "Bulb",
		Color = Palette.LampOff,
		Decor = true,
		CastShadow = false,
		Parent = lamp,
	})
	Kit.rod(bulb.Position, Vector3.new(center.X, deckTop + c.PostHeightStuds, center.Z), 0.2, { Name = "Cord", Color = Palette.MetalDark, Decor = true, CastShadow = false, Parent = lamp })
	local point = Instance.new("PointLight")
	point.Name = "Light"
	point.Enabled = false
	point.Range = m.Lighting.Lamp.Range
	point.Brightness = m.Lighting.Lamp.Brightness
	point.Color = Kit.color(m.Lighting.Lamp.Color)
	point.Shadows = false
	point.Parent = bulb
	lamp.PrimaryPart = bulb
	lamp.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	lamp:AddTag("Lamp")
	model.PrimaryPart = step
	model.Parent = folder
end

local function green(m: any, kit: any)
	local World, Kit = m.World, m.Kit
	local level = m.Layout.levels(World)
	local folder = Kit.folder("green", "Props")
	local ground = World.GroundY
	paths(m, kit, folder, level.WalkTop + World.ParkProps.PavingLiftStuds)
	bandstand(m, kit, folder, ground)

	local green = World.Green
	local wedge = green.Wedge
	local picnic: { [number]: boolean } = {}
	for _, index in green.PicnicWedges do
		picnic[index] = true
	end
	local spokes = green.Paths.Spokes
	for index, spoke in spokes do
		local start = spoke[1]
		local model = Kit.static(kit:model(`Wedge{index}`, nil))
		for _, bench in wedge.Benches do
			local bearing = start + bench[1]
			m.Props.bench(m, model, Kit.facing(onRing(m, bench[2], bearing, ground), bearing + 180))
		end
		m.Props.lantern(m, model, onRing(m, wedge.Lantern[2], start + wedge.Lantern[1], ground))
		m.Props.bin(m, model, onRing(m, wedge.Bin[2], start + wedge.Bin[1], ground))
		if picnic[index] then
			local bearing = start + wedge.FlowerBed[1]
			m.Props.picnicTable(m, model, Kit.facing(onRing(m, green.PicnicRadiusStuds, bearing, ground), bearing + 90))
		end
		local side = if index % 2 == 0 then 1 else -1
		local lanterns = green.SpokeLanterns
		local across = Kit.direction(start + 90) * side * (spoke[2] / 2 + lanterns.SideStuds)
		m.Props.lantern(m, model, onRing(m, lanterns.RadiusStuds, start, ground) + across)
		model.Parent = folder
	end
end

local function loop(m: any, kit: any)
	local World, Kit = m.World, m.Kit
	local level = m.Layout.levels(World)
	local folder = Kit.folder("loop", "Props")
	local model = kit:model("Grates", nil)
	local center = World.LoopCenter
	local half = World.RingRoadWidth / 2
	for index, spot in World.SewerGrates do
		local dx, dz = spot[1] - center[1], spot[2] - center[2]
		local radius = math.sqrt(dx * dx + dz * dz)
		local onDeck = math.abs(radius - World.RingRoadRadius) < half
		local top = (if onDeck then level.DeckTop else level.WalkTop) + World.ParkProps.Grate.LiftStuds
		local bearing = math.deg(math.atan2(dx, -dz))
		local grate = m.Props.grate(m, model, Kit.facing(Vector3.new(spot[1], top, spot[2]), bearing), index)
		Kit.static(grate)
	end
	model.Parent = folder
end

local builders: { [string]: (m: any, kit: any) -> () } = {
	green = green,
	loop = loop,
}

local function steps(_ctx: Ctx): { Args }
	local list: { Args } = {}
	for zone in builders do
		table.insert(list, { Step = "props", Zone = zone })
	end
	table.sort(list, function(a, b)
		return a.Zone < b.Zone
	end)
	return list
end

local function run(ctx: Ctx, args: Args?)
	assert(args and args.Zone, "BuildProps: give a zone")
	local build = builders[args.Zone]
	assert(build, `BuildProps: no props for {args.Zone}`)
	local m = modules(ctx)
	local kit = m.Kit.new(`{BUILDER}:{args.Zone}`)
	local removed = kit:clear()
	build(m, kit)
	local report = kit:report()
	report.Step = "props"
	report.Zone = args.Zone
	report.Removed = removed
	return report
end

return { run = run, steps = steps }

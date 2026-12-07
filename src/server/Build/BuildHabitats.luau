--!strict
type Ctx = { load: (ModuleScript) -> any }
type Args = { Step: string, District: string }

local BUILDER = "BuildHabitats"
local UP = Vector3.yAxis

local function modules(ctx: Ctx)
	local Shared = game.ReplicatedStorage.Source.Shared
	local Build = game.ServerScriptService.Source.Build
	return {
		World = ctx.load(Shared.Config.World),
		Palette = ctx.load(Shared.Config.WorldPalette),
		Districts = ctx.load(Shared.Config.Districts),
		Kit = ctx.load(Build.Kit),
		Layout = ctx.load(Build.RoadLayout),
		Props = ctx.load(Build.Props),
	}
end

local function habitatOf(World: any, district: string): any
	for _, row in World.Habitats do
		if row.District == district then
			return row
		end
	end
	error(`BuildHabitats: no habitat for {district}`, 0)
end

-- A box on a circle: its length lies along the circle, its width across it.
local function arcBox(Kit: any, center: Vector3, radius: number, bearingDeg: number, length: number, width: number, bottom: number, height: number, props: { [string]: any }): Part
	local at = center + Kit.direction(bearingDeg) * radius
	props.Size = Vector3.new(length, height, width)
	props.CFrame = Kit.facing(Vector3.new(at.X, bottom + height / 2, at.Z), bearingDeg)
	return Kit.part(props)
end

local function chord(radius: number, degrees: number): number
	return 2 * radius * math.tan(math.rad(degrees) / 2)
end

local function nest(m: any, kit: any, district: string, index: number, at: Vector3, parent: Instance)
	local Kit, Palette = m.Kit, m.Palette
	local config = m.World.HabitatBuild.Nest
	local model: Model = kit:model(`Nest{index}`, nil)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local base = Kit.column(at, config.BaseStuds[2], config.BaseStuds[1], {
		Name = "Base",
		Color = Palette.Wood,
		CastShadow = false,
		Tag = "Nest",
		Parent = model,
	})
	base:SetAttribute("District", district)
	base:SetAttribute("Index", index)
	Kit.column(at + UP * config.BaseStuds[2], config.StrawStuds[2], config.StrawStuds[1], {
		Name = "Straw",
		Color = Palette.Sand,
		Decor = true,
		CastShadow = false,
		Parent = model,
	})
	local twig = config.TwigStuds
	local ring = config.BaseStuds[1] / 2
	for step = 1, config.Twigs do
		local bearing = step * 360 / config.Twigs
		local position = at + Kit.direction(bearing) * ring + UP * (twig[2] / 2 + 0.1)
		Kit.part({
			Name = "Twig",
			Size = Vector3.new(twig[1], twig[2], twig[3]),
			CFrame = Kit.facing(position, bearing) * CFrame.Angles(0, 0, math.rad(if step % 2 == 0 then 12 else -10)),
			Color = if step % 2 == 0 then Palette.PalmTrunk else Palette.Wood,
			Decor = true,
			CastShadow = false,
			Parent = model,
		})
	end
	local point = Instance.new("Attachment")
	point.Name = "EggPoint"
	point.Parent = base
	point.WorldCFrame = CFrame.new(at + UP * config.EggLiftStuds)
	model.PrimaryPart = base
	model.Parent = parent
end

local function blocker(m: any, kit: any, center: Vector3, radius: number, bottom: number, parent: Instance)
	local Kit = m.Kit
	local config = m.World.HabitatBuild.Blocker
	local model: Model = kit:model("VehicleBarrier", nil)
	for bearing = 0, 360 - config.SegmentDeg, config.SegmentDeg do
		local wall = arcBox(Kit, center, radius, bearing + config.SegmentDeg / 2, chord(radius + config.ThicknessStuds, config.SegmentDeg), config.ThicknessStuds, bottom, config.HeightStuds, {
			Name = "Blocker",
			Transparency = 1,
			CanCollide = false,
			CanQuery = false,
			CastShadow = false,
			Tag = "VehicleBlocker",
			Parent = model,
		})
		-- Collides for cars at runtime, which also walled the pond off from walking routes. One per part: on the model it did nothing.
		local passable = Instance.new("PathfindingModifier")
		passable.PassThrough = true
		passable.Parent = wall
	end
	model.Parent = parent
end

local function green(m: any, kit: any, habitat: any, folder: Instance)
	local World, Kit, Palette = m.World, m.Kit, m.Palette
	local build = World.HabitatBuild.green
	local level = m.Layout.levels(World)
	local lawn = habitat.Y + level.WalkTop - World.GroundY
	local cx, cz = habitat.Center[1], habitat.Center[2]
	local center = Vector3.new(cx, 0, cz)
	local function at(x: number, z: number, y: number): Vector3
		return Vector3.new(cx + x, y, cz + z)
	end

	local pond: Model = kit:model("LilyPond", nil)
	pond.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local p, shore = build.Pond, build.Shore
	local waterTop = lawn + p.WaterLiftStuds
	local shoreDisc = Kit.disc(cx, cz, shore.RadiusStuds, lawn + shore.LiftStuds, 0.4, { Name = "Shore", Color = Palette.Sand, CastShadow = false, Parent = pond })
	Kit.disc(cx, cz, p.RadiusStuds + 0.4, lawn + p.BedLiftStuds, 0.4, { Name = "Bed", Color = Palette.WaterShallow, Decor = true, CastShadow = false, Parent = pond })
	Kit.disc(cx, cz, p.RadiusStuds * p.DeepShare, lawn + p.BedLiftStuds + p.DeepLiftStuds, 0.4, { Name = "Deep", Color = Palette.WaterDeep, Decor = true, CastShadow = false, Parent = pond })
	Kit.disc(cx, cz, p.RadiusStuds + 0.4, waterTop, p.WaterLiftStuds - p.BedLiftStuds, {
		Name = "Water",
		Color = Palette.Water,
		Transparency = p.WaterTransparency,
		Reflectance = p.WaterReflectance,
		Decor = true,
		CastShadow = false,
		Parent = pond,
	})
	local rimRadius = p.RadiusStuds + p.RimWidthStuds / 2
	for bearing = 0, 360 - p.RimSegmentDeg, p.RimSegmentDeg do
		arcBox(Kit, center, rimRadius, bearing + p.RimSegmentDeg / 2, chord(rimRadius + p.RimWidthStuds / 2, p.RimSegmentDeg), p.RimWidthStuds, lawn - 0.3, p.RimLiftStuds + 0.3, {
			Name = "PondRim",
			Color = Palette.Stone,
			CastShadow = false,
			Parent = pond,
		})
	end
	-- Tagged NeonSign, so the night switch turns this strip along the water's edge into a glowing pool edge.
	local glow = build.PondGlow
	local glowRadius = p.RadiusStuds - glow.InsetStuds - glow.WidthStuds / 2
	for bearing = 0, 360 - p.RimSegmentDeg, p.RimSegmentDeg do
		arcBox(Kit, center, glowRadius, bearing + p.RimSegmentDeg / 2, chord(glowRadius + glow.WidthStuds / 2, p.RimSegmentDeg), glow.WidthStuds, waterTop - glow.DepthStuds - glow.ThicknessStuds, glow.ThicknessStuds, {
			Name = "PondGlow",
			Color = Palette.WaterShallow,
			Decor = true,
			CastShadow = false,
			Tag = "NeonSign",
			Parent = pond,
		})
	end

	local island = build.Island
	local ix, iz = island.At[1], island.At[2]
	Kit.disc(cx + ix, cz + iz, island.RadiusStuds, lawn + island.SandLiftStuds, island.SandLiftStuds, { Name = "IslandShore", Color = Palette.Sand, Parent = pond })
	Kit.disc(cx + ix, cz + iz, island.GrassRadiusStuds, lawn + island.GrassLiftStuds, island.GrassLiftStuds, { Name = "Island", Color = Palette.Foliage[1], Parent = pond })
	local islandTop = lawn + island.GrassLiftStuds
	m.Props.tree({ Kit = Kit, World = { Tree = build.NestTree.Tree, Canopy = World.Canopy }, Palette = Palette }, pond, at(build.NestTree.At[1], build.NestTree.At[2], islandTop), build.NestTree.Seed)

	-- Tagged Lamp, so the night switch washes the nest island and the guardian from below with the rest of the town.
	local up = build.Uplights
	for index = 1, up.Count do
		local spot = Kit.direction(index * 360 / up.Count) * (island.GrassRadiusStuds - up.InsetStuds)
		local foot = at(ix + spot.X, iz + spot.Z, islandTop)
		local lamp = Instance.new("Model")
		lamp.Name = "Uplight"
		Kit.column(foot, up.FixtureStuds[2], up.FixtureStuds[1], { Name = "Fixture", Color = Palette.MetalDark, Decor = true, CastShadow = false, Parent = lamp })
		local bulb = Kit.column(foot + UP * up.FixtureStuds[2], up.LensStuds[2], up.LensStuds[1], { Name = "Bulb", Color = Palette.LampOff, Decor = true, CastShadow = false, Parent = lamp })
		local light = Instance.new("SpotLight")
		light.Name = "Light"
		-- Kit.column lays a cylinder's length along its local X, so Right faces up.
		light.Face = Enum.NormalId.Right
		light.Angle = up.AngleDeg
		light.Enabled = false
		light.Shadows = false
		light.Parent = bulb
		lamp.PrimaryPart = bulb
		lamp:AddTag("Lamp")
		lamp.Parent = pond
	end

	local stones = build.Stones
	for _, line in stones.Lines do
		local from, to = Vector3.new(line[1][1], 0, line[1][2]), Vector3.new(line[2][1], 0, line[2][2])
		local count = math.max(1, math.round((to - from).Magnitude / stones.EveryStuds))
		for step = 0, count do
			local spot = from:Lerp(to, step / count)
			Kit.disc(cx + spot.X, cz + spot.Z, stones.SizeStuds / 2 * (if step % 2 == 0 then 1 else 0.85), lawn + stones.LiftStuds, stones.LiftStuds, {
				Name = "SteppingStone",
				Color = Palette.Stone,
				CastShadow = false,
				Parent = pond,
			})
		end
	end

	local pads = build.LilyPads
	local random = Random.new(pads.Seed)
	local placed = 0
	local tries = 0
	while placed < pads.Count and tries < pads.Count * 40 do
		tries += 1
		local radius = math.sqrt(random:NextNumber()) * (p.RadiusStuds - pads.SizeStuds[2])
		local bearing = random:NextNumber(0, 360)
		local spot = Kit.direction(bearing) * radius
		local size = random:NextNumber(pads.SizeStuds[1], pads.SizeStuds[2])
		local clear = (spot - Vector3.new(ix, 0, iz)).Magnitude > island.RadiusStuds + size / 2 + pads.ClearStuds
		for _, line in stones.Lines do
			local a, b = Vector3.new(line[1][1], 0, line[1][2]), Vector3.new(line[2][1], 0, line[2][2])
			local share = math.clamp((spot - a):Dot(b - a) / (b - a):Dot(b - a), 0, 1)
			if (a:Lerp(b, share) - spot).Magnitude < stones.SizeStuds / 2 + size / 2 + pads.ClearStuds then
				clear = false
			end
		end
		if not clear then
			continue
		end
		placed += 1
		Kit.disc(cx + spot.X, cz + spot.Z, size / 2, waterTop + pads.LiftStuds + pads.ThicknessStuds, pads.ThicknessStuds, {
			Name = "LilyPad",
			Color = if placed % 2 == 0 then Palette.LilyPad else Palette.Foliage[1],
			Decor = true,
			CastShadow = false,
			Parent = pond,
		})
		if placed % pads.BloomEvery == 0 then
			Kit.ball(at(spot.X, spot.Z, waterTop + pads.LiftStuds + pads.ThicknessStuds + pads.BloomStuds * 0.3), pads.BloomStuds, {
				Name = "LilyBloom",
				Color = Palette.Blossom[3 + placed % 2],
				Decor = true,
				CastShadow = false,
				Parent = pond,
			})
		end
	end

	local reeds = build.Reeds
	local reedRandom = Random.new(reeds.Seed)
	for cluster = 1, reeds.Clusters do
		local bearing = (cluster - 0.5) * 360 / reeds.Clusters + reedRandom:NextNumber(-8, 8)
		local middle = Kit.direction(bearing) * reeds.RadiusStuds
		for reed = 1, reeds.PerCluster do
			local offset = Vector3.new(reedRandom:NextNumber(-1, 1), 0, reedRandom:NextNumber(-1, 1)) * reeds.SpreadStuds
			local height = reedRandom:NextNumber(reeds.HeightStuds[1], reeds.HeightStuds[2])
			local foot = at(middle.X + offset.X, middle.Z + offset.Z, lawn)
			local lean = Vector3.new(reedRandom:NextNumber(-0.12, 0.12), 1, reedRandom:NextNumber(-0.12, 0.12)).Unit
			Kit.rod(foot, foot + lean * height, reeds.WidthStuds, {
				Name = "Reed",
				Color = Palette.Foliage[2 + reed % 2],
				Decor = true,
				CastShadow = false,
				Parent = pond,
			})
			if reed % 2 == 0 then
				local tip = foot + lean * height
				Kit.rod(tip - lean * reeds.HeadStuds[2], tip, reeds.HeadStuds[1], {
					Name = "ReedHead",
					Color = Palette.Wood,
					Decor = true,
					CastShadow = false,
					Parent = pond,
				})
			end
		end
	end
	pond.PrimaryPart = shoreDisc
	pond.Parent = folder

	for index, spot in build.Nests do
		local y = if index <= build.IslandNests then islandTop else lawn
		nest(m, kit, habitat.District, index, at(spot[1], spot[2], y), folder)
	end

	local rim = build.Rim
	local wall: Model = kit:model("Rim", nil)
	local radius = habitat.Radius
	local bed = rim.Bed
	local bedRadius = radius - bed.InsetStuds
	local flowerRandom = Random.new(bed.Seed)
	local shrubRandom = Random.new(rim.OuterShrubs.Seed)
	local gapHalf = math.deg(rim.GapStuds / 2 / radius)
	local gaps = table.clone(rim.GapBearingsDeg)
	table.sort(gaps)
	for index, bearing in gaps do
		local nextBearing = if index < #gaps then gaps[index + 1] else gaps[1] + 360
		local from, to = bearing + gapHalf, nextBearing - gapHalf
		local count = math.max(1, math.ceil((to - from) / rim.SegmentDeg))
		local each = (to - from) / count
		for step = 1, count do
			local middle = from + (step - 0.5) * each
			arcBox(Kit, center, radius, middle, chord(radius + rim.ThicknessStuds / 2, each), rim.ThicknessStuds, lawn - 0.3, rim.HeightStuds + 0.3, {
				Name = "RimWall",
				Color = if step % 2 == 0 then Palette.SandstoneDark else Palette.Sandstone,
				Parent = wall,
			})
			arcBox(Kit, center, radius, middle, chord(radius + rim.ThicknessStuds / 2 + rim.BaseStuds[2], each), rim.ThicknessStuds + rim.BaseStuds[2] * 2, lawn - 0.3, rim.BaseStuds[1] + 0.3, {
				Name = "RimBase",
				Color = Palette.PathEdge,
				Decor = true,
				CastShadow = false,
				Parent = wall,
			})
			arcBox(Kit, center, radius, middle, chord(radius + rim.ThicknessStuds / 2 + rim.CapStuds[2], each), rim.ThicknessStuds + rim.CapStuds[2] * 2, lawn + rim.HeightStuds, rim.CapStuds[1], {
				Name = "RimCap",
				Color = Palette.Sidewalk,
				Decor = true,
				CastShadow = false,
				Parent = wall,
			})
			arcBox(Kit, center, bedRadius, middle, chord(bedRadius + bed.WidthStuds / 2, each), bed.WidthStuds, lawn - 0.3, bed.LiftStuds + 0.3, {
				Name = "RimBed",
				Color = Palette.Foliage[2],
				Decor = true,
				CastShadow = false,
				Parent = wall,
			})
		end
		local flowers = math.max(1, math.floor((to - from) / bed.FlowerEveryDeg))
		for step = 1, flowers do
			local bearing = from + (step - 0.5) * (to - from) / flowers
			local size = flowerRandom:NextNumber(bed.FlowerStuds[1], bed.FlowerStuds[2])
			local across = flowerRandom:NextNumber(-0.5, 0.5) * (bed.WidthStuds - size)
			local spot = center + Kit.direction(bearing) * (bedRadius + across)
			Kit.ball(Vector3.new(spot.X, lawn + bed.LiftStuds + size * 0.25, spot.Z), size, {
				Name = "RimFlower",
				Color = Palette.Blossom[1 + step % 3],
				Decor = true,
				CastShadow = false,
				Parent = wall,
			})
		end
		local shrubs = rim.OuterShrubs
		local groups = math.max(1, math.floor((to - from) / shrubs.GroupEveryDeg))
		for group = 1, groups do
			local bearing = from + (group - 0.5) * (to - from) / groups
			local outward = Kit.direction(bearing)
			local along = Vector3.yAxis:Cross(outward)
			local tallest = 0
			local top = Vector3.zero
			for _, piece in shrubs.Group do
				local size = piece[2] * (1 + shrubRandom:NextNumber(-shrubs.JitterShare, shrubs.JitterShare))
				local spot = center + outward * (radius + rim.ThicknessStuds / 2 + shrubs.OffsetStuds * 0.5 + size * 0.35) + along * piece[1]
				local middle = Vector3.new(spot.X, lawn + size * (0.5 - shrubs.SinkShare), spot.Z)
				Kit.ball(middle, size, {
					Name = "RimShrub",
					Color = Palette.Foliage[1 + shrubRandom:NextInteger(0, #Palette.Foliage - 1)],
					Decor = true,
					CastShadow = false,
					Parent = wall,
				})
				if size > tallest then
					tallest = size
					top = middle + Vector3.yAxis * size * 0.42
				end
			end
			if group % shrubs.BlossomEvery == 0 then
				Kit.ball(top, shrubs.BlossomStuds, {
					Name = "RimShrubBloom",
					Color = Palette.Blossom[1 + (group // shrubs.BlossomEvery) % #Palette.Blossom],
					Decor = true,
					CastShadow = false,
					Parent = wall,
				})
			end
		end
		for _, edge in { from, to } do
			local pillar = rim.PillarStuds
			local spot = center + Kit.direction(edge) * radius
			Kit.part({
				Name = "RimPillar",
				Size = Vector3.new(pillar[1], pillar[2] + 0.3, pillar[1]),
				CFrame = Kit.facing(Vector3.new(spot.X, lawn - 0.3 + (pillar[2] + 0.3) / 2, spot.Z), edge),
				Color = Palette.SandstoneDark,
				Parent = wall,
			})
			Kit.ball(Vector3.new(spot.X, lawn + pillar[2] + rim.PillarCapStuds * 0.3, spot.Z), rim.PillarCapStuds, {
				Name = "RimPillarCap",
				Color = Palette.PathEdge,
				Decor = true,
				CastShadow = false,
				Parent = wall,
			})
		end
	end
	wall.Parent = folder

	blocker(m, kit, center, radius, lawn, folder)

	local size = World.HabitatBuild.PostSizeStuds
	for index, spot in build.GuardianPosts do
		local post = kit:own(Kit.part({
			Name = `GuardianPost{index}`,
			Size = Vector3.new(size, size, size),
			CFrame = CFrame.new(at(spot[1], spot[2], lawn + size / 2)),
			Transparency = 1,
			Decor = true,
			CastShadow = false,
			Tag = "GuardianPost",
			Parent = folder,
		}))
		post:SetAttribute("District", habitat.District)
		post:SetAttribute("Index", index)
	end
	return { Nests = #build.Nests, Posts = #build.GuardianPosts }
end

local function colorOf(palette: any, path: string): string
	local value = palette
	for piece in string.gmatch(path, "[^%.]+") do
		value = value[tonumber(piece) or piece]
	end
	assert(type(value) == "string", `BuildHabitats: no palette color {path}`)
	return value
end

local function posts(m: any, kit: any, habitat: any, list: { { number } }, lawn: number, folder: Instance)
	local size = m.World.HabitatBuild.PostSizeStuds
	for index, spot in list do
		local post = kit:own(m.Kit.part({
			Name = `GuardianPost{index}`,
			Size = Vector3.new(size, size, size),
			CFrame = CFrame.new(habitat.Center[1] + spot[1], lawn + size / 2, habitat.Center[2] + spot[2]),
			Transparency = 1,
			Decor = true,
			CastShadow = false,
			Tag = "GuardianPost",
			Parent = folder,
		}))
		post:SetAttribute("District", habitat.District)
		post:SetAttribute("Index", index)
	end
end

-- Skyline Garden: a lawn inside a planter edge on the tower roof, beds, a pergola, the water tank, pigeon lofts.
local function downtown(m: any, kit: any, habitat: any, folder: Instance)
	local World, Kit, Palette = m.World, m.Kit, m.Palette
	local build = World.HabitatBuild.downtown
	local level = m.Layout.levels(World)
	local lawn = habitat.Y + level.WalkTop - World.GroundY
	local cx, cz = habitat.Center[1], habitat.Center[2]
	local center = Vector3.new(cx, 0, cz)
	local function at(x: number, z: number, y: number): Vector3
		return Vector3.new(cx + x, y, cz + z)
	end
	local function color(path: string): string
		return colorOf(Palette, path)
	end

	local garden: Model = kit:model("Garden", nil)
	garden.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local path, grass = build.Path, build.Lawn
	local pathDisc = Kit.disc(cx, cz, path.RadiusStuds, lawn + path.LiftStuds, path.LiftStuds, { Name = "Path", Color = color(path.Color), CastShadow = false, Parent = garden })
	Kit.disc(cx, cz, grass.RadiusStuds, lawn + grass.LiftStuds, grass.LiftStuds, { Name = "Lawn", Color = color(grass.Color), Material = Enum.Material.Grass, CastShadow = false, Parent = garden })

	local edge = build.Edge
	local gapHalf = math.deg(edge.GapStuds / 2 / edge.RadiusStuds)
	local gaps = table.clone(edge.GapBearingsDeg)
	table.sort(gaps)
	local bushSeed = edge.Seed
	for index, bearing in gaps do
		local nextBearing = if index < #gaps then gaps[index + 1] else gaps[1] + 360
		local from, to = bearing + gapHalf, nextBearing - gapHalf
		local count = math.max(1, math.ceil((to - from) / edge.SegmentDeg))
		local each = (to - from) / count
		for step = 1, count do
			arcBox(Kit, center, edge.RadiusStuds, from + (step - 0.5) * each, chord(edge.RadiusStuds + edge.ThicknessStuds / 2, each), edge.ThicknessStuds, lawn, edge.HeightStuds, {
				Name = "Edge",
				Color = color(edge.Color),
				Parent = garden,
			})
		end
		local bushes = math.max(1, math.floor((to - from) / edge.BushEveryDeg))
		for step = 1, bushes do
			bushSeed += 1
			local spot = center + Kit.direction(from + (step - 0.5) * (to - from) / bushes) * edge.RadiusStuds
			m.Props.bush(m, garden, Vector3.new(spot.X, lawn + edge.HeightStuds - 0.6, spot.Z), bushSeed)
		end
	end

	local bed = build.Bed
	local random = Random.new(bed.Seed)
	for _, row in build.Beds do
		local x, z, w, d = row[1], row[2], row[3], row[4]
		Kit.part({ Name = "Bed", Size = Vector3.new(w, bed.HeightStuds, d), CFrame = CFrame.new(at(x, z, lawn + bed.HeightStuds / 2)), Color = color(bed.Color), Parent = garden })
		Kit.part({ Name = "Soil", Size = Vector3.new(w - 0.6, 0.2, d - 0.6), CFrame = CFrame.new(at(x, z, lawn + bed.HeightStuds + 0.1 - bed.SoilStuds)), Color = color(bed.Soil), Decor = true, CastShadow = false, Parent = garden })
		local long = math.max(w, d)
		local plants = math.max(1, math.floor(long / bed.PlantEveryStuds))
		for step = 1, plants do
			local along = -long / 2 + (step - 0.5) * long / plants
			local px, pz = if w >= d then x + along else x, if w >= d then z else z + along
			local size = random:NextNumber(bed.PlantStuds[1], bed.PlantStuds[2])
			local bloom = step % bed.BloomEvery == 0
			Kit.ball(at(px, pz, lawn + bed.HeightStuds + size * 0.25), size, {
				Name = if bloom then "Bloom" else "Plant",
				Color = if bloom then Palette.Blossom[1 + random:NextInteger(0, #Palette.Blossom - 2)] else Palette.Foliage[1 + random:NextInteger(0, #Palette.Foliage - 1)],
				Decor = true,
				CastShadow = false,
				Parent = garden,
			})
		end
	end

	local pergola = build.Pergola
	local px, pz = pergola.Center[1], pergola.Center[2]
	local hx, hz = pergola.SizeStuds[1] / 2, pergola.SizeStuds[2] / 2
	local beam = pergola.BeamStuds
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			Kit.column(at(px + sx * hx, pz + sz * hz, lawn), pergola.HeightStuds, pergola.PostStuds, { Name = "PergolaPost", Color = Palette.Wood, Parent = garden })
		end
		Kit.part({
			Name = "PergolaBeam",
			Size = Vector3.new(pergola.SizeStuds[1] + beam[2] * 2, beam[2], beam[1]),
			CFrame = CFrame.new(at(px, pz + sx * hz, lawn + pergola.HeightStuds + beam[2] / 2)),
			Color = Palette.Wood,
			Parent = garden,
		})
	end
	local slat = -hx
	while slat <= hx do
		Kit.part({
			Name = "PergolaSlat",
			Size = Vector3.new(pergola.SlatStuds, pergola.SlatStuds, pergola.SizeStuds[2] + beam[2] * 2),
			CFrame = CFrame.new(at(px + slat, pz, lawn + pergola.HeightStuds + beam[2] + pergola.SlatStuds / 2)),
			Color = Palette.Wood,
			Decor = true,
			CastShadow = false,
			Parent = garden,
		})
		slat += pergola.SlatEveryStuds
	end
	for index, vine in pergola.Vines do
		Kit.ball(at(px + vine[1], pz + vine[2], lawn + pergola.HeightStuds + beam[2]), pergola.VineStuds, {
			Name = "Vine",
			Color = if index % 2 == 0 then Palette.Blossom[3] else Palette.Foliage[2],
			Decor = true,
			Tag = World.Canopy.Tag,
			Parent = garden,
		})
	end

	local tank = build.Tank
	local tx, tz = tank.Center[1], tank.Center[2]
	local legRing = tank.DiameterStuds / 2 - tank.LegStuds
	for leg = 1, 4 do
		local spot = Kit.direction(45 + leg * 90) * legRing
		Kit.column(at(tx + spot.X, tz + spot.Z, lawn), tank.LegHeightStuds, tank.LegStuds, { Name = "TankLeg", Color = Palette.MetalDark, Parent = garden })
	end
	local tankBase = lawn + tank.LegHeightStuds
	Kit.column(at(tx, tz, tankBase), tank.HeightStuds, tank.DiameterStuds, { Name = "Tank", Color = Palette.Wood, Parent = garden })
	for _, y in tank.Bands do
		Kit.column(at(tx, tz, tankBase + y), tank.BandStuds, tank.DiameterStuds + 0.3, { Name = "TankBand", Color = Palette.MetalDark, Decor = true, CastShadow = false, Parent = garden })
	end
	local roofY = tankBase + tank.HeightStuds
	for _, ring in tank.Roof do
		Kit.column(at(tx, tz, roofY), ring[2], ring[1], { Name = "TankRoof", Color = Palette.MetalDark, Parent = garden })
		roofY += ring[2]
	end
	Kit.ball(at(tx, tz, roofY), tank.FinialStuds, { Name = "TankFinial", Color = Palette.Awning[1], Decor = true, CastShadow = false, Parent = garden })

	local loft = build.Loft
	for _, spot in build.Lofts do
		local foot = at(spot[1], spot[2], lawn)
		local bearing = math.deg(math.atan2(-spot[1], spot[2]))
		local frame = Kit.facing(foot, bearing)
		local body = loft.BodyStuds
		for _, sx in { -1, 1 } do
			for _, sz in { -1, 1 } do
				Kit.part({ Name = "LoftLeg", Size = Vector3.new(0.5, loft.LegStuds, 0.5), CFrame = frame * CFrame.new(sx * (body[1] / 2 - 0.5), loft.LegStuds / 2, sz * (body[3] / 2 - 0.5)), Color = Palette.MetalDark, Decor = true, CastShadow = false, Parent = garden })
			end
		end
		Kit.part({ Name = "Loft", Size = Vector3.new(body[1], body[2], body[3]), CFrame = frame * CFrame.new(0, loft.LegStuds + body[2] / 2, 0), Color = Palette.BuildingWhite, Parent = garden })
		local roof = loft.RoofStuds
		Kit.part({ Name = "LoftRoof", Size = Vector3.new(roof[1], roof[2], roof[3]), CFrame = frame * CFrame.new(0, loft.LegStuds + body[2] + roof[2] / 2, 0), Color = Palette.Awning[2], Parent = garden })
		local slot = loft.SlotStuds
		for index = 1, loft.Slots do
			local x = (index - (loft.Slots + 1) / 2) * body[1] / loft.Slots
			Kit.part({ Name = "LoftSlot", Size = Vector3.new(slot[1], slot[2], slot[3]), CFrame = frame * CFrame.new(x, loft.LegStuds + body[2] * 0.6, -body[3] / 2 - slot[3] / 2), Color = Palette.SignBoard, Decor = true, CastShadow = false, Parent = garden })
		end
		local perch = frame * CFrame.new(0, loft.LegStuds + body[2] * 0.35, -body[3] / 2 - 1)
		Kit.rod(perch.Position - frame.RightVector * body[1] / 2, perch.Position + frame.RightVector * body[1] / 2, loft.PerchStuds, { Name = "LoftPerch", Color = Palette.Wood, Decor = true, CastShadow = false, Parent = garden })
	end
	local planter = build.CornerPlanterStuds
	local seed = build.TreeSeed
	for _, spot in build.CornerTrees do
		seed += 1
		Kit.part({ Name = "CornerPlanter", Size = Vector3.new(planter[1], planter[2], planter[1]), CFrame = CFrame.new(at(spot[1], spot[2], lawn + planter[2] / 2)), Color = color(bed.Color), Parent = garden })
		m.Props.tree(m, garden, at(spot[1], spot[2], lawn + planter[2]), seed)
	end
	for _, spot in build.LawnTrees do
		seed += 1
		m.Props.tree(m, garden, at(spot[1], spot[2], lawn), seed)
	end
	garden.PrimaryPart = pathDisc
	garden.Parent = folder

	for index, spot in build.Nests do
		nest(m, kit, habitat.District, index, at(spot[1], spot[2], lawn + build.Lawn.LiftStuds), folder)
	end
	posts(m, kit, habitat, build.GuardianPosts, lawn, folder)
	return { Nests = #build.Nests, Posts = #build.GuardianPosts }
end

local builders: { [string]: (m: any, kit: any, habitat: any, folder: Instance) -> { [string]: number } } = {
	green = green,
	downtown = downtown,
}

local function district(m: any, id: string)
	local World, Kit = m.World, m.Kit
	local habitat = habitatOf(World, id)
	local build = builders[id]
	assert(build, `BuildHabitats: {id} has no builder yet`)
	local kit = Kit.new(`{BUILDER}:{id}`)
	local removed = kit:clear()
	local folder = Kit.folder(id, "Habitat")
	local level = m.Layout.levels(World)
	local size = World.HabitatBuild.RootSizeStuds
	local root = kit:own(Kit.part({
		Name = "Habitat",
		Size = Vector3.new(size, 1, size),
		CFrame = CFrame.new(habitat.Center[1], habitat.Y + level.WalkTop - World.GroundY + 0.5, habitat.Center[2]),
		Transparency = 1,
		Decor = true,
		CastShadow = false,
		Tag = "Habitat",
		Parent = folder,
	}))
	root:SetAttribute("District", id)
	local made = build(m, kit, habitat, folder)
	assert(made.Nests == habitat.Nests, `BuildHabitats: {id} needs {habitat.Nests} nests, built {made.Nests}`)
	assert(made.Posts == m.Districts.ById[id].GuardianCount, `BuildHabitats: {id} needs one post per guardian`)
	local report = kit:report()
	report.Step = "habitat"
	report.District = id
	report.Removed = removed
	return report
end

local function steps(_ctx: Ctx): { Args }
	local list: { Args } = {}
	for id in builders do
		table.insert(list, { Step = "habitat", District = id })
	end
	table.sort(list, function(a, b)
		return a.District < b.District
	end)
	return list
end

local function run(ctx: Ctx, args: Args?)
	assert(args and args.District, "BuildHabitats: give a district")
	return district(modules(ctx), args.District)
end

return { run = run, steps = steps }

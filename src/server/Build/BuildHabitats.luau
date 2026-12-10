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
		Lighting = ctx.load(Shared.Config.Lighting),
		Districts = ctx.load(Shared.Config.Districts),
		City = ctx.load(Shared.Config.City),
		Theme = ctx.load(Shared.Config.Theme),
		Kit = ctx.load(Build.Kit),
		Layout = ctx.load(Shared.RoadLayout),
		Props = ctx.load(Build.Props),
		Far = ctx.load(Build.FarHabitats),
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
	-- A district may dress its nests in its own colors (palette paths); wooden trays read as crates on the cloud.
	local look = (config.Looks or {})[district] or {}
	local function tone(path: string?, default: any): any
		if not path then
			return default
		end
		local value: any = Palette
		for key in string.gmatch(path, "[^%.]+") do
			value = value[tonumber(key) or key]
		end
		return value
	end
	local model: Model = kit:model(`Nest{index}`, nil)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local base = Kit.column(at, config.BaseStuds[2], config.BaseStuds[1], {
		Name = "Base",
		Color = tone(look.Base, Palette.Wood),
		CastShadow = false,
		Tag = "Nest",
		Parent = model,
	})
	base:SetAttribute("District", district)
	base:SetAttribute("Index", index)
	Kit.column(at + UP * config.BaseStuds[2], config.StrawStuds[2], config.StrawStuds[1], {
		Name = "Straw",
		Color = tone(look.Straw, Palette.Sand),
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
			Color = if step % 2 == 0 then tone(look.TwigA, Palette.PalmTrunk) else tone(look.TwigB, Palette.Wood),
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

-- Two posts over an opening of width gap at bearing on the ring of radius, a beam, and the habitat's name on a lit board above it.
local function nameArch(m: any, habitat: any, center: Vector3, radius: number, bearing: number, gap: number, floorY: number, arch: any, parent: Instance)
	local Kit = m.Kit
	local function color(path: string): string
		return colorOf(m.Palette, path)
	end
	local outward = Kit.direction(bearing)
	local tangent = UP:Cross(outward).Unit
	local mouth = center + outward * radius
	local halfSpan = gap / 2 + arch.PostStuds / 2
	for _, side in { -1, 1 } do
		local foot = mouth + tangent * side * halfSpan
		Kit.column(Vector3.new(foot.X, floorY, foot.Z), arch.HeightStuds, arch.PostStuds, { Name = "ArchPost", Color = color(arch.Post), Parent = parent })
	end
	local beamAt = Vector3.new(mouth.X, floorY + arch.HeightStuds + arch.BeamStuds[1] / 2, mouth.Z)
	Kit.part({ Name = "ArchBeam", Size = Vector3.new(halfSpan * 2 + arch.PostStuds * 2, arch.BeamStuds[1], arch.BeamStuds[2]), CFrame = CFrame.lookAt(beamAt, beamAt + outward), Color = color(arch.Beam), Parent = parent })
	local s = arch.SignStuds
	local signAt = beamAt + UP * (arch.BeamStuds[1] / 2 + s[2] / 2)
	local board = Kit.part({ Name = "ArchSign", Size = Vector3.new(s[1], s[2], s[3]), CFrame = CFrame.lookAt(signAt, signAt + outward), Color = color(arch.Board), Tag = "NeonSign", Parent = parent })
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		m.Props.signFace(m, board, face, habitat.Name, m.Palette.SignText)
	end
	local barAt = signAt + UP * (s[2] / 2 + arch.LightBarStuds / 2)
	Kit.part({ Name = "ArchLightBar", Size = Vector3.new(s[1], arch.LightBarStuds, s[3] * 0.6), CFrame = CFrame.lookAt(barAt, barAt + outward), Color = color(arch.LightBar), Tag = "NeonSign", Decor = true, CastShadow = false, Parent = parent })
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

	for _, bearing in edge.GapBearingsDeg do
		nameArch(m, habitat, center, edge.RadiusStuds, bearing, edge.GapStuds, lawn, build.Arches, garden)
	end

	local cat = build.CatBed
	local bx, bz = cat.At[1], cat.At[2]
	Kit.disc(cx + bx, cz + bz, cat.DiameterStuds / 2, lawn + cat.RimStuds, cat.RimStuds, { Name = "CatBed", Color = color(cat.Rim), Parent = garden })
	Kit.disc(cx + bx, cz + bz, cat.DiameterStuds / 2 - cat.RimStuds / 2, lawn + cat.RimStuds + 0.05, cat.CushionStuds, { Name = "CatCushion", Color = color(cat.Cushion), Decor = true, Parent = garden })
	local bowl = cat.BowlStuds
	Kit.disc(cx + cat.Bowl[1], cz + cat.Bowl[2], bowl[1] / 2, lawn + bowl[2], bowl[2], { Name = "CatBowl", Color = color(cat.BowlColor), Parent = garden })
	Kit.ball(at(cat.Bowl[1], cat.Bowl[2], lawn + bowl[2]), bowl[1] * 0.6, { Name = "CatFood", Color = color(cat.Fish), Decor = true, CastShadow = false, Parent = garden })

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
	local strings = build.PergolaLights
	local wireColor = color(strings.Wire)
	local hangY = lawn + pergola.HeightStuds - strings.BelowStuds
	for _, sz in { -1, 1 } do
		local a, b = at(px - hx, pz - sz * hz, hangY), at(px + hx, pz + sz * hz, hangY)
		local function hang(t: number): Vector3
			return a:Lerp(b, t) - UP * strings.SagStuds * (1 - math.abs(2 * t - 1))
		end
		Kit.rod(hang(0), hang(0.5), strings.WireStuds, { Name = "Wire", Color = wireColor, Decor = true, CastShadow = false, Parent = garden })
		Kit.rod(hang(0.5), hang(1), strings.WireStuds, { Name = "Wire", Color = wireColor, Decor = true, CastShadow = false, Parent = garden })
		local count = math.floor((b - a).Magnitude / strings.EveryStuds)
		for index = 1, count - 1 do
			Kit.ball(hang(index / count) - UP * (strings.BulbStuds * 0.6), strings.BulbStuds, {
				Name = "Bulb",
				Color = color(strings.Bulbs[index % #strings.Bulbs + 1]),
				Tag = "NeonSign",
				Decor = true,
				CastShadow = false,
				Parent = garden,
			})
		end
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
	for _, bearing in build.Lanterns.BearingsDeg do
		local spot = center + Kit.direction(bearing) * build.Lanterns.RadiusStuds
		m.Props.lantern(m, garden, Vector3.new(spot.X, lawn + path.LiftStuds, spot.Z))
	end
	garden.PrimaryPart = pathDisc
	garden.Parent = folder

	for index, spot in build.Nests do
		nest(m, kit, habitat.District, index, at(spot[1], spot[2], lawn + build.Lawn.LiftStuds), folder)
	end
	posts(m, kit, habitat, build.GuardianPosts, lawn, folder)
	return { Nests = #build.Nests, Posts = #build.GuardianPosts }
end

-- Box rocks read as tilted slabs at eye level (G7.4 round 2); an ellipsoid mesh keeps the size and reads as a boulder.
local function rounded(part: Part): Part
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
	return part
end

-- Tide Pools: a slate shelf lifted clear of the spit's uneven rock, terraces, shallow pools with rocky rims, shells, starfish, driftwood, a wrecked rowboat.
local function boardwalk(m: any, kit: any, habitat: any, folder: Instance)
	local World, Kit, Palette = m.World, m.Kit, m.Palette
	local build = World.HabitatBuild.boardwalk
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
	local shelf = build.Shelf
	local top = lawn + shelf.LiftStuds
	local function topAt(x: number, z: number): number
		local y = top
		for _, terrace in build.Terraces do
			if (x - terrace[1]) ^ 2 + (z - terrace[2]) ^ 2 <= terrace[3] ^ 2 then
				y = math.max(y, top + terrace[4])
			end
		end
		return y
	end
	local function inPool(x: number, z: number, margin: number): boolean
		for _, pool in build.Pools do
			if (x - pool[1]) ^ 2 + (z - pool[2]) ^ 2 <= (pool[3] + margin) ^ 2 then
				return true
			end
		end
		return false
	end
	local slate = (Enum.Material :: any)[shelf.Material]

	local model: Model = kit:model("TidePools", nil)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local base = Kit.disc(cx, cz, shelf.RadiusStuds, top, shelf.ThicknessStuds, { Name = "Shelf", Color = color(shelf.Color), Material = slate, Parent = model })
	local gate = build.Arch
	nameArch(m, habitat, center, gate.RadiusStuds, gate.BearingDeg, gate.GapStuds, top, gate, model)
	for _, terrace in build.Terraces do
		Kit.disc(cx + terrace[1], cz + terrace[2], terrace[3], top + terrace[4], terrace[4] + 0.2, { Name = "Terrace", Color = color(build.TerraceColor), Material = slate, Parent = model })
	end

	local skirt = build.Skirt
	local outerRadius = shelf.RadiusStuds + skirt.ReachStuds
	local skirtWidth = chord(outerRadius, skirt.SegmentDeg) + 0.4
	for bearing = 0, 360 - skirt.SegmentDeg, skirt.SegmentDeg do
		local outward = Kit.direction(bearing)
		local mid = center + outward * (shelf.RadiusStuds + skirt.ReachStuds / 2 - 0.2)
		local spot = Vector3.new(mid.X, top - skirt.DropStuds / 2, mid.Z)
		Kit.wedge({
			Name = "Skirt",
			Size = Vector3.new(skirtWidth, skirt.DropStuds, skirt.ReachStuds + 0.4),
			CFrame = CFrame.lookAt(spot, spot + outward),
			Color = color(skirt.Color),
			Material = (Enum.Material :: any)[skirt.Material],
			Parent = model,
		})
	end

	local rockMaterial = (Enum.Material :: any)[build.EdgeRocks.Material]
	for _, rocks in { build.EdgeRocks, build.Boulders } do
		local rockRandom = Random.new(rocks.Seed)
		for index = 1, rocks.Count do
			local bearing = (index - 0.5) * 360 / rocks.Count + rockRandom:NextNumber(-rocks.BearingJitterDeg, rocks.BearingJitterDeg)
			local size = rockRandom:NextNumber(rocks.SizeStuds[1], rocks.SizeStuds[2])
			local tone = rocks.Colors[rockRandom:NextInteger(1, #rocks.Colors)]
			local skip = false
			for _, gap in rocks.GapBearingsDeg do
				local off = math.abs((bearing - gap + 180) % 360 - 180)
				if off < rocks.GapDeg then
					skip = true
				end
			end
			if skip then
				continue
			end
			local spot = center + Kit.direction(bearing) * (rocks.RadiusStuds + rockRandom:NextNumber(rocks.RadialJitterStuds[1], rocks.RadialJitterStuds[2]))
			local height = size * rocks.SquashShare
			local tilt = rocks.TiltDeg
			rounded(Kit.part({
				Name = "EdgeRock",
				Size = Vector3.new(size, height, size * rockRandom:NextNumber(0.6, 1)),
				CFrame = CFrame.new(spot.X, top - height * rocks.SinkShare, spot.Z) * CFrame.Angles(math.rad(rockRandom:NextNumber(-tilt, tilt)), math.rad(rockRandom:NextNumber(0, 360)), math.rad(rockRandom:NextNumber(-tilt, tilt))),
				Color = color(tone),
				Material = rockMaterial,
				Parent = model,
			}))
		end
	end

	local p = build.Pool
	local poolRandom = Random.new(p.Seed)
	local weed = build.Seaweed
	local weedRandom = Random.new(weed.Seed)
	for _, pool in build.Pools do
		local px, pz, radius = pool[1], pool[2], pool[3]
		local floorY = topAt(px, pz)
		local poolCenter = Vector3.new(cx + px, 0, cz + pz)
		local segment = 30
		local rimRadius = radius + p.RimStuds / 2
		for bearing = 0, 360 - segment, segment do
			arcBox(Kit, poolCenter, rimRadius, bearing + segment / 2, chord(rimRadius + p.RimStuds / 2, segment), p.RimStuds, floorY - 0.2, p.RimLiftStuds + 0.2, {
				Name = "PoolRim",
				Color = color(p.Rim),
				Material = rockMaterial,
				Parent = model,
			})
		end
		Kit.disc(cx + px, cz + pz, radius + 0.2, floorY + p.BedLiftStuds, 0.2, { Name = "PoolBed", Color = color(p.Color), CastShadow = false, Parent = model })
		Kit.disc(cx + px, cz + pz, radius * p.DeepShare, floorY + p.BedLiftStuds + 0.01, 0.2, { Name = "PoolDeep", Color = color(p.Deep), Decor = true, CastShadow = false, Tag = "NeonSign", Parent = model })
		Kit.disc(cx + px, cz + pz, radius + 0.2, floorY + p.WaterLiftStuds, p.WaterLiftStuds, {
			Name = "PoolWater",
			Color = Palette.Water,
			Transparency = p.Transparency,
			Reflectance = 0.15,
			Decor = true,
			CastShadow = false,
			Parent = model,
		})
		for _ = 1, p.RimRocks do
			local bearing = poolRandom:NextNumber(0, 360)
			local size = poolRandom:NextNumber(p.RimRockStuds[1], p.RimRockStuds[2])
			local spot = poolCenter + Kit.direction(bearing) * (rimRadius + p.RimStuds * 0.3)
			local height = size * 0.6
			rounded(Kit.part({
				Name = "RimRock",
				Size = Vector3.new(size, height, size * poolRandom:NextNumber(0.6, 1)),
				CFrame = CFrame.new(spot.X, floorY + height * 0.2, spot.Z) * CFrame.Angles(math.rad(poolRandom:NextNumber(-18, 18)), math.rad(poolRandom:NextNumber(0, 360)), math.rad(poolRandom:NextNumber(-18, 18))),
				Color = color(p.RimRockColors[poolRandom:NextInteger(1, #p.RimRockColors)]),
				Material = rockMaterial,
				Parent = model,
			}))
		end
		local anemone = build.Anemones
		for _ = 1, anemone.PerPool do
			local spot = poolCenter + Kit.direction(poolRandom:NextNumber(0, 360)) * (radius * poolRandom:NextNumber(0.55, 0.85))
			local size = poolRandom:NextNumber(anemone.SizeStuds[1], anemone.SizeStuds[2])
			Kit.ball(Vector3.new(spot.X, floorY + p.BedLiftStuds + size * 0.2, spot.Z), size, {
				Name = "Anemone",
				Color = color(anemone.Colors[poolRandom:NextInteger(1, #anemone.Colors)]),
				Decor = true,
				CastShadow = false,
				Parent = model,
			})
		end
		for _ = 1, weed.PerPool do
			local bearing = weedRandom:NextNumber(0, 360)
			local spot = poolCenter + Kit.direction(bearing) * (radius - 0.6)
			local height = weedRandom:NextNumber(weed.HeightStuds[1], weed.HeightStuds[2])
			local lean = Vector3.new(weedRandom:NextNumber(-0.25, 0.25), 1, weedRandom:NextNumber(-0.25, 0.25)).Unit
			local foot = Vector3.new(spot.X, floorY, spot.Z)
			Kit.rod(foot, foot + lean * height, weed.WidthStuds, {
				Name = "Seaweed",
				Color = color(weed.Colors[weedRandom:NextInteger(1, #weed.Colors)]),
				Decor = true,
				CastShadow = false,
				Parent = model,
			})
		end
	end

	local lanterns = build.Lanterns
	if lanterns then
		for _, bearing in lanterns.BearingsDeg do
			local spot = Kit.direction(bearing) * lanterns.RadiusStuds
			if not inPool(spot.X, spot.Z, lanterns.PoolClearStuds) then
				m.Props.lantern(m, model, at(spot.X, spot.Z, topAt(spot.X, spot.Z)))
			end
		end
	end

	local shells = build.Shells
	local shellRandom = Random.new(shells.Seed)
	local placed, tries = 0, 0
	while placed < shells.Count and tries < shells.Count * 30 do
		tries += 1
		local radius = math.sqrt(shellRandom:NextNumber()) * (shelf.RadiusStuds - 6)
		local spot = Kit.direction(shellRandom:NextNumber(0, 360)) * radius
		if inPool(spot.X, spot.Z, 1) then
			continue
		end
		placed += 1
		local size = shellRandom:NextNumber(shells.SizeStuds[1], shells.SizeStuds[2])
		local part = Kit.part({
			Name = "Shell",
			Size = Vector3.new(size, size * 0.45, size * 0.8),
			CFrame = CFrame.new(at(spot.X, spot.Z, topAt(spot.X, spot.Z) + size * 0.12)) * CFrame.Angles(0, math.rad(shellRandom:NextNumber(0, 360)), 0),
			Color = color(shells.Colors[shellRandom:NextInteger(1, #shells.Colors)]),
			Decor = true,
			CastShadow = false,
			Parent = model,
		})
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = part
	end

	local star = build.Star
	for _, row in build.Starfish do
		local sx, sz, yaw = row[1], row[2], row[3]
		local y = topAt(sx, sz) + star.ArmStuds[2] / 2
		local arm = star.ArmStuds
		for k = 0, 4 do
			local bearing = yaw + k * 72
			local out = Kit.direction(bearing) * (arm[1] / 2)
			Kit.part({
				Name = "Starfish",
				Size = Vector3.new(arm[3], arm[2], arm[1]),
				CFrame = Kit.facing(at(sx + out.X, sz + out.Z, y), bearing),
				Color = color(star.Color),
				Decor = true,
				CastShadow = false,
				Parent = model,
			})
		end
	end

	for _, log in build.Driftwood do
		local a, b, size = log[1], log[2], log[3]
		local from = at(a[1], a[2], topAt(a[1], a[2]) + size * 0.4)
		local to = at(b[1], b[2], topAt(b[1], b[2]) + size * 0.4)
		Kit.rod(from, to, size, { Name = "Driftwood", Color = color(build.DriftColor), Parent = model })
		local middle = from:Lerp(to, 0.6)
		local across = UP:Cross(to - from).Unit
		Kit.rod(middle, middle + across * size * 2.2 + UP * size * 0.4, size * 0.45, { Name = "Driftwood", Color = color(build.DriftColor), Decor = true, CastShadow = false, Parent = model })
	end

	local boat = build.Rowboat
	local boatY = topAt(boat.At[1], boat.At[2])
	local frame = CFrame.new(at(boat.At[1], boat.At[2], boatY)) * CFrame.Angles(0, -math.rad(boat.YawDeg), 0) * CFrame.Angles(0, 0, math.rad(boat.RollDeg))
	local half, beam, depth, plank = boat.LengthStuds / 2, boat.BeamStuds, boat.DepthStuds, boat.PlankStuds
	local function boatPart(name: string, size: Vector3, offset: CFrame, tone: string, decor: boolean?)
		Kit.part({ Name = name, Size = size, CFrame = frame * offset, Color = color(tone), Decor = decor, Parent = model })
	end
	boatPart("Hull", Vector3.new(beam * 0.7, plank, boat.LengthStuds * 0.85), CFrame.new(0, plank / 2, 0), boat.Inside)
	boatPart("Hull", Vector3.new(plank, depth, boat.LengthStuds * 0.85), CFrame.new(-beam / 2 + 0.3, depth / 2, 0) * CFrame.Angles(0, 0, math.rad(-12)), boat.Hull)
	-- The broken side: shorter, with a gap where the planks gave way.
	boatPart("Hull", Vector3.new(plank, depth, boat.LengthStuds * 0.45), CFrame.new(beam / 2 - 0.3, depth / 2, half * 0.35) * CFrame.Angles(0, 0, math.rad(12)), boat.Hull)
	boatPart("Hull", Vector3.new(plank, depth * 0.5, boat.LengthStuds * 0.2), CFrame.new(beam / 2 - 0.3, depth * 0.25, -half * 0.6) * CFrame.Angles(0, 0, math.rad(12)), boat.Hull)
	boatPart("Stripe", Vector3.new(plank + 0.05, 0.3, boat.LengthStuds * 0.85), CFrame.new(-beam / 2 + 0.15, depth - 0.2, 0) * CFrame.Angles(0, 0, math.rad(-12)), boat.Stripe, true)
	boatPart("Transom", Vector3.new(beam * 0.9, depth, plank), CFrame.new(0, depth / 2, half * 0.85), boat.Hull)
	Kit.wedge({
		Name = "Bow",
		Size = Vector3.new(beam * 0.8, depth, half * 0.35),
		CFrame = frame * CFrame.new(0, depth / 2, -half * 0.85 - half * 0.175) * CFrame.Angles(0, math.pi, 0),
		Color = color(boat.Hull),
		Parent = model,
	})
	boatPart("Thwart", Vector3.new(beam * 0.8, plank, 1.1), CFrame.new(0, depth * 0.6, 0), boat.Inside)
	local oarFrom = at(boat.Oar[1][1], boat.Oar[1][2], topAt(boat.Oar[1][1], boat.Oar[1][2]) + 0.2)
	local oarTo = at(boat.Oar[2][1], boat.Oar[2][2], topAt(boat.Oar[2][1], boat.Oar[2][2]) + 0.2)
	Kit.rod(oarFrom, oarTo, 0.3, { Name = "Oar", Color = color(boat.Inside), Decor = true, Parent = model })
	Kit.part({ Name = "OarBlade", Size = Vector3.new(1, 0.15, 2.2), CFrame = CFrame.lookAt(oarTo, oarTo + (oarTo - oarFrom).Unit) * CFrame.new(0, 0, -1.1), Color = color(boat.Inside), Decor = true, CastShadow = false, Parent = model })

	model.PrimaryPart = base
	model.Parent = folder

	for index, spot in build.Nests do
		nest(m, kit, habitat.District, index, at(spot[1], spot[2], topAt(spot[1], spot[2])), folder)
	end
	posts(m, kit, habitat, build.GuardianPosts, top, folder)
	blocker(m, kit, center, habitat.Radius, top, folder)
	return { Nests = #build.Nests, Posts = #build.GuardianPosts }
end

-- Dock 9: a concrete yard ringed by a painted line, containers in rows and stacks, pallets, a net heap with buoys, a forklift, flood lamps.
local function harbor(m: any, kit: any, habitat: any, folder: Instance)
	local World, Kit, Palette = m.World, m.Kit, m.Palette
	local build = World.HabitatBuild.harbor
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
	local g = build.Ground
	local top = lawn + g.LiftStuds

	local model: Model = kit:model("ContainerYard", nil)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local base = Kit.disc(cx, cz, g.RadiusStuds, top, g.ThicknessStuds, { Name = "Yard", Color = color(g.Color), CastShadow = false, Parent = model })
	for bearing = 0, 360 - g.LineSegmentDeg, g.LineSegmentDeg do
		arcBox(Kit, center, g.LineRadiusStuds, bearing + g.LineSegmentDeg / 2, chord(g.LineRadiusStuds, g.LineSegmentDeg) * 0.6, g.LineStuds, top, 0.04, {
			Name = "YardLine",
			Color = color(g.Line),
			Decor = true,
			CastShadow = false,
			Parent = model,
		})
	end

	local alley = build.AlleyLines
	for _, z in alley.Z do
		local x = alley.X[1]
		while x < alley.X[2] do
			local length = math.min(alley.DashStuds[1], alley.X[2] - x)
			Kit.part({
				Name = "AlleyLine",
				Size = Vector3.new(length, 0.04, alley.WidthStuds),
				CFrame = CFrame.new(at(x + length / 2, z, top + 0.02)),
				Color = color(alley.Color),
				Decor = true,
				CastShadow = false,
				Parent = model,
			})
			x += alley.DashStuds[1] + alley.DashStuds[2]
		end
	end

	local c = World.ParkProps.Container
	local random = Random.new(build.ContainerSeed)
	local containers = 0

	-- The gate: two container stacks either side of the way in from the street, a beam across and the habitat's name on a lit board.
	local gate = build.Gate
	local outward = Kit.direction(gate.BearingDeg)
	local tangent = UP:Cross(outward).Unit
	local mouth = center + outward * gate.RadiusStuds
	local reach = gate.GapStuds / 2 + c.SizeStuds[1] / 2
	for _, side in { -1, 1 } do
		for tier = 0, gate.Tiers - 1 do
			local spot = mouth + tangent * side * reach
			local frame = CFrame.fromMatrix(Vector3.new(spot.X, top + tier * c.SizeStuds[2], spot.Z), tangent, UP)
			m.Props.container(m, model, frame, color(gate.Colors[(tier + (if side > 0 then 1 else 0)) % #gate.Colors + 1]))
		end
	end
	local beamY = top + gate.Tiers * c.SizeStuds[2]
	local span = gate.GapStuds + c.SizeStuds[1] * 2
	local beamAt = Vector3.new(mouth.X, beamY + gate.BeamStuds[1] / 2, mouth.Z)
	Kit.part({ Name = "GateBeam", Size = Vector3.new(span, gate.BeamStuds[1], gate.BeamStuds[2]), CFrame = CFrame.lookAt(beamAt, beamAt + outward), Color = color(gate.Beam), Parent = model })
	local sign = gate.SignStuds
	local signAt = Vector3.new(mouth.X, beamY + gate.BeamStuds[1] + sign[2] / 2, mouth.Z)
	local board = Kit.part({ Name = "GateSign", Size = Vector3.new(sign[1], sign[2], sign[3]), CFrame = CFrame.lookAt(signAt, signAt + outward), Color = color(gate.Board), Tag = "NeonSign", Parent = model })
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		m.Props.signFace(m, board, face, habitat.Name, Palette.SignText)
	end
	local barAt = signAt + UP * (sign[2] / 2 + gate.LightBarStuds / 2)
	Kit.part({ Name = "GateLightBar", Size = Vector3.new(sign[1], gate.LightBarStuds, sign[3] * 0.6), CFrame = CFrame.lookAt(barAt, barAt + outward), Color = color(gate.LightBar), Tag = "NeonSign", Decor = true, CastShadow = false, Parent = model })

	-- A painted oval alone did not mark the yard's edge (G7.4 round 3). Rails do not collide, so the posts never wall a player out.
	local fence = build.Fence
	local function inGap(bearing: number): boolean
		return math.abs((bearing - gate.BearingDeg + 180) % 360 - 180) < fence.GateGapDeg
	end
	for bearing = 0, 360 - fence.EveryDeg, fence.EveryDeg do
		if inGap(bearing) then
			continue
		end
		local foot = center + Kit.direction(bearing) * fence.RadiusStuds
		Kit.column(Vector3.new(foot.X, top, foot.Z), fence.HeightStuds, fence.PostStuds, { Name = "FencePost", Color = color(fence.Post), Parent = model })
		if not inGap(bearing + fence.EveryDeg) then
			for _, railY in fence.RailsStuds do
				arcBox(Kit, center, fence.RadiusStuds, bearing + fence.EveryDeg / 2, chord(fence.RadiusStuds, fence.EveryDeg), fence.RailStuds, top + railY, fence.RailStuds, {
					Name = "FenceRail",
					Color = color(fence.Rail),
					Decor = true,
					CastShadow = false,
					Parent = model,
				})
			end
		end
	end
	local mast = build.FloodMast
	for _, bearing in mast.BearingsDeg do
		local foot = center + Kit.direction(bearing) * mast.RadiusStuds
		m.Props.floodMast(m, model, Vector3.new(foot.X, top, foot.Z), center, mast)
	end
	for _, row in build.Containers do
		for tier = 0, row[4] - 1 do
			local frame = CFrame.new(at(row[1], row[2], top + tier * c.SizeStuds[2])) * CFrame.Angles(0, -math.rad(row[3]), 0)
			m.Props.container(m, model, frame, color(c.Colors[random:NextInteger(1, #c.Colors)]))
			containers += 1
		end
	end

	local pallet = build.Pallet
	local ps = pallet.SizeStuds
	for _, row in build.Pallets do
		local frame = CFrame.new(at(row[1], row[2], top)) * CFrame.Angles(0, -math.rad(row[3]), 0)
		for layer = 0, row[4] - 1 do
			Kit.part({ Name = "Pallet", Size = Vector3.new(ps[1], ps[2], ps[3]), CFrame = frame * CFrame.new(0, layer * (ps[2] + pallet.StepStuds) + ps[2] / 2, 0), Color = color(pallet.Color), Parent = model })
		end
		local crate = pallet.Crate
		Kit.part({
			Name = "Crate",
			Size = Vector3.new(crate[1], crate[2], crate[3]),
			CFrame = frame * CFrame.new(0, row[4] * (ps[2] + pallet.StepStuds) + crate[2] / 2, 0),
			Color = color(pallet.CrateColor),
			Material = Enum.Material.WoodPlanks,
			Parent = model,
		})
	end

	local net = build.Net
	for _, row in build.Nets do
		local heap = Kit.part({
			Name = "NetHeap",
			Size = Vector3.new(row[3], row[3] * net.HeightShare * 2, row[3] * 0.8),
			CFrame = CFrame.new(at(row[1], row[2], top)),
			Color = color(net.Color),
			Material = (Enum.Material :: any)[net.Material],
			Parent = model,
		})
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = heap
	end
	for _, row in build.Buoys do
		Kit.ball(at(row[1], row[2], top + build.BuoyStuds * 0.45), build.BuoyStuds, { Name = "Buoy", Color = color(row[3]), Parent = model })
	end

	local spot, f = build.Forklift, build.ForkliftSpec
	local frame = CFrame.new(at(spot[1], spot[2], top)) * CFrame.Angles(0, -math.rad(spot[3]), 0)
	local body = f.BodyStuds
	local paint, dark = color(f.Color), color(f.Dark)
	local function piece(name: string, s: Vector3, offset: Vector3, tone: string, decor: boolean?)
		Kit.part({ Name = name, Size = s, CFrame = frame * CFrame.new(offset), Color = tone, Decor = decor, Parent = model })
	end
	local bodyTop = f.LiftStuds + body[2]
	piece("Forklift", Vector3.new(body[1], body[2], body[3]), Vector3.new(0, f.LiftStuds + body[2] / 2, 0), paint)
	piece("Seat", Vector3.new(f.SeatStuds[1], f.SeatStuds[2], f.SeatStuds[3]), Vector3.new(0, bodyTop + f.SeatStuds[2] / 2, body[3] / 2 - f.SeatStuds[3] / 2), dark)
	local guardTop = bodyTop + f.GuardHeightStuds
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			local a = frame * Vector3.new(sx * (body[1] / 2 - f.BarStuds), bodyTop, sz * (body[3] / 2 - f.BarStuds))
			Kit.rod(a, a + UP * f.GuardHeightStuds, f.BarStuds, { Name = "Guard", Color = dark, Decor = true, Parent = model })
		end
	end
	piece("Guard", Vector3.new(body[1], f.BarStuds, body[3]), Vector3.new(0, guardTop, 0), dark, true)
	local mast = f.MastStuds
	piece("Mast", Vector3.new(mast[1], mast[2], mast[3]), Vector3.new(0, f.LiftStuds / 2 + mast[2] / 2, -body[3] / 2 - mast[3] / 2), dark)
	local fork = f.ForkStuds
	for _, sx in { -1, 1 } do
		piece("Fork", Vector3.new(fork[1], fork[2], fork[3]), Vector3.new(sx * mast[1] / 3, fork[2] / 2, -body[3] / 2 - mast[3] - fork[3] / 2), dark)
	end
	for _, sz in { -1, 1 } do
		local axle = frame * Vector3.new(0, f.WheelStuds / 2, sz * (body[3] / 2 - f.WheelStuds))
		local across = frame.RightVector * (body[1] / 2 + 0.2)
		Kit.rod(axle - across, axle + across, f.WheelStuds, { Name = "Wheel", Color = color(f.Tyre), Parent = model })
	end

	model.PrimaryPart = base
	model.Parent = folder

	for index, bearing in build.LampBearingsDeg do
		local foot = center + Kit.direction(bearing) * build.LampRadiusStuds
		m.Props.lamp(m, kit, `FloodLamp{index}`, Vector3.new(foot.X, top, foot.Z), bearing + 180, folder)
	end

	for index, nestAt in build.Nests do
		nest(m, kit, habitat.District, index, at(nestAt[1], nestAt[2], top), folder)
	end
	posts(m, kit, habitat, build.GuardianPosts, top, folder)
	blocker(m, kit, center, habitat.Radius, top, folder)
	return { Nests = #build.Nests, Posts = #build.GuardianPosts, Containers = containers }
end

local builders: { [string]: (m: any, kit: any, habitat: any, folder: Instance) -> { [string]: number } } = {
	green = green,
	downtown = downtown,
	boardwalk = boardwalk,
	harbor = harbor,
}

local function district(m: any, id: string)
	local World, Kit = m.World, m.Kit
	local habitat = habitatOf(World, id)
	local build = builders[id]
	if not build and m.Far.has(id) then
		build = function(_m: any, kit: any, row: any, folder: Instance)
			return m.Far.build(id, m, kit, { nest = nest, blocker = blocker, arcBox = arcBox, chord = chord, rounded = rounded }, row, folder)
		end
	end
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

local function steps(ctx: Ctx): { Args }
	local list: { Args } = {}
	for id in builders do
		table.insert(list, { Step = "habitat", District = id })
	end
	for _, id in ctx.load(game.ServerScriptService.Source.Build.FarHabitats).ids() do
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

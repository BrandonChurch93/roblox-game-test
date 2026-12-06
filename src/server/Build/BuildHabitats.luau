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
		arcBox(Kit, center, radius, bearing + config.SegmentDeg / 2, chord(radius + config.ThicknessStuds, config.SegmentDeg), config.ThicknessStuds, bottom, config.HeightStuds, {
			Name = "Blocker",
			Transparency = 1,
			CanCollide = false,
			CanQuery = false,
			CastShadow = false,
			Tag = "VehicleBlocker",
			Parent = model,
		})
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
	Kit.disc(cx, cz, p.RadiusStuds + 0.4, lawn + p.BedLiftStuds, 0.4, { Name = "Bed", Color = Palette.Sand, Decor = true, CastShadow = false, Parent = pond })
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

	local island = build.Island
	local ix, iz = island.At[1], island.At[2]
	Kit.disc(cx + ix, cz + iz, island.RadiusStuds, lawn + island.SandLiftStuds, island.SandLiftStuds, { Name = "IslandShore", Color = Palette.Sand, Parent = pond })
	Kit.disc(cx + ix, cz + iz, island.GrassRadiusStuds, lawn + island.GrassLiftStuds, island.GrassLiftStuds, { Name = "Island", Color = Palette.Foliage[1], Parent = pond })
	local islandTop = lawn + island.GrassLiftStuds
	m.Props.tree({ Kit = Kit, World = { Tree = build.NestTree.Tree }, Palette = Palette }, pond, at(build.NestTree.At[1], build.NestTree.At[2], islandTop), build.NestTree.Seed)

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
				Color = Palette.Stone,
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
		for _, edge in { from, to } do
			local pillar = rim.PillarStuds
			local spot = center + Kit.direction(edge) * radius
			Kit.part({
				Name = "RimPillar",
				Size = Vector3.new(pillar[1], pillar[2] + 0.3, pillar[1]),
				CFrame = Kit.facing(Vector3.new(spot.X, lawn - 0.3 + (pillar[2] + 0.3) / 2, spot.Z), edge),
				Color = Palette.Stone,
				Parent = wall,
			})
			Kit.ball(Vector3.new(spot.X, lawn + pillar[2] + rim.PillarCapStuds * 0.3, spot.Z), rim.PillarCapStuds, {
				Name = "RimPillarCap",
				Color = Palette.Sidewalk,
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

local builders: { [string]: (m: any, kit: any, habitat: any, folder: Instance) -> { [string]: number } } = {
	green = green,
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

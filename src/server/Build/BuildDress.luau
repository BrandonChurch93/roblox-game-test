--!strict
-- District dressing from World.Dress: pieces that read a district from far off and need the built ground, roads and lots to sit on.
type Ctx = { load: (ModuleScript) -> any }
type Args = { Step: string, Zone: string }

local BUILDER = "BuildDress"
local UP = Vector3.yAxis

local function modules(ctx: Ctx)
	local Shared = game.ReplicatedStorage.Source.Shared
	local Build = game.ServerScriptService.Source.Build
	return {
		World = ctx.load(Shared.Config.World),
		Palette = ctx.load(Shared.Config.WorldPalette),
		Kit = ctx.load(Build.Kit),
		Props = ctx.load(Build.Props),
		PathRoads = ctx.load(Shared.PathRoads),
		Plan = ctx.load(Shared.RoadPlan),
	}
end

local function find(list: { any }, id: string): any
	for _, row in list do
		if row.Id == id then
			return row
		end
	end
	error(`BuildDress: no {id}`, 0)
end

local function lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end

local function params(): RaycastParams
	local p = RaycastParams.new()
	p.FilterType = Enum.RaycastFilterType.Exclude
	local exclude: { Instance } = {}
	local world = workspace:FindFirstChild("World")
	for _, name in { "Runtime", "Proxies" } do
		local found = workspace:FindFirstChild(name) or (world and world:FindFirstChild(name))
		if found then
			table.insert(exclude, found)
		end
	end
	p.FilterDescendantsInstances = exclude
	return p
end

-- The terrain under (x, z): its point and normal, or nil where a part (a road, a lot) is on top.
local function terrainAt(m: any, p: RaycastParams, x: number, z: number): (Vector3?, Vector3?)
	local top = m.World.Dress.ProbeTopY
	local hit = workspace:Raycast(Vector3.new(x, top, z), Vector3.new(0, -top - 200, 0), p)
	if hit and hit.Instance == workspace.Terrain then
		return hit.Position, hit.Normal
	end
	return nil, nil
end

local function emitter(m: any, spec: any, parent: Instance): ParticleEmitter
	local made = Instance.new("ParticleEmitter")
	made.Name = "Steam"
	made.Texture = spec.Texture
	made.Rate = spec.Rate
	made.Lifetime = NumberRange.new(spec.LifetimeSeconds[1], spec.LifetimeSeconds[2])
	made.Speed = NumberRange.new(spec.SpeedStuds[1], spec.SpeedStuds[2])
	made.Size = NumberSequence.new(spec.SizeStuds[1], spec.SizeStuds[2])
	made.Transparency = NumberSequence.new(spec.Transparency[1], spec.Transparency[2])
	made.Color = ColorSequence.new(m.Kit.color(m.Props.colorOf(m.Palette, spec.Color)))
	made.EmissionDirection = Enum.NormalId.Top
	made.SpreadAngle = Vector2.new(10, 10)
	made.RotSpeed = NumberRange.new(-20, 20)
	made.Rotation = NumberRange.new(0, 360)
	made.LightInfluence = 1
	made.Parent = parent
	return made
end

local function light(m: any, colorPath: string, range: number, brightness: number, parent: Instance)
	local made = Instance.new("PointLight")
	made.Color = m.Kit.color(m.Props.colorOf(m.Palette, colorPath))
	made.Range = range
	made.Brightness = brightness
	made.Shadows = false
	made.Parent = parent
end

local function rim(m: any, p: RaycastParams, spec: any, cone: any, model: Model): number
	local Kit = m.Kit
	local cx, cz = cone.Circle[1], cone.Circle[2]
	local color = m.Props.colorOf(m.Palette, spec.Color)
	local points: { Vector3? } = {}
	local count = math.floor(360 / spec.EveryDeg)
	for step = 0, count - 1 do
		local d = Kit.direction(step * spec.EveryDeg) * spec.RadiusStuds
		points[step + 1] = (terrainAt(m, p, cx + d.X, cz + d.Z))
	end
	local made = 0
	for step = 1, count do
		local a, b = points[step], points[step % count + 1]
		if a and b and math.abs(a.Y - b.Y) < spec.RadiusStuds * math.rad(spec.EveryDeg) then
			Kit.beam(a + UP * (spec.ThickStuds / 2 - spec.SinkStuds), b + UP * (spec.ThickStuds / 2 - spec.SinkStuds), spec.WidthStuds, spec.ThickStuds, {
				Name = "RimGlow",
				Color = color,
				Material = Enum.Material.Neon,
				Decor = true,
				CastShadow = false,
				Parent = model,
			})
			made += 1
		end
	end
	return made
end

-- Each seam runs down the flank from the rim until it meets a road, a lot or a drop.
local function seams(m: any, p: RaycastParams, b: any, cone: any, model: Model): number
	local Kit, spec = m.Kit, b.Seam
	local cx, cz = cone.Circle[1], cone.Circle[2]
	local random = Random.new(spec.Seed)
	local hot = Kit.color(m.Props.colorOf(m.Palette, spec.Colors[1]))
	local cool = Kit.color(m.Props.colorOf(m.Palette, spec.Colors[2]))
	local made = 0
	for _, row in b.Seams do
		local bearing, length = row[1], row[2]
		local steps = math.max(1, math.floor(length / spec.StepStuds))
		local last: Vector3?, lastNormal: Vector3? = nil, nil
		for step = 0, steps do
			local t = step / steps
			bearing += random:NextNumber(-spec.MeanderDeg, spec.MeanderDeg)
			local d = Kit.direction(bearing) * (spec.StartRadiusStuds + length * t)
			local here, normal = terrainAt(m, p, cx + d.X, cz + d.Z)
			if not here then
				last, lastNormal = nil, nil
				continue
			end
			local band = lerp(spec.BandStuds[1], spec.BandStuds[2], t) / 2
			local low = Vector3.new(here.X - band, here.Y - spec.BandDepthStuds, here.Z - band)
			local high = Vector3.new(here.X + band, here.Y + spec.BandDepthStuds, here.Z + band)
			workspace.Terrain:ReplaceMaterial(Region3.new(low, high):ExpandToGrid(4), 4, Enum.Material[cone.Material], Enum.Material[spec.BandMaterial])
			if last and lastNormal and (last.Y - here.Y > spec.MaxStepDropStuds or here.Y > last.Y) then
				last, lastNormal = nil, nil
			end
			if last and lastNormal then
				local lift = (lastNormal + (normal :: Vector3)).Unit * (spec.ThickStuds / 2 - spec.SinkStuds)
				local part = Kit.beam(last + lift, here + lift, lerp(spec.WidthStuds[1], spec.WidthStuds[2], t), spec.ThickStuds, {
					Name = "LavaSeam",
					Material = Enum.Material.Neon,
					Decor = true,
					CastShadow = false,
					Parent = model,
				})
				part.Size += Vector3.new(0, 0, spec.WidthStuds[2])
				part.Color = hot:Lerp(cool, t)
				made += 1
			end
			last, lastNormal = here, normal
		end
	end
	return made
end

local function plume(m: any, spec: any, cone: any, model: Model): number
	local Kit = m.Kit
	local random = Random.new(spec.Seed)
	local base = Vector3.new(cone.Circle[1], spec.BaseY, cone.Circle[2])
	local lean = Kit.direction(spec.LeanBearingDeg)
	local across = Kit.direction(spec.LeanBearingDeg + 90)
	local made = 0
	local glow = spec.Glow
	for index = 1, glow.Count do
		local t = (index - 1) / math.max(1, glow.Count - 1)
		local spot = base + UP * (glow.SizeStuds[1] * 0.3 * (index - 1)) + across * ((index % 2) * 2 - 1) * glow.SizeStuds[1] * 0.18 * t
		local puff = Kit.ball(spot, lerp(glow.SizeStuds[2], glow.SizeStuds[1], t), {
			Name = "PlumeGlow",
			Color = m.Props.colorOf(m.Palette, glow.Color),
			Material = Enum.Material.Neon,
			Transparency = glow.Transparency,
			Decor = true,
			CastShadow = false,
			Parent = model,
		})
		light(m, glow.Color, glow.LightRange, glow.LightBrightness, puff)
		if index == glow.Count then
			emitter(m, spec.Drift, puff).Name = "Drift"
		end
		made += 1
	end
	local colors = spec.Colors
	-- Puffs ring each level's center at turning angles, wider toward the top, so the column billows instead of stacking like beads.
	for level = 1, spec.Levels do
		local t = (level - 1) / math.max(1, spec.Levels - 1)
		local size = lerp(spec.SizeStuds[1], spec.SizeStuds[2], t)
		local spread = lerp(spec.Jitter[1], spec.Jitter[2], t)
		local center = base + UP * lerp(glow.SizeStuds[2] * 0.6, spec.TopY - spec.BaseY, t) + lean * spec.LeanStuds * t ^ 1.6
		for each = 1, spec.PerLevel do
			local turn = Kit.direction(level * 47 + each * 360 / spec.PerLevel + random:NextNumber(-25, 25))
			local spot = center + turn * size * spread * random:NextNumber(0.6, 1) + UP * size * random:NextNumber(-0.15, 0.15)
			Kit.ball(spot, size * random:NextNumber(spec.PuffShare[1], spec.PuffShare[2]), {
				Name = "Plume",
				Color = m.Props.colorOf(m.Palette, colors[math.min(#colors, 1 + math.floor(t * #colors))]),
				Transparency = lerp(spec.Transparency[1], spec.Transparency[2], t),
				Decor = true,
				CastShadow = false,
				Parent = model,
			})
			made += 1
		end
	end
	return made
end

local function cracks(m: any, spec: any, path: any, cone: any, model: Model): number
	local Kit = m.Kit
	local random = Random.new(spec.Seed)
	local color = m.Props.colorOf(m.Palette, spec.Color)
	local center = Vector3.new(cone.Circle[1], 0, cone.Circle[2])
	local made = 0
	local wall = RaycastParams.new()
	wall.FilterType = Enum.RaycastFilterType.Include
	wall.FilterDescendantsInstances = { workspace.Terrain }
	local samples = path.Samples
	local want = path.Length * spec.StartShare
	for _, sample in samples do
		if sample.S < want then
			continue
		end
		want += spec.EveryStuds
		local road = Vector3.new(sample.X, sample.Y, sample.Z)
		local inward = (Vector3.new(center.X, sample.Y, center.Z) - road).Unit
		local tangent = inward:Cross(UP).Unit
		local height = sample.Y + spec.LiftStuds
		local along = 0
		local last: Vector3? = nil
		for piece = 0, spec.Pieces do
			local origin = road + tangent * along
			local hit = workspace:Raycast(Vector3.new(origin.X, height, origin.Z), inward * spec.ReachStuds, wall)
			if not hit then
				break
			end
			local spot = hit.Position - inward * (spec.DiameterStuds / 2 - spec.SinkStuds)
			if last then
				Kit.rod(last, spot, spec.DiameterStuds * (1 - 0.15 * piece), { Name = "WallCrack", Color = color, Material = Enum.Material.Neon, Decor = true, CastShadow = false, Parent = model })
				made += 1
			end
			last = spot
			height += random:NextNumber(spec.RiseStuds[1], spec.RiseStuds[2])
			along += random:NextNumber(-spec.SwayStuds, spec.SwayStuds)
		end
	end
	return made
end

local function steamVents(m: any, p: RaycastParams, spec: any, path: any, cone: any, model: Model): number
	local Kit = m.Kit
	local center = Vector3.new(cone.Circle[1], 0, cone.Circle[2])
	local made = 0
	for _, share in spec.At do
		local want = path.Length * share
		local sample = path.Samples[#path.Samples]
		for _, s in path.Samples do
			if s.S >= want then
				sample = s
				break
			end
		end
		local road = Vector3.new(sample.X, 0, sample.Z)
		local outward = (road - center).Unit
		local spot = road + outward * (path.Half + spec.OutsetStuds)
		local foot = terrainAt(m, p, spot.X, spot.Z)
		if not foot then
			continue
		end
		local base = Kit.column(foot - UP * spec.BaseStuds[2] * 0.4, spec.BaseStuds[2] * 1.4, spec.BaseStuds[1], {
			Name = "SteamVent",
			Color = m.Props.colorOf(m.Palette, spec.Color),
			Material = Enum.Material.Basalt,
			Parent = model,
		})
		local mouth = Kit.disc(foot.X, foot.Z, spec.MouthStuds / 2, foot.Y + spec.BaseStuds[2] + 0.05, 0.2, {
			Name = "SteamMouth",
			Color = m.Props.colorOf(m.Palette, spec.Mouth),
			Material = Enum.Material.Neon,
			Decor = true,
			CastShadow = false,
			Parent = base,
		})
		emitter(m, spec.Steam, mouth)
		made += 1
	end
	return made
end

local function ember(m: any, kit: any, b: any): { [string]: number }
	local World, Kit = m.World, m.Kit
	local cone = find(World.Land, b.Cone)
	local path = m.PathRoads.build(World, m.Plan)[b.Road]
	assert(path, `BuildDress: no path {b.Road}`)
	local p = params()
	local folder = Kit.folder("ember", "Dress")
	local model = kit:model("Volcano", nil)
	model.ModelStreamingMode = if b.Persistent then Enum.ModelStreamingMode.Persistent else Enum.ModelStreamingMode.Atomic
	local report = {
		Rim = rim(m, p, b.Rim, cone, model),
		Seams = seams(m, p, b, cone, model),
		Plume = plume(m, b.Plume, cone, model),
		Cracks = cracks(m, b.Cracks, path, cone, model),
		SteamVents = steamVents(m, p, b.SteamVents, path, cone, model),
	}
	model.Parent = folder
	return report
end

local builders: { [string]: (m: any, kit: any, b: any) -> { [string]: number } } = {
	ember = ember,
}

local function steps(ctx: Ctx): { Args }
	local World = ctx.load(game.ReplicatedStorage.Source.Shared.Config.World)
	local list: { Args } = {}
	for zone in builders do
		if World.Dress[zone] then
			table.insert(list, { Step = "dress", Zone = zone })
		end
	end
	table.sort(list, function(a, b)
		return a.Zone < b.Zone
	end)
	return list
end

local function run(ctx: Ctx, args: Args?)
	assert(args and args.Zone, "BuildDress: give a zone")
	local build = builders[args.Zone]
	assert(build, `BuildDress: no dressing for {args.Zone}`)
	local m = modules(ctx)
	local kit = m.Kit.new(`{BUILDER}:{args.Zone}`)
	local removed = kit:clear()
	local made = build(m, kit, m.World.Dress[args.Zone])
	local report = kit:report()
	report.Step = "dress"
	report.Zone = args.Zone
	report.Removed = removed
	report.Made = made
	return report
end

return { run = run, steps = steps }

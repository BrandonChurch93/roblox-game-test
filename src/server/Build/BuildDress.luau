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
		FarLots = ctx.load(Shared.Config.FarLots),
		Lighting = ctx.load(Shared.Config.Lighting),
		Far = ctx.load(Build.FarCustom),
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
	made.LightInfluence = spec.LightInfluence or 1
	made.LightEmission = spec.LightEmission or 0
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
		emitter(m, glow.Haze, puff).Name = "Haze"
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
			local lit = spec.Night and level <= spec.Night.Levels
			local puff = Kit.ball(spot, size * random:NextNumber(spec.PuffShare[1], spec.PuffShare[2]), {
				Name = "Plume",
				Color = m.Props.colorOf(m.Palette, colors[math.min(#colors, 1 + math.floor(t * #colors))]),
				Transparency = lerp(spec.Transparency[1], spec.Transparency[2], t),
				Tag = if lit then "NeonSign" else nil,
				Decor = true,
				CastShadow = false,
				Parent = model,
			})
			if lit then
				puff:SetAttribute("NightColor", Color3.fromHex(m.Props.colorOf(m.Palette, spec.Night.Color)))
				puff:SetAttribute("NightTransparency", lerp(spec.Night.Transparency[1], spec.Night.Transparency[2], (level - 1) / math.max(1, spec.Night.Levels - 1)))
			end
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
	wall.FilterType = Enum.RaycastFilterType.Exclude
	wall.FilterDescendantsInstances = { model }
	local takes: { [string]: boolean } = {}
	for _, name in spec.WallParts do
		takes[name] = true
	end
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
			if not hit or not (hit.Instance == workspace.Terrain or takes[hit.Instance.Name]) then
				break
			end
			local spot = hit.Position + hit.Normal * (spec.DiameterStuds / 2 - spec.SinkStuds)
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

-- Boulders round the island's waterline, with a lava pocket at every few: a flat disc meeting the sea at a hard edge read as unfinished,
-- and black at night. Spots where a part covers the edge (the bridge's landing) are skipped.
local function shore(m: any, p: RaycastParams, spec: any, kit: any, folder: Instance): number
	local Kit, World = m.Kit, m.World
	local land = find(World.Land, spec.Land)
	local cx, cz, radius = land.Circle[1], land.Circle[2], land.Circle[3]
	local random = Random.new(spec.Seed)
	local model = kit:model("Shore", nil)
	local count = math.floor(2 * math.pi * radius / spec.EveryStuds)
	local made = 0
	for step = 1, count do
		local bearing = 360 * (step + random:NextNumber(-0.3, 0.3)) / count
		local d = Kit.direction(bearing)
		local inner = d * (radius - spec.CheckInsetStuds)
		if not terrainAt(m, p, cx + inner.X, cz + inner.Z) then
			continue
		end
		local size = random:NextNumber(spec.SizeStuds[1], spec.SizeStuds[2])
		local height = size * random:NextNumber(spec.HeightShare[1], spec.HeightShare[2])
		local spot = d * (radius + random:NextNumber(spec.OutStuds[1], spec.OutStuds[2]))
		local at = Vector3.new(cx + spot.X, World.WaterY + height / 2 - spec.SinkStuds, cz + spot.Z)
		Kit.part({
			Name = "ShoreRock",
			Size = Vector3.new(size, height, size * random:NextNumber(0.7, 1)),
			CFrame = CFrame.new(at) * CFrame.Angles(random:NextNumber(-0.3, 0.3), random:NextNumber(0, 2 * math.pi), random:NextNumber(-0.3, 0.3)),
			Color = m.Props.colorOf(m.Palette, spec.Colors[random:NextInteger(1, #spec.Colors)]),
			Material = Enum.Material.Slate,
			Parent = model,
		})
		made += 1
		if step % spec.GlowEvery == 0 then
			local glowAt = at + d * (size * 0.45) + UP * (height / 2 - spec.SinkStuds)
			Kit.ball(glowAt, spec.GlowStuds, {
				Name = "ShoreEmber",
				Color = m.Props.colorOf(m.Palette, spec.Glow),
				Tag = "NeonSign",
				Decor = true,
				CastShadow = false,
				Parent = model,
			})
			made += 1
		end
	end
	model.Parent = folder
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
		Shore = if b.Shore then shore(m, p, b.Shore, kit, folder) else 0,
	}
	model.Parent = folder
	return report
end

type Pocket = { X: number, Z: number, R: number, Kind: string, Frame: CFrame, Index: number }

-- Open ground: the island's parts are laid on a grid as obstacles, a chamfer pass gives each cell its distance to the nearest one,
-- then the widest open spot takes a pocket again and again, so the emptiest ground fills first and nothing lands on a lot, road or door.
local function pockets(m: any, fill: any): { Pocket }
	local cx, cz, radius = fill.Center[1], fill.Center[2], fill.RadiusStuds
	local cell = fill.CellStuds
	local n = math.ceil(radius * 2 / cell)
	local x0, z0 = cx - radius, cz - radius
	local far = 1e6
	local dist: { number } = table.create(n * n, far)
	local function index(i: number, j: number): number
		return j * n + i + 1
	end
	local function block(ax: number, az: number, bx: number, bz: number)
		local i0, i1 = math.max(0, math.floor((ax - x0) / cell)), math.min(n - 1, math.floor((bx - x0) / cell))
		local j0, j1 = math.max(0, math.floor((az - z0) / cell)), math.min(n - 1, math.floor((bz - z0) / cell))
		for j = j0, j1 do
			for i = i0, i1 do
				dist[index(i, j)] = 0
			end
		end
	end
	for j = 0, n - 1 do
		for i = 0, n - 1 do
			local x, z = x0 + (i + 0.5) * cell - cx, z0 + (j + 0.5) * cell - cz
			local r = math.sqrt(x * x + z * z)
			local off = r > radius
			for _, band in fill.SkipRings or {} do
				off = off or math.abs(r - band[1]) < band[2]
			end
			if off then
				dist[index(i, j)] = 0
			end
		end
	end
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Exclude
	overlap.FilterDescendantsInstances = { workspace.Terrain }
	local groundNames: { [string]: boolean } = {}
	for _, name in fill.GroundParts or {} do
		groundNames[name] = true
	end
	local ignore: { [string]: boolean } = table.clone(groundNames)
	for _, name in fill.IgnoreParts or {} do
		ignore[name] = true
	end
	local box = CFrame.new(cx, fill.GroundY[1] + fill.ObstacleHeightStuds / 2, cz)
	for _, part in workspace:GetPartBoundsInBox(box, Vector3.new(radius * 2, fill.ObstacleHeightStuds, radius * 2), overlap) do
		if ignore[part.Name] then
			continue
		end
		local half = part.Size / 2
		local ex = math.abs(part.CFrame.RightVector.X) * half.X + math.abs(part.CFrame.UpVector.X) * half.Y + math.abs(part.CFrame.LookVector.X) * half.Z
		local ez = math.abs(part.CFrame.RightVector.Z) * half.X + math.abs(part.CFrame.UpVector.Z) * half.Y + math.abs(part.CFrame.LookVector.Z) * half.Z
		local p = part.Position
		block(p.X - ex, p.Z - ez, p.X + ex, p.Z + ez)
	end
	local CollectionService = game:GetService("CollectionService")
	local keep: { { number } } = {}
	for _, tag in fill.KeepOff.Tags do
		for _, item in CollectionService:GetTagged(tag) do
			if item:IsA("BasePart") then
				table.insert(keep, { item.Position.X, item.Position.Z, fill.KeepOff.Studs })
			end
		end
	end
	for _, circle in fill.KeepOff.Circles or {} do
		table.insert(keep, circle)
	end
	for _, circle in keep do
		block(circle[1] - circle[3], circle[2] - circle[3], circle[1] + circle[3], circle[2] + circle[3])
	end
	local diagonal = math.sqrt(2)
	for j = 0, n - 1 do
		for i = 0, n - 1 do
			local k = index(i, j)
			local d = dist[k]
			if i > 0 then d = math.min(d, dist[index(i - 1, j)] + 1) end
			if j > 0 then
				d = math.min(d, dist[index(i, j - 1)] + 1)
				if i > 0 then d = math.min(d, dist[index(i - 1, j - 1)] + diagonal) end
				if i < n - 1 then d = math.min(d, dist[index(i + 1, j - 1)] + diagonal) end
			end
			dist[k] = d
		end
	end
	for j = n - 1, 0, -1 do
		for i = n - 1, 0, -1 do
			local k = index(i, j)
			local d = dist[k]
			if i < n - 1 then d = math.min(d, dist[index(i + 1, j)] + 1) end
			if j < n - 1 then
				d = math.min(d, dist[index(i, j + 1)] + 1)
				if i < n - 1 then d = math.min(d, dist[index(i + 1, j + 1)] + diagonal) end
				if i > 0 then d = math.min(d, dist[index(i - 1, j + 1)] + diagonal) end
			end
			dist[k] = d
		end
	end
	local random = Random.new(fill.Seed)
	local ground = RaycastParams.new()
	if fill.GroundParts then
		ground.FilterType = Enum.RaycastFilterType.Exclude
		ground.FilterDescendantsInstances = {}
	else
		ground.FilterType = Enum.RaycastFilterType.Include
		ground.FilterDescendantsInstances = { workspace.Terrain }
	end
	local list: { Pocket } = {}
	local tries = 0
	while #list < fill.MaxPockets and tries < fill.MaxPockets * 6 do
		tries += 1
		if tries % 20 == 0 then
			task.wait()
		end
		local best = 0
		for k = 1, n * n do
			if dist[k] > best then
				best = dist[k]
			end
		end
		-- Any cell with full room is as good as the widest: taking the first in grid order filled each zone from its north edge until the cap ran out.
		local enough = math.min(best, (fill.MaxRadiusStuds + fill.GapStuds) / cell)
		local candidates: { number } = {}
		for k = 1, n * n do
			if dist[k] >= enough then
				table.insert(candidates, k)
			end
		end
		if best <= 0 or #candidates == 0 then
			break
		end
		local bestK = candidates[random:NextInteger(1, #candidates)]
		local room = math.min(dist[bestK] * cell - fill.GapStuds, fill.MaxRadiusStuds)
		if room < fill.MinRadiusStuds then
			break
		end
		local i, j = (bestK - 1) % n, (bestK - 1) // n
		local x, z = x0 + (i + 0.5) * cell, z0 + (j + 0.5) * cell
		local hit = workspace:Raycast(Vector3.new(x, fill.GroundY[2] + 50, z), Vector3.new(0, -100, 0), ground)
		local used = room
		local onGround = hit ~= nil and (if fill.GroundParts then groundNames[hit.Instance.Name] == true else table.find(fill.Materials, hit.Material.Name) ~= nil)
		if hit and onGround and hit.Position.Y >= fill.GroundY[1] and hit.Position.Y <= fill.GroundY[2] then
			-- A kind marked as a filler (fourth value true) takes only room no other kind fits, so it never crowds out the big pieces.
			local kinds, fillers = {}, {}
			for _, row in fill.Kinds do
				if room >= row[2] then
					table.insert(if row[4] then fillers else kinds, row)
				end
			end
			if #kinds == 0 then
				kinds = fillers
			end
			local pick = kinds[random:NextInteger(1, #kinds)]
			used = math.min(room, pick[3])
			local toward = Vector3.new(cx - x, 0, cz - z)
			local r = toward.Magnitude
			for _, band in fill.SkipRings or {} do
				if r < band[1] then
					toward = -toward
				end
			end
			if fill.SnapDeg then
				local bearing = math.deg(math.atan2(toward.X, -toward.Z))
				toward = m.Kit.direction(math.round(bearing / fill.SnapDeg) * fill.SnapDeg)
			end
			local at = Vector3.new(x, hit.Position.Y, z)
			table.insert(list, { X = x, Z = z, R = used, Kind = pick[1], Frame = CFrame.lookAt(at, at + toward.Unit), Index = #list + 1 })
		end
		local grow = (used + fill.GapStuds) / cell
		local span = math.ceil(grow + fill.MaxRadiusStuds / cell + 2)
		for jj = math.max(0, j - span), math.min(n - 1, j + span) do
			for ii = math.max(0, i - span), math.min(n - 1, i + span) do
				local k = index(ii, jj)
				local d = math.sqrt((ii - i) ^ 2 + (jj - j) ^ 2) - grow
				if d < dist[k] then
					dist[k] = math.max(0, d)
				end
			end
		end
	end
	return list
end

local function fakeLot(m: any, model: Instance): any
	return {
		m = m,
		model = model,
		color = function(path: string): string
			return m.Props.colorOf(m.Palette, path)
		end,
	}
end

local function neonPole(m: any, spec: any, parent: Instance, base: Vector3, index: number): Model
	local Kit = m.Kit
	local model = Kit.group("NeonPole", parent)
	Kit.column(base, spec.HeightStuds, spec.DiameterStuds, { Name = "Post", Color = m.Props.colorOf(m.Palette, spec.Color), Parent = model })
	local color = m.Props.colorOf(m.Palette, spec.Tops[(index - 1) % #spec.Tops + 1])
	Kit.column(base + UP * spec.HeightStuds * spec.TubeFrom, spec.HeightStuds * (1 - spec.TubeFrom), spec.DiameterStuds + 0.2, { Name = "Tube", Color = color, Material = Enum.Material.Neon, Decor = true, CastShadow = false, Parent = model })
	local bulb = Kit.ball(base + UP * (spec.HeightStuds + spec.TopStuds * 0.4), spec.TopStuds, { Name = "Bulb", Color = color, Material = Enum.Material.Neon, Decor = true, CastShadow = false, Parent = model })
	bulb:SetAttribute("NightColor", bulb.Color)
	local light = Instance.new("PointLight")
	light.Name = "Light"
	light.Enabled = false
	light.Shadows = false
	light.Color = bulb.Color
	light:SetAttribute("Range", spec.Light.Range)
	light:SetAttribute("Brightness", spec.Light.Brightness)
	light.Parent = bulb
	model.PrimaryPart = bulb
	model:AddTag("Lamp")
	return model
end

local function vending(m: any, spec: any, parent: Instance, frame: CFrame, index: number)
	local Kit = m.Kit
	local b, panel, slot = spec.Body, spec.Panel, spec.Slot
	local model = Kit.group("Vending", parent)
	Kit.part({ Name = "Body", Size = Vector3.new(b[1], b[2], b[3]), CFrame = frame * CFrame.new(0, b[2] / 2, 0), Color = m.Props.colorOf(m.Palette, spec.Color), Parent = model })
	local front = -b[3] / 2 - panel[3] / 2 + 0.05
	Kit.part({ Name = "Panel", Size = Vector3.new(panel[1], panel[2], panel[3]), CFrame = frame * CFrame.new(0, spec.PanelY + panel[2] / 2, front), Color = m.Props.colorOf(m.Palette, spec.Fronts[(index - 1) % #spec.Fronts + 1]), Material = Enum.Material.Neon, Decor = true, CastShadow = false, Parent = model })
	Kit.part({ Name = "Slot", Size = Vector3.new(slot[1], slot[2], slot[3]), CFrame = frame * CFrame.new(0, spec.SlotY, front), Color = m.Props.colorOf(m.Palette, spec.SlotColor), Decor = true, CastShadow = false, Parent = model })
	Kit.part({ Name = "Cap", Size = Vector3.new(b[1] + 0.3, 0.5, b[3] + 0.3), CFrame = frame * CFrame.new(0, b[2] + 0.25, 0), Color = m.Props.colorOf(m.Palette, spec.Fronts[index % #spec.Fronts + 1]), Material = Enum.Material.Neon, Decor = true, CastShadow = false, Parent = model })
end

local function planter(m: any, spec: any, parent: Instance, frame: CFrame, seed: number)
	local s = spec.Size
	m.Kit.part({ Name = "Planter", Size = Vector3.new(s[1], s[2], s[3]), CFrame = frame * CFrame.new(0, s[2] / 2, 0), Color = m.Props.colorOf(m.Palette, spec.Color), Parent = parent })
	for k = -1, 1, 2 do
		m.Props.bush(m, parent, (frame * CFrame.new(k * s[1] / 4, s[2] - 0.4, 0)).Position, seed + k)
	end
end

local function neonPocket(m: any, b: any, model: Instance, pocket: Pocket)
	local Kit = m.Kit
	local f = pocket.Frame
	local group = Kit.group(`Pocket{pocket.Index}`, model)
	local r = pocket.R
	local function color(path: string): string
		return m.Props.colorOf(m.Palette, path)
	end
	if pocket.Kind == "court" then
		local c = b.Court
		Kit.disc(f.Position.X, f.Position.Z, r - c.InsetStuds, f.Position.Y + c.FloorStuds, c.FloorStuds + 0.4, { Name = "Floor", Color = color(c.Floor), Decor = true, CastShadow = false, Parent = group })
		local ringR = r - c.InsetStuds
		for k = 1, c.RingSegments do
			local a = f.Position + Kit.direction(k * 360 / c.RingSegments) * ringR
			local bb = f.Position + Kit.direction((k + 1) * 360 / c.RingSegments) * ringR
			Kit.beam(a + UP * c.FloorStuds, bb + UP * c.FloorStuds, c.RingStuds, 0.3, { Name = "FloorRing", Color = color(c.Rings[pocket.Index % #c.Rings + 1]), Material = Enum.Material.Neon, Decor = true, CastShadow = false, Parent = group })
		end
		local k = c.Kiosk
		local body, canopy, sign = k.Body, k.Canopy, k.Sign
		Kit.part({ Name = "Kiosk", Size = Vector3.new(body[1], body[2], body[3]), CFrame = f * CFrame.new(0, body[2] / 2, 0), Color = color(k.Color), Parent = group })
		Kit.part({ Name = "Counter", Size = Vector3.new(body[1] + 0.4, 0.6, 1.2), CFrame = f * CFrame.new(0, k.CounterY, -body[3] / 2 - 0.5), Color = color(k.Counter), Material = Enum.Material.Neon, Decor = true, CastShadow = false, Parent = group })
		local lit = color(k.SignColors[(pocket.Index + 1) % #k.SignColors + 1])
		Kit.part({ Name = "KioskBand", Size = Vector3.new(body[1] + k.BandProudStuds, k.BandStuds, body[3] + k.BandProudStuds), CFrame = f * CFrame.new(0, k.BandY, 0), Color = lit, Material = Enum.Material.Neon, Decor = true, CastShadow = false, Parent = group })
		local win = k.Window
		Kit.part({ Name = "KioskWindow", Size = Vector3.new(win[1], win[2], 0.2), CFrame = f * CFrame.new(0, k.CounterY + 0.3 + win[2] / 2, -body[3] / 2 - 0.1), Color = color(k.WindowColor), Material = Enum.Material.Neon, Decor = true, CastShadow = false, Parent = group })
		local each = canopy[1] / k.Stripes
		for s = 1, k.Stripes do
			Kit.part({ Name = "Canopy", Size = Vector3.new(each, canopy[2], canopy[3]), CFrame = f * CFrame.new(-canopy[1] / 2 + (s - 0.5) * each, body[2] + canopy[2] / 2, -0.8), Color = color(k.CanopyColors[(s + pocket.Index) % #k.CanopyColors + 1]), Parent = group })
		end
		Kit.part({ Name = "KioskSign", Size = Vector3.new(sign[1], sign[2], sign[3]), CFrame = f * CFrame.new(0, body[2] + canopy[2] + sign[2] / 2 + 0.2, 0), Color = color(k.SignColors[pocket.Index % #k.SignColors + 1]), Material = Enum.Material.Neon, Decor = true, CastShadow = false, Parent = group })
		local poleR = ringR * c.PoleShare
		local poles: { Vector3 } = {}
		for q = 1, 4 do
			local spot = (f * CFrame.new(Kit.direction(q * 90 + 45) * poleR)).Position
			neonPole(m, b.Pole, group, spot, pocket.Index + q)
			table.insert(poles, spot + UP * (b.Pole.HeightStuds - b.Festoon.DropStuds))
		end
		for q = 1, 4 do
			if q ~= 1 then
				m.Props.festoon(m, group, poles[q], poles[q % 4 + 1], b.Festoon)
			end
		end
		for _, side in { -1, 1 } do
			m.Props.bench(m, group, f * CFrame.new(side * poleR * 0.62, 0, -poleR * 0.62) * CFrame.Angles(0, math.rad(180 + side * 40), 0))
		end
		planter(m, b.Planter, group, f * CFrame.new(0, 0, poleR * 0.9), pocket.Index * 7)
	elseif pocket.Kind == "arcade" then
		local nook = b.Nook
		local wall = nook.Wall
		Kit.part({ Name = "NookWall", Size = Vector3.new(wall[1], wall[2], wall[3]), CFrame = f * CFrame.new(0, wall[2] / 2, nook.BackStuds), Color = color(nook.WallColors[pocket.Index % #nook.WallColors + 1]), Parent = group })
		Kit.part({ Name = "NookStrip", Size = Vector3.new(wall[1] + 0.4, nook.StripStuds, wall[3] + 0.4), CFrame = f * CFrame.new(0, wall[2] - nook.StripStuds / 2, nook.BackStuds), Color = color(nook.Strips[pocket.Index % #nook.Strips + 1]), Material = Enum.Material.Neon, Decor = true, CastShadow = false, Parent = group })
		local poster = nook.Poster
		local back = nook.BackStuds + wall[3] / 2 + poster.ProudStuds / 2
		Kit.part({ Name = "PosterFrame", Size = Vector3.new(poster.Size[1] + 1, poster.Size[2] + 1, poster.ProudStuds), CFrame = f * CFrame.new(0, poster.Y, back), Color = color(poster.Frame), Decor = true, CastShadow = false, Parent = group })
		local each = poster.Size[2] / #poster.Bars
		for q = 1, #poster.Bars do
			Kit.part({ Name = "Poster", Size = Vector3.new(poster.Size[1], each, 0.2), CFrame = f * CFrame.new(0, poster.Y - poster.Size[2] / 2 + (q - 0.5) * each, back + poster.ProudStuds / 2 + 0.1), Color = color(poster.Bars[(q + pocket.Index) % #poster.Bars + 1]), Material = Enum.Material.Neon, Decor = true, CastShadow = false, Parent = group })
		end
		Kit.part({ Name = "NookRoof", Size = Vector3.new(wall[1] + 1, 0.6, nook.RoofDepthStuds), CFrame = f * CFrame.new(0, wall[2] + 0.3, nook.BackStuds - nook.RoofDepthStuds / 2 + wall[3] / 2), Color = color(nook.Roof), Parent = group })
		local lot = fakeLot(m, group)
		for q = 1, nook.Cabinets do
			local x = (q - (nook.Cabinets + 1) / 2) * nook.SpacingStuds
			m.Far.pieces.cabinet(lot, f * CFrame.new(x, 0, nook.BackStuds - wall[3] / 2 - nook.CabinetDepthStuds / 2), pocket.Index + q)
		end
		neonPole(m, b.Pole, group, (f * CFrame.new(wall[1] / 2 + 2.5, 0, nook.BackStuds - 1)).Position, pocket.Index)
		m.Props.bin(m, group, (f * CFrame.new(-wall[1] / 2 - 2, 0, nook.BackStuds - 2)).Position)
	elseif pocket.Kind == "post" then
		neonPole(m, b.Pole, group, f.Position, pocket.Index)
		planter(m, b.Planter, group, f * CFrame.new(0, 0, b.Planter.Size[3] / 2 + 1.2), pocket.Index * 3)
		m.Props.bin(m, group, (f * CFrame.new(-1.8, 0, -1.2)).Position)
	else
		-- Back to back in pairs, so a front shows from either side: a plain back read as a dark block (round 2 eye3).
		local v = b.Vending
		local pairsCount = math.ceil(v.Count / 2)
		local back = v.Body[3] / 2 + v.GapStuds / 2
		for q = 1, v.Count do
			local column = math.ceil(q / 2)
			local x = (column - (pairsCount + 1) / 2) * (v.Body[1] + v.GapStuds)
			local turned = q % 2 == 0
			vending(m, v, group, f * CFrame.new(x, 0, if turned then back else -back) * CFrame.Angles(0, if turned then math.pi else 0, 0), pocket.Index + q)
		end
		planter(m, b.Planter, group, f * CFrame.new(pairsCount * (v.Body[1] + v.GapStuds) / 2 + b.Planter.Size[1] / 2 + 1, 0, 0) * CFrame.Angles(0, math.rad(90), 0), pocket.Index * 5)
	end
end

local function neon(m: any, kit: any, b: any): { [string]: number }
	local folder = m.Kit.folder("neon", "Dress")
	local model = m.Kit.static(kit:model("Plazas", nil))
	local list = pockets(m, b.Fill)
	local kinds: { [string]: number } = { Pockets = #list }
	for _, pocket in list do
		neonPocket(m, b, model, pocket)
		kinds[pocket.Kind] = (kinds[pocket.Kind] or 0) + 1
	end
	model.Parent = folder
	return kinds
end

-- A gold lantern: a Lamp the night switch lights in its own warm color (WorldFx keeps NightColor).
local function goldLantern(m: any, spec: any, parent: Instance, base: Vector3)
	local Kit = m.Kit
	local model = Kit.group("GoldLantern", parent)
	local gold = m.Props.colorOf(m.Palette, spec.Post)
	Kit.column(base, spec.HeightStuds, spec.PostStuds, { Name = "Post", Color = gold, Material = Enum.Material.Metal, Parent = model })
	local head = base + UP * (spec.HeightStuds + spec.GlowStuds / 2)
	for _, sign in { -1, 1 } do
		Kit.column(head + UP * sign * (spec.GlowStuds / 2), 0.3, spec.GlowStuds + 0.6, { Name = "Cap", Color = gold, Material = Enum.Material.Metal, Decor = true, CastShadow = false, Parent = model })
	end
	local bulb = Kit.ball(head, spec.GlowStuds, { Name = "Bulb", Color = m.Props.colorOf(m.Palette, spec.Glow), Material = Enum.Material.Neon, Decor = true, CastShadow = false, Parent = model })
	bulb:SetAttribute("NightColor", bulb.Color)
	local light = Instance.new("PointLight")
	light.Name = "Light"
	light.Enabled = false
	light.Shadows = false
	light.Color = bulb.Color
	light:SetAttribute("Range", spec.Light.Range)
	light:SetAttribute("Brightness", spec.Light.Brightness)
	light.Parent = bulb
	model.PrimaryPart = bulb
	model:AddTag("Lamp")
end

local function puffs(m: any, spec: any, parent: Instance, frame: CFrame, reach: number, random: Random)
	local tones = spec.Colors
	for k = 1, random:NextInteger(spec.Count[1], spec.Count[2]) do
		local size = random:NextNumber(spec.SizeStuds[1], spec.SizeStuds[2])
		-- A puff keeps clear of the pocket's middle, where a lantern or tree stands: a pole rising out of a mound read as a clip.
		local near = math.max(reach * 0.4, size / 2 + spec.ClearStuds)
		local spot = frame * CFrame.new(m.Kit.direction(random:NextNumber(0, 360)) * random:NextNumber(near, math.max(near, reach)))
		m.Kit.ball(spot.Position + UP * size * (0.5 - spec.SinkShare), size, { Name = "Puff", Color = m.Props.colorOf(m.Palette, tones[(k - 1) % #tones + 1]), CastShadow = false, Parent = parent })
	end
end

local function starTree(m: any, tree: any, parent: Instance, foot: Vector3, height: number, index: number)
	local Kit = m.Kit
	local function color(path: string): string
		return m.Props.colorOf(m.Palette, path)
	end
	local lean = Kit.direction(index * 71) * tree.Bend
	local mid = foot + UP * height * 0.55 + lean * 0.4
	local top = foot + UP * height + lean
	Kit.rod(foot - UP * 0.5, mid, tree.TrunkStuds * 1.2, { Name = "StarTrunk", Color = color(tree.Bark), Parent = parent })
	Kit.rod(mid, top, tree.TrunkStuds, { Name = "StarTrunk", Color = color(tree.Bark), Parent = parent })
	for k, size in tree.CrownStuds do
		local offset = Kit.direction(index * 50 + k * 120) * (if k == 1 then 0 else size * 0.45)
		Kit.ball(top + offset + UP * (k - 1) * 1.6, size, { Name = "StarCrown", Color = color(tree.Crown[(k + index) % #tree.Crown + 1]), CanCollide = false, Tag = m.World.Canopy.Tag, Parent = parent })
	end
	for star = 1, tree.Stars do
		local spot = top + Kit.direction(star * 360 / tree.Stars + index * 13) * tree.CrownStuds[1] * 0.48 + UP * ((star % 3) - 1) * 1.4
		Kit.ball(spot, tree.StarStuds, { Name = "Star", Color = color(tree.Star), Material = Enum.Material.Neon, Decor = true, CastShadow = false, Parent = parent })
	end
	Kit.ball(top + UP * (tree.CrownStuds[1] * 0.5 + 1.8), tree.TopStuds, { Name = "TopStar", Color = color(tree.Star), Material = Enum.Material.Neon, Decor = true, CastShadow = false, Parent = parent })
end

local function cloud(m: any, kit: any, b: any): { [string]: number }
	local Kit = m.Kit
	local folder = Kit.folder("cloud", "Dress")
	local model = Kit.static(kit:model("Meadow", nil))
	local list = pockets(m, b.Fill)
	local random = Random.new(b.Fill.Seed + 1)
	local tree = m.World.HabitatBuild.Far.cloud.StarTree
	local made: { [string]: number } = { Pockets = #list }
	for _, pocket in list do
		local group = Kit.group(`Pocket{pocket.Index}`, model)
		local f = pocket.Frame
		if pocket.Kind == "grove" then
			starTree(m, tree, group, f.Position, random:NextNumber(b.Grove.HeightStuds[1], b.Grove.HeightStuds[2]), pocket.Index)
			goldLantern(m, b.Lantern, group, (f * CFrame.new(b.Grove.LanternStuds, 0, -b.Grove.LanternStuds)).Position)
			puffs(m, b.Puffs, group, f, pocket.R, random)
		elseif pocket.Kind == "crystal" then
			local c = b.Crystal
			local tones = m.Palette.CloudTemple.Crystal
			for k = 1, random:NextInteger(c.Count[1], c.Count[2]) do
				local h = random:NextNumber(c.HeightStuds[1], c.HeightStuds[2])
				local w = random:NextNumber(c.WidthStuds[1], c.WidthStuds[2])
				local spot = f * CFrame.new(Kit.direction(k * 360 / c.Count[2] + random:NextNumber(-20, 20)) * random:NextNumber(0, c.SpreadStuds))
				local tilt = CFrame.Angles(math.rad(random:NextNumber(-c.TiltDeg, c.TiltDeg)), math.rad(random:NextNumber(0, 90)), math.rad(random:NextNumber(-c.TiltDeg, c.TiltDeg)))
				local stand = CFrame.new(spot.Position) * tilt
				local tone = tones[(k + pocket.Index) % #tones + 1]
				Kit.part({ Name = "Crystal", Size = Vector3.new(w, h, w), CFrame = stand * CFrame.new(0, h / 2 - c.SinkStuds, 0), Color = tone, Material = Enum.Material.Glass, Transparency = c.Transparency, Parent = group })
				local tip = w * c.TipShare
				-- A cube stood on its corner closes the prism to a point; a plain block top read as a glass box.
				Kit.part({ Name = "CrystalTip", Size = Vector3.new(tip, tip, tip), CFrame = stand * CFrame.new(0, h - c.SinkStuds, 0) * CFrame.Angles(math.rad(35.26), 0, 0) * CFrame.Angles(0, 0, math.rad(45)), Color = tone, Material = (Enum.Material :: any)[c.TipMaterial], Transparency = c.Transparency, Decor = true, CastShadow = false, Parent = group })
			end
			local core = Kit.group("CrystalCore", group)
			local bulb = Kit.ball(f.Position + UP * c.Core.Y, c.Core.Studs, { Name = "Bulb", Color = m.Props.colorOf(m.Palette, c.Core.Color), Material = Enum.Material.Neon, Decor = true, CastShadow = false, Parent = core })
			bulb:SetAttribute("NightColor", bulb.Color)
			local light = Instance.new("PointLight")
			light.Name = "Light"
			light.Enabled = false
			light.Shadows = false
			light.Color = bulb.Color
			light:SetAttribute("Range", c.Core.Range)
			light:SetAttribute("Brightness", c.Core.Brightness)
			light.Parent = bulb
			core.PrimaryPart = bulb
			core:AddTag("Lamp")
		elseif pocket.Kind == "drift" then
			puffs(m, b.Puffs, group, f, pocket.R, random)
		elseif pocket.Kind == "rest" then
			m.Props.bench(m, group, f)
			for _, side in { -1, 1 } do
				goldLantern(m, b.Lantern, group, (f * CFrame.new(side * b.Rest.LanternStuds, 0, 0.5)).Position)
			end
			puffs(m, b.Puffs, group, f * CFrame.new(0, 0, b.Rest.PuffBackStuds), pocket.R * 0.6, random)
		else
			goldLantern(m, b.Lantern, group, f.Position)
			puffs(m, b.Puffs, group, f, pocket.R, random)
		end
		made[pocket.Kind] = (made[pocket.Kind] or 0) + 1
	end
	model.Parent = folder
	return made
end

-- A parked light plane, nose to the frame's front: fuselage, low wing, tailplane, fin, propeller, gear.
local function plane(m: any, p: any, parent: Instance, frame: CFrame, index: number)
	local Kit = m.Kit
	local function color(path: string): string
		return m.Props.colorOf(m.Palette, path)
	end
	local model = Kit.group("Plane", parent)
	local body = p.BodyStuds
	local lift = p.LiftStuds
	local nose = frame * Vector3.new(0, lift, -p.LengthStuds / 2)
	local tail = frame * Vector3.new(0, lift + p.TailRiseStuds, p.LengthStuds / 2)
	local waist = frame * Vector3.new(0, lift, p.LengthStuds * 0.1)
	local trim = color(p.Trims[(index - 1) % #p.Trims + 1])
	Kit.rod(nose, waist, body, { Name = "Fuselage", Color = color(p.Body), Parent = model })
	Kit.rod(waist, tail, body * 0.55, { Name = "Tailcone", Color = color(p.Body), Parent = model })
	Kit.ball(nose, body, { Name = "Nose", Color = color(p.Body), Parent = model })
	Kit.rod(nose + (waist - nose).Unit * body * 0.2 + frame.RightVector * (body / 2 - 0.05), waist + frame.RightVector * (body / 2 - 0.05), p.StripeStuds, { Name = "Stripe", Color = trim, Decor = true, CastShadow = false, Parent = model })
	Kit.rod(nose + (waist - nose).Unit * body * 0.2 - frame.RightVector * (body / 2 - 0.05), waist - frame.RightVector * (body / 2 - 0.05), p.StripeStuds, { Name = "Stripe", Color = trim, Decor = true, CastShadow = false, Parent = model })
	local cockpit = frame * CFrame.new(0, lift + body * 0.42, -p.LengthStuds * 0.22)
	Kit.part({ Name = "Canopy", Size = Vector3.new(body * 0.7, body * 0.45, p.CanopyStuds), CFrame = cockpit, Color = color(p.Glass), Material = Enum.Material.Glass, Transparency = 0.15, Parent = model })
	local wing = p.WingStuds
	Kit.part({ Name = "Wing", Size = Vector3.new(wing[1], wing[2], wing[3]), CFrame = frame * CFrame.new(0, lift - body * 0.3, -p.LengthStuds * 0.12), Color = color(p.Body), Parent = model })
	for _, side in { -1, 1 } do
		Kit.part({ Name = "WingTip", Size = Vector3.new(p.TipStuds, wing[2] + 0.1, wing[3] + 0.1), CFrame = frame * CFrame.new(side * (wing[1] / 2 - p.TipStuds / 2), lift - body * 0.3, -p.LengthStuds * 0.12), Color = trim, Decor = true, CastShadow = false, Parent = model })
	end
	local tp = p.TailplaneStuds
	Kit.part({ Name = "Tailplane", Size = Vector3.new(tp[1], tp[2], tp[3]), CFrame = frame * CFrame.new(0, lift + p.TailRiseStuds, p.LengthStuds / 2 - tp[3] / 2), Color = color(p.Body), Parent = model })
	local fin = p.FinStuds
	Kit.part({ Name = "Fin", Size = Vector3.new(fin[1], fin[2], fin[3]), CFrame = frame * CFrame.new(0, lift + p.TailRiseStuds + fin[2] / 2, p.LengthStuds / 2 - fin[3] / 2), Color = trim, Parent = model })
	local hub = nose + (nose - waist).Unit * (body / 2)
	Kit.ball(hub, p.SpinnerStuds, { Name = "Spinner", Color = trim, Decor = true, Parent = model })
	Kit.part({ Name = "Propeller", Size = Vector3.new(p.PropStuds[1], p.PropStuds[2], p.PropStuds[3]), CFrame = CFrame.lookAt(hub, hub + frame.LookVector) * CFrame.Angles(0, 0, math.rad(index * 37)), Color = color(p.Dark), Decor = true, CastShadow = false, Parent = model })
	for _, gear in p.Gear do
		local foot = frame * Vector3.new(gear[1], 0, gear[2])
		Kit.rod(foot + UP * p.WheelStuds / 2, frame * Vector3.new(gear[1], lift - body * 0.3, gear[2]), p.StrutStuds, { Name = "Strut", Color = color(p.Dark), Decor = true, Parent = model })
		Kit.rod(foot + UP * p.WheelStuds / 2 - frame.RightVector * 0.4, foot + UP * p.WheelStuds / 2 + frame.RightVector * 0.4, p.WheelStuds, { Name = "Wheel", Color = color(p.Dark), Parent = model })
	end
end

local function stand(m: any, s: any, parent: Instance, frame: CFrame, r: number)
	local Kit = m.Kit
	local paint = m.Props.colorOf(m.Palette, s.Line)
	local lift = UP * s.LiftStuds
	local half = r - s.InsetStuds
	local corners = { frame * Vector3.new(-half, 0, -half), frame * Vector3.new(half, 0, -half), frame * Vector3.new(half, 0, half), frame * Vector3.new(-half, 0, half) }
	for k = 1, 4 do
		if k ~= 1 then
			Kit.beam(corners[k] + lift, corners[k % 4 + 1] + lift, s.LineStuds, 0.12, { Name = "StandLine", Color = paint, Decor = true, CastShadow = false, Parent = parent })
		end
	end
	Kit.beam(frame * Vector3.new(0, 0, half) + lift, frame * Vector3.new(0, 0, -half - s.LeadStuds) + lift, s.LineStuds, 0.12, { Name = "LeadLine", Color = paint, Decor = true, CastShadow = false, Parent = parent })
end

local function cones(m: any, c: any, parent: Instance, a: Vector3, b: Vector3)
	local count = math.max(2, math.floor((b - a).Magnitude / c.EveryStuds))
	for k = 0, count do
		local base = a:Lerp(b, k / count)
		m.Kit.part({ Name = "ConeBase", Size = Vector3.new(c.BaseStuds, 0.3, c.BaseStuds), CFrame = CFrame.new(base + UP * 0.15), Color = m.Props.colorOf(m.Palette, c.Color), Decor = true, CastShadow = false, Parent = parent })
		m.Kit.column(base + UP * 0.3, c.HeightStuds, c.BaseStuds * 0.55, { Name = "Cone", Color = m.Props.colorOf(m.Palette, c.Color), Decor = true, Parent = parent })
		m.Kit.column(base + UP * (0.3 + c.HeightStuds * 0.45), c.HeightStuds * 0.2, c.BaseStuds * 0.58, { Name = "ConeBand", Color = m.Props.colorOf(m.Palette, c.Band), Decor = true, CastShadow = false, Parent = parent })
	end
end

local function cartTrain(m: any, t: any, parent: Instance, frame: CFrame, index: number)
	local Kit = m.Kit
	local function color(path: string): string
		return m.Props.colorOf(m.Palette, path)
	end
	local tug = t.TugStuds
	Kit.part({ Name = "Tug", Size = Vector3.new(tug[1], tug[2], tug[3]), CFrame = frame * CFrame.new(0, t.WheelStuds / 2 + tug[2] / 2, 0), Color = color(t.Tug), Parent = parent })
	Kit.part({ Name = "TugSeat", Size = Vector3.new(tug[1] * 0.8, 1.2, 1.4), CFrame = frame * CFrame.new(0, t.WheelStuds / 2 + tug[2] + 0.6, tug[3] * 0.15), Color = color(t.Dark), Decor = true, Parent = parent })
	local z = tug[3] / 2 + t.GapStuds
	local cart = t.CartStuds
	for k = 1, t.Carts do
		local at = z + cart[3] / 2
		Kit.part({ Name = "CartBed", Size = Vector3.new(cart[1], 0.5, cart[3]), CFrame = frame * CFrame.new(0, t.WheelStuds / 2 + 0.25, at), Color = color(t.Dark), Parent = parent })
		Kit.part({ Name = "Bags", Size = Vector3.new(cart[1] - 0.6, cart[2], cart[3] - 0.6), CFrame = frame * CFrame.new(0, t.WheelStuds / 2 + 0.5 + cart[2] / 2, at), Color = color(t.Bags[(index + k) % #t.Bags + 1]), Parent = parent })
		Kit.rod(frame * Vector3.new(0, t.WheelStuds / 2 + 0.25, z - t.GapStuds), frame * Vector3.new(0, t.WheelStuds / 2 + 0.25, z), 0.25, { Name = "Hitch", Color = color(t.Dark), Decor = true, CastShadow = false, Parent = parent })
		z += cart[3] + t.GapStuds
	end
	local length = z
	for _, wz in { 0, length * 0.33, length * 0.66, length - t.GapStuds - 1 } do
		for _, side in { -1, 1 } do
			local hub = frame * Vector3.new(side * (cart[1] / 2), t.WheelStuds / 2, wz)
			Kit.rod(hub - frame.RightVector * 0.3, hub + frame.RightVector * 0.3, t.WheelStuds, { Name = "Wheel", Color = color(t.Dark), Decor = true, Parent = parent })
		end
	end
end

local function skyport(m: any, kit: any, b: any): { [string]: number }
	local Kit = m.Kit
	local folder = Kit.folder("skyport", "Dress")
	local model = Kit.static(kit:model("Apron", nil))
	local list = pockets(m, b.Fill)
	local lot = fakeLot(m, model)
	local made: { [string]: number } = { Pockets = #list }
	for _, pocket in list do
		local group = Kit.group(`Pocket{pocket.Index}`, model)
		lot.model = group
		local f = pocket.Frame
		if pocket.Kind == "stand" then
			stand(m, b.Stand, group, f, pocket.R)
			plane(m, b.Plane, group, f, pocket.Index)
			cones(m, b.Cones, group, (f * CFrame.new(-pocket.R * 0.8, 0, pocket.R * 0.8)).Position, (f * CFrame.new(pocket.R * 0.8, 0, pocket.R * 0.8)).Position)
		elseif pocket.Kind == "service" then
			cartTrain(m, b.Carts, group, f * CFrame.Angles(0, math.rad(90), 0) * CFrame.new(0, 0, -pocket.R * 0.5), pocket.Index)
			cones(m, b.Cones, group, (f * CFrame.new(-pocket.R * 0.6, 0, -pocket.R * 0.7)).Position, (f * CFrame.new(pocket.R * 0.6, 0, -pocket.R * 0.7)).Position)
		else
			m.Props.floodMast(m, group, f.Position, (f * CFrame.new(0, 0, -10)).Position, b.Mast)
			m.Far.pieces.windSock(lot, f * CFrame.new(b.SockStuds, 0, 0) * CFrame.Angles(0, math.rad(b.SockYawDeg), 0))
		end
		made[pocket.Kind] = (made[pocket.Kind] or 0) + 1
	end
	model.Parent = folder
	return made
end

-- Garden pockets on the plateau lawn: a picnic table under an umbrella, a bench under a lantern, or a flower bed.
local function hills(m: any, kit: any, b: any): { [string]: number }
	local Kit = m.Kit
	local folder = Kit.folder("hills", "Dress")
	local model = Kit.static(kit:model("Gardens", nil))
	local list = pockets(m, b.Fill)
	local made: { [string]: number } = { Pockets = #list }
	local umbrella = m.Props.colorOf(m.Palette, b.Picnic.Umbrella)
	for _, pocket in list do
		local group = Kit.group(`Pocket{pocket.Index}`, model)
		local f = pocket.Frame
		local seed = b.Fill.Seed + pocket.Index
		if pocket.Kind == "picnic" then
			m.Props.picnicTable(m, group, f)
			m.Props.umbrella(m, group, f.Position, umbrella)
			m.Props.flowerBed(m, group, (f * CFrame.new(b.Picnic.BedStuds, 0, 0)).Position, seed)
		elseif pocket.Kind == "rest" then
			m.Props.bench(m, group, f)
			m.Props.lantern(m, group, (f * CFrame.new(b.Rest.LanternStuds, 0, 0.5)).Position)
			m.Props.flowerBed(m, group, (f * CFrame.new(0, 0, b.Rest.BedBackStuds)).Position, seed)
		else
			m.Props.flowerBed(m, group, f.Position, seed)
		end
		made[pocket.Kind] = (made[pocket.Kind] or 0) + 1
	end
	model.Parent = folder
	return made
end

local builders: { [string]: (m: any, kit: any, b: any) -> { [string]: number } } = {
	ember = ember,
	hills = hills,
	neon = neon,
	cloud = cloud,
	skyport = skyport,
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

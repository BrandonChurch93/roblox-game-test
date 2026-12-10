--!strict
-- The habitats of districts 5 to 9, dressed from World.HabitatBuild.Far. BuildHabitats passes its shared pieces in h.
local FarHabitats = {}

type Helpers = {
	nest: (m: any, kit: any, district: string, index: number, at: Vector3, parent: Instance) -> (),
	blocker: (m: any, kit: any, center: Vector3, radius: number, bottom: number, parent: Instance) -> (),
	arcBox: (Kit: any, center: Vector3, radius: number, bearingDeg: number, length: number, width: number, bottom: number, height: number, props: { [string]: any }) -> Part,
	chord: (radius: number, degrees: number) -> number,
	rounded: (part: Part) -> Part,
}
type Obstacle = { X: number, Z: number, R: number, What: string }
type Site = {
	m: any,
	kit: any,
	h: Helpers,
	habitat: any,
	folder: Instance,
	far: any,
	build: any,
	cx: number,
	cz: number,
	center: Vector3,
	obstacles: { Obstacle },
	segments: { { A: Vector2, B: Vector2, R: number, What: string } },
	params: RaycastParams,
}

local UP = Vector3.yAxis

local function color(s: Site, path: string): string
	return s.m.Props.colorOf(s.m.Palette, path)
end

-- A palette path that names a list of colors, or a list of paths.
local function colors(s: Site, spec: any): { string }
	if type(spec) == "table" then
		local list = {}
		for _, path in spec do
			table.insert(list, color(s, path))
		end
		return list
	end
	local value = s.m.Palette
	for piece in string.gmatch(spec, "[^%.]+") do
		value = value[tonumber(piece) or piece]
	end
	assert(type(value) == "table", `FarHabitats: {spec} is not a list of colors`)
	return value
end

local function ground(s: Site, x: number, z: number): number
	local probe = s.far.ProbeStuds
	local from = Vector3.new(s.cx + x, s.habitat.Y + probe, s.cz + z)
	local hit = workspace:Raycast(from, Vector3.new(0, -2 * probe, 0), s.params)
	return if hit then hit.Position.Y else s.habitat.Y
end

local function at(s: Site, x: number, z: number, lift: number?): Vector3
	return Vector3.new(s.cx + x, ground(s, x, z) + (lift or 0), s.cz + z)
end

local function polar(bearing: number, distance: number): (number, number)
	local d = Vector3.new(math.sin(math.rad(bearing)), 0, -math.cos(math.rad(bearing))) * distance
	return d.X, d.Z
end

-- The arcs a wall runs along: the given Arcs, or the whole circle less its Gaps.
local function arcsOf(build: any, radius: number): { { number } }
	if build.Arcs then
		return build.Arcs
	end
	local gaps = table.clone(build.Gaps)
	table.sort(gaps, function(a, b)
		return a[1] < b[1]
	end)
	local arcs = {}
	for index, gap in gaps do
		local nextGap = if index < #gaps then gaps[index + 1] else { gaps[1][1] + 360, gaps[1][2] }
		local from = gap[1] + math.deg(gap[2] / 2 / radius)
		local to = nextGap[1] - math.deg(nextGap[2] / 2 / radius)
		table.insert(arcs, { from, to })
	end
	return arcs
end

-- Points every `every` studs along the arcs at a radius, with the bearing of each.
local function along(arcs: { { number } }, radius: number, every: number): { number }
	local list = {}
	for _, arc in arcs do
		local from, to = arc[1], arc[2]
		if to < from then
			to += 360
		end
		local length = math.rad(to - from) * radius
		local count = math.max(1, math.floor(length / every))
		for step = 0, count do
			table.insert(list, from + (to - from) * step / count)
		end
	end
	return list
end

local function check(s: Site, x: number, z: number, what: string)
	local clear = s.far.ClearStuds
	local here = Vector2.new(x, z)
	for _, o in s.obstacles do
		if (here - Vector2.new(o.X, o.Z)).Magnitude < o.R + clear then
			error(`FarHabitats: {s.habitat.District} {what} at {x}, {z} is within {clear} studs of {o.What}`, 0)
		end
	end
	for _, seg in s.segments do
		local span = seg.B - seg.A
		local t = math.clamp((here - seg.A):Dot(span) / span:Dot(span), 0, 1)
		if (here - (seg.A + span * t)).Magnitude < seg.R + clear then
			error(`FarHabitats: {s.habitat.District} {what} at {x}, {z} is within {clear} studs of {seg.What}`, 0)
		end
	end
end

local function nestsAndPosts(s: Site, nests: { { number } }, posts: { { number } }, isPolar: boolean?): { [string]: number }
	local m, kit = s.m, s.kit
	local size = m.World.HabitatBuild.PostSizeStuds
	local function spot(row: { number }): (number, number)
		if isPolar then
			return polar(row[1], row[2])
		end
		return row[1], row[2]
	end
	for index, row in nests do
		local x, z = spot(row)
		check(s, x, z, `nest {index}`)
		s.h.nest(m, kit, s.habitat.District, index, at(s, x, z), s.folder)
	end
	for index, row in posts do
		local x, z = spot(row)
		check(s, x, z, `guardian post {index}`)
		local post = kit:own(m.Kit.part({
			Name = `GuardianPost{index}`,
			Size = Vector3.new(size, size, size),
			CFrame = CFrame.new(at(s, x, z, size / 2)),
			Transparency = 1,
			Decor = true,
			CastShadow = false,
			Tag = "GuardianPost",
			Parent = s.folder,
		}))
		post:SetAttribute("District", s.habitat.District)
		post:SetAttribute("Index", index)
	end
	s.h.blocker(m, kit, s.center, s.habitat.Radius, ground(s, 0, 0), s.folder)
	return { Nests = #nests, Posts = #posts }
end

-- Redwood Grove: giant redwoods on root flares, a creek with a fallen log across it, ferns, a split log fence and a sign at the road's end.
local function hills(s: Site): { [string]: number }
	local m, kit, h, b = s.m, s.kit, s.h, s.build
	local Kit = m.Kit
	local model = Kit.static(kit:model("RedwoodGrove", nil))
	local canopy = m.World.Canopy.Tag

	local creek = b.Creek
	for index = 1, #creek.Points - 1 do
		local a, c = creek.Points[index], creek.Points[index + 1]
		table.insert(s.segments, { A = Vector2.new(a[1], a[2]), B = Vector2.new(c[1], c[2]), R = creek.WidthStuds / 2 + creek.BankStuds, What = "the creek" })
	end
	for _, row in b.Redwoods do
		table.insert(s.obstacles, { X = row[1], Z = row[2], R = row[3] * b.Redwood.FlareShare / 2, What = "a redwood" })
	end

	local water, deep, bank = color(s, creek.Color), color(s, creek.Deep), color(s, creek.Bank)
	for index = 1, #creek.Points - 1 do
		local p, q = creek.Points[index], creek.Points[index + 1]
		local a, c = at(s, p[1], p[2], creek.LiftStuds), at(s, q[1], q[2], creek.LiftStuds)
		Kit.beam(a - UP * 0.15, c - UP * 0.15, creek.WidthStuds, 0.3, { Name = "CreekBed", Color = deep, Decor = true, CastShadow = false, Parent = model })
		Kit.beam(a + UP * 0.05, c + UP * 0.05, creek.WidthStuds - 1, 0.2, { Name = "Creek", Color = water, Transparency = creek.Transparency, Reflectance = 0.1, Decor = true, CastShadow = false, Parent = model })
		local across = UP:Cross(c - a).Unit
		for _, side in { -1, 1 } do
			local offset = across * side * (creek.WidthStuds / 2 + creek.BankStuds / 2)
			Kit.beam(a + offset, c + offset, creek.BankStuds, creek.BankLiftStuds + 0.3, { Name = "CreekBank", Color = bank, CastShadow = false, Parent = model })
		end
		if index > 1 then
			Kit.disc(a.X, a.Z, creek.WidthStuds / 2, a.Y + 0.05, 0.3, { Name = "CreekBend", Color = water, Transparency = creek.Transparency, Decor = true, CastShadow = false, Parent = model })
		end
	end
	local random = Random.new(creek.Seed)
	local stoneColors = colors(s, creek.StoneColors)
	for _ = 1, creek.Stones do
		local index = random:NextInteger(1, #creek.Points - 1)
		local p, q = creek.Points[index], creek.Points[index + 1]
		local t = random:NextNumber()
		local x, z = p[1] + (q[1] - p[1]) * t, p[2] + (q[2] - p[2]) * t
		local dir = Vector3.new(q[1] - p[1], 0, q[2] - p[2]).Unit
		local side = UP:Cross(dir) * random:NextNumber(-1, 1) * creek.WidthStuds / 2
		local size = random:NextNumber(creek.StoneStuds[1], creek.StoneStuds[2])
		h.rounded(Kit.part({
			Name = "CreekStone",
			Size = Vector3.new(size, size * 0.5, size * random:NextNumber(0.7, 1)),
			CFrame = CFrame.new(at(s, x + side.X, z + side.Z, size * 0.1)) * CFrame.Angles(0, random:NextNumber(0, math.pi * 2), 0),
			Color = stoneColors[random:NextInteger(1, #stoneColors)],
			CastShadow = false,
			Parent = model,
		}))
	end

	local log = b.Log
	local from, to = at(s, log.From[1], log.From[2], log.DiameterStuds / 2), at(s, log.To[1], log.To[2], log.DiameterStuds / 2)
	local logColor = color(s, log.Color)
	Kit.rod(from, to, log.DiameterStuds, { Name = "FallenLog", Color = logColor, Material = Enum.Material.Wood, Parent = model })
	for _, endAt in { from, to } do
		local axis = (to - from).Unit
		local face = if endAt == from then -axis else axis
		Kit.rod(endAt, endAt + face * 0.15, log.DiameterStuds - 0.4, { Name = "LogEnd", Color = color(s, "Hills.Cream"), Decor = true, CastShadow = false, Parent = model })
	end
	for step = 1, log.Stubs do
		local mid = from:Lerp(to, step / (log.Stubs + 1))
		local out = UP:Cross(to - from).Unit * (if step % 2 == 0 then 1 else -1)
		Kit.rod(mid, mid + out * 2.6 + UP * 1.4, log.DiameterStuds * 0.3, { Name = "LogStub", Color = logColor, Decor = true, CastShadow = false, Parent = model })
	end

	local tree = b.Redwood
	local needles = colors(s, tree.Needles)
	for index, row in b.Redwoods do
		local x, z, d, height = row[1], row[2], row[3], row[4]
		local foot = at(s, x, z, -1)
		Kit.column(foot, height * tree.TrunkShare, d, { Name = "Redwood", Color = color(s, tree.Bark), Material = Enum.Material.Wood, Parent = model })
		Kit.column(foot, tree.FlareStuds + 1, d * tree.FlareShare, { Name = "RootFlare", Color = color(s, tree.BarkDark), Material = Enum.Material.Wood, Parent = model })
		for root = 1, tree.Roots do
			local bearing = root * 360 / tree.Roots + index * 23
			local out = Vector3.new(math.sin(math.rad(bearing)), 0, -math.cos(math.rad(bearing)))
			local base = foot + UP * (tree.FlareStuds * 0.6)
			Kit.rod(base + out * d * 0.3, base + out * (d * 0.5 + tree.RootStuds[1]) - UP * (tree.FlareStuds * 0.6), tree.RootStuds[2] * d / 10, { Name = "Root", Color = color(s, tree.BarkDark), Material = Enum.Material.Wood, CastShadow = false, Parent = model })
		end
		-- A ground light at the flare, beam up the trunk: the crowns read as one dark mass at night (G12.4 round 3).
		local up = tree.Uplight
		local bearing = math.rad(index * 71)
		local out = Vector3.new(math.sin(bearing), 0, -math.cos(bearing))
		local spot = foot + out * (d * tree.FlareShare / 2 + up.OutStuds) + UP * (up.Studs[2] / 2 + 1)
		local holder = Instance.new("Model")
		holder.Name = "Uplight"
		local bulb = Kit.part({ Name = "Bulb", Size = Vector3.new(up.Studs[1], up.Studs[2], up.Studs[3]), CFrame = CFrame.lookAt(spot, spot - out), Color = color(s, up.Color), Material = Enum.Material.Neon, Decor = true, CastShadow = false, Parent = holder })
		bulb:SetAttribute("NightColor", bulb.Color)
		local beam = Instance.new("SpotLight")
		beam.Name = "Light"
		beam.Enabled = false
		beam.Shadows = false
		beam.Face = Enum.NormalId.Top
		beam.Angle = up.AngleDeg
		beam:SetAttribute("Range", up.Range)
		beam:SetAttribute("Brightness", up.Brightness)
		beam:SetAttribute("Pool", false)
		beam.Parent = bulb
		holder.PrimaryPart = bulb
		holder:AddTag("Lamp")
		holder.Parent = model
		local crownFrom = foot.Y + height * tree.CrownFromShare
		local crownTop = foot.Y + height
		local tierHeight = (crownTop - crownFrom) / tree.Tiers
		for tier = 1, tree.Tiers do
			local share = (tier - 1) / math.max(1, tree.Tiers - 1)
			local width = d * (tree.TierShare[1] + (tree.TierShare[2] - tree.TierShare[1]) * share)
			h.rounded(Kit.part({
				Name = "Needles",
				Size = Vector3.new(width, tierHeight * tree.TierHeightShare, width),
				CFrame = CFrame.new(foot.X, crownFrom + (tier - 0.5) * tierHeight, foot.Z) * CFrame.Angles(0, math.rad(tier * 37), 0),
				Color = needles[(tier + index) % #needles + 1],
				CanCollide = false,
				CastShadow = tier % 2 == 1,
				Tag = canopy,
				Parent = model,
			}))
		end
	end

	local ferns = b.Ferns
	local fernColors = colors(s, ferns.Colors)
	local fernRandom = Random.new(ferns.Seed)
	local placed, tries = 0, 0
	while placed < ferns.Count and tries < ferns.Count * 30 do
		tries += 1
		local radius = math.sqrt(fernRandom:NextNumber()) * (s.habitat.Radius - 6)
		local x, z = polar(fernRandom:NextNumber(0, 360), radius)
		if radius < ferns.FromCenterStuds or not pcall(check, s, x, z, "fern") then
			continue
		end
		placed += 1
		local base = at(s, x, z, 0.1)
		local size = ferns.FrondStuds
		local scale = fernRandom:NextNumber(0.75, 1.25)
		local tone = fernColors[fernRandom:NextInteger(1, #fernColors)]
		local turn = fernRandom:NextNumber(0, 360)
		for frond = 1, ferns.Fronds do
			local frame = Kit.facing(base, turn + frond * 360 / ferns.Fronds) * CFrame.Angles(math.rad(ferns.LiftDeg + fernRandom:NextNumber(-8, 8)), 0, 0)
			Kit.part({
				Name = "Frond",
				Size = Vector3.new(size[3] * scale, size[2], size[1] * scale),
				CFrame = frame * CFrame.new(0, 0, -size[1] * scale / 2),
				Color = tone,
				Decor = true,
				CastShadow = false,
				Parent = model,
			})
		end
	end

	local duff = b.Duff
	local duffRandom = Random.new(duff.Seed)
	for _ = 1, duff.Count do
		local x, z = polar(duffRandom:NextNumber(0, 360), math.sqrt(duffRandom:NextNumber()) * (s.habitat.Radius - 14))
		local base = at(s, x, z)
		Kit.disc(base.X, base.Z, duffRandom:NextNumber(duff.RadiusStuds[1], duff.RadiusStuds[2]), base.Y + 0.06, 0.2, { Name = "Duff", Color = color(s, duff.Color), Material = Enum.Material.Ground, Decor = true, CastShadow = false, Parent = model })
	end

	local fence = b.Fence
	local radius = s.habitat.Radius
	local arcs = arcsOf(b, radius)
	-- Lanterns on the fence posts: the grove read as a dark silhouette at night (G12.4 round 1).
	local lamp = fence.Lantern
	local function postLantern(top: Vector3)
		local holder = Instance.new("Model")
		holder.Name = "PostLantern"
		Kit.column(top, 0.3, lamp.BoxStuds[1] + 0.5, { Name = "LanternCap", Color = color(s, fence.Color), Material = Enum.Material.Wood, Decor = true, CastShadow = false, Parent = holder })
		local bulb = Kit.part({ Name = "Bulb", Size = Vector3.new(lamp.BoxStuds[1], lamp.BoxStuds[2], lamp.BoxStuds[1]), CFrame = CFrame.new(top + UP * (0.3 + lamp.BoxStuds[2] / 2)), Color = color(s, lamp.Color), Decor = true, CastShadow = false, Parent = holder })
		Kit.column(top + UP * (0.3 + lamp.BoxStuds[2]), 0.3, lamp.BoxStuds[1] + 0.5, { Name = "LanternCap", Color = color(s, fence.Color), Material = Enum.Material.Wood, Decor = true, CastShadow = false, Parent = holder })
		local light = Instance.new("PointLight")
		light.Name = "Light"
		light.Enabled = false
		light.Shadows = false
		light:SetAttribute("Range", lamp.Range)
		light:SetAttribute("Brightness", lamp.Brightness)
		light.Parent = bulb
		holder.PrimaryPart = bulb
		holder:AddTag("Lamp")
		holder.Parent = model
	end
	local postCount = 0
	for _, arc in arcs do
		local bearings = along({ arc }, radius, fence.PostEveryStuds)
		local previous: Vector3? = nil
		for _, bearing in bearings do
			local x, z = polar(bearing, radius)
			local base = at(s, x, z, -0.5)
			Kit.column(base, fence.PostStuds[2] + 0.5, fence.PostStuds[1], { Name = "FencePost", Color = color(s, fence.Color), Material = Enum.Material.Wood, Parent = model })
			postCount += 1
			if postCount % lamp.Every == 0 then
				postLantern(base + UP * (fence.PostStuds[2] + 0.5))
			end
			if previous then
				for _, y in fence.Rails do
					Kit.rod(previous + UP * (y + 0.5), base + UP * (y + 0.5), fence.RailStuds, { Name = "FenceRail", Color = color(s, fence.Rail), Material = Enum.Material.Wood, Parent = model })
				end
			end
			previous = base
		end
	end

	local sign = b.Sign
	local gap = b.Gaps[sign.Gap]
	local half = math.deg(gap[2] / 2 / radius)
	local posts = {}
	for _, bearing in { gap[1] - half, gap[1] + half } do
		local x, z = polar(bearing, radius)
		local base = at(s, x, z, -0.5)
		Kit.column(base, sign.PostStuds[2] + 0.5, sign.PostStuds[1], { Name = "SignPost", Color = color(s, sign.Board), Material = Enum.Material.Wood, Parent = model })
		postLantern(base + UP * (sign.PostStuds[2] + 0.5))
		table.insert(posts, base)
	end
	local top = math.max(posts[1].Y, posts[2].Y) + sign.PostStuds[2] - sign.BoardStuds[2] / 2
	local middle = Vector3.new((posts[1].X + posts[2].X) / 2, top, (posts[1].Z + posts[2].Z) / 2)
	local board = Kit.part({
		Name = "SignBoard",
		Size = Vector3.new((posts[1] - posts[2]).Magnitude + sign.PostStuds[1], sign.BoardStuds[2], sign.BoardStuds[3]),
		CFrame = Kit.facing(middle, gap[1]),
		Color = color(s, sign.Board),
		Material = Enum.Material.Wood,
		Parent = model,
	})
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		m.Props.signFace(m, board, face, s.habitat.Name, color(s, sign.Text))
	end
	model.Parent = s.folder
	return nestsAndPosts(s, b.Nests, b.GuardianPosts)
end

local function laneFrames(s: Site): (number, number)
	local b = s.build
	local block = b.Blocks[1]
	local offAxis = block[2] * math.sin(math.rad(45))
	return offAxis - block[3] / 2, offAxis
end

-- Glow Alley: four blocks squared to two crossing lanes, lit facades, lantern strings and canopies over the lanes, vending machines, cabinets.
local function neon(s: Site): { [string]: number }
	local m, kit, h, b = s.m, s.kit, s.h, s.build
	local Kit = m.Kit
	local model = Kit.static(kit:model("GlowAlley", nil))
	local radius = s.habitat.Radius
	local floor = ground(s, 0, 0)
	local g = b.Ground
	Kit.disc(s.cx, s.cz, radius, floor + g.LiftStuds, 0.3, { Name = "AlleyFloor", Color = color(s, g.Color), CastShadow = false, Parent = model })
	for turn = 0, 1 do
		local dir = Kit.direction(b.LaneDeg + turn * 90)
		Kit.beam(s.center + dir * (radius - 4) + UP * (floor + g.LiftStuds + 0.02), s.center - dir * (radius - 4) + UP * (floor + g.LiftStuds + 0.02), g.LineStuds, 0.05, { Name = "LaneLine", Color = color(s, g.Line), Material = Enum.Material.Neon, Decor = true, CastShadow = false, Parent = model })
	end

	local halfLane = laneFrames(s)
	local spec = b.Block
	local facades, bands, signs = colors(s, spec.Facades), colors(s, spec.Bands), colors(s, spec.Signs)
	for index, row in b.Blocks do
		local bearing, distance, size, height = row[1], row[2], row[3], row[4]
		local x, z = polar(bearing, distance)
		table.insert(s.obstacles, { X = x, Z = z, R = size / 2, What = "a block" })
		local base = Vector3.new(s.cx + x, floor, s.cz + z)
		local frame = Kit.facing(base, b.LaneDeg)
		Kit.part({ Name = "Block", Size = Vector3.new(size, height, size), CFrame = frame * CFrame.new(0, height / 2, 0), Color = facades[(index - 1) % #facades + 1], Parent = model })
		Kit.part({ Name = "BlockCap", Size = Vector3.new(size + 0.8, 0.8, size + 0.8), CFrame = frame * CFrame.new(0, height + 0.4, 0), Color = color(s, spec.Trim), Parent = model })
		local band = bands[(index - 1) % #bands + 1]
		for face = 0, 3 do
			local faceFrame = frame * CFrame.Angles(0, math.rad(face * 90), 0)
			local out = size / 2 + spec.BandStuds / 2
			Kit.part({ Name = "NeonBand", Size = Vector3.new(size + spec.BandStuds, spec.BandStuds, spec.BandStuds), CFrame = faceFrame * CFrame.new(0, height - 1.4, -out), Color = band, Material = Enum.Material.Neon, Decor = true, CastShadow = false, Parent = model })
			Kit.part({ Name = "NeonBand", Size = Vector3.new(size + spec.BandStuds, spec.BandStuds * 0.6, spec.BandStuds), CFrame = faceFrame * CFrame.new(0, spec.ShutterStuds[2] + 1.2, -out), Color = bands[(index + face) % #bands + 1], Material = Enum.Material.Neon, Decor = true, CastShadow = false, Parent = model })
			local windows = math.floor((size - 4) / spec.WindowEveryStuds)
			for row2 = 1, spec.WindowRows do
				local y = spec.ShutterStuds[2] + 2.4 + row2 * (height - spec.ShutterStuds[2] - 5) / (spec.WindowRows + 1)
				for w = 1, windows do
					local across = -size / 2 + 2 + (w - 0.5) * (size - 4) / windows
					Kit.part({ Name = "Window", Size = Vector3.new(spec.WindowStuds[1], spec.WindowStuds[2], 0.2), CFrame = faceFrame * CFrame.new(across, y, -size / 2 - 0.1), Color = color(s, spec.Window), Decor = true, CastShadow = false, Tag = "LitWindow", Parent = model })
				end
			end
			for shutter = -1, 1, 2 do
				Kit.part({ Name = "Shutter", Size = Vector3.new(spec.ShutterStuds[1], spec.ShutterStuds[2], 0.3), CFrame = faceFrame * CFrame.new(shutter * size / 4, spec.ShutterStuds[2] / 2, -size / 2 - 0.15), Color = color(s, spec.Shutter), Decor = true, CastShadow = false, Parent = model })
			end
			local blade = spec.SignStuds
			Kit.part({ Name = "BladeSign", Size = Vector3.new(blade[3], blade[2], blade[1]), CFrame = faceFrame * CFrame.new(size / 2 - 1.5, spec.ShutterStuds[2] + 2 + blade[2] / 2, -size / 2 - blade[1] / 2), Color = signs[(index + face) % #signs + 1], Material = Enum.Material.Neon, Decor = true, CastShadow = false, Parent = model })
		end
	end

	local wall = b.Wall
	for _, row in b.Blocks do
		local from, to = row[1] - wall.ArcHalfDeg, row[1] + wall.ArcHalfDeg
		local count = math.ceil((to - from) / wall.SegmentDeg)
		local each = (to - from) / count
		for step = 1, count do
			local bearing = from + (step - 0.5) * each
			h.arcBox(Kit, s.center, radius, bearing, h.chord(radius + wall.ThicknessStuds / 2, each), wall.ThicknessStuds, floor, wall.HeightStuds, { Name = "AlleyWall", Color = color(s, wall.Color), Parent = model })
			h.arcBox(Kit, s.center, radius, bearing, h.chord(radius + wall.ThicknessStuds / 2, each), wall.ThicknessStuds + 0.2, floor + wall.HeightStuds, wall.CapStuds, { Name = "AlleyWallCap", Color = color(s, wall.Cap), Material = Enum.Material.Neon, Decor = true, CastShadow = false, Parent = model })
		end
	end

	local lanterns = b.Lanterns
	for turn = 0, 3 do
		local bearing = b.LaneDeg + turn * 90
		local dir, across = Kit.direction(bearing), Kit.direction(bearing + 90)
		for _, distance in lanterns.AtStuds do
			local mid = s.center + dir * distance + UP * (floor + lanterns.HeightStuds)
			m.Props.festoon(m, model, mid - across * halfLane, mid + across * halfLane, lanterns)
			local glow = Kit.part({ Name = "LaneLight", Size = Vector3.new(0.4, 0.4, 0.4), CFrame = CFrame.new(mid - UP * (lanterns.SagStuds + 1)), Transparency = 1, Decor = true, CastShadow = false, Parent = model })
			local light = Instance.new("PointLight")
			light.Color = Kit.color(color(s, lanterns.Light.Color))
			light.Range = lanterns.Light.Range
			light.Brightness = lanterns.Light.Brightness
			light.Shadows = false
			light.Parent = glow
		end
		local canopy = b.Canopy
		local roofs = colors(s, canopy.Colors)
		local depth = canopy.AtStuds[2] - canopy.AtStuds[1]
		Kit.part({
			Name = "Canopy",
			Size = Vector3.new(halfLane * 2 + 1, canopy.ThicknessStuds, depth),
			CFrame = Kit.facing(s.center + dir * (canopy.AtStuds[1] + depth / 2) + UP * (floor + canopy.HeightStuds), bearing),
			Color = roofs[turn % #roofs + 1],
			Transparency = canopy.Transparency,
			Decor = true,
			Tag = m.World.Canopy.Tag,
			Parent = model,
		})
	end

	local arch = b.Arch
	for turn = 0, 3 do
		local dir = Kit.direction(b.LaneDeg + turn * 90)
		local across = Kit.direction(b.LaneDeg + turn * 90 + 90)
		local mouth = s.center + dir * (radius - arch.InsetStuds)
		for _, side in { -1, 1 } do
			local foot = mouth + across * side * (halfLane + arch.PostStuds / 2)
			Kit.column(Vector3.new(foot.X, floor, foot.Z), arch.HeightStuds, arch.PostStuds, { Name = "ArchPost", Color = color(s, arch.Post), Parent = model })
		end
		local beamAt = Vector3.new(mouth.X, floor + arch.HeightStuds + arch.BeamStuds[1] / 2, mouth.Z)
		Kit.part({ Name = "ArchBeam", Size = Vector3.new(halfLane * 2 + arch.PostStuds * 3, arch.BeamStuds[1], arch.BeamStuds[2]), CFrame = CFrame.lookAt(beamAt, beamAt + dir), Color = color(s, arch.Beam), Material = Enum.Material.Neon, Decor = true, CastShadow = false, Parent = model })
		local sign = arch.SignStuds
		local signAt = beamAt + UP * (arch.BeamStuds[1] / 2 + sign[2] / 2)
		local board = Kit.part({ Name = "ArchSign", Size = Vector3.new(sign[1], sign[2], sign[3]), CFrame = CFrame.lookAt(signAt, signAt + dir), Color = color(s, arch.Board), Tag = "NeonSign", Parent = model })
		for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
			m.Props.signFace(m, board, face, s.habitat.Name, m.Palette.SignText)
		end
	end

	local function againstWall(row: { number }, depth: number): (CFrame, number, number)
		local bearing, distance, side = row[1], row[2], row[3]
		local dir, across = Kit.direction(bearing), Kit.direction(bearing + 90)
		local spot = dir * distance + across * side * (halfLane - depth / 2 - 0.2)
		local base = Vector3.new(s.cx + spot.X, floor + g.LiftStuds, s.cz + spot.Z)
		return CFrame.lookAt(base, base - across * side), spot.X, spot.Z
	end
	local v = b.VendingStuds
	for index, row in b.Vending do
		local frame, x, z = againstWall(row, v[3])
		table.insert(s.obstacles, { X = x, Z = z, R = v[1] / 2, What = "a vending machine" })
		Kit.part({ Name = "Vending", Size = Vector3.new(v[1], v[2], v[3]), CFrame = frame * CFrame.new(0, v[2] / 2, 0), Color = color(s, "Neon.Cabinet"), Parent = model })
		Kit.part({ Name = "VendingFront", Size = Vector3.new(v[1] - 0.8, v[2] - 2.4, 0.2), CFrame = frame * CFrame.new(0, v[2] / 2 + 0.6, -v[3] / 2 - 0.1), Color = signs[index % #signs + 1], Material = Enum.Material.Neon, Decor = true, CastShadow = false, Parent = model })
		Kit.part({ Name = "VendingSlot", Size = Vector3.new(v[1] - 1.6, 0.8, 0.25), CFrame = frame * CFrame.new(0, 1, -v[3] / 2 - 0.12), Color = color(s, "Neon.Night"), Decor = true, CastShadow = false, Parent = model })
	end
	local c = b.CabinetStuds
	for index, row in b.Cabinets do
		local frame, x, z = againstWall(row, c[3])
		table.insert(s.obstacles, { X = x, Z = z, R = c[1] / 2, What = "a cabinet" })
		Kit.part({ Name = "Cabinet", Size = Vector3.new(c[1], c[2], c[3]), CFrame = frame * CFrame.new(0, c[2] / 2, 0), Color = color(s, "Neon.Cabinet"), Parent = model })
		Kit.part({ Name = "CabinetScreen", Size = Vector3.new(c[1] - 0.8, c[2] * 0.3, 0.2), CFrame = frame * CFrame.new(0, c[2] * 0.62, -c[3] / 2 - 0.1), Color = color(s, "Neon.Accent"), Material = Enum.Material.Neon, Decor = true, CastShadow = false, Parent = model })
		Kit.part({ Name = "CabinetMarquee", Size = Vector3.new(c[1], c[2] * 0.12, 0.3), CFrame = frame * CFrame.new(0, c[2] * 0.92, -c[3] / 2 - 0.15), Color = signs[index % #signs + 1], Material = Enum.Material.Neon, Decor = true, CastShadow = false, Parent = model })
		Kit.part({ Name = "CabinetPanel", Size = Vector3.new(c[1], 0.4, 1.2), CFrame = frame * CFrame.new(0, c[2] * 0.42, -c[3] / 2 - 0.6), Color = color(s, "Neon.Trim"), Decor = true, CastShadow = false, Parent = model })
	end
	model.Parent = s.folder
	return nestsAndPosts(s, b.Nests, b.GuardianPosts, true)
end

-- Hangar Nest: the painted yard between the two hangars, striped barriers north and south, a parked biplane, crates, a catwalk, a wind sock.
local function skyport(s: Site): { [string]: number }
	local m, kit, h, b = s.m, s.kit, s.h, s.build
	local Kit = m.Kit
	local model = Kit.static(kit:model("HangarYard", nil))
	local floor = ground(s, 0, 0)
	local radius = s.habitat.Radius
	local apron = b.Apron
	Kit.disc(s.cx, s.cz, apron.RadiusStuds, floor + apron.LiftStuds, 0.3, { Name = "Yard", Color = color(s, apron.Color), CastShadow = false, Parent = model })
	for bearing = 0, 350, 10 do
		h.arcBox(Kit, s.center, apron.RingRadiusStuds, bearing + 5, h.chord(apron.RingRadiusStuds, 10) * 0.6, apron.RingStuds, floor + apron.LiftStuds, 0.04, { Name = "YardRing", Color = color(s, apron.Ring), Decor = true, CastShadow = false, Parent = model })
	end
	local lineY = floor + apron.LiftStuds + 0.02
	Kit.beam(Vector3.new(s.cx - apron.RadiusStuds + 4, lineY, s.cz), Vector3.new(s.cx + apron.RadiusStuds - 4, lineY, s.cz), apron.LineStuds, 0.04, { Name = "TaxiLine", Color = color(s, apron.Line), Decor = true, CastShadow = false, Parent = model })
	Kit.beam(Vector3.new(s.cx, lineY, s.cz - apron.RadiusStuds + 4), Vector3.new(s.cx, lineY, s.cz), apron.LineStuds, 0.04, { Name = "TaxiLine", Color = color(s, apron.Line), Decor = true, CastShadow = false, Parent = model })

	local barrier = b.Barrier
	local tones = colors(s, barrier.Colors)
	local count = 0
	for _, arc in b.Arcs do
		local bearings = along({ arc }, radius, barrier.SegmentStuds)
		for index = 1, #bearings - 1 do
			count += 1
			local mid = (bearings[index] + bearings[index + 1]) / 2
			local length = h.chord(radius, bearings[index + 1] - bearings[index]) - 0.2
			h.arcBox(Kit, s.center, radius, mid, length, barrier.WidthStuds[1], floor, barrier.HeightStuds * 0.35, { Name = "Barrier", Color = tones[count % #tones + 1], Parent = model })
			h.arcBox(Kit, s.center, radius, mid, length, barrier.WidthStuds[2], floor + barrier.HeightStuds * 0.35, barrier.HeightStuds * 0.65, { Name = "Barrier", Color = tones[count % #tones + 1], Parent = model })
		end
	end

	local plane = b.Biplane
	local body, trim, dark = color(s, plane.Body), color(s, plane.Trim), color(s, plane.Dark)
	local px, pz = plane.At[1], plane.At[2]
	table.insert(s.obstacles, { X = px, Z = pz, R = plane.WingStuds[1] / 2, What = "the biplane" })
	local base = at(s, px, pz, plane.BodyLiftStuds)
	local frame = Kit.facing(base, plane.YawDeg) * CFrame.Angles(math.rad(7), 0, 0)
	local length = plane.LengthStuds
	local function piece(name: string, size: Vector3, offset: CFrame, tone: string, decor: boolean?)
		Kit.part({ Name = name, Size = size, CFrame = frame * offset, Color = tone, Decor = decor, CastShadow = not decor, Parent = model })
	end
	piece("Fuselage", Vector3.new(plane.BodyStuds[1], plane.BodyStuds[2], length * 0.7), CFrame.new(0, 0, -length * 0.05), body)
	Kit.wedge({ Name = "Tailcone", Size = Vector3.new(plane.BodyStuds[1], plane.BodyStuds[2], length * 0.3), CFrame = frame * CFrame.new(0, 0, length * 0.45), Color = body, Parent = model })
	piece("Stripe", Vector3.new(plane.BodyStuds[1] + 0.1, 0.5, length * 0.7), CFrame.new(0, 0.3, -length * 0.05), trim, true)
	piece("Cockpit", Vector3.new(plane.BodyStuds[1] - 0.8, 0.3, 3), CFrame.new(0, plane.BodyStuds[2] / 2, length * 0.05), dark, true)
	local nose = (frame * CFrame.new(0, 0, -length * 0.4)).Position
	Kit.rod(nose, nose + frame.LookVector * 2, plane.BodyStuds[2] * 1.05, { Name = "Cowl", Color = dark, Parent = model })
	local hub = nose + frame.LookVector * 2.3
	Kit.part({ Name = "Prop", Size = Vector3.new(plane.PropStuds[3], plane.PropStuds[2], plane.PropStuds[1]), CFrame = CFrame.lookAt(hub, hub + frame.LookVector) * CFrame.Angles(0, 0, math.rad(35)), Color = color(s, "Wood"), Decor = true, Parent = model })
	Kit.ball(hub + frame.LookVector * 0.3, 1.4, { Name = "Spinner", Color = trim, Decor = true, CastShadow = false, Parent = model })
	local wing = plane.WingStuds
	for tier = 0, 1 do
		local y = -plane.BodyStuds[2] / 2 + tier * plane.WingGapStuds
		piece("Wing", Vector3.new(wing[1] - tier * 2, wing[2], wing[3]), CFrame.new(0, y, -length * 0.18), if tier == 1 then body else trim)
	end
	for _, side in { -1, 1 } do
		for _, x in { wing[1] * 0.22, wing[1] * 0.42 } do
			local low = frame * Vector3.new(side * x, -plane.BodyStuds[2] / 2, -length * 0.18)
			local high = frame * Vector3.new(side * x, -plane.BodyStuds[2] / 2 + plane.WingGapStuds, -length * 0.18)
			Kit.rod(low, high, 0.35, { Name = "Strut", Color = dark, Decor = true, CastShadow = false, Parent = model })
		end
		local wheelAt = frame * Vector3.new(side * 1.8, -plane.BodyStuds[2] / 2 - plane.GearStuds, -length * 0.22)
		Kit.rod(wheelAt - frame.RightVector * 0.3, wheelAt + frame.RightVector * 0.3, plane.WheelStuds, { Name = "Wheel", Color = dark, Parent = model })
		Kit.rod(frame * Vector3.new(side * 0.8, -plane.BodyStuds[2] / 2, -length * 0.22), wheelAt, 0.3, { Name = "Gear", Color = dark, Decor = true, CastShadow = false, Parent = model })
	end
	piece("Stabilizer", Vector3.new(plane.TailStuds[1], plane.TailStuds[2], plane.TailStuds[3]), CFrame.new(0, 0.4, length * 0.52), trim)
	piece("Fin", Vector3.new(plane.FinStuds[1], plane.FinStuds[2], plane.FinStuds[3]), CFrame.new(0, plane.FinStuds[2] / 2 + 0.4, length * 0.55), body)

	for _, row in b.Crates do
		table.insert(s.obstacles, { X = row[1], Z = row[2], R = 3, What = "crates" })
		m.Props.crates(m, model, CFrame.new(at(s, row[1], row[2], apron.LiftStuds)) * CFrame.Angles(0, math.rad(row[3]), 0))
	end

	local walk = b.Catwalk
	local a, c = at(s, walk.From[1], walk.From[2]), at(s, walk.To[1], walk.To[2])
	local deckA, deckC = a + UP * walk.HeightStuds, Vector3.new(c.X, a.Y + walk.HeightStuds, c.Z)
	Kit.beam(deckA, deckC, walk.WidthStuds, 0.5, { Name = "CatwalkDeck", Color = color(s, walk.Deck), Material = Enum.Material.DiamondPlate, Parent = model })
	local across = UP:Cross(deckC - deckA).Unit
	local span = (deckC - deckA).Magnitude
	local posts = math.max(1, math.floor(span / walk.PostEveryStuds))
	for step = 0, posts do
		local top = deckA:Lerp(deckC, step / posts)
		for _, side in { -1, 1 } do
			local spot = top + across * side * (walk.WidthStuds / 2 - 0.4)
			Kit.column(Vector3.new(spot.X, a.Y, spot.Z), walk.HeightStuds, walk.PostStuds, { Name = "CatwalkPost", Color = color(s, walk.Frame), Parent = model })
			Kit.column(spot, walk.RailStuds, walk.PostStuds * 0.6, { Name = "RailPost", Color = color(s, walk.Frame), Decor = true, CastShadow = false, Parent = model })
		end
	end
	for _, side in { -1, 1 } do
		local offset = across * side * (walk.WidthStuds / 2 - 0.4) + UP * walk.RailStuds
		Kit.rod(deckA + offset, deckC + offset, 0.35, { Name = "CatwalkRail", Color = color(s, walk.Rail), Parent = model })
		Kit.rod(deckA + offset - UP * walk.RailStuds / 2, deckC + offset - UP * walk.RailStuds / 2, 0.25, { Name = "CatwalkRail", Color = color(s, walk.Frame), Decor = true, CastShadow = false, Parent = model })
	end
	local ladderFoot = a - (deckC - deckA).Unit * 1
	for _, side in { -1, 1 } do
		local x = across * side * walk.LadderStuds / 2
		Kit.rod(ladderFoot + x, ladderFoot + x + UP * (walk.HeightStuds + walk.RailStuds), 0.35, { Name = "Ladder", Color = color(s, walk.Rail), Parent = model })
	end
	for rung = 1, math.floor(walk.HeightStuds / 1.2) do
		local y = ladderFoot + UP * rung * 1.2
		Kit.rod(y - across * walk.LadderStuds / 2, y + across * walk.LadderStuds / 2, 0.25, { Name = "Rung", Color = color(s, walk.Frame), Parent = model })
	end

	local sock = b.Sock
	table.insert(s.obstacles, { X = sock.At[1], Z = sock.At[2], R = 1, What = "the wind sock" })
	local foot = at(s, sock.At[1], sock.At[2])
	Kit.column(foot, sock.HeightStuds, sock.PoleStuds, { Name = "SockPole", Color = color(s, "Sky.Steel"), Parent = model })
	local sockColors = colors(s, sock.Colors)
	local mouth = foot + UP * (sock.HeightStuds - 1)
	local blow = Kit.direction(60)
	for band = 1, sock.Bands do
		local t0, t1 = (band - 1) / sock.Bands, band / sock.Bands
		local d = sock.ConeStuds[1] + (sock.ConeStuds[2] - sock.ConeStuds[1]) * (t0 + t1) / 2
		local a0 = mouth + blow * sock.ConeStuds[3] * t0 - UP * t0 * 1.2
		local a1 = mouth + blow * sock.ConeStuds[3] * t1 - UP * t1 * 1.2
		Kit.rod(a0, a1, d, { Name = "Sock", Color = sockColors[(band - 1) % #sockColors + 1], Decor = true, CastShadow = false, Parent = model })
	end
	model.Parent = s.folder
	return nestsAndPosts(s, b.Nests, b.GuardianPosts)
end

-- The Caldera: lava pools in obsidian rims, basalt column clusters, glowing vents with embers, a ring of boulders open toward the stair.
local function ember(s: Site): { [string]: number }
	local m, kit, h, b = s.m, s.kit, s.h, s.build
	local Kit = m.Kit
	local model = Kit.static(kit:model("CalderaFloor", nil))
	local pool = b.Pool
	for _, row in b.Pools do
		table.insert(s.obstacles, { X = row[1], Z = row[2], R = row[3] + pool.RimStuds, What = "a lava pool" })
	end
	for _, row in b.Columns do
		table.insert(s.obstacles, { X = row[1], Z = row[2], R = b.Column.SpreadStuds + b.Column.DiameterStuds[2] / 2, What = "basalt columns" })
	end
	for _, row in b.Vents do
		table.insert(s.obstacles, { X = row[1], Z = row[2], R = b.Vent.BaseStuds[1] / 2, What = "a vent" })
	end

	for index, row in b.Pools do
		local x, z, r = row[1], row[2], row[3]
		local floor = ground(s, x, z)
		local middle = Vector3.new(s.cx + x, 0, s.cz + z)
		local rimRadius = r + pool.RimStuds / 2
		for bearing = 0, 360 - pool.SegmentDeg, pool.SegmentDeg do
			h.arcBox(Kit, middle, rimRadius, bearing + pool.SegmentDeg / 2, h.chord(rimRadius + pool.RimStuds / 2, pool.SegmentDeg), pool.RimStuds, floor - 0.4, pool.RimLiftStuds + 0.4, { Name = "LavaRim", Color = color(s, pool.Rim), Material = Enum.Material.Basalt, Parent = model })
		end
		local glow = Kit.disc(middle.X, middle.Z, r + 0.3, floor + pool.LiftStuds, 0.6, { Name = "Lava", Color = color(s, pool.Glow), Material = Enum.Material.Neon, CastShadow = false, Tag = pool.Tag, Parent = model })
		glow.CanTouch = true
		glow:SetAttribute("Pool", index)
		Kit.disc(middle.X, middle.Z, r * pool.CoreShare, floor + pool.LiftStuds + 0.02, 0.1, { Name = "LavaCore", Color = color(s, pool.Core), Material = Enum.Material.Neon, Decor = true, CastShadow = false, Parent = model })
		local light = Instance.new("PointLight")
		light.Color = Kit.color(color(s, pool.Glow))
		light.Range = math.min(pool.LightMaxStuds or 60, r * (pool.LightShare or 2.2))
		light.Brightness = pool.LightBrightness or 1.4
		light.Shadows = false
		light.Parent = glow
	end

	local spec = b.Column
	local random = Random.new(spec.Seed)
	local tones = colors(s, spec.Colors)
	for _, row in b.Columns do
		local x, z, count, tallest = row[1], row[2], row[3], row[4]
		for column = 1, count do
			local angle = random:NextNumber(0, 360)
			local reach = if column == 1 then 0 else random:NextNumber(spec.DiameterStuds[1], spec.SpreadStuds)
			local ox, oz = polar(angle, reach)
			local d = random:NextNumber(spec.DiameterStuds[1], spec.DiameterStuds[2])
			local height = tallest * (if column == 1 then 1 else random:NextNumber(0.35, 0.85))
			local base = at(s, x + ox, z + oz, -1)
			Kit.column(base, height + 1, d, { Name = "BasaltColumn", Color = tones[random:NextInteger(1, #tones)], Material = Enum.Material.Basalt, Parent = model })
			Kit.column(base + UP * (height + 1), 0.3, d - 0.3, { Name = "ColumnCap", Color = color(s, spec.Cap), Material = Enum.Material.Basalt, Decor = true, CastShadow = false, Parent = model })
		end
	end

	local vent = b.Vent
	for _, row in b.Vents do
		local base = at(s, row[1], row[2])
		h.rounded(Kit.part({ Name = "Vent", Size = Vector3.new(vent.BaseStuds[1], vent.BaseStuds[2] * 2, vent.BaseStuds[1]), CFrame = CFrame.new(base), Color = color(s, vent.Color), Material = Enum.Material.Basalt, Parent = model }))
		local mouth = Kit.ball(base + UP * (vent.BaseStuds[2] - 0.4), vent.MouthStuds, { Name = "VentMouth", Color = color(s, vent.Glow), Material = Enum.Material.Neon, Decor = true, CastShadow = false, Parent = model })
		local embers = Instance.new("ParticleEmitter")
		embers.Name = "Embers"
		embers.Rate = vent.Rate
		embers.Lifetime = NumberRange.new(vent.LifetimeSeconds[1], vent.LifetimeSeconds[2])
		embers.Speed = NumberRange.new(vent.SpeedStuds[1], vent.SpeedStuds[2])
		embers.SpreadAngle = Vector2.new(14, 14)
		embers.EmissionDirection = Enum.NormalId.Top
		embers.Size = NumberSequence.new(vent.SizeStuds, 0)
		embers.Color = ColorSequence.new(Kit.color(color(s, vent.Glow)), Kit.color(color(s, "Ember.Ash")))
		embers.LightEmission = 1
		embers.Parent = mouth
		local st = vent.Steam
		local steam = Instance.new("ParticleEmitter")
		steam.Name = "Steam"
		steam.Texture = st.Texture
		steam.Rate = st.Rate
		steam.Lifetime = NumberRange.new(st.LifetimeSeconds[1], st.LifetimeSeconds[2])
		steam.Speed = NumberRange.new(st.SpeedStuds[1], st.SpeedStuds[2])
		steam.Size = NumberSequence.new(st.SizeStuds[1], st.SizeStuds[2])
		steam.Transparency = NumberSequence.new(st.Transparency[1], st.Transparency[2])
		steam.Color = ColorSequence.new(Kit.color(color(s, st.Color)))
		steam.EmissionDirection = Enum.NormalId.Top
		steam.SpreadAngle = Vector2.new(10, 10)
		steam.RotSpeed = NumberRange.new(-20, 20)
		steam.Rotation = NumberRange.new(0, 360)
		steam.Parent = mouth
		-- A lamp under the steam: the critic found no vents at night (G12.4 round 4).
		local holder = Instance.new("Model")
		holder.Name = "VentGlow"
		local bulb = Kit.ball(mouth.Position, vent.MouthStuds * 0.6, { Name = "Bulb", Color = color(s, vent.Glow), Material = Enum.Material.Neon, Decor = true, CastShadow = false, Parent = holder })
		bulb:SetAttribute("NightColor", bulb.Color)
		local glow = Instance.new("PointLight")
		glow.Name = "Light"
		glow.Enabled = false
		glow.Shadows = false
		glow.Color = bulb.Color
		glow:SetAttribute("Range", vent.Light.Range)
		glow:SetAttribute("Brightness", vent.Light.Brightness)
		glow:SetAttribute("Pool", false)
		glow.Parent = bulb
		holder.PrimaryPart = bulb
		holder:AddTag("Lamp")
		holder.Parent = model
	end

	local rocks = b.Boulders
	local rockRandom = Random.new(rocks.Seed)
	local rockTones = colors(s, rocks.Colors)
	for _, bearing in along(arcsOf(b, rocks.RadiusStuds), rocks.RadiusStuds, rocks.EveryStuds) do
		local size = rockRandom:NextNumber(rocks.SizeStuds[1], rocks.SizeStuds[2])
		local x, z = polar(bearing, rocks.RadiusStuds + rockRandom:NextNumber(-1, 1))
		local height = size * rocks.SquashShare
		h.rounded(Kit.part({
			Name = "Boulder",
			Size = Vector3.new(size, height, size * rockRandom:NextNumber(0.7, 1)),
			CFrame = CFrame.new(at(s, x, z, height * 0.25)) * CFrame.Angles(0, math.rad(rockRandom:NextNumber(0, 360)), 0),
			Color = rockTones[rockRandom:NextInteger(1, #rockTones)],
			Material = Enum.Material.Basalt,
			Parent = model,
		}))
	end
	model.Parent = s.folder
	return nestsAndPosts(s, b.Nests, b.GuardianPosts)
end

-- Star Nursery: a cloud meadow of tufts and small flowers, star trees, crystal arches, a cloud hedge trimmed in gold with four ways in.
local function cloud(s: Site): { [string]: number }
	local m, kit, h, b = s.m, s.kit, s.h, s.build
	local Kit = m.Kit
	local model = Kit.static(kit:model("StarNursery", nil))
	local radius = s.habitat.Radius
	for _, row in b.StarTrees do
		table.insert(s.obstacles, { X = row[1], Z = row[2], R = 2, What = "a star tree" })
	end
	for _, row in b.Arches do
		local fx, fz = polar(row[3] + 90, row[4] / 2)
		table.insert(s.obstacles, { X = row[1] + fx, Z = row[2] + fz, R = b.Arch.FootStuds, What = "an arch foot" })
		table.insert(s.obstacles, { X = row[1] - fx, Z = row[2] - fz, R = b.Arch.FootStuds, What = "an arch foot" })
	end

	local tree = b.StarTree
	local crowns = colors(s, tree.Crown)
	for index, row in b.StarTrees do
		local x, z, height = row[1], row[2], row[3]
		local foot = at(s, x, z, -0.5)
		local lean = Kit.direction(index * 71) * tree.Bend
		local mid = foot + UP * height * 0.55 + lean * 0.4
		local top = foot + UP * height + lean
		Kit.rod(foot, mid, tree.TrunkStuds * 1.2, { Name = "StarTrunk", Color = color(s, tree.Bark), Parent = model })
		Kit.rod(mid, top, tree.TrunkStuds, { Name = "StarTrunk", Color = color(s, tree.Bark), Parent = model })
		for k, size in tree.CrownStuds do
			local offset = Kit.direction(index * 50 + k * 120) * (if k == 1 then 0 else size * 0.45)
			Kit.ball(top + offset + UP * (k - 1) * 1.6, size, { Name = "StarCrown", Color = crowns[(k - 1) % #crowns + 1], CanCollide = false, Tag = m.World.Canopy.Tag, Parent = model })
		end
		for star = 1, tree.Stars do
			local dir = Kit.direction(star * 360 / tree.Stars + index * 13)
			local spot = top + dir * tree.CrownStuds[1] * 0.48 + UP * ((star % 3) - 1) * 1.4
			Kit.ball(spot, tree.StarStuds, { Name = "Star", Color = color(s, tree.Star), Material = Enum.Material.Neon, Decor = true, CastShadow = false, Parent = model })
		end
		Kit.ball(top + UP * (tree.CrownStuds[1] * 0.5 + 1.8), tree.TopStuds, { Name = "TopStar", Color = color(s, tree.Star), Material = Enum.Material.Neon, Decor = true, CastShadow = false, Parent = model })
	end

	local arch = b.Arch
	local crystal = colors(s, arch.Colors)
	for index, row in b.Arches do
		local x, z, bearing, span, height = row[1], row[2], row[3], row[4], row[5]
		local base = at(s, x, z)
		local right = Kit.direction(bearing + 90)
		local function point(t: number): Vector3
			local angle = math.pi * t
			return base + right * (span / 2 * math.cos(angle)) + UP * (height * math.sin(angle))
		end
		for piece = 1, arch.Pieces do
			local a0, a1 = point((piece - 1) / arch.Pieces), point(piece / arch.Pieces)
			Kit.rod(a0, a1 + (a1 - a0).Unit * 0.4, arch.ThicknessStuds, { Name = "Crystal", Color = crystal[(piece + index) % #crystal + 1], Material = Enum.Material.Glass, Transparency = arch.Transparency, Parent = model })
			-- A bead at each joint: the square ends of the rods showed as seams round the bend.
			if piece < arch.Pieces then
				Kit.ball(a1, arch.ThicknessStuds * arch.JointShare, { Name = "CrystalJoint", Color = crystal[(piece + index + 1) % #crystal + 1], Material = Enum.Material.Glass, Transparency = arch.Transparency, Decor = true, Parent = model })
			end
		end
		for _, side in { -1, 1 } do
			local foot = base + right * side * span / 2
			h.rounded(Kit.part({ Name = "CrystalFoot", Size = Vector3.new(arch.FootStuds, arch.FootStuds * 0.8, arch.FootStuds), CFrame = CFrame.new(foot), Color = crystal[index % #crystal + 1], Material = Enum.Material.Glass, Transparency = arch.Transparency, Parent = model }))
		end
	end

	-- The meadow inside the hedge was the island's own white ground, so the nursery read as no place at all (loop pass 1):
	-- a lavender floor a little above the cloud, its edge lit, star specks in it.
	local floor = b.Floor
	if floor then
		local floorRadius = radius - floor.InsetStuds
		local top = ground(s, 0, 0) + floor.RiseStuds
		Kit.disc(s.cx, s.cz, floorRadius, top, floor.ThicknessStuds, { Name = "NurseryFloor", Color = color(s, floor.Color), Material = (Enum.Material :: any)[floor.Material or "SmoothPlastic"], Parent = model })
		-- Inlaid rings: one flat lavender plane filled half of the W30 frame (loop pass 2).
		for _, ring in floor.Rings or {} do
			local r = floorRadius * ring.Share
			local pieces = math.ceil(2 * math.pi * r / floor.RimEveryStuds)
			for step = 1, pieces do
				h.arcBox(Kit, s.center, r, (step - 0.5) * 360 / pieces, h.chord(r, 360 / pieces), ring.Studs, top, ring.ThickStuds, { Name = "FloorInlay", Color = color(s, ring.Color), Decor = true, CastShadow = false, Parent = model })
			end
		end
		local count = math.ceil(2 * math.pi * floorRadius / floor.RimEveryStuds)
		for step = 1, count do
			local bearing = (step - 0.5) * 360 / count
			h.arcBox(Kit, s.center, floorRadius, bearing, h.chord(floorRadius, 360 / count), floor.RimStuds[1], top, floor.RimStuds[2], { Name = "FloorRim", Color = color(s, floor.Rim), Material = Enum.Material.Neon, Decor = true, CastShadow = false, Parent = model })
		end
		local specks = Random.new(floor.Seed)
		for _ = 1, floor.Specks do
			local x, z = polar(specks:NextNumber(0, 360), math.sqrt(specks:NextNumber()) * (floorRadius - 3))
			Kit.ball(Vector3.new(s.cx + x, top + floor.SpeckStuds * 0.2, s.cz + z), floor.SpeckStuds, { Name = "Speck", Color = color(s, floor.Speck), Material = Enum.Material.Neon, Decor = true, CastShadow = false, Parent = model })
		end
	end

	local hedge = b.Hedge
	local hedgeRandom = Random.new(hedge.Seed)
	local tones = colors(s, hedge.Colors)
	local arcs = arcsOf(b, radius)
	for _, bearing in along(arcs, radius - 2, hedge.EveryStuds) do
		local size = hedgeRandom:NextNumber(hedge.SizeStuds[1], hedge.SizeStuds[2])
		local x, z = polar(bearing, radius - 2)
		Kit.ball(at(s, x, z, size * (0.5 - hedge.SinkShare)), size, { Name = "Hedge", Color = tones[hedgeRandom:NextInteger(1, #tones)], Parent = model })
	end
	for _, arc in arcs do
		local from, to = arc[1], arc[2]
		if to < from then
			to += 360
		end
		local count = math.max(1, math.ceil((to - from) / 6))
		local each = (to - from) / count
		for step = 1, count do
			local trimRadius = radius - 2 - hedge.SizeStuds[1] / 2
			h.arcBox(Kit, s.center, trimRadius, from + (step - 0.5) * each, h.chord(trimRadius, each), hedge.TrimStuds[2], ground(s, 0, 0), hedge.TrimStuds[1], { Name = "GoldTrim", Color = color(s, hedge.Trim), Material = Enum.Material.Metal, Decor = true, CastShadow = false, Tag = "NeonSign", Parent = model })
		end
	end

	for _, spec in { b.Tufts, b.Flowers } do
		local random = Random.new(spec.Seed)
		local palette = colors(s, spec.Colors)
		local placed, tries = 0, 0
		while placed < spec.Count and tries < spec.Count * 30 do
			tries += 1
			local x, z = polar(random:NextNumber(0, 360), math.sqrt(random:NextNumber()) * (radius - 12))
			if not pcall(check, s, x, z, "tuft") then
				continue
			end
			placed += 1
			local size = random:NextNumber(spec.SizeStuds[1], spec.SizeStuds[2])
			local sink = spec.SinkShare or 0.3
			Kit.ball(at(s, x, z, size * (0.5 - sink)), size, {
				Name = if spec == b.Tufts then "Tuft" else "Flower",
				Color = palette[random:NextInteger(1, #palette)],
				Decor = true,
				CastShadow = false,
				Parent = model,
			})
		end
	end
	model.Parent = s.folder
	return nestsAndPosts(s, b.Nests, b.GuardianPosts)
end

local builders: { [string]: (Site) -> { [string]: number } } = {
	hills = hills,
	neon = neon,
	skyport = skyport,
	ember = ember,
	cloud = cloud,
}

function FarHabitats.has(id: string): boolean
	return builders[id] ~= nil
end

function FarHabitats.ids(): { string }
	local list = {}
	for id in builders do
		table.insert(list, id)
	end
	return list
end

function FarHabitats.build(id: string, m: any, kit: any, h: Helpers, habitat: any, folder: Instance): { [string]: number }
	local far = m.World.HabitatBuild.Far
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local exclude: { Instance } = { folder }
	for _, name in { "Runtime", "Proxies" } do
		local found = workspace:FindFirstChild(name) or (workspace:FindFirstChild("World") and (workspace :: any).World:FindFirstChild(name))
		if found then
			table.insert(exclude, found)
		end
	end
	params.FilterDescendantsInstances = exclude
	local site: Site = {
		m = m,
		kit = kit,
		h = h,
		habitat = habitat,
		folder = folder,
		far = far,
		build = far[id],
		cx = habitat.Center[1],
		cz = habitat.Center[2],
		center = Vector3.new(habitat.Center[1], 0, habitat.Center[2]),
		obstacles = {},
		segments = {},
		params = params,
	}
	return builders[id](site)
end

return FarHabitats

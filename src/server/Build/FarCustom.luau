--!strict
-- The far district lots (Config/FarLots). Each builder takes BuildCity's lot and helpers, like CityCustom.
type Lot = any
type Helpers = { shell: (Lot) -> (), signBoard: (Lot, Vector3, number, number, string) -> Part }

local UP = Vector3.yAxis

local Far = {}

local terrainOnly = RaycastParams.new()
terrainOnly.FilterType = Enum.RaycastFilterType.Include
terrainOnly.FilterDescendantsInstances = { workspace.Terrain }

-- The built terrain under a point: generators run after BuildTerrain, and the roads' cuts are only in the voxels.
local function groundAt(x: number, z: number): number?
	local hit = workspace:Raycast(Vector3.new(x, 2000, z), Vector3.new(0, -4000, 0), terrainOnly)
	return if hit then hit.Position.Y else nil
end

local function turned(lot: Lot, x: number, y: number, z: number, deg: number): CFrame
	return lot.frame * CFrame.new(x, y, z) * CFrame.Angles(0, -math.rad(deg), 0)
end

local function sphere(part: BasePart)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
end

-- A name board on two posts, its label on both faces.
local function signPost(lot: Lot, sign: any, base: number)
	local size, post = sign.Size, sign.PostStuds
	lot.shapes({
		{ "rod", { sign.At[1] - size[1] * 0.35, 0, sign.At[2] }, { sign.At[1] - size[1] * 0.35, post[2], sign.At[2] }, post[1], "MetalDark" },
		{ "rod", { sign.At[1] + size[1] * 0.35, 0, sign.At[2] }, { sign.At[1] + size[1] * 0.35, post[2], sign.At[2] }, post[1], "MetalDark" },
		{ "box", { sign.At[1], post[2], sign.At[2] }, size, "SignBoard", { Name = "NameSign", Tag = "NeonSign", Label = "SignText" } },
	}, base)
end

local function lanterns(lot: Lot, list: { { number } }?, base: number)
	for _, spot in list or {} do
		lot.m.Props.lantern(lot.m, lot.model, lot.at(spot[1], base, spot[2]))
	end
end

-- A coin telescope on a post, its head tilted up toward the view it faces.
local function viewer(lot: Lot, frame: CFrame)
	local m, Kit = lot.m, lot.m.Kit
	local v = m.FarLots.Viewer
	local model = Kit.group("CoinViewer", lot.model)
	Kit.column(frame.Position, v.FootStuds[2], v.FootStuds[1], { Name = "Foot", Color = lot.color(v.Post), Parent = model })
	Kit.column(frame.Position, v.PostStuds[2], v.PostStuds[1], { Name = "Post", Color = lot.color(v.Post), Parent = model })
	local head = frame * CFrame.new(0, v.PostStuds[2] + v.HeadStuds[2] / 2, 0) * CFrame.Angles(math.rad(v.TiltDeg), 0, 0)
	Kit.part({ Name = "Head", Size = Vector3.new(v.HeadStuds[1], v.HeadStuds[2], v.HeadStuds[3]), CFrame = head, Color = lot.color(v.Color), Parent = model })
	for _, side in { -1, 1 } do
		local eye = head * Vector3.new(side * v.HeadStuds[1] * 0.25, v.HeadStuds[2] * 0.1, -v.HeadStuds[3] / 2)
		Kit.rod(eye, eye + head.LookVector * v.EyeStuds[2], v.EyeStuds[1], { Name = "Eye", Color = lot.color(v.Eye), Decor = true, Parent = model })
	end
end

-- Posts and bars along a straight run, the top bar a cap in its own color.
local function railRun(lot: Lot, a: Vector3, b: Vector3, r: any)
	local Kit = lot.m.Kit
	local length = (b - a).Magnitude
	local count = math.max(1, math.round(length / r.PostEveryStuds))
	for index = 0, count do
		Kit.column(a:Lerp(b, index / count), r.HeightStuds, r.PostStuds, { Name = "RailPost", Color = lot.color(r.Color), Parent = lot.model })
	end
	for bar = 1, r.Bars do
		local lift = UP * (r.HeightStuds * bar / (r.Bars + 1))
		Kit.rod(a + lift, b + lift, r.BarStuds, { Name = "RailBar", Color = lot.color(r.Color), Decor = true, Parent = lot.model })
	end
	local cap = UP * r.HeightStuds
	Kit.rod(a + cap, b + cap, r.BarStuds * 1.8, { Name = "RailCap", Color = lot.color(r.Cap or r.Color), Parent = lot.model })
end

local function pavingGrid(lot: Lot, grid: any)
	local rect = grid.Rect
	local y0, y1 = lot.top + grid.LiftStuds[1], lot.top + grid.LiftStuds[2]
	local x = rect[1] + grid.EveryStuds
	while x < rect[3] - 0.01 do
		lot.box(x - grid.LineStuds / 2, rect[2], x + grid.LineStuds / 2, rect[4], y0, y1, { Name = "PavingLine", Color = lot.color(grid.Color), Decor = true, CastShadow = false })
		x += grid.EveryStuds
	end
	local z = rect[2] + grid.EveryStuds
	while z < rect[4] - 0.01 do
		lot.box(rect[1], z - grid.LineStuds / 2, rect[3], z + grid.LineStuds / 2, y0 + grid.StepStuds, y1 + grid.StepStuds, { Name = "PavingLine", Color = lot.color(grid.Color), Decor = true, CastShadow = false })
		z += grid.EveryStuds
	end
end

local NEON = Enum.Material.Neon

local function paletteList(lot: Lot, path: string): { string }
	local value = lot.m.Palette
	for piece in string.gmatch(path, "[^%.]+") do
		value = value[tonumber(piece) or piece]
	end
	return value
end

-- Bulbs along a to b, numbered on from start for the chase; returns the next number.
local function chaseRun(lot: Lot, a: Vector3, b: Vector3, colors: { string }, start: number): number
	local m = lot.m
	local bulbs, neon = m.FarLots.Bulbs, m.FarLots.Neon
	local count = math.max(1, math.floor((b - a).Magnitude / bulbs.EveryStuds))
	for k = 0, count - 1 do
		local bulb = m.Kit.ball(a:Lerp(b, (k + 0.5) / count), bulbs.BulbStuds, {
			Name = "ChaseBulb",
			Color = lot.color(colors[(start + k) % #colors + 1]),
			Material = NEON,
			Decor = true,
			CastShadow = false,
			Tag = neon.ChaseTag,
			Parent = lot.model,
		})
		bulb:SetAttribute("Index", start + k)
	end
	return start + count
end

-- Bulbs round a w by h rectangle in the plane of frame (x across, y up).
local function chaseFrame(lot: Lot, frame: CFrame, w: number, h: number, colors: { string })
	local corners = {
		frame * Vector3.new(-w / 2, -h / 2, 0),
		frame * Vector3.new(w / 2, -h / 2, 0),
		frame * Vector3.new(w / 2, h / 2, 0),
		frame * Vector3.new(-w / 2, h / 2, 0),
	}
	local index = 0
	for k = 1, 4 do
		index = chaseRun(lot, corners[k], corners[k % 4 + 1], colors, index)
	end
end

-- An arcade cabinet standing on frame (its screen toward the frame's front).
local function cabinet(lot: Lot, frame: CFrame, index: number)
	local Kit = lot.m.Kit
	local c = lot.m.FarLots.Cabinet
	local model = Kit.group("Cabinet", lot.model)
	local function box(name: string, size: { number }, at: Vector3, color: string, extra: { [string]: any }?)
		local props: { [string]: any } = { Name = name, Size = Vector3.new(size[1], size[2], size[3]), CFrame = frame * CFrame.new(at), Color = lot.color(color), Parent = model }
		for key, value in extra or {} do
			props[key] = value
		end
		Kit.part(props)
	end
	local b, d, s, t = c.BodyStuds, c.DeckStuds, c.ScreenStuds, c.TopStuds
	box("CabinetBody", b, Vector3.new(0, b[2] / 2, 0), c.Body)
	box("CabinetDeck", d, Vector3.new(0, c.DeckY + d[2] / 2, -b[3] / 2 - d[3] / 2 + 0.2), c.Body)
	box("CabinetScreen", s, Vector3.new(0, c.ScreenY + s[2] / 2, -b[3] / 2 - s[3] / 2 + 0.1), c.Screens[index % #c.Screens + 1], { Material = NEON, Decor = true, CastShadow = false })
	box("CabinetTop", t, Vector3.new(0, b[2] + t[2] / 2, -0.1), c.Tops[index % #c.Tops + 1], { Material = NEON, Decor = true })
	local deckTop = c.DeckY + d[2]
	local front = -b[3] / 2 - d[3] / 2 + 0.2
	Kit.rod(frame * Vector3.new(-0.7, deckTop, front), frame * Vector3.new(-0.7, deckTop + 0.8, front), 0.25, { Name = "CabinetStick", Color = lot.color("MetalDark"), Decor = true, Parent = model })
	Kit.ball(frame * Vector3.new(-0.7, deckTop + 0.9, front), 0.5, { Name = "CabinetKnob", Color = lot.color("Neon.Pink"), Decor = true, Parent = model })
	for k, color in { "Neon.Yellow", "Neon.Lime" } do
		Kit.ball(frame * Vector3.new(0.3 + k * 0.5, deckTop, front), 0.4, { Name = "CabinetButton", Color = lot.color(color), Material = NEON, Decor = true, CastShadow = false, Parent = model })
	end
end

local function cabinets(lot: Lot, list: { { number } }?, base: number)
	for index, row in list or {} do
		cabinet(lot, turned(lot, row[1], base, row[2], row[3]), index)
	end
end

local function shellHeight(lot: Lot): number
	local defaults = lot.m.City.Shell
	return (lot.spec.GroundStoryStuds or defaults.GroundStoryStuds) + (math.max(1, lot.spec.Floors or lot.row.Floors or 1) - 1) * defaults.StoryStuds
end

-- Neon strips up a shell's two front corners.
local function frontCorners(lot: Lot, c: any)
	local body = lot.spec.Body
	local height = shellHeight(lot)
	for _, x in { body[1], body[3] } do
		lot.box(x - c.Studs / 2, body[2] - c.Studs / 2 - 0.2, x + c.Studs / 2, body[2] + c.Studs / 2 - 0.2, lot.top, lot.top + height + 1.4, { Name = "CornerNeon", Color = lot.color(c.Color), Material = NEON, Decor = true, CastShadow = false })
	end
end

-- A barrel vault in the lot frame: the arc runs across one axis (profile "z": across z, laid along x; "x": across x, laid along z) from a0 to a1, rising rise over y0.
-- Returns the arc's height at a point of the profile, for gables and boards.
local function vault(lot: Lot, profile: string, a0: number, a1: number, l0: number, l1: number, y0: number, rise: number, pieces: number, thickness: number, colorAt: (number) -> string): (number) -> number
	local Kit = lot.m.Kit
	local half = (a1 - a0) / 2
	local radius = (half * half + rise * rise) / (2 * rise)
	local middle = (a0 + a1) / 2
	local function height(c: number): number
		return y0 + math.sqrt(math.max(0, radius * radius - (c - middle) ^ 2)) - (radius - rise)
	end
	local length = l1 - l0
	local along = (l0 + l1) / 2
	for k = 0, pieces - 1 do
		local ca, cb = a0 + (a1 - a0) * k / pieces, a0 + (a1 - a0) * (k + 1) / pieces
		local ya, yb = height(ca), height(cb)
		local span = math.sqrt((cb - ca) ^ 2 + (yb - ya) ^ 2) + 0.15
		local angle = math.atan2(yb - ya, cb - ca)
		local frame
		local size
		if profile == "z" then
			frame = lot.frame * CFrame.new(along, (ya + yb) / 2, (ca + cb) / 2) * CFrame.Angles(-angle, 0, 0) * CFrame.new(0, -thickness / 2, 0)
			size = Vector3.new(length, thickness, span)
		else
			frame = lot.frame * CFrame.new((ca + cb) / 2, (ya + yb) / 2, along) * CFrame.Angles(0, 0, angle) * CFrame.new(0, -thickness / 2, 0)
			size = Vector3.new(span, thickness, length)
		end
		Kit.part({ Name = "Vault", Size = size, CFrame = frame, Color = lot.color(colorAt(k)), Parent = lot.model })
	end
	return height
end

-- The wall under a vault's end: one piece per vault piece from y0 up to the arc, at the end coordinate e (thickness t).
local function gable(lot: Lot, profile: string, a0: number, a1: number, pieces: number, e: number, t: number, y0: number, height: (number) -> number, color: string)
	for k = 0, pieces - 1 do
		local ca, cb = a0 + (a1 - a0) * k / pieces, a0 + (a1 - a0) * (k + 1) / pieces
		local top = math.min(height(ca), height(cb))
		if top - y0 < 0.1 then
			continue
		end
		if profile == "z" then
			lot.box(e - t / 2, ca, e + t / 2, cb, y0, top, { Name = "Gable", Color = lot.color(color) })
		else
			lot.box(ca, e - t / 2, cb, e + t / 2, y0, top, { Name = "Gable", Color = lot.color(color) })
		end
	end
end

-- A lamp hanging on a cord: the night switch (WorldFx) lights it and gives the nearest ones real light.
local function hangingLamp(lot: Lot, hook: Vector3, lamp: any)
	local Kit = lot.m.Kit
	local bulbAt = hook - Vector3.yAxis * (lamp.DropStuds + lamp.BulbStuds / 2)
	Kit.rod(hook, bulbAt, 0.12, { Name = "LampCord", Color = lot.color("MetalDark"), Decor = true, CastShadow = false, Parent = lot.model })
	local holder = Instance.new("Model")
	holder.Name = "HangingLamp"
	local bulb = Kit.ball(bulbAt, lamp.BulbStuds, { Name = "Bulb", Color = lot.color(lamp.Color), Decor = true, CastShadow = false, Parent = holder })
	local light = Instance.new("PointLight")
	light.Name = "Light"
	light.Enabled = false
	light.Shadows = false
	light:SetAttribute("Range", lamp.Range)
	light:SetAttribute("Brightness", lamp.Brightness)
	light.Parent = bulb
	holder.PrimaryPart = bulb
	holder:AddTag("Lamp")
	holder.Parent = lot.model
end

-- A wind sock on its pole, blowing along the frame's front with a slight droop.
local function windSock(lot: Lot, frame: CFrame)
	local Kit = lot.m.Kit
	local s = lot.m.FarLots.WindSock
	local model = Kit.group("WindSock", lot.model)
	Kit.column(frame.Position, s.PoleStuds[2], s.PoleStuds[1], { Name = "Pole", Color = lot.color(s.Pole), Parent = model })
	local mouth = frame.Position + Vector3.yAxis * (s.PoleStuds[2] - s.StartStuds / 2)
	local direction = (frame * CFrame.Angles(-math.rad(s.DroopDeg), 0, 0)).LookVector
	for k = 1, s.Pieces do
		local a = mouth + direction * (k - 1) * s.LengthStuds
		local b = a + direction * s.LengthStuds
		local d = s.StartStuds + (s.EndStuds - s.StartStuds) * (k - 0.5) / s.Pieces
		Kit.rod(a, b, d, { Name = "Sock", Color = lot.color(s.Colors[(k - 1) % #s.Colors + 1]), Decor = true, Parent = model })
	end
end

local function windSocks(lot: Lot, list: { { number } }?)
	for _, row in list or {} do
		windSock(lot, turned(lot, row[1], lot.top, row[2], row[3]))
	end
end

local function pathOf(lot: Lot, id: string): any
	local m = lot.m
	local paths = m.PathRoads.build(m.World, m.RoadPlan)
	local path = paths[id]
	assert(path, `FarCustom: no path road {id}`)
	return path
end

-- Hilltop Observatory: a round terrace with a rail, the white drum and dome with its slit and telescope, a portico, and a stone stair down the knoll to Redwood Road.
function Far.observatory(lot: Lot, _helpers: Helpers)
	local m, spec, Kit = lot.m, lot.spec, lot.m.Kit
	local top = lot.top
	local center = lot.at(0, 0, 0)
	local t = spec.Terrace
	Kit.disc(center.X, center.Z, t.RadiusStuds + t.EdgeStuds, top - 0.3, t.ThicknessStuds, { Name = "TerraceEdge", Color = lot.color(t.Edge), Parent = lot.model })
	lot.model.PrimaryPart = Kit.disc(center.X, center.Z, t.RadiusStuds, top, t.ThicknessStuds, { Name = "Terrace", Color = lot.color(t.Color), Parent = lot.model })

	local r = spec.Rail
	local railRadius = t.RadiusStuds - r.PostStuds
	local function onRing(deg: number, y: number): Vector3
		local a = math.rad(deg)
		return lot.at(math.sin(a) * railRadius, y, math.cos(a) * railRadius)
	end
	local function kept(deg: number): boolean
		return math.abs((deg % 360) - 180) >= r.GapDeg
	end
	for deg = 0, 359, r.PostEveryDeg do
		if not kept(deg) then
			continue
		end
		Kit.column(onRing(deg, top), r.HeightStuds, r.PostStuds, { Name = "RailPost", Color = lot.color(r.Color), Parent = lot.model })
		local nextDeg = deg + r.PostEveryDeg
		if kept(nextDeg) then
			for _, share in { 0.5, 1 } do
				local y = top + r.HeightStuds * share
				Kit.rod(onRing(deg, y), onRing(nextDeg, y), if share == 1 then r.BarStuds * 1.6 else r.BarStuds, { Name = "RailBar", Color = lot.color(r.Color), Decor = share < 1, Parent = lot.model })
			end
		end
	end

	local d = spec.Drum
	Kit.column(center + UP * (top - 0.2), d.HeightStuds, d.RadiusStuds * 2, { Name = "Drum", Color = lot.color(d.Color), Parent = lot.model })
	Kit.column(center + UP * (top - 0.2), d.BandStuds, d.RadiusStuds * 2 + 0.6, { Name = "DrumBand", Color = lot.color(d.Band), Parent = lot.model })
	local domeY = top + d.HeightStuds
	Kit.column(center + UP * (domeY - d.CorniceStuds / 2), d.CorniceStuds, d.RadiusStuds * 2 + 1.2, { Name = "Cornice", Color = lot.color(d.Cornice), Parent = lot.model })
	local ring = d.GlowRing
	Kit.column(center + UP * (domeY + d.CorniceStuds / 2 - ring.Studs - 0.05), ring.Studs, d.RadiusStuds * 2 + 1.4, { Name = "GlowRing", Color = lot.color(ring.Color), Tag = "NeonSign", Decor = true, CastShadow = false, Parent = lot.model })
	local dome = spec.Dome
	Kit.ball(center + UP * domeY, d.RadiusStuds * 2 - 0.2, { Name = "Dome", Color = lot.color(dome.Color), Parent = lot.model })
	local domeFrame = lot.frame * CFrame.new(0, domeY, 0)
	local radii = Vector3.one * (d.RadiusStuds - 0.1)
	local pieces = dome.SlitPieces
	for index = 1, pieces do
		local p0 = dome.SlitFromDeg + (90 - dome.SlitFromDeg) * (index - 1) / pieces
		local p1 = dome.SlitFromDeg + (90 - dome.SlitFromDeg) * index / pieces
		local a, na = Kit.onEllipsoid(domeFrame, radii, dome.SlitYawDeg, p0)
		local b, nb = Kit.onEllipsoid(domeFrame, radii, dome.SlitYawDeg, p1)
		local normal = (na + nb).Unit
		local middle = (a + b) / 2 + normal * 0.15
		-- Lit every night: the dome was the one dark shape on the skyline (Hills night, loop pass 2).
		local slit = Kit.part({
			Name = "Slit",
			Size = Vector3.new(dome.SlitWidthStuds, 0.6, (b - a).Magnitude + 0.3),
			CFrame = CFrame.lookAt(middle, middle + (b - a), normal),
			Color = lot.color(dome.Slit),
			Decor = true,
			Tag = "LitWindow",
			Parent = lot.model,
		})
		slit:SetAttribute("AlwaysLit", true)
	end
	local s = spec.Scope
	local inside, out = Kit.onEllipsoid(domeFrame, radii, dome.SlitYawDeg, s.PitchDeg)
	local from = domeFrame.Position:Lerp(inside, 0.35)
	local tip = inside + out * (s.LengthStuds * 0.45)
	Kit.rod(from, tip, s.DiameterStuds, { Name = "Telescope", Color = lot.color(s.Color), Parent = lot.model })
	Kit.rod(tip - out * 1.2, tip - out * 0.2, s.RingStuds, { Name = "TelescopeRing", Color = lot.color(s.Ring), Decor = true, Parent = lot.model })

	local door, portico = spec.Door, spec.Portico
	local face = -d.RadiusStuds
	lot.box(-door.WidthStuds / 2 - 0.8, face - 1.4, door.WidthStuds / 2 + 0.8, face + 1, top, top + door.HeightStuds + 0.8, { Name = "DoorFrame", Color = lot.color(door.Frame) })
	lot.box(-door.WidthStuds / 2, face - 1.6, door.WidthStuds / 2, face + 1, top, top + door.HeightStuds, { Name = "Door", Color = lot.color(door.Color) })
	local px = door.WidthStuds / 2 + 2.4
	local pz = face - portico.DepthStuds
	for _, side in { -1, 1 } do
		Kit.column(lot.at(side * px, top, pz), portico.HeightStuds, portico.ColumnStuds, { Name = "PorticoColumn", Color = lot.color(portico.Color), Parent = lot.model })
	end
	local roof = portico.RoofStuds
	lot.box(-roof[1] / 2, pz - 1.5, roof[1] / 2, face + 1, top + portico.HeightStuds, top + portico.HeightStuds + roof[2], { Name = "PorticoRoof", Color = lot.color(portico.Roof) })
	lot.box(-roof[1] / 2 + 1, pz - 1, roof[1] / 2 - 1, face + 1, top + portico.HeightStuds + roof[2], top + portico.HeightStuds + roof[2] * 2, { Name = "PorticoCap", Color = lot.color(portico.Color) })

	signPost(lot, spec.Sign, top)
	lanterns(lot, spec.Lanterns, top)
	for _, row in spec.Viewers do
		viewer(lot, turned(lot, row[1], top, row[2], row[3]))
	end

	-- The stair runs out along the front until it meets Redwood Road; each tread drops one rise only once the ground has fallen that far below it.
	local stair = spec.Stair
	local road = pathOf(lot, "hill_rd")
	local start = t.RadiusStuds + t.EdgeStuds
	local finish = stair.MaxStuds
	for reach = start, stair.MaxStuds do
		local p = lot.at(0, 0, -reach)
		local found = m.PathRoads.locate(road, p.X, p.Z)
		if found and found.Beyond == 0 and math.abs(found.Offset) <= road.Half + stair.RoadMarginStuds then
			finish = reach
			break
		end
	end
	local runs: { { number } } = {}
	local y = top
	local reach = start
	while reach < finish - 0.01 do
		local tread = math.min(stair.TreadStuds, finish - reach)
		local p = lot.at(0, 0, -(reach + tread / 2))
		local ground = groundAt(p.X, p.Z) or y
		if ground + 0.2 <= y - stair.RiseStuds then
			y -= stair.RiseStuds
		end
		local last = runs[#runs]
		if last and math.abs(last[3] - y) < 1e-6 then
			last[2] = reach + tread
			last[4] = math.min(last[4], ground)
		else
			table.insert(runs, { reach, reach + tread, y, ground })
		end
		reach += tread
	end
	local half = stair.WidthStuds / 2
	for _, run in runs do
		local bottom = math.min(run[4], run[3]) - stair.SinkStuds
		lot.box(-half, -run[2], half, -run[1], bottom, run[3], { Name = "Step", Color = lot.color(stair.Color) })
		lot.box(-half - stair.EdgeStuds, -run[2], -half, -run[1], bottom, run[3] + 0.3, { Name = "StepEdge", Color = lot.color(stair.Edge) })
		lot.box(half, -run[2], half + stair.EdgeStuds, -run[1], bottom, run[3] + 0.3, { Name = "StepEdge", Color = lot.color(stair.Edge) })
	end
	local spacing = stair.LampEveryStuds
	local along = start + spacing / 2
	while along < finish do
		local level = top
		for _, run in runs do
			if along >= run[1] and along <= run[2] then
				level = run[3]
			end
		end
		for _, side in { -1, 1 } do
			m.Props.lantern(m, lot.model, lot.at(side * (half + stair.EdgeStuds + 1.2), level, -along))
		end
		along += spacing
	end
	local foot = runs[#runs]
	local size = m.City.Shell.DoorPointStuds
	lot.tagPoint("DoorPoint", "DoorPoint", lot.at(0, foot[3] + size / 2, -(foot[2] - 2)), -lot.frame.LookVector, { Zone = lot.row.Zone })
	lot.model:SetAttribute("StairStuds", finish - start)
	lot.model:SetAttribute("StairBottomY", foot[3])
end

-- Bay Lookout: a paved deck on the rim with a rail on its three open sides, a coin telescope, benches, lanterns and its name board.
function Far.lookout(lot: Lot, _helpers: Helpers)
	local spec = lot.spec
	local top = lot.top
	pavingGrid(lot, spec.PavingGrid)
	local r = spec.Rail
	for _, run in r.Runs do
		railRun(lot, lot.at(run[1], top, run[2]), lot.at(run[3], top, run[4]), r)
	end
	local v = spec.Viewer.At
	viewer(lot, turned(lot, v[1], top, v[2], v[3]))
	lanterns(lot, spec.Lanterns, top)
	-- Bulbs strung between lanterns across the view: the deck read as bare tiles under two lamps at night (W19 night, loop pass 2).
	local f = spec.Festoon
	if f then
		local hang = top + lot.m.World.ParkProps.Lantern.HeightStuds - f.DropStuds
		for _, pair in f.Pairs do
			lot.m.Props.festoon(lot.m, lot.model, lot.at(pair[1], hang, pair[2]), lot.at(pair[3], hang, pair[4]), f)
		end
	end
	signPost(lot, spec.Sign, top)
end

-- One villa in its own frame (front -z): a stone plinth, one to three floors, a terracotta gable or a flat roof terrace, shuttered windows,
-- a door with a porch lamp, a garage, a balcony on each upper floor and a chimney. `kind` is one of the spec's Variants.
local function villa(lot: Lot, frame: CFrame, v: any, kind: any, wall: string, random: Random)
	local Kit = lot.m.Kit
	local model = Kit.group("Villa", lot.model)
	local bx, bz = kind.BodyStuds[1], kind.BodyStuds[2]
	local floors = kind.Floors
	local height = v.FloorStuds * floors
	local function box(name: string, size: Vector3, at: Vector3, color: string, props: { [string]: any }?): Part
		local p: { [string]: any } = props or {}
		p.Name = name
		p.Size = size
		p.CFrame = frame * CFrame.new(at)
		p.Color = lot.color(color)
		if p.Parent == nil then
			p.Parent = model
		end
		return Kit.part(p)
	end
	box("Plinth", Vector3.new(bx + 0.8, v.BaseStuds, bz + 0.8), Vector3.new(0, v.BaseStuds / 2 - 0.4, 0), v.Base)
	box("Body", Vector3.new(bx, height, bz), Vector3.new(0, height / 2, 0), wall)
	local roof = v.Roof
	local over = roof.OverhangStuds
	if kind.RoofKind == "flat" then
		local t = v.Terrace
		local thick, high = t.ParapetStuds[1], t.ParapetStuds[2]
		local deckY = height + roof.ThicknessStuds
		box("RoofSlab", Vector3.new(bx + 0.4, roof.ThicknessStuds, bz + 0.4), Vector3.new(0, height + roof.ThicknessStuds / 2, 0), t.Floor)
		for layer, rise in { { high, 0, t.Parapet }, { t.CopingStuds, high, t.Coping } } do
			local y = deckY + rise[2] + rise[1] / 2
			local coping = layer == 2
			local grow = if coping then 0.3 else 0
			local name = if coping then "Coping" else "Parapet"
			for _, side in { -1, 1 } do
				box(name, Vector3.new(bx + 0.4 + grow, rise[1], thick + grow), Vector3.new(0, y, side * (bz / 2 + 0.2 - thick / 2)), rise[3], { CastShadow = not coping })
				box(name, Vector3.new(thick + grow, rise[1], bz + 0.4 - thick * 2), Vector3.new(side * (bx / 2 + 0.2 - thick / 2), y, 0), rise[3], { CastShadow = not coping })
			end
		end
		lot.m.Props.umbrella(lot.m, model, frame * Vector3.new(-bx * t.UmbrellaAt[1], deckY, bz * t.UmbrellaAt[2]), lot.color(t.Umbrella))
		local l = t.LoungerStuds
		for _, side in { -1, 1 } do
			box("Lounger", Vector3.new(l[1], l[2], l[3]), Vector3.new(-bx * t.UmbrellaAt[1] + side * (l[1] + 0.8) / 2, deckY + l[2] / 2, bz * t.UmbrellaAt[2]), t.Lounger, { Decor = true })
		end
	else
		box("Eave", Vector3.new(bx + over * 2, roof.ThicknessStuds, bz + over * 2), Vector3.new(0, height + roof.ThicknessStuds / 2, 0), kind.Eave)
		for _, side in { -1, 1 } do
			local depth = bz / 2 + over
			Kit.wedge({
				Name = "Roof",
				Size = Vector3.new(bx + over * 2, roof.RiseStuds, depth),
				CFrame = frame * CFrame.new(0, height + roof.ThicknessStuds + roof.RiseStuds / 2, side * depth / 2) * CFrame.Angles(0, if side < 0 then 0 else math.pi, 0),
				Color = lot.color(kind.Roof),
				Parent = model,
			})
		end
		local ch = v.Chimney
		box("Chimney", Vector3.new(ch.Studs[1], ch.Studs[2], ch.Studs[3]), Vector3.new(bx * 0.28, height + ch.Studs[2] / 2 + roof.RiseStuds * 0.4, bz * 0.18), ch.Color)
	end

	local w = table.clone(v.Windows)
	w.Shutter = kind.Shutter
	local function window(face: string, along: number, sill: number)
		local out = w.ProudStuds / 2
		local at, size, shutterAxis
		if face == "front" or face == "back" then
			local z = if face == "front" then -bz / 2 - out else bz / 2 + out
			at = Vector3.new(along, sill + w.HeightStuds / 2, z)
			size = Vector3.new(w.WidthStuds, w.HeightStuds, w.ProudStuds)
			shutterAxis = Vector3.xAxis
		else
			local x = if face == "left" then -bx / 2 - out else bx / 2 + out
			at = Vector3.new(x, sill + w.HeightStuds / 2, along)
			size = Vector3.new(w.ProudStuds, w.HeightStuds, w.WidthStuds)
			shutterAxis = Vector3.zAxis
		end
		local pane = box("Window", size, at, "WindowDay", { CastShadow = false })
		pane:AddTag("LitWindow")
		for _, side in { -1, 1 } do
			local offset = shutterAxis * side * (w.WidthStuds / 2 + w.ShutterStuds / 2)
			local shutterSize = if shutterAxis == Vector3.xAxis
				then Vector3.new(w.ShutterStuds, w.HeightStuds, w.ProudStuds)
				else Vector3.new(w.ProudStuds, w.HeightStuds, w.ShutterStuds)
			box("Shutter", shutterSize, at + offset, w.Shutter, { Decor = true, CastShadow = false })
		end
	end
	-- Windows spaced EveryStuds apart, as many as the span holds, centred on it.
	local function spread(span: number): { number }
		local count = math.max(1, math.floor(span / w.EveryStuds))
		local list = {}
		for index = 1, count do
			table.insert(list, (index - (count + 1) / 2) * w.EveryStuds)
		end
		return list
	end
	for floor = 2, floors do
		local sill = (floor - 1) * v.FloorStuds + w.SillStuds
		for _, x in spread(bx) do
			window("front", x, sill)
			window("back", x, sill)
		end
		for _, face in { "left", "right" } do
			for _, z in spread(bz - w.EveryStuds) do
				window(face, z, sill)
			end
		end
	end
	for _, x in spread(bx - w.EveryStuds) do
		window("back", x, w.SillStuds)
	end
	for _, face in { "left", "right" } do
		window(face, 0, w.SillStuds)
	end

	local door = v.Door
	local doorX = -bx * kind.DoorShare
	box("DoorFrame", Vector3.new(door.WidthStuds + 1, door.HeightStuds + 0.6, 0.5), Vector3.new(doorX, (door.HeightStuds + 0.6) / 2, -bz / 2 - 0.2), door.Frame)
	box("Door", Vector3.new(door.WidthStuds, door.HeightStuds, 0.5), Vector3.new(doorX, door.HeightStuds / 2, -bz / 2 - 0.35), door.Color)
	local pointSize = lot.m.City.Shell.DoorPointStuds
	lot.tagPoint("DoorPoint", "DoorPoint", frame * Vector3.new(doorX, pointSize / 2, -bz / 2 - pointSize * 2), frame.LookVector, { Zone = lot.row.Zone })
	-- A front window fits beside the door only where the door sits near the middle (the wide one floor villa).
	local frontRoom = (doorX - door.WidthStuds / 2 - 1) - (-bx / 2 + 1)
	if frontRoom >= w.WidthStuds + w.ShutterStuds * 2 then
		window("front", -bx / 2 + 1 + frontRoom / 2, w.SillStuds)
	end

	-- A wall lantern beside the door on the side away from the garage (G12.4 round 1: the villas went dark at night).
	local porch = v.Porch
	local lamp = Kit.group("PorchLamp", model)
	local lampX = doorX - door.WidthStuds / 2 - porch.GapStuds
	local lampY = door.HeightStuds * porch.HeightShare
	local lampZ = -bz / 2 - porch.ArmStuds
	local bulbSize = porch.BoxStuds
	box("LampArm", Vector3.new(0.3, 0.3, porch.ArmStuds), Vector3.new(lampX, lampY + bulbSize[2] / 2 + 0.15, -bz / 2 - porch.ArmStuds / 2), "MetalDark", { Decor = true, CastShadow = false, Parent = lamp })
	box("LampCap", Vector3.new(bulbSize[1] + 0.3, 0.3, bulbSize[1] + 0.3), Vector3.new(lampX, lampY + bulbSize[2] / 2 + 0.15, lampZ), "MetalDark", { Decor = true, CastShadow = false, Parent = lamp })
	local bulb = box("Bulb", Vector3.new(bulbSize[1], bulbSize[2], bulbSize[1]), Vector3.new(lampX, lampY, lampZ), porch.Color, { Decor = true, CastShadow = false, Parent = lamp })
	local light = Instance.new("PointLight")
	light.Name = "Light"
	light.Enabled = false
	light.Shadows = false
	light:SetAttribute("Range", porch.Range)
	light:SetAttribute("Brightness", porch.Brightness)
	light.Parent = bulb
	lamp.PrimaryPart = bulb
	lamp:AddTag("Lamp")

	local garage = v.Garage
	local garageX = bx / 2 - garage.WidthStuds / 2 - 1.2
	box("GarageDoor", Vector3.new(garage.WidthStuds, garage.HeightStuds, 0.5), Vector3.new(garageX, garage.HeightStuds / 2, -bz / 2 - 0.3), garage.Color)
	box("GarageLintel", Vector3.new(garage.WidthStuds + 1, 0.8, 0.7), Vector3.new(garageX, garage.HeightStuds + 0.4, -bz / 2 - 0.3), "Hills.Terracotta", { Decor = true })
	local balcony = v.Balcony
	for floor = 2, floors do
		local by = (floor - 1) * v.FloorStuds
		box("Balcony", Vector3.new(balcony.WidthStuds, 0.6, balcony.DepthStuds), Vector3.new(0, by, -bz / 2 - balcony.DepthStuds / 2), balcony.Color)
		box("BalconyRail", Vector3.new(balcony.WidthStuds, 0.4, 0.4), Vector3.new(0, by + balcony.RailStuds, -bz / 2 - balcony.DepthStuds + 0.2), balcony.Color, { Decor = true })
		for index = 0, 4 do
			local x = -balcony.WidthStuds / 2 + 0.2 + index * (balcony.WidthStuds - 0.4) / 4
			box("BalconyPost", Vector3.new(0.3, balcony.RailStuds, 0.3), Vector3.new(x, by + balcony.RailStuds / 2, -bz / 2 - balcony.DepthStuds + 0.2), balcony.Color, { Decor = true })
		end
	end
	if random:NextNumber() < 0.6 then
		for _, side in { -1, 1 } do
			lot.m.Props.bush(lot.m, model, frame * Vector3.new(side * (bx / 2 - 2), 0, -bz / 2 - 2.4), random:NextInteger(1, 999))
		end
	end
	return model
end

-- Hillside Villas: a lane through the lot joined to Redwood Road, a row of villas on each side facing it, driveways, hedges and trees.
function Far.villas(lot: Lot, _helpers: Helpers)
	local m, spec, Kit = lot.m, lot.spec, lot.m.Kit
	local top = lot.top
	local random = Random.new(spec.Seed)
	local lane = spec.Lane
	local half = lane.WidthStuds / 2
	lot.box(lane.FromX - lane.EdgeStuds, lane.Z - half - lane.EdgeStuds, lane.ToX + lane.EdgeStuds, lane.Z + half + lane.EdgeStuds, top - lane.ThicknessStuds - 0.05, top - 0.05, { Name = "LaneEdge", Color = lot.color(lane.Edge), CastShadow = false })
	lot.model.PrimaryPart = lot.box(lane.FromX, lane.Z - half, lane.ToX, lane.Z + half, top - lane.ThicknessStuds, top, { Name = "Lane", Color = lot.color(lane.Color), CastShadow = false })
	local c = spec.Connector
	local from = lot.at(c.FromX, top, lane.Z)
	local to = Vector3.new(c.To[1], top, c.To[2])
	Kit.beam(from - UP * (lane.ThicknessStuds / 2), to - UP * (lane.ThicknessStuds / 2), lane.WidthStuds, lane.ThicknessStuds, { Name = "Connector", Color = lot.color(lane.Color), CastShadow = false, Parent = lot.model })

	local v = spec.Villa
	local hedge = v.Hedge
	local kinds = v.Variants
	for rowIndex, row in spec.Rows do
		for index, x in spec.X do
			local frame = turned(lot, x, top, row.Z, row.Deg)
			-- The rows start two variants apart, so no villa faces its twin across the lane.
			local kind = kinds[(index + (rowIndex - 1) * 2 - 1) % #kinds + 1]
			villa(lot, frame, v, kind, kind.Wall, random)
			-- The driveway runs from the garage to the lane's edge.
			local garageX = kind.BodyStuds[1] / 2 - v.Garage.WidthStuds / 2 - 1.2
			local doorFront = frame * Vector3.new(garageX, 0, -kind.BodyStuds[2] / 2)
			local edgeZ = lane.Z + (if row.Z < lane.Z then -half else half)
			local laneSide = lot.frame:PointToObjectSpace(doorFront)
			local a = lot.at(laneSide.X, top, laneSide.Z)
			local b = lot.at(laneSide.X, top, edgeZ)
			Kit.beam(a - UP * 0.3, b - UP * 0.3, v.DriveStuds, 0.6, { Name = "Driveway", Color = lot.color("Hills.Stone"), CastShadow = false, Parent = lot.model })
			-- Hedges along the yard's two sides, short of the lane.
			for _, side in { -1, 1 } do
				local hx = x + side * 18
				local z0 = if row.Z < lane.Z then row.Z - kind.BodyStuds[2] / 2 else edgeZ + 2
				local z1 = if row.Z < lane.Z then edgeZ - 2 else row.Z + kind.BodyStuds[2] / 2
				lot.box(hx - hedge.WidthStuds / 2, z0, hx + hedge.WidthStuds / 2, z1, top, top + hedge.HeightStuds, { Name = "Hedge", Color = lot.color(hedge.Color) })
			end
		end
	end
	for index, tree in spec.Trees do
		m.Props.tree(m, lot.model, lot.at(tree[1], top, tree[2]), 401 + index)
	end
	lanterns(lot, spec.Lanterns, top)
end

-- Terrace Vineyard: level stone terraces step up the slope, each carrying rows of vines on posts with grapes, clear of Redwood Road.
function Far.vineyard(lot: Lot, _helpers: Helpers)
	local m, spec, Kit = lot.m, lot.spec, lot.m.Kit
	local random = Random.new(spec.Seed)
	local road = pathOf(lot, "hill_rd")
	local function clear(x: number, z: number): boolean
		local p = lot.at(x, 0, z)
		local found = m.PathRoads.locate(road, p.X, p.Z)
		return not (found and found.Beyond == 0 and math.abs(found.Offset) <= road.Half + spec.RoadClearStuds)
	end
	local t, vines = spec.Terrace, spec.Vines
	local count = math.floor(lot.hd * 2 / t.WidthStuds)
	local x0, x1 = -lot.hw + t.EndInsetStuds, lot.hw - t.EndInsetStuds
	for index = 1, count do
		local za = -lot.hd + (index - 1) * t.WidthStuds
		local zb = za + t.WidthStuds
		-- The terrace is level at the ground of its high (back) edge; its front face is the retaining wall down to the slope.
		local high, low = -math.huge, math.huge
		for _, x in { x0, 0, x1 } do
			for _, z in { za, zb } do
				local p = lot.at(x, 0, z)
				local g = groundAt(p.X, p.Z)
				if g then
					high = math.max(high, g)
					low = math.min(low, g)
				end
			end
		end
		if high == -math.huge or not clear(0, (za + zb) / 2) then
			continue
		end
		local surface = high + t.LiftStuds
		local terrace = lot.box(x0, za, x1, zb, low - t.SinkStuds, surface, { Name = "Terrace", Color = lot.color(t.Color) })
		if index == 1 then
			lot.model.PrimaryPart = terrace
		end
		lot.box(x0 - 0.3, za - 0.3, x1 + 0.3, za + t.CapStuds, surface, surface + t.CapStuds, { Name = "TerraceCap", Color = lot.color(t.Cap) })
		for row = 1, vines.RowsPerTerrace do
			local z = za + vines.InsetStuds + (row - 1) * (t.WidthStuds - vines.InsetStuds * 2) / math.max(1, vines.RowsPerTerrace - 1)
			local rowFrom, rowTo = x0 + 3, x1 - 3
			local posts = math.max(1, math.round((rowTo - rowFrom) / vines.PostEveryStuds))
			local post = vines.PostStuds
			for k = 0, posts do
				local x = rowFrom + (rowTo - rowFrom) * k / posts
				Kit.column(lot.at(x, surface, z), post[2], post[1], { Name = "VinePost", Color = lot.color(vines.Post), Parent = lot.model })
			end
			local canopy = vines.Canopy
			lot.box(rowFrom, z - canopy[1] / 2, rowTo, z + canopy[1] / 2, surface + post[2] - canopy[2], surface + post[2] - 0.2, {
				Name = "Vines",
				Color = lot.color(if (index + row) % 2 == 0 then canopy[3] else vines.CanopyDark),
				Decor = true,
			})
			local wireY = surface + post[2] - 0.1
			Kit.rod(lot.at(rowFrom, wireY, z), lot.at(rowTo, wireY, z), vines.WireStuds, { Name = "VineWire", Color = lot.color("MetalDark"), Decor = true, CastShadow = false, Parent = lot.model })
			for _ = 1, vines.Grapes do
				local x = rowFrom + random:NextNumber() * (rowTo - rowFrom)
				local side = if random:NextNumber() < 0.5 then -1 else 1
				local grape = Kit.part({
					Name = "Grapes",
					Size = Vector3.new(vines.GrapeStuds, vines.GrapeStuds * 1.4, vines.GrapeStuds),
					CFrame = CFrame.new(lot.at(x, surface + post[2] - canopy[2] - vines.GrapeStuds * 0.4, z + side * (canopy[1] / 2 - 0.1))),
					Color = lot.color(vines.Grape),
					Decor = true,
					CastShadow = false,
					Parent = lot.model,
				})
				sphere(grape)
			end
		end
	end
end

-- Arcade Tower: the arcade hall (a shell), the tower on its roof with ribbon windows, neon corners and bands, the pixel sign over the name board, a stepped crown and mast.
function Far.arcadeTower(lot: Lot, helpers: Helpers)
	local m, spec, Kit = lot.m, lot.spec, lot.m.Kit
	local top = lot.top
	pavingGrid(lot, spec.PavingGrid)
	helpers.shell(lot)
	cabinets(lot, spec.Cabinets, top + 0.1)
	lanterns(lot, spec.Lanterns, top)

	local base = top + shellHeight(lot)
	local t = spec.Tower
	local b = t.Body
	local y1 = base + t.HeightStuds
	lot.box(b[1], b[2], b[3], b[4], base - 0.2, y1, { Name = "TowerBody", Color = lot.color(t.Wall) })
	local p = spec.Pixels
	local pitch = p.PixelStuds + p.GapStuds
	local w, h = p.Columns * pitch + p.GapStuds, p.Rows * pitch + p.GapStuds
	local boardY0 = base + p.BottomStuds
	local boardY1 = boardY0 + h
	local face = b[2]

	local ribbon = t.Ribbon
	local function pane(x0: number, z0: number, x1: number, z1: number, y0: number, yb: number)
		local part = lot.box(x0, z0, x1, z1, y0, yb, { Name = "Window", Color = lot.color("WindowDay"), CastShadow = false })
		part:AddTag("LitWindow")
		part:SetAttribute("AlwaysLit", true)
	end
	local y = base
	while y + ribbon.HeadStuds <= y1 - 1 do
		local ya, yb = y + ribbon.SillStuds, y + ribbon.HeadStuds
		local inX0, inX1 = b[1] + ribbon.MarginStuds, b[3] - ribbon.MarginStuds
		local inZ0, inZ1 = b[2] + ribbon.MarginStuds, b[4] - ribbon.MarginStuds
		if yb < boardY0 - 1 or ya > boardY1 + p.FrameStuds + 2 then
			pane(inX0, face - ribbon.ProudStuds, inX1, face, ya, yb)
		end
		pane(inX0, b[4], inX1, b[4] + ribbon.ProudStuds, ya, yb)
		pane(b[1] - ribbon.ProudStuds, inZ0, b[1], inZ1, ya, yb)
		pane(b[3], inZ0, b[3] + ribbon.ProudStuds, inZ1, ya, yb)
		y += ribbon.EveryStuds
	end
	local corner = t.Corner
	for _, x in { b[1], b[3] } do
		for _, z in { b[2], b[4] } do
			lot.box(x - corner.Studs / 2, z - corner.Studs / 2, x + corner.Studs / 2, z + corner.Studs / 2, base, y1, { Name = "CornerNeon", Color = lot.color(corner.Color), Material = NEON, Decor = true, CastShadow = false })
		end
	end
	local bands = t.Bands
	local band = 0
	local by = base + bands.EveryStuds
	while by < y1 - 1 do
		band += 1
		local out = bands.ProudStuds
		lot.box(b[1] - out, b[2] - out, b[3] + out, b[4] + out, by - bands.Studs / 2, by + bands.Studs / 2, {
			Name = "NeonBand",
			Color = lot.color(bands.Colors[(band - 1) % #bands.Colors + 1]),
			Material = NEON,
			Decor = true,
			CastShadow = false,
		})
		by += bands.EveryStuds
	end

	-- The pixel sign: tiles on a dark back, waves ring out from its middle (NeonFx).
	local tiles = paletteList(lot, m.FarLots.Neon.Tiles)
	local backZ = face - p.BackStuds
	lot.box(-w / 2, backZ, w / 2, face, boardY0, boardY1, { Name = "PixelBack", Color = lot.color(p.Back) })
	local fs = p.FrameStuds
	for _, edge in { { -w / 2 - fs, boardY0 - fs, w / 2 + fs, boardY0 }, { -w / 2 - fs, boardY1, w / 2 + fs, boardY1 + fs }, { -w / 2 - fs, boardY0, -w / 2, boardY1 }, { w / 2, boardY0, w / 2 + fs, boardY1 } } do
		lot.box(edge[1], backZ - 0.3, edge[3], face, edge[2], edge[4], { Name = "PixelFrame", Color = lot.color(p.Frame), Material = NEON, Decor = true, CastShadow = false })
	end
	for col = 1, p.Columns do
		for row = 1, p.Rows do
			local cx = -w / 2 + p.GapStuds / 2 + (col - 0.5) * pitch
			local cy = boardY0 + p.GapStuds / 2 + (row - 0.5) * pitch
			local dc, dr = col - (p.Columns + 1) / 2, row - (p.Rows + 1) / 2
			local wave = math.floor(math.sqrt(dc * dc + dr * dr))
			local tile = lot.box(cx - p.PixelStuds / 2, backZ - 0.3, cx + p.PixelStuds / 2, backZ, cy - p.PixelStuds / 2, cy + p.PixelStuds / 2, {
				Name = "Pixel",
				Color = lot.color(tiles[wave % #tiles + 1]),
				Material = NEON,
				Decor = true,
				CastShadow = false,
				Tag = m.FarLots.Neon.TileTag,
			})
			tile:SetAttribute("Wave", wave)
		end
	end
	chaseFrame(lot, lot.frame * CFrame.new(0, (boardY0 + boardY1) / 2, backZ - 0.6), w + fs * 2 + 1.2, h + fs * 2 + 1.2, { "Neon.Yellow" })
	local nb = spec.NameBoard
	local size = nb.Size
	local nameY = base + nb.BottomStuds
	lot.shapes({ { "box", { 0, nameY - top, face - size[3] / 2 }, size, "SignBoard", { Name = "NameSign", Tag = "NeonSign", Label = "SignText" } } }, top)
	chaseFrame(lot, lot.frame * CFrame.new(0, nameY + size[2] / 2, face - size[3] - 0.3), size[1] + 1, size[2] + 1, { "Neon.Accent", "Neon.Pink" })

	local cy = y1
	for _, tier in spec.Crown do
		local half = tier[1] / 2
		lot.box(-half, -half, half, half, cy, cy + tier[2], { Name = "Crown", Color = lot.color(tier[3]), Material = if tier[4] then NEON else nil })
		cy += tier[2]
	end
	local mast = spec.Mast
	Kit.rod(lot.at(0, cy, 0), lot.at(0, cy + mast.HeightStuds, 0), mast.Studs, { Name = "Mast", Color = lot.color(mast.Color), Parent = lot.model })
	Kit.ball(lot.at(0, cy + mast.HeightStuds + mast.Ball * 0.35, 0), mast.Ball, { Name = "MastBall", Color = lot.color(mast.BallColor), Material = NEON, Decor = true, CastShadow = false, Parent = lot.model })
end

-- Pixel Plaza: a framed floor of light up tiles (waves run across it, NeonFx), the giant joystick in its middle, cabinets, benches and the name board.
function Far.pixelPlaza(lot: Lot, _helpers: Helpers)
	local m, spec, Kit = lot.m, lot.spec, lot.m.Kit
	local top = lot.top
	pavingGrid(lot, spec.PavingGrid)
	local f = spec.Floor
	local r = f.Rect
	local pitch = f.TileStuds + f.GapStuds
	local cols = math.floor((r[3] - r[1]) / pitch)
	local rows = math.floor((r[4] - r[2]) / pitch)
	local x0 = (r[1] + r[3]) / 2 - cols * pitch / 2
	local z0 = (r[2] + r[4]) / 2 - rows * pitch / 2
	local floorTop = top + f.LiftStuds
	lot.model.PrimaryPart = lot.box(x0 - f.FrameStuds, z0 - f.FrameStuds, x0 + cols * pitch + f.FrameStuds, z0 + rows * pitch + f.FrameStuds, top - 0.2, floorTop, { Name = "FloorFrame", Color = lot.color(f.Frame), CastShadow = false })
	local tiles = paletteList(lot, m.FarLots.Neon.Tiles)
	local keep = f.Keep
	for col = 1, cols do
		for row = 1, rows do
			local cx, cz = x0 + (col - 0.5) * pitch, z0 + (row - 0.5) * pitch
			if math.sqrt((cx - keep[1]) ^ 2 + (cz - keep[2]) ^ 2) < keep[3] then
				continue
			end
			local half = f.TileStuds / 2
			local tile = lot.box(cx - half, cz - half, cx + half, cz + half, floorTop - 0.05, floorTop + 0.05, {
				Name = "FloorTile",
				Color = lot.color(tiles[(col + row) % #tiles + 1]),
				Material = NEON,
				CastShadow = false,
				Tag = m.FarLots.Neon.TileTag,
			})
			tile:SetAttribute("Wave", col + row)
		end
	end

	local j = spec.Joystick
	local jb, jp = j.Base, j.Plate
	local baseTop = floorTop + jb[2]
	lot.box(-jb[1] / 2, -jb[3] / 2, jb[1] / 2, jb[3] / 2, floorTop, baseTop, { Name = "JoystickBase", Color = lot.color(jb[4]) })
	lot.box(-jp[1] / 2, -jp[3] / 2, jp[1] / 2, jp[3] / 2, baseTop, baseTop + jp[2], { Name = "JoystickPlate", Color = lot.color(jp[4]), Material = NEON })
	local plateTop = baseTop + jp[2]
	local tip = lot.at(j.Tip[1], top + j.Tip[2], j.Tip[3])
	Kit.column(lot.at(j.Root[1], plateTop, j.Root[2]), 0.8, j.StickStuds * 2.2, { Name = "JoystickBoot", Color = lot.color(j.Stick), Parent = lot.model })
	Kit.rod(lot.at(j.Root[1], plateTop, j.Root[2]), tip, j.StickStuds, { Name = "JoystickStick", Color = lot.color(j.Stick), Parent = lot.model })
	Kit.ball(tip, j.Ball, { Name = "JoystickBall", Color = lot.color(j.BallColor), Parent = lot.model })
	for _, button in j.Buttons do
		Kit.column(lot.at(button[1], plateTop, button[2]), 0.9, button[3], { Name = "JoystickButton", Color = lot.color(button[4]), Material = NEON, Parent = lot.model })
	end
	cabinets(lot, spec.Cabinets, top)
	lanterns(lot, spec.Lanterns, top)
	signPost(lot, spec.Sign, top)
end

-- Claw Palace: the hall (a shell) with a giant claw machine for a front: base with chute and stick, a glass case of prize capsules, the claw on its gantry, the lit marquee.
function Far.clawPalace(lot: Lot, helpers: Helpers)
	local spec, Kit = lot.spec, lot.m.Kit
	local top = lot.top
	pavingGrid(lot, spec.PavingGrid)
	helpers.shell(lot)
	cabinets(lot, spec.Cabinets, top + 0.1)
	frontCorners(lot, spec.Corners)
	lanterns(lot, spec.Lanterns, top)

	local mc = spec.Machine
	local xa, xb, za, zb = mc.X[1], mc.X[2], mc.Z[1], mc.Z[2]
	local baseTop = top + mc.BaseStuds
	local caseTop = baseTop + mc.CaseStuds
	local body = lot.color(mc.Body)
	lot.box(xa, za, xb, zb, top, baseTop, { Name = "MachineBase", Color = body })
	lot.box(xa + 1.5, za - 0.3, xb - 1.5, za, top + 1, baseTop - 1.2, { Name = "MachinePanel", Color = lot.color(mc.Panel) })
	local chute = mc.Chute
	lot.box(xb - 3 - chute[1], za - 0.6, xb - 3, za - 0.3, top + 1.6, top + 1.6 + chute[2], { Name = "PrizeChute", Color = lot.color("Neon.Cabinet") })
	chaseFrame(lot, lot.frame * CFrame.new(xb - 3 - chute[1] / 2, top + 1.6 + chute[2] / 2, za - 0.9), chute[1] + 1, chute[2] + 1, { "Neon.Accent" })
	local st = mc.Stick
	lot.box(xa + 2, za - 3, xa + 12, za, baseTop - 2.4, baseTop - 1.2, { Name = "MachineLedge", Color = body })
	local stickFoot = lot.at(xa + st.At, baseTop - 1.2, za - 1.5)
	Kit.rod(stickFoot, stickFoot + Vector3.yAxis * 2.4, st.Studs, { Name = "MachineStick", Color = lot.color("MetalDark"), Parent = lot.model })
	Kit.ball(stickFoot + Vector3.yAxis * 2.6, st.Ball, { Name = "MachineKnob", Color = lot.color(st.BallColor), Material = NEON, Parent = lot.model })
	Kit.column(lot.at(xa + st.At + 3, baseTop - 1.2, za - 1.5), 0.5, 1.8, { Name = "MachineButton", Color = lot.color("Neon.Lime"), Material = NEON, Parent = lot.model })

	local post = mc.PostStuds
	for _, x in { xa + post / 2, xb - post / 2 } do
		for _, z in { za + post / 2, zb - post / 2 } do
			Kit.column(lot.at(x, baseTop, z), mc.CaseStuds, post, { Name = "CasePost", Color = lot.color(mc.Post), Material = NEON, Parent = lot.model })
		end
	end
	local glass = { Name = "CaseGlass", Color = lot.color(mc.Pane), Transparency = mc.PaneShare, CastShadow = false }
	lot.box(xa + post, za + 0.2, xb - post, za + 0.5, baseTop, caseTop - 0.8, table.clone(glass))
	lot.box(xa + 0.2, za + post, xa + 0.5, zb - post, baseTop, caseTop - 0.8, table.clone(glass))
	lot.box(xb - 0.5, za + post, xb - 0.2, zb - post, baseTop, caseTop - 0.8, table.clone(glass))
	lot.box(xa, za, xb, zb, caseTop - 0.8, caseTop, { Name = "CaseRoof", Color = body })
	lot.box(xa + 0.6, za + 0.6, xb - 0.6, zb - 0.2, baseTop, baseTop + 0.4, { Name = "PrizeFloor", Color = lot.color(mc.Panel) })

	local prizes = mc.Prizes
	local random = Random.new(prizes.Seed)
	local floorY = baseTop + 0.4
	for index = 1, prizes.Count do
		local d = random:NextNumber(prizes.Studs[1], prizes.Studs[2])
		local x = random:NextNumber(xa + 2 + d / 2, xb - 2 - d / 2)
		local z = random:NextNumber(za + 1.2 + d / 2, zb - 1 - d / 2)
		local layer = if index > prizes.Count * 0.6 then 1 else 0
		local at = lot.at(x, floorY + d / 2 + layer * d * 0.6, z)
		local tilt = CFrame.Angles(random:NextNumber(-0.5, 0.5), random:NextNumber(0, math.pi * 2), random:NextNumber(-0.5, 0.5))
		local frame = CFrame.new(at) * tilt
		local color = prizes.Colors[(index - 1) % #prizes.Colors + 1]
		local shell = Kit.part({ Name = "Prize", Size = Vector3.new(d, d * 1.15, d), CFrame = frame, Color = lot.color(color), Decor = true, Parent = lot.model })
		sphere(shell)
		local cap = Kit.part({ Name = "PrizeCap", Size = Vector3.new(d * 1.02, d * 0.6, d * 1.02), CFrame = frame * CFrame.new(0, d * 0.3, 0), Color = lot.color(prizes.Cap), Decor = true, CastShadow = false, Parent = lot.model })
		sphere(cap)
	end

	local cl = mc.Claw
	local railY = caseTop - 1.6
	local clawX = (xa + xb) / 2 + cl.X
	local zMid = (za + zb) / 2
	for _, z in { za + 1.4, zb - 1.4 } do
		Kit.rod(lot.at(xa + 1, railY, z), lot.at(xb - 1, railY, z), cl.RailStuds, { Name = "GantryRail", Color = lot.color(cl.Rail), Decor = true, Parent = lot.model })
	end
	Kit.rod(lot.at(clawX, railY, za + 1.4), lot.at(clawX, railY, zb - 1.4), cl.RailStuds, { Name = "GantryBridge", Color = lot.color(cl.Rail), Decor = true, Parent = lot.model })
	lot.box(clawX - 1.2, zMid - 1.2, clawX + 1.2, zMid + 1.2, railY - 1.4, railY + 0.4, { Name = "Carriage", Color = lot.color(cl.Rail), Decor = true })
	local hub = lot.at(clawX, railY - 1.4 - cl.DropStuds, zMid)
	Kit.rod(lot.at(clawX, railY - 1.4, zMid), hub, cl.Cable, { Name = "ClawCable", Color = lot.color(cl.Rail), Decor = true, CastShadow = false, Parent = lot.model })
	Kit.ball(hub, cl.Hub, { Name = "ClawHub", Color = lot.color(cl.HubColor), Decor = true, Parent = lot.model })
	local pitch = math.rad(cl.ProngDeg)
	for k = 1, cl.Prongs do
		local yaw = math.rad(k * 360 / cl.Prongs)
		local out = lot.frame:VectorToWorldSpace(Vector3.new(math.sin(yaw), 0, math.cos(yaw)))
		local knee = hub + out * math.sin(pitch) * cl.ProngStuds - Vector3.yAxis * math.cos(pitch) * cl.ProngStuds * 0.6
		local toe = knee - out * cl.ProngStuds * 0.3 - Vector3.yAxis * cl.ProngStuds * 0.35
		Kit.rod(hub, knee, 0.5, { Name = "ClawProng", Color = lot.color(cl.HubColor), Decor = true, Parent = lot.model })
		Kit.rod(knee, toe, 0.45, { Name = "ClawProng", Color = lot.color(cl.HubColor), Decor = true, Parent = lot.model })
	end

	local mq = mc.Marquee
	local width = xb - xa
	lot.shapes({ { "box", { (xa + xb) / 2, caseTop - top, za + mq.DepthStuds / 2 }, { width, mq.HeightStuds, mq.DepthStuds }, mq.Color, { Name = "Marquee", Tag = "NeonSign", Label = "SignText" } } }, top)
	chaseFrame(lot, lot.frame * CFrame.new((xa + xb) / 2, caseTop + mq.HeightStuds / 2, za - 0.4), width + 0.6, mq.HeightStuds + 0.6, { "Neon.Yellow", "Neon.Pink" })
	chaseRun(lot, lot.at(xa + 0.6, baseTop - 0.4, za - 0.5), lot.at(xb - 0.6, baseTop - 0.4, za - 0.5), { "Neon.Accent", "Neon.Yellow" }, 0)
end

-- Arcade Blocks: tall unnamed facades round the outside of the Arcade Loop, each with a lit shopfront, a door, a window grid, a neon blade and roof edge.
function Far.neonBlocks(lot: Lot, _helpers: Helpers)
	local m, spec, Kit = lot.m, lot.spec, lot.m.Kit
	local top = lot.top
	local center = lot.at(0, top, 0)
	local sf, win, blade, roof = spec.Shopfront, spec.Windows, spec.Blade, spec.Roof
	local doorSize = m.City.Shell.DoorPointStuds
	local extra = spec.Variety
	local tiles = paletteList(lot, extra.Tiles)
	for blockIndex, row in spec.Blocks do
		local w, d, h = row[2], row[3], row[4]
		local at = center + Kit.direction(row[1]) * spec.RadiusStuds
		local frame = CFrame.lookAt(at, center)
		local model = Kit.group("Block", lot.model)
		local sign = lot.color(row[6])
		local function put(name: string, size: Vector3, offset: Vector3, color: string, extra: { [string]: any }?): Part
			local props: { [string]: any } = { Name = name, Size = size, CFrame = frame * CFrame.new(offset), Color = color, Parent = model }
			for key, value in extra or {} do
				props[key] = value
			end
			return Kit.part(props)
		end
		local function lit(part: Part)
			part:AddTag("LitWindow")
		end
		local face = -d / 2
		local body = put("Body", Vector3.new(w, h + spec.SinkStuds, d), Vector3.new(0, (h - spec.SinkStuds) / 2, 0), lot.color(`Neon.Facade.{row[5]}`))
		model.PrimaryPart = body
		local glassY = (sf.GlassStuds[1] + sf.GlassStuds[2]) / 2
		local glassH = sf.GlassStuds[2] - sf.GlassStuds[1]
		local doorHalf = sf.Door[1] / 2
		local edgeX = w / 2 - sf.InsetStuds
		for _, side in { -1, 1 } do
			local from, to = doorHalf + 0.6, edgeX
			local pane = put("Glass", Vector3.new(to - from, glassH, 0.3), Vector3.new(side * (from + to) / 2, glassY, face - 0.15), lot.color("WindowDay"), { CastShadow = false })
			lit(pane)
			pane:SetAttribute("Storefront", true)
		end
		put("Door", Vector3.new(sf.Door[1], sf.Door[2], 0.4), Vector3.new(0, sf.Door[2] / 2, face - 0.2), lot.color("Neon.Night"))
		put("ShopStrip", Vector3.new(w, sf.StripStuds, 0.6), Vector3.new(0, sf.StripY, face - 0.3), sign, { Material = NEON, Decor = true, CastShadow = false })
		local bladeX = w / 2 - blade.InsetStuds
		local bladeH = h * blade.Share
		put("Blade", Vector3.new(blade.WidthStuds, bladeH, blade.ProudStuds), Vector3.new(bladeX, blade.BottomStuds + bladeH / 2, face - blade.ProudStuds / 2), sign, { Material = NEON, Decor = true, CastShadow = false })
		local columns = math.floor((w - win.SideMarginStuds * 2) / win.EveryX)
		local y = win.FirstStuds
		while y + win.Size[2] <= h - win.TopMarginStuds do
			local cy = y + win.Size[2] / 2
			for col = 0, columns - 1 do
				local cx = -(columns - 1) * win.EveryX / 2 + col * win.EveryX
				if math.abs(cx - bladeX) < win.EveryX / 2 + blade.WidthStuds then
					continue
				end
				lit(put("Window", Vector3.new(win.Size[1], win.Size[2], win.ProudStuds), Vector3.new(cx, cy, face - win.ProudStuds / 2), lot.color(win.Color or "WindowDay"), { CastShadow = false }))
			end
			lit(put("Window", Vector3.new(w - win.SideMarginStuds * 2, win.Size[2], win.ProudStuds), Vector3.new(0, cy, d / 2 + win.ProudStuds / 2), lot.color(win.Color or "WindowDay"), { CastShadow = false }))
			for _, side in { -1, 1 } do
				lit(put("Window", Vector3.new(win.ProudStuds, win.Size[2], d - win.SideMarginStuds * 2), Vector3.new(side * (w / 2 + win.ProudStuds / 2), cy, 0), lot.color(win.Color or "WindowDay"), { CastShadow = false }))
			end
			y += win.EveryY
		end
		local e = roof.EdgeStuds
		put("RoofEdge", Vector3.new(w + e, e, e), Vector3.new(0, h, face), sign, { Material = NEON, Decor = true, CastShadow = false })
		local unit = roof.Unit
		put("RoofUnit", Vector3.new(unit[1], unit[2], unit[3]), Vector3.new(-w / 6, h + unit[2] / 2, d / 6), lot.color("Stone"))
		-- No two neighbors alike: each block takes a different mix of corner neon, setback, bands, awning and roof billboard.
		local c = extra.Corners
		for _, side in { -1, 1 } do
			put("CornerNeon", Vector3.new(c.Studs, h, c.Studs), Vector3.new(side * (w / 2 + c.Studs / 4), h / 2, face - c.Studs / 4), sign, { Material = NEON, Decor = true, CastShadow = false })
		end
		local top = h
		local s = extra.Setback
		if blockIndex % s.Every == s.Offset then
			local sw, sh, sd = w * s.Share[1], h * s.Share[2], d * s.Share[3]
			put("Setback", Vector3.new(sw, sh, sd), Vector3.new(0, h + sh / 2, d / 2 - sd / 2), lot.color(`Neon.Facade.{row[5] % 4 + 1}`))
			put("SetbackEdge", Vector3.new(sw + e, e, e), Vector3.new(0, h + sh, d / 2 - sd), lot.color(tiles[blockIndex % #tiles + 1]), { Material = NEON, Decor = true, CastShadow = false })
			for k = 1, math.floor(sw / win.EveryX) - 1 do
				lit(put("Window", Vector3.new(win.Size[1], win.Size[2], win.ProudStuds), Vector3.new(-sw / 2 + k * win.EveryX, h + sh / 2, d / 2 - sd - win.ProudStuds / 2), lot.color(win.Color or "WindowDay"), { CastShadow = false }))
			end
			top = h + sh
		end
		local bands = extra.Bands
		if blockIndex % bands.Every == bands.Offset then
			local y = win.FirstStuds - (win.EveryY - win.Size[2]) / 2
			local floor = 0
			while y < h - win.TopMarginStuds do
				if floor % bands.FloorsBetween == 0 then
					put("Band", Vector3.new(w + 0.2, bands.Studs, 0.4), Vector3.new(0, y, face - 0.2), lot.color(tiles[(blockIndex + floor) % #tiles + 1]), { Material = NEON, Decor = true, CastShadow = false })
				end
				y += win.EveryY
				floor += 1
			end
		end
		local awning = extra.Awning
		if blockIndex % awning.Every == awning.Offset then
			local each = (w - sf.InsetStuds * 2) / awning.Stripes
			local slope = math.atan2(awning.DropStuds, awning.DepthStuds)
			for k = 1, awning.Stripes do
				local stripe = put("Awning", Vector3.new(each, awning.ThickStuds, math.sqrt(awning.DepthStuds ^ 2 + awning.DropStuds ^ 2)), Vector3.new(-w / 2 + sf.InsetStuds + (k - 0.5) * each, awning.Y - awning.DropStuds / 2, face - awning.DepthStuds / 2), if k % 2 == 0 then sign else lot.color(awning.Light))
				stripe.CFrame *= CFrame.Angles(-slope, 0, 0)
			end
		end
		local board = extra.Billboard
		if blockIndex % board.Every == board.Offset then
			local bw = w * board.Share
			local legs = board.LegStuds
			for _, side in { -1, 1 } do
				put("BillboardLeg", Vector3.new(legs[1], legs[2], legs[1]), Vector3.new(side * bw * 0.35, top + legs[2] / 2, face + d * 0.25), lot.color("MetalDark"))
			end
			put("BillboardBack", Vector3.new(bw + 1, board.HeightStuds + 1, 0.6), Vector3.new(0, top + legs[2] + board.HeightStuds / 2, face + d * 0.25), lot.color("Neon.Night"))
			local bars = #tiles
			for k = 1, board.Bars do
				put("Billboard", Vector3.new(bw, board.HeightStuds / board.Bars, 0.3), Vector3.new(0, top + legs[2] + (k - 0.5) * board.HeightStuds / board.Bars, face + d * 0.25 - 0.45), lot.color(tiles[(blockIndex * 2 + k) % bars + 1]), { Material = NEON, Decor = true, CastShadow = false })
			end
		end
		local door = frame * Vector3.new(0, doorSize / 2, face - doorSize * 2)
		lot.tagPoint("DoorPoint", "DoorPoint", door, frame.LookVector, { Zone = lot.row.Zone })
	end
end

-- Skyport Terminal: the glass hall (a shell) under a barrel vault, its name on the vault's front, a drop off canopy, the departures board behind the glass.
function Far.terminal(lot: Lot, helpers: Helpers)
	local m, spec, Kit = lot.m, lot.spec, lot.m.Kit
	local top = lot.top
	helpers.shell(lot)
	local body = spec.Body
	local x0, z0, x1, z1 = body[1], body[2], body[3], body[4]
	local y0 = top + shellHeight(lot)
	local v = spec.Vault
	local over = v.OverhangStuds
	local height = vault(lot, "z", z0 - over, z1 + over, x0 - over, x1 + over, y0, v.RiseStuds, v.Pieces, v.ThicknessStuds, function()
		return v.Color
	end)
	for _, x in { x0 + 0.5, x1 - 0.5 } do
		gable(lot, "z", z0, z1, v.Pieces, x, 1, y0 - 0.2, height, spec.Wall)
	end
	local e = v.EdgeStuds
	for _, z in { z0 - over, z1 + over } do
		lot.box(x0 - over, z - e / 2, x1 + over, z + e / 2, y0 - e, y0, { Name = "VaultEdge", Color = lot.color(v.Edge) })
	end
	local nb = spec.NameBoard
	local size = nb.Size
	lot.shapes({ { "box", { 0, y0 - top + nb.LiftStuds, z0 - over - size[3] / 2 - 0.1 }, size, "Sky.Board", { Name = "NameSign", Tag = "NeonSign", Label = "SignText" } } }, top)

	local c = spec.Canopy
	local cy = top + c.HeightStuds
	lot.box(c.X[1], c.Z[1], c.X[2], c.Z[2], cy, cy + c.ThicknessStuds, { Name = "Canopy", Color = lot.color(c.Color) })
	lot.box(c.X[1], c.Z[1] - 0.3, c.X[2], c.Z[1], cy - 0.4, cy + c.ThicknessStuds + 0.2, { Name = "CanopyEdge", Color = lot.color(c.Edge) })
	local x = c.X[1] + 1
	while x <= c.X[2] - 0.9 do
		Kit.column(lot.at(x, top, c.Z[1] + 0.8), c.HeightStuds, c.PostStuds, { Name = "CanopyPost", Color = lot.color(c.Color), Parent = lot.model })
		x += c.PostEveryStuds
	end

	local d = spec.Departures
	local dw, dh, dd = d.Size[1], d.Size[2], d.Size[3]
	local by = top + d.BottomStuds
	lot.box(d.X - dw / 2, d.Z, d.X + dw / 2, d.Z + dd, by, by + dh, { Name = "Departures", Color = lot.color(d.Color) })
	local ceiling = top + (spec.GroundStoryStuds or m.City.Shell.GroundStoryStuds) - m.City.Shell.CeilingStuds
	for _, side in { -1, 1 } do
		Kit.rod(lot.at(d.X + side * (dw / 2 - 1), by + dh, d.Z + dd / 2), lot.at(d.X + side * (dw / 2 - 1), ceiling, d.Z + dd / 2), d.HangStuds, { Name = "BoardHanger", Color = lot.color("MetalDark"), Decor = true, CastShadow = false, Parent = lot.model })
	end
	local names = {}
	for _, id in m.World.GateBuild.Districts do
		if id ~= lot.row.Zone then
			for _, zone in m.World.Zones do
				if zone.Id == id then
					table.insert(names, zone.Name)
				end
			end
		end
	end
	local gap = (dh - #names * d.LineStuds) / (#names + 1)
	for index, name in names do
		local ly = by + dh - index * (gap + d.LineStuds)
		local line = lot.box(d.X - dw / 2 + 1, d.Z - 0.15, d.X + dw / 2 - 4, d.Z, ly, ly + d.LineStuds, { Name = "DepartureLine", Color = lot.color(d.Color), Decor = true, CastShadow = false })
		m.Props.signFace(m, line, Enum.NormalId.Front, name, m.Palette.SignText)
		line:AddTag("NeonSign")
		lot.box(d.X + dw / 2 - 3, d.Z - 0.2, d.X + dw / 2 - 2, d.Z, ly + 0.15, ly + d.LineStuds - 0.15, { Name = "DepartureLight", Color = lot.color(d.Light), Material = NEON, Decor = true, CastShadow = false })
	end
	lanterns(lot, spec.Lanterns, top)
	windSocks(lot, spec.WindSocks)
end

-- Control Tower: a base with its door, the striped shaft with slit windows, the mushroom cab of green glass with a gallery rail, the antenna and its beacon.
function Far.controlTower(lot: Lot, _helpers: Helpers)
	local m, spec, Kit = lot.m, lot.spec, lot.m.Kit
	local top = lot.top
	local b = spec.Base
	local bs = b.Size
	lot.model.PrimaryPart = lot.box(-bs[1] / 2, -bs[3] / 2, bs[1] / 2, bs[3] / 2, top - 0.5, top + bs[2], { Name = "Base", Color = lot.color(b.Color) })
	lot.box(-bs[1] / 2 - 0.3, -bs[3] / 2 - 0.3, bs[1] / 2 + 0.3, bs[3] / 2 + 0.3, top + bs[2] - 1, top + bs[2], { Name = "BaseTrim", Color = lot.color(b.Trim) })
	lot.box(-b.Door[1] / 2, -bs[3] / 2 - 0.3, b.Door[1] / 2, -bs[3] / 2, top, top + b.Door[2], { Name = "Door", Color = lot.color(b.Trim) })
	local size = m.City.Shell.DoorPointStuds
	lot.tagPoint("DoorPoint", "DoorPoint", lot.at(0, top + size / 2, -bs[3] / 2 - size * 2), lot.frame.LookVector, { Zone = lot.row.Zone })
	local s = spec.Shaft
	local center = lot.at(0, top, 0)
	Kit.column(center, s.HeightStuds, s.DiameterStuds, { Name = "Shaft", Color = lot.color(s.Color), Parent = lot.model })
	local y = s.StripeEveryStuds
	while y < s.HeightStuds - 2 do
		Kit.column(center + Vector3.yAxis * y, s.StripeStuds, s.DiameterStuds + 0.4, { Name = "ShaftStripe", Color = lot.color(s.Stripe), Decor = true, Parent = lot.model })
		y += s.StripeEveryStuds
	end
	local slit = s.Slit
	y = bs[2] + slit.EveryStuds / 2
	while y + slit.Size[2] < s.HeightStuds - 2 do
		for _, deg in { 0, 90, 180, 270 } do
			local frame = turned(lot, 0, top + y + slit.Size[2] / 2, 0, deg) * CFrame.new(0, 0, -s.DiameterStuds / 2 - 0.05)
			local pane = Kit.part({ Name = "Slit", Size = Vector3.new(slit.Size[1], slit.Size[2], 0.3), CFrame = frame, Color = lot.color("WindowDay"), Decor = true, CastShadow = false, Parent = lot.model })
			pane:AddTag("LitWindow")
		end
		y += slit.EveryStuds
	end
	local cy = top + s.HeightStuds
	local deckTop, glassFrom, glassTo = cy, cy, cy
	for index, tier in spec.Cab do
		local part = Kit.column(center + Vector3.yAxis * cy, tier[2], tier[1], { Name = "Cab", Color = lot.color(tier[3]), Parent = lot.model })
		if index == 2 then
			deckTop = cy + tier[2]
		elseif index == 3 then
			part.Transparency = 0.2
			part.CastShadow = false
			part:AddTag("LitWindow")
			part:SetAttribute("AlwaysLit", true)
			glassFrom, glassTo = cy, cy + tier[2]
		end
		cy += tier[2]
	end
	local glassR = spec.Cab[3][1] / 2 + 0.1
	for k = 1, spec.Mullions do
		local a = math.rad(k * 360 / spec.Mullions)
		local foot = lot.at(math.sin(a) * glassR, glassFrom, math.cos(a) * glassR)
		Kit.rod(foot, foot + Vector3.yAxis * (glassTo - glassFrom), 0.4, { Name = "Mullion", Color = lot.color("Sky.SteelDark"), Decor = true, Parent = lot.model })
	end
	local r = spec.Rail
	for k = 0, r.Segments - 1 do
		local a, bAngle = math.rad(k * 360 / r.Segments), math.rad((k + 1) * 360 / r.Segments)
		local pa = lot.at(math.sin(a) * r.RadiusStuds, deckTop + r.HeightStuds, math.cos(a) * r.RadiusStuds)
		local pb = lot.at(math.sin(bAngle) * r.RadiusStuds, deckTop + r.HeightStuds, math.cos(bAngle) * r.RadiusStuds)
		Kit.rod(pa, pb, r.Studs, { Name = "CabRail", Color = lot.color(r.Color), Decor = true, Parent = lot.model })
		if k % 2 == 0 then
			Kit.rod(pa - Vector3.yAxis * r.HeightStuds, pa, r.Studs, { Name = "CabRailPost", Color = lot.color(r.Color), Decor = true, Parent = lot.model })
		end
	end
	local antenna = spec.Antenna
	Kit.rod(lot.at(0, cy, 0), lot.at(0, cy + antenna.HeightStuds, 0), antenna.Studs, { Name = "Antenna", Color = lot.color("Sky.SteelDark"), Parent = lot.model })
	Kit.ball(lot.at(0, cy + antenna.HeightStuds, 0), antenna.Beacon, { Name = "Beacon", Color = lot.color(antenna.BeaconColor), Material = NEON, Decor = true, CastShadow = false, Parent = lot.model })
end

-- Hangars A and B (Config/FarLots.Hangar): open fronts facing each other across the yard.
function Far.hangar(lot: Lot, _helpers: Helpers)
	local m, Kit = lot.m, lot.m.Kit
	local h = m.FarLots.Hangar
	local top = lot.top
	local hx, hz = h.BodyStuds[1] / 2, h.BodyStuds[2] / 2
	local t = h.ThicknessStuds
	local wallTop = top + h.WallStuds
	local wall = { Name = "Wall", Color = lot.color(h.Wall) }
	lot.box(-hx, -hz, -hx + t, hz, top, wallTop, table.clone(wall))
	lot.box(hx - t, -hz, hx, hz, top, wallTop, table.clone(wall))
	lot.box(-hx, hz - t, hx, hz, top, wallTop, table.clone(wall))
	for _, x in { -hx - 0.2, hx - t } do
		lot.box(x, -hz - 0.2, x + t + 0.2, hz + 0.2, top, top + h.BaseStuds, { Name = "WallBase", Color = lot.color(h.Base), Decor = true, CastShadow = false })
	end
	lot.box(-hx, hz - t, hx, hz + 0.2, top, top + h.BaseStuds, { Name = "WallBase", Color = lot.color(h.Base), Decor = true, CastShadow = false })
	lot.box(-hx + t, -hz, hx - t, -hz + t, wallTop - 2, wallTop, { Name = "Header", Color = lot.color(h.Wall) })
	local roof = h.Roof
	local height = vault(lot, "x", -hx - 0.5, hx + 0.5, -hz - 0.6, hz + 0.6, wallTop, roof.RiseStuds, roof.Pieces, roof.ThicknessStuds, function(k: number): string
		return if k % roof.RibEvery == 1 then roof.Rib else roof.Color
	end)
	for _, z in { -hz + t / 2, hz - t / 2 } do
		gable(lot, "x", -hx, hx, roof.Pieces, z, t, wallTop - 0.2, height, h.Wall)
	end
	local header = h.Header.Size
	lot.shapes({ { "box", { 0, h.WallStuds + 1, -hz - header[3] / 2 - 0.1 }, header, "Sky.Board", { Name = "NameSign", Tag = "NeonSign", Label = "SignText" } } }, top)
	local leaves = h.Leaves
	for _, side in { -1, 1 } do
		local xa = side * (hx - t)
		local xb = xa - side * leaves.WidthStuds
		lot.box(math.min(xa, xb), -hz - leaves.ThicknessStuds - 0.2, math.max(xa, xb), -hz - 0.2, top, wallTop - 2, { Name = "DoorLeaf", Color = lot.color(leaves.Color) })
	end
	local floor = h.Floor
	lot.box(-floor.LineStuds / 2, -hz, floor.LineStuds / 2, hz - 4, top + 0.02, top + 0.06, { Name = "FloorLine", Color = lot.color(floor.Line), Decor = true, CastShadow = false })
	local cat = h.Catwalk
	local cz0 = hz - t - cat.DepthStuds
	lot.box(-hx + t, cz0, hx - t, hz - t, top + cat.Y - 0.5, top + cat.Y, { Name = "Catwalk", Color = lot.color(cat.Color) })
	Kit.rod(lot.at(-hx + t, top + cat.Y + cat.RailStuds, cz0), lot.at(hx - t, top + cat.Y + cat.RailStuds, cz0), 0.3, { Name = "CatwalkRail", Color = lot.color(cat.Color), Decor = true, Parent = lot.model })
	local px = -hx + t + 4
	while px < hx - t do
		Kit.rod(lot.at(px, top + cat.Y, cz0), lot.at(px, top + cat.Y + cat.RailStuds, cz0), 0.25, { Name = "CatwalkPost", Color = lot.color(cat.Color), Decor = true, Parent = lot.model })
		Kit.rod(lot.at(px, top, cz0 + 0.3), lot.at(px, top + cat.Y - 0.5, cz0 + 0.3), 0.4, { Name = "CatwalkLeg", Color = lot.color(cat.Color), Decor = true, Parent = lot.model })
		px += 16
	end
	local cl = h.Clerestory
	local z = -hz + cl.EveryStuds
	while z < hz - cl.WidthStuds do
		for _, side in { -1, 1 } do
			local face = side * hx
			local pane = lot.box(math.min(face, face + side * 0.2), z - cl.WidthStuds / 2, math.max(face, face + side * 0.2), z + cl.WidthStuds / 2, top + cl.Y, top + cl.Y + cl.HeightStuds, { Name = "Window", Color = lot.color("WindowDay"), CastShadow = false })
			pane:AddTag("LitWindow")
		end
		z += cl.EveryStuds
	end
	for _, spot in h.Lamps do
		hangingLamp(lot, lot.at(spot[1], height(spot[1]) - 0.6, spot[2]), h.Lamp)
	end
	local size = m.City.Shell.DoorPointStuds
	lot.tagPoint("DoorPoint", "DoorPoint", lot.at(0, top + size / 2, -hz - size * 3), lot.frame.LookVector, { Zone = lot.row.Zone })
end

-- The Sky Launch cradle behind the cloud gate: a deck with chevrons toward the rail, guide curbs, the sled, a low fence under a tall invisible wall, the launch zone.
function Far.skyLaunch(lot: Lot, _helpers: Helpers)
	local m, spec, Kit = lot.m, lot.spec, lot.m.Kit
	local probe = RaycastParams.new()
	probe.FilterType = Enum.RaycastFilterType.Exclude
	probe.FilterDescendantsInstances = { lot.model }
	local gateSide = lot.at(0, 0, spec.Deck.FromZ + 6)
	local hit = workspace:Raycast(gateSide + Vector3.yAxis * 200, Vector3.yAxis * -400, probe)
	local base = if hit then hit.Position.Y else lot.top
	local d = spec.Deck
	local deckTop = base + d.LiftStuds
	lot.model.PrimaryPart = lot.box(-d.X, d.ToZ, d.X, d.FromZ, base - 1.5, deckTop, { Name = "CradleDeck", Color = lot.color(d.Color) })
	local cw, cl = d.ChevronStuds[1], d.ChevronStuds[2]
	local z = d.FromZ - d.ChevronEvery
	while z > d.ToZ + cl do
		for _, side in { -1, 1 } do
			local frame = lot.frame * CFrame.new(side * cl * 0.28, deckTop + 0.03, z) * CFrame.Angles(0, side * math.rad(35), 0)
			Kit.part({ Name = "Chevron", Size = Vector3.new(cw, 0.06, cl), CFrame = frame, Color = lot.color(d.Chevron), Decor = true, CastShadow = false, Parent = lot.model })
		end
		z -= d.ChevronEvery
	end
	local g = spec.Guides
	for _, side in { -1, 1 } do
		local gx = side * g.X
		lot.box(gx - g.WidthStuds / 2, d.ToZ, gx + g.WidthStuds / 2, d.FromZ - 4, deckTop, deckTop + g.HeightStuds, { Name = "Guide", Color = lot.color(g.Color) })
	end
	local sled = spec.Sled
	local ss = sled.Size
	lot.box(-ss[1] / 2, sled.Z - ss[3] / 2, ss[1] / 2, sled.Z + ss[3] / 2, deckTop, deckTop + ss[2], { Name = "Sled", Color = lot.color(sled.Color), Decor = true })
	lot.box(-0.6, sled.Z - ss[3] / 2, 0.6, sled.Z + ss[3] / 2, deckTop + ss[2], deckTop + ss[2] + 0.04, { Name = "SledStripe", Color = lot.color(sled.Stripe), Decor = true, CastShadow = false })

	local f = spec.Fence
	local runs = { { -f.X, d.FromZ, -f.X, f.EndZ }, { -f.X, f.EndZ, f.X, f.EndZ }, { f.X, f.EndZ, f.X, d.FromZ } }
	for _, run in runs do
		railRun(lot, lot.at(run[1], deckTop, run[2]), lot.at(run[3], deckTop, run[4]), f)
		local ax, az, bx, bz = math.min(run[1], run[3]), math.min(run[2], run[4]), math.max(run[1], run[3]), math.max(run[2], run[4])
		local thick = f.WallThickStuds / 2
		lot.box(ax - thick, az - thick, bx + thick, bz + thick, base - 2, deckTop + f.WallStuds, { Name = "LaunchFence", Transparency = 1, CanQuery = false, CastShadow = false })
	end
	local tr = spec.Trigger
	lot.box(-tr[1], tr[3], tr[1], tr[2], deckTop, deckTop + tr[4], { Name = "LaunchZone", Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = true, CastShadow = false, Tag = "SkyLaunch" })
	signPost(lot, spec.Sign, deckTop)
	windSocks(lot, spec.WindSocks)
	lot.model:SetAttribute("DeckTop", deckTop)
end

-- Ember Village: stone huts with obsidian roofs and glowing doors round a fire pit plaza, ash paths to each door, ember lanterns.
function Far.village(lot: Lot, _helpers: Helpers)
	local m, spec, Kit = lot.m, lot.spec, lot.m.Kit
	local top = lot.top
	local p = spec.Plaza
	local center = lot.at(0, top, 0)
	Kit.column(center - Vector3.yAxis * p.ThicknessStuds, p.ThicknessStuds + 0.05, p.RadiusStuds * 2 + p.RingStuds * 2, { Name = "PlazaRing", Color = lot.color(p.Ring), Material = Enum.Material.Slate, Parent = lot.model })
	lot.model.PrimaryPart = Kit.column(center - Vector3.yAxis * p.ThicknessStuds, p.ThicknessStuds + 0.1, p.RadiusStuds * 2, { Name = "Plaza", Color = lot.color(p.Color), Parent = lot.model })
	local pit = spec.FirePit
	local plazaTop = top + 0.1
	for k = 1, pit.Stones do
		local a = math.rad(k * 360 / pit.Stones)
		Kit.ball(lot.at(math.sin(a) * pit.RadiusStuds, plazaTop + pit.StoneStuds * 0.25, math.cos(a) * pit.RadiusStuds), pit.StoneStuds, { Name = "PitStone", Color = lot.color(pit.Stone), Material = Enum.Material.Slate, Parent = lot.model })
	end
	Kit.column(lot.at(0, plazaTop, 0), 0.5, pit.RadiusStuds * 1.6, { Name = "Embers", Color = lot.color(pit.Coal), Material = NEON, Decor = true, CastShadow = false, Parent = lot.model })
	local holder = Instance.new("Model")
	holder.Name = "FireLight"
	local bulb = Kit.ball(lot.at(0, plazaTop + 1.6, 0), pit.Lamp.BulbStuds, { Name = "Bulb", Color = lot.color(pit.Lamp.Color), Material = NEON, Decor = true, CastShadow = false, Parent = holder })
	bulb.Transparency = 0.3
	bulb:SetAttribute("NightColor", Kit.color(lot.color(pit.Lamp.Color)))
	local light = Instance.new("PointLight")
	light.Name = "Light"
	light.Enabled = false
	light.Shadows = false
	light:SetAttribute("Range", pit.Lamp.Range)
	light:SetAttribute("Brightness", pit.Lamp.Brightness)
	light:SetAttribute("Color", Kit.color(lot.color(pit.Lamp.Color)))
	light.Parent = bulb
	holder.PrimaryPart = bulb
	holder:AddTag("Lamp")
	holder.Parent = lot.model

	local hut = spec.Hut
	local path = spec.Path
	local doorSize = m.City.Shell.DoorPointStuds
	for n, row in spec.Huts do
		local x, z, d = row[1], row[2], row[3]
		local base = lot.at(x, top, z)
		local frame = CFrame.lookAt(base, center)
		local model = Kit.group("Hut", lot.model)
		local wallStuds = hut.WallHeights[n % #hut.WallHeights + 1]
		Kit.column(base - Vector3.yAxis * hut.SinkStuds, wallStuds + hut.SinkStuds, d, { Name = "HutWall", Color = lot.color(hut.Walls[n % #hut.Walls + 1]), Material = (Enum.Material :: any)[hut.Material], Parent = model })
		Kit.column(base + Vector3.yAxis * (wallStuds - hut.Band.BelowStuds - hut.Band.Studs), hut.Band.Studs, d + hut.Band.ProudStuds, { Name = "HutBand", Color = lot.color(hut.Band.Color), Material = NEON, Decor = true, CastShadow = false, Parent = model })
		local y = wallStuds
		local roof = hut.Roofs[n % #hut.Roofs + 1]
		for _, tier in roof.Tiers do
			Kit.column(base + Vector3.yAxis * y, tier[2], d * tier[1], { Name = "HutRoof", Color = lot.color(tier[3]), Parent = model })
			y += tier[2]
		end
		if roof.Dome then
			local dome = d * roof.Dome[1]
			Kit.ball(base + Vector3.yAxis * y, dome, { Name = "HutRoof", Color = lot.color(roof.Dome[2]), Parent = model })
			y += dome / 2
		end
		Kit.ball(base + Vector3.yAxis * (y + hut.Crown.Studs * 0.3), hut.Crown.Studs, { Name = "HutCrown", Color = lot.color(hut.Crown.Color), Material = NEON, Decor = true, CastShadow = false, Parent = model })
		local door = hut.Door
		local f = door.FrameStuds
		Kit.part({ Name = "DoorGlow", Size = Vector3.new(door.WidthStuds + f * 2, door.HeightStuds + f, 0.4), CFrame = frame * CFrame.new(0, (door.HeightStuds + f) / 2, -d / 2 + 0.1), Color = lot.color(door.Frame), Material = NEON, Decor = true, CastShadow = false, Parent = model })
		Kit.part({ Name = "Door", Size = Vector3.new(door.WidthStuds, door.HeightStuds, 0.4), CFrame = frame * CFrame.new(0, door.HeightStuds / 2, -d / 2 - 0.15), Color = lot.color(door.Color), Parent = model })
		local w = hut.Windows
		for _, deg in w.AtDeg do
			local face = frame * CFrame.Angles(0, math.rad(deg), 0) * CFrame.new(0, w.Y, -d / 2 + 0.05)
			Kit.part({ Name = "HutWindow", Size = Vector3.new(w.Size[1], w.Size[2], 0.4), CFrame = face, Color = lot.color(w.Color), Material = NEON, Decor = true, CastShadow = false, Parent = model })
		end
		local doorstep = frame * Vector3.new(0, 0, -d / 2)
		local toPlaza = center + (doorstep - center).Unit * p.RadiusStuds
		local from, to = Vector3.new(doorstep.X, top - path.ThicknessStuds / 2, doorstep.Z), Vector3.new(toPlaza.X, top - path.ThicknessStuds / 2, toPlaza.Z)
		if (to - from).Magnitude > 1 then
			Kit.beam(from, to, path.WidthStuds, path.ThicknessStuds, { Name = "HutPath", Color = lot.color(path.Color), CastShadow = false, Parent = lot.model })
		end
		lot.tagPoint("DoorPoint", "DoorPoint", frame * Vector3.new(0, doorSize / 2, -d / 2 - doorSize * 2), frame.LookVector, { Zone = lot.row.Zone })
	end

	local el = spec.EmberLantern
	for _, spot in spec.EmberLanterns do
		local foot = lot.at(spot[1], top, spot[2])
		Kit.column(foot, el.PostStuds[2], el.PostStuds[1], { Name = "LanternPost", Color = lot.color(el.Post), Parent = lot.model })
		local boxY = el.PostStuds[2] + el.Box[2] / 2
		Kit.part({ Name = "EmberLantern", Size = Vector3.new(el.Box[1], el.Box[2], el.Box[1]), CFrame = CFrame.new(foot + Vector3.yAxis * boxY), Color = lot.color(el.Color), Material = NEON, Decor = true, CastShadow = false, Parent = lot.model })
		Kit.part({ Name = "LanternCap", Size = Vector3.new(el.Box[1] + 0.5, 0.4, el.Box[1] + 0.5), CFrame = CFrame.new(foot + Vector3.yAxis * (boxY + el.Box[2] / 2 + 0.2)), Color = lot.color(el.Cap), Decor = true, Parent = lot.model })
	end
	signPost(lot, spec.Sign, top)
end

-- Obsidian Arch: chunky obsidian blocks on a curve across Caldera Road, feet on the flank either side clear of the road, glowing cracks, rubble at the feet.
function Far.arch(lot: Lot, _helpers: Helpers)
	local m, spec, Kit = lot.m, lot.spec, lot.m.Kit
	local road = pathOf(lot, spec.Road)
	local found = m.PathRoads.locate(road, lot.row.Position[1], lot.row.Position[2])
	assert(found and found.Beyond == 0, "FarCustom: the arch is not on its road")
	local sample = m.PathRoads.at(road, found.S)
	local middle = Vector3.new(sample.X, 0, sample.Z)
	local across = Vector3.new(-sample.DZ, 0, sample.DX)
	local probe = RaycastParams.new()
	probe.FilterType = Enum.RaycastFilterType.Exclude
	probe.FilterDescendantsInstances = { lot.model }
	local deck = workspace:Raycast(middle + Vector3.yAxis * 800, Vector3.yAxis * -1600, probe)
	assert(deck, "FarCustom: no road under the arch")
	local deckY = deck.Position.Y
	local reach = road.Half + spec.FootOutStuds
	local feet = {}
	for _, side in { -1, 1 } do
		local at = middle + across * side * reach
		local ground = groundAt(at.X, at.Z) or deckY
		table.insert(feet, Vector3.new(at.X, ground - 2, at.Z))
	end
	local apex = deckY + spec.ClearanceStuds + spec.PieceStuds[2] / 2
	local random = Random.new(spec.Seed)
	local points = {}
	for k = 0, spec.Pieces do
		local t = k / spec.Pieces
		local flat = feet[1]:Lerp(feet[2], t)
		local lift = (apex - flat.Y) * math.sin(math.pi * t) ^ 0.8
		local jitter = if k == 0 or k == spec.Pieces then Vector3.zero else Vector3.new(random:NextNumber(-1, 1), random:NextNumber(-1, 1), random:NextNumber(-1, 1)) * spec.JitterStuds
		table.insert(points, flat + Vector3.yAxis * lift + jitter)
	end
	local ps = spec.PieceStuds
	for k = 1, spec.Pieces do
		local a, b = points[k], points[k + 1]
		local size = Vector3.new(ps[1] + random:NextNumber(-1, 1), ps[2] + random:NextNumber(-1, 1), (b - a).Magnitude + ps[2] * 0.6)
		local frame = CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, 0, random:NextNumber(-0.2, 0.2))
		local piece = Kit.part({ Name = "ArchStone", Size = Vector3.new(size.X, size.Y, size.Z), CFrame = frame, Color = lot.color(if k % 2 == 0 then spec.Light else spec.Color), Material = Enum.Material.Basalt, Parent = lot.model })
		if k == 1 then
			lot.model.PrimaryPart = piece
		end
		if k % spec.CrackEvery == 0 then
			-- A lamp whose bulb is the crack itself: it keeps its glow by day and lights the dark road under the arch at night.
			local glow = Kit.group("ArchGlow", lot.model)
			local crack = Kit.part({ Name = "Bulb", Size = Vector3.new(size.X * 0.5, 0.3, size.Z * 0.7), CFrame = frame * CFrame.new(0, -size.Y / 2 - 0.05, 0), Color = lot.color(spec.Crack), Material = NEON, Decor = true, CastShadow = false, Parent = glow })
			crack:SetAttribute("NightColor", crack.Color)
			local light = Instance.new("PointLight")
			light.Name = "Light"
			light.Enabled = false
			light.Shadows = false
			light:SetAttribute("Range", spec.CrackLight.Range)
			light:SetAttribute("Brightness", spec.CrackLight.Brightness)
			light:SetAttribute("Color", crack.Color)
			light.Parent = crack
			glow.PrimaryPart = crack
			glow:AddTag("Lamp")
		end
	end
	local rubble = spec.Rubble
	for k = 1, rubble.Count do
		local foot = feet[(k % 2) + 1]
		local d = random:NextNumber(rubble.Studs[1], rubble.Studs[2])
		local away = across * (if k % 2 == 0 then -1 else 1) * random:NextNumber(0, 6)
		local along = Vector3.new(sample.DX, 0, sample.DZ) * random:NextNumber(-8, 8)
		local spot = foot + away + along
		local ground = groundAt(spot.X, spot.Z) or foot.Y
		Kit.part({ Name = "Rubble", Size = Vector3.new(d, d * 0.7, d * 1.1), CFrame = CFrame.new(spot.X, ground + d * 0.15, spot.Z) * CFrame.Angles(random:NextNumber(-0.4, 0.4), random:NextNumber(0, 6.28), random:NextNumber(-0.4, 0.4)), Color = lot.color(spec.Color), Material = Enum.Material.Basalt, Parent = lot.model })
	end
	lot.model:SetAttribute("Clearance", apex - spec.PieceStuds[2] / 2 - deckY)
end

-- Sky Temple: stepped marble platform, a ring of columns with gold capitals, the entablature and stepped dome, the finial, the star lantern.
function Far.temple(lot: Lot, _helpers: Helpers)
	local spec, Kit = lot.spec, lot.m.Kit
	local top = lot.top
	local center = lot.at(0, top, 0)
	local y = 0
	for index, step in spec.Steps do
		local part = Kit.column(center + Vector3.yAxis * (y - (if index == 1 then 2 else 0)), step[2] + (if index == 1 then 2 else 0), step[1] * 2, { Name = "Step", Color = lot.color(step[3]), Material = Enum.Material.Marble, Parent = lot.model })
		if index == 1 then
			lot.model.PrimaryPart = part
		end
		y += step[2]
	end
	local c = spec.Columns
	local floorY = y
	for k = 1, c.Count do
		local a = math.rad((k - 0.5) * 360 / c.Count)
		local foot = lot.at(math.sin(a) * c.RadiusStuds, top + floorY, math.cos(a) * c.RadiusStuds)
		Kit.column(foot, c.HeightStuds, c.Studs, { Name = "Column", Color = lot.color(c.Color), Material = Enum.Material.Marble, Parent = lot.model })
		Kit.column(foot, 0.8, c.Capital[1], { Name = "ColumnBase", Color = lot.color(c.Capital[3]), Decor = true, Parent = lot.model })
		Kit.column(foot + Vector3.yAxis * (c.HeightStuds - c.Capital[2]), c.Capital[2], c.Capital[1], { Name = "Capital", Color = lot.color(c.Capital[3]), Decor = true, Tag = "NeonSign", Parent = lot.model })
	end
	local ring = spec.Ring
	local ringY = floorY + c.HeightStuds
	Kit.column(center + Vector3.yAxis * ringY, ring.HeightStuds, ring.DiameterStuds, { Name = "Entablature", Color = lot.color(ring.Color), Material = Enum.Material.Marble, Parent = lot.model })
	for _, at in { ringY, ringY + ring.HeightStuds - ring.TrimStuds } do
		-- Tagged NeonSign: the temple read unlit at night; its gold bands now glow with the signs.
		Kit.column(center + Vector3.yAxis * at, ring.TrimStuds, ring.DiameterStuds + 0.6, { Name = "GoldTrim", Color = lot.color(ring.Trim), Decor = true, Tag = "NeonSign", Parent = lot.model })
	end
	local dy = ringY + ring.HeightStuds
	for _, tier in spec.Dome do
		Kit.column(center + Vector3.yAxis * dy, tier[2], tier[1], { Name = "Dome", Color = lot.color(tier[3]), Material = Enum.Material.Marble, Parent = lot.model })
		dy += tier[2]
	end
	local fin = spec.Finial
	local finTop = center + Vector3.yAxis * (dy + fin.HeightStuds)
	Kit.rod(center + Vector3.yAxis * dy, finTop, fin.Studs, { Name = "Finial", Color = lot.color(fin.Color), Parent = lot.model })
	Kit.ball(center + Vector3.yAxis * (dy + fin.HeightStuds * 0.55), fin.Ball, { Name = "FinialBall", Color = lot.color(fin.Color), Parent = lot.model })
	local function starLamp(name: string, at: Vector3, star: any)
		local holder = Instance.new("Model")
		holder.Name = name
		local bulb = Kit.ball(at, star.Studs, { Name = "Bulb", Color = lot.color(star.Color), Material = NEON, Decor = true, CastShadow = false, Parent = holder })
		bulb:SetAttribute("NightColor", Kit.color(lot.color(star.Color)))
		for k = 1, star.Spikes do
			local a = math.rad(k * 360 / star.Spikes)
			local out = lot.frame:VectorToWorldSpace(Vector3.new(math.sin(a), 0, math.cos(a)))
			local spike = if k % 3 == 0 then Vector3.yAxis * (if k % 2 == 0 then 1 else -1) else out
			Kit.rod(at, at + spike * (star.Studs / 2 + star.SpikeStuds[2]), star.SpikeStuds[1], { Name = "StarSpike", Color = lot.color(star.Color), Material = NEON, Decor = true, CastShadow = false, Parent = holder })
		end
		local light = Instance.new("PointLight")
		light.Name = "Light"
		light.Enabled = false
		light.Shadows = false
		light:SetAttribute("Range", star.Range)
		light:SetAttribute("Brightness", star.Brightness)
		light.Parent = bulb
		holder.PrimaryPart = bulb
		holder:AddTag("Lamp")
		holder.Parent = lot.model
	end
	local star = spec.Star
	local starAt = center + Vector3.yAxis * (ringY - star.DropStuds)
	Kit.rod(center + Vector3.yAxis * ringY, starAt, 0.15, { Name = "StarChain", Color = lot.color("Gold"), Decor = true, CastShadow = false, Parent = lot.model })
	starLamp("StarLantern", starAt, star)
	starLamp("CrownStar", finTop + Vector3.yAxis * spec.Crown.Studs / 2, spec.Crown)
	lanterns(lot, spec.Lanterns, top)
	signPost(lot, spec.Sign, top)
end

-- Cloud Slide: the platform where the rail lands, its rainbow rim, the chute off the island's edge under a named arch, the slide zone and the arrival point.
function Far.slide(lot: Lot, _helpers: Helpers)
	local m, spec, Kit = lot.m, lot.spec, lot.m.Kit
	local top = lot.top
	local p = spec.Platform
	local center = lot.at(0, top, 0)
	local rainbow = paletteList(lot, "Rainbow")
	for index = 1, #rainbow do
		local radius = p.RadiusStuds - (index - 1) * p.RainbowStuds
		Kit.column(center - Vector3.yAxis * p.ThicknessStuds, p.ThicknessStuds + 0.01 * index, radius * 2, { Name = "Rim", Color = lot.color(`Rainbow.{index}`), Parent = lot.model })
	end
	lot.model.PrimaryPart = Kit.column(center - Vector3.yAxis * p.ThicknessStuds, p.ThicknessStuds + 0.1, (p.RadiusStuds - #rainbow * p.RainbowStuds) * 2, { Name = "Platform", Color = lot.color(p.Color), Parent = lot.model })
	local ch = spec.Chute
	local half = ch.WidthStuds / 2
	local lane = ch.WidthStuds / #rainbow
	local from = top + 0.12
	local to = top - ch.DropStuds
	for _, run in { { ch.FromZ, from, ch.EdgeZ, from }, { ch.EdgeZ, from, ch.ToZ, to } } do
		for index = 1, #rainbow do
			local x = ch.X - half + (index - 0.5) * lane
			Kit.beam(lot.at(x, run[2] - 0.2, run[1]), lot.at(x, run[4] - 0.2, run[3]), lane + 0.02, 0.4, { Name = "Chute", Color = lot.color(`Rainbow.{index}`), Parent = lot.model })
		end
		for _, side in { -1, 1 } do
			local x = ch.X + side * (half + ch.WallStuds[1] / 2)
			Kit.beam(lot.at(x, run[2] + ch.WallStuds[2] / 2 - 0.2, run[1]), lot.at(x, run[4] + ch.WallStuds[2] / 2 - 0.2, run[3]), ch.WallStuds[1], ch.WallStuds[2], { Name = "ChuteWall", Color = lot.color(ch.Wall), Parent = lot.model })
		end
	end
	local a = spec.Arch
	for _, side in { -1, 1 } do
		Kit.column(lot.at(ch.X + side * a.HalfStuds, top, a.Z), a.HeightStuds, a.PostStuds, { Name = "ArchPost", Color = lot.color(a.Color), Parent = lot.model })
	end
	lot.box(ch.X - a.HalfStuds - a.PostStuds, a.Z - 0.6, ch.X + a.HalfStuds + a.PostStuds, a.Z + 0.6, top + a.HeightStuds, top + a.HeightStuds + 1, { Name = "ArchBeam", Color = lot.color(a.Color) })
	lot.shapes({ { "box", { ch.X, a.HeightStuds + 1, a.Z }, a.Sign, "SignBoard", { Name = "NameSign", Tag = "NeonSign", Label = "SignText" } } }, top)
	local tr = spec.Trigger
	lot.box(tr[1], tr[3], tr[2], tr[4], top, top + tr[5], { Name = "SlideZone", Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = true, CastShadow = false, Tag = "CloudSlide" })
	local arrive = spec.Arrival
	lot.tagPoint("SkyArrival", "SkyArrival", lot.at(arrive[1], top + m.City.Shell.ServicePointStuds / 2, arrive[2]), -lot.frame.LookVector, {})
end

-- Bay Cinema: the hall (a shell) with a marquee canopy and its name board in chase bulbs, lit poster frames, a blade sign of letters.
function Far.cinema(lot: Lot, helpers: Helpers)
	local m, spec, Kit = lot.m, lot.spec, lot.m.Kit
	local top = lot.top
	pavingGrid(lot, spec.PavingGrid)
	helpers.shell(lot)
	lanterns(lot, spec.Lanterns, top)
	local face = spec.Body[2]
	local height = shellHeight(lot)

	local c = spec.Canopy
	local yb = top + c.BottomStuds
	local yt = yb + c.ThicknessStuds
	local zf = face - c.ReachStuds
	local xa, xb = c.X[1], c.X[2]
	lot.box(xa, zf, xb, face, yb, yt, { Name = "Canopy", Color = lot.color(c.Color) })
	lot.box(xa + 1, zf + 1, xb - 1, face - 0.5, yb - 0.1, yb, { Name = "CanopySoffit", Color = lot.color("WindowLit"), Tag = "NeonSign", Decor = true, CastShadow = false })
	lot.box(xa - 0.3, zf - 0.3, xb + 0.3, zf, yb, yt, { Name = "CanopyEdge", Color = lot.color(c.Edge), Material = NEON, Decor = true, CastShadow = false })
	for _, x in { xa - 0.3, xb } do
		lot.box(x, zf, x + 0.3, face, yb, yt, { Name = "CanopyEdge", Color = lot.color(c.Edge), Material = NEON, Decor = true, CastShadow = false })
	end
	local bd = c.Board
	local boardW = xb - xa - 2
	lot.shapes({ { "box", { 0, yt - top, zf + 0.4 + bd.ThicknessStuds / 2 }, { boardW, bd.HeightStuds, bd.ThicknessStuds }, bd.Color, { Name = "MarqueeBoard", Tag = "NeonSign", Label = "SignText" } } }, top)
	chaseFrame(lot, lot.frame * CFrame.new(0, yt + bd.HeightStuds / 2, zf - 0.1), boardW + 1, bd.HeightStuds + 1, { "Neon.Yellow", "WindowLit" })
	local index = chaseRun(lot, lot.at(xa + 0.5, yb - 0.5, zf + 0.6), lot.at(xb - 0.5, yb - 0.5, zf + 0.6), { "WindowLit" }, 0)
	for _, x in { xa + 0.6, xb - 0.6 } do
		index = chaseRun(lot, lot.at(x, yb - 0.5, zf + 0.6), lot.at(x, yb - 0.5, face - 0.6), { "WindowLit" }, index)
	end
	for _, x in { xa + 2, xb - 2, -8, 8 } do
		Kit.rod(lot.at(x, top + height - 2, face), lot.at(x, yt + bd.HeightStuds - 0.5, zf + 0.9 + bd.ThicknessStuds), c.RodStuds, { Name = "CanopyRod", Color = lot.color("MetalDark"), Decor = true, CastShadow = false, Parent = lot.model })
	end

	local ps = spec.Poster
	for _, poster in spec.Posters do
		local x = poster[1]
		local y0, y1 = top + ps.BottomStuds, top + ps.BottomStuds + ps.HeightStuds
		local fr = ps.FrameStuds
		lot.box(x - ps.WidthStuds / 2 - fr, face - 0.5, x + ps.WidthStuds / 2 + fr, face, y0 - fr, y1 + fr, { Name = "PosterFrame", Color = lot.color(ps.Frame) })
		lot.box(x - ps.WidthStuds / 2, face - 0.7, x + ps.WidthStuds / 2, face - 0.5, y0, y1, { Name = "Poster", Color = lot.color(poster[2]), Decor = true, CastShadow = false })
		lot.shapes({
			{ "cyl", { x, ps.BottomStuds + ps.HeightStuds * 0.62, face - 0.8 }, 0.2, ps.WidthStuds * 0.62, poster[3], { Name = "PosterSpot", Axis = "z", Neon = true, Decor = true, Shadow = false } },
			{ "box", { x, ps.BottomStuds + 1, face - 0.8 }, { ps.WidthStuds - 1.6, 1.4, 0.15 }, poster[3], { Name = "PosterTitle", Neon = true, Decor = true, Shadow = false } },
			{ "box", { x, ps.BottomStuds + 2.9, face - 0.8 }, { ps.WidthStuds - 3, 0.5, 0.15 }, "BuildingWhite", { Name = "PosterLine", Decor = true, Shadow = false } },
		}, top)
		chaseFrame(lot, lot.frame * CFrame.new(x, (y0 + y1) / 2, face - 0.9), ps.WidthStuds + fr * 2 + 0.8, ps.HeightStuds + fr * 2 + 0.8, { "WindowLit" })
	end

	-- The blade: the name's letters one above the other, read from up and down the street.
	local blade = spec.Blade
	local letters = {}
	for letter in string.gmatch(string.upper(lot.row.Name), "%S") do
		table.insert(letters, letter)
	end
	local t, depth, step = blade.ThicknessStuds, blade.DepthStuds, blade.LetterStuds
	local bx = blade.X
	local bottom = top + blade.BottomStuds
	local bladeTop = bottom + #letters * step
	for index, letter in letters do
		local ly1 = bladeTop - (index - 1) * step
		local board = lot.box(bx - t / 2, face - depth, bx + t / 2, face, ly1 - step, ly1, { Name = "BladeLetter", Color = lot.color("SignBoard"), Tag = "NeonSign" })
		for _, side in { Enum.NormalId.Left, Enum.NormalId.Right } do
			m.Props.signFace(m, board, side, letter, m.Palette.SignText)
		end
	end
	local e = blade.EdgeStuds
	local edge = { Name = "BladeEdge", Color = lot.color(blade.Edge), Material = NEON, Decor = true, CastShadow = false }
	lot.box(bx - t / 2 - 0.1, face - depth - e, bx + t / 2 + 0.1, face - depth, bottom - e, bladeTop + e, table.clone(edge))
	lot.box(bx - t / 2 - 0.1, face - depth - e, bx + t / 2 + 0.1, face, bladeTop, bladeTop + e, table.clone(edge))
	lot.box(bx - t / 2 - 0.1, face - depth - e, bx + t / 2 + 0.1, face, bottom - e, bottom, table.clone(edge))
	for _, side in { -1, 1 } do
		chaseRun(lot, lot.at(bx + side * (t / 2 + 0.35), bottom, face - depth + 0.6), lot.at(bx + side * (t / 2 + 0.35), bladeTop, face - depth + 0.6), { "Neon.Yellow" }, 0)
	end
	Kit.ball(lot.at(bx, bladeTop + e + blade.Star * 0.45, face - depth / 2), blade.Star, { Name = "BladeStar", Color = lot.color(blade.StarColor), Material = NEON, Decor = true, CastShadow = false, Parent = lot.model })
end

-- Pieces BuildDress shares. A lot here needs only m, model and color. Never a lot kind.
Far.pieces = { cabinet = cabinet, hangingLamp = hangingLamp, windSock = windSock }

return Far

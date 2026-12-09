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
		Kit.part({
			Name = "Slit",
			Size = Vector3.new(dome.SlitWidthStuds, 0.6, (b - a).Magnitude + 0.3),
			CFrame = CFrame.lookAt(middle, middle + (b - a), normal),
			Color = lot.color(dome.Slit),
			Decor = true,
			Parent = lot.model,
		})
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
	signPost(lot, spec.Sign, top)
end

-- One villa in its own frame (front -z): a stone plinth, two floors, a terracotta gable roof, shuttered windows, a door, a garage, a balcony and a chimney.
local function villa(lot: Lot, frame: CFrame, v: any, wall: string, random: Random)
	local Kit = lot.m.Kit
	local model = Kit.group("Villa", lot.model)
	local bx, bz = v.BodyStuds[1], v.BodyStuds[2]
	local height = v.FloorStuds * v.Floors
	local function box(name: string, size: Vector3, at: Vector3, color: string, props: { [string]: any }?): Part
		local p: { [string]: any } = props or {}
		p.Name = name
		p.Size = size
		p.CFrame = frame * CFrame.new(at)
		p.Color = lot.color(color)
		p.Parent = model
		return Kit.part(p)
	end
	box("Plinth", Vector3.new(bx + 0.8, v.BaseStuds, bz + 0.8), Vector3.new(0, v.BaseStuds / 2 - 0.4, 0), v.Base)
	box("Body", Vector3.new(bx, height, bz), Vector3.new(0, height / 2, 0), wall)
	local roof = v.Roof
	local over = roof.OverhangStuds
	box("Eave", Vector3.new(bx + over * 2, roof.ThicknessStuds, bz + over * 2), Vector3.new(0, height + roof.ThicknessStuds / 2, 0), "Hills.TerracottaDark")
	for _, side in { -1, 1 } do
		local depth = bz / 2 + over
		Kit.wedge({
			Name = "Roof",
			Size = Vector3.new(bx + over * 2, roof.RiseStuds, depth),
			CFrame = frame * CFrame.new(0, height + roof.ThicknessStuds + roof.RiseStuds / 2, side * depth / 2) * CFrame.Angles(0, if side < 0 then 0 else math.pi, 0),
			Color = lot.color("Hills.Terracotta"),
			Parent = model,
		})
	end
	local ch = v.Chimney
	box("Chimney", Vector3.new(ch.Studs[1], ch.Studs[2], ch.Studs[3]), Vector3.new(bx * 0.28, height + ch.Studs[2] / 2 + roof.RiseStuds * 0.4, bz * 0.18), ch.Color)

	local w = v.Windows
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
	local upper = v.FloorStuds + w.SillStuds
	for _, x in { -w.EveryStuds, 0, w.EveryStuds } do
		window("front", x, upper)
		window("back", x, upper)
	end
	window("back", -w.EveryStuds * 0.6, w.SillStuds)
	window("back", w.EveryStuds * 0.6, w.SillStuds)
	for _, face in { "left", "right" } do
		for _, z in { -w.EveryStuds * 0.7, w.EveryStuds * 0.7 } do
			window(face, z, upper)
		end
		window(face, 0, w.SillStuds)
	end

	local door = v.Door
	local doorX = -bx * 0.22
	box("DoorFrame", Vector3.new(door.WidthStuds + 1, door.HeightStuds + 0.6, 0.5), Vector3.new(doorX, (door.HeightStuds + 0.6) / 2, -bz / 2 - 0.2), door.Frame)
	box("Door", Vector3.new(door.WidthStuds, door.HeightStuds, 0.5), Vector3.new(doorX, door.HeightStuds / 2, -bz / 2 - 0.35), door.Color)
	local garage = v.Garage
	local garageX = bx / 2 - garage.WidthStuds / 2 - 1.2
	box("GarageDoor", Vector3.new(garage.WidthStuds, garage.HeightStuds, 0.5), Vector3.new(garageX, garage.HeightStuds / 2, -bz / 2 - 0.3), garage.Color)
	box("GarageLintel", Vector3.new(garage.WidthStuds + 1, 0.8, 0.7), Vector3.new(garageX, garage.HeightStuds + 0.4, -bz / 2 - 0.3), "Hills.Terracotta", { Decor = true })
	local balcony = v.Balcony
	local by = v.FloorStuds
	box("Balcony", Vector3.new(balcony.WidthStuds, 0.6, balcony.DepthStuds), Vector3.new(0, by, -bz / 2 - balcony.DepthStuds / 2), balcony.Color)
	box("BalconyRail", Vector3.new(balcony.WidthStuds, 0.4, 0.4), Vector3.new(0, by + balcony.RailStuds, -bz / 2 - balcony.DepthStuds + 0.2), balcony.Color, { Decor = true })
	for index = 0, 4 do
		local x = -balcony.WidthStuds / 2 + 0.2 + index * (balcony.WidthStuds - 0.4) / 4
		box("BalconyPost", Vector3.new(0.3, balcony.RailStuds, 0.3), Vector3.new(x, by + balcony.RailStuds / 2, -bz / 2 - balcony.DepthStuds + 0.2), balcony.Color, { Decor = true })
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
	for _, row in spec.Rows do
		for index, x in spec.X do
			local frame = turned(lot, x, top, row.Z, row.Deg)
			villa(lot, frame, v, m.Palette.Hills.Villa[(index + row.Z) % #m.Palette.Hills.Villa + 1], random)
			-- The driveway runs from the garage to the lane's edge.
			local garageX = v.BodyStuds[1] / 2 - v.Garage.WidthStuds / 2 - 1.2
			local doorFront = frame * Vector3.new(garageX, 0, -v.BodyStuds[2] / 2)
			local edgeZ = lane.Z + (if row.Z < lane.Z then -half else half)
			local laneSide = lot.frame:PointToObjectSpace(doorFront)
			local a = lot.at(laneSide.X, top, laneSide.Z)
			local b = lot.at(laneSide.X, top, edgeZ)
			Kit.beam(a - UP * 0.3, b - UP * 0.3, v.DriveStuds, 0.6, { Name = "Driveway", Color = lot.color("Hills.Stone"), CastShadow = false, Parent = lot.model })
			-- Hedges along the yard's two sides, short of the lane.
			for _, side in { -1, 1 } do
				local hx = x + side * 18
				local z0 = if row.Z < lane.Z then row.Z - v.BodyStuds[2] / 2 else edgeZ + 2
				local z1 = if row.Z < lane.Z then edgeZ - 2 else row.Z + v.BodyStuds[2] / 2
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

return Far

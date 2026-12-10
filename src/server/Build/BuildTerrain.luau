--!strict
type Ctx = { load: (ModuleScript) -> any }
type Args = { Step: string, Block: number? }
type Box = { number }

local CollectionService = game:GetService("CollectionService")

local VOXEL = 4
local AIR = Enum.Material.Air
local WATER = Enum.Material.Water

local function floorVoxel(value: number): number
	return math.floor(value / VOXEL) * VOXEL
end

local function ceilVoxel(value: number): number
	return math.ceil(value / VOXEL) * VOXEL
end

local function modules(ctx: Ctx)
	local Shared = game.ReplicatedStorage.Source.Shared
	local Build = game.ServerScriptService.Source.Build
	local m = {
		World = ctx.load(Shared.Config.World),
		Palette = ctx.load(Shared.Config.WorldPalette),
		Zones = ctx.load(Shared.Zones),
		Ground = ctx.load(Build.Ground),
		Kit = ctx.load(Build.Kit),
		Props = ctx.load(Build.Props),
		Layout = ctx.load(Shared.RoadLayout),
		PathRoads = ctx.load(Shared.PathRoads),
		Decks = {} :: { any },
		Paths = {} :: { [string]: any },
		Holes = {} :: { any },
		Notch = nil :: any,
	}
	local ids: { string } = {}
	local Plan = ctx.load(Shared.RoadPlan)
	for _, row in Plan.Roads do
		table.insert(ids, row.Id)
	end
	m.Decks = m.Layout.decks(m.World, ids, Plan.PointLimits)
	m.Paths = m.PathRoads.build(m.World, Plan)
	m.PathRoads.clip(m.Decks, m.Paths)
	m.Holes = m.PathRoads.holes(m.World, m.Paths)
	m.Notch = m.PathRoads.notch(m.World, m.Paths)
	return m
end

local function span(World: any): (number, number, number, number)
	local bounds = World.Bounds
	return floorVoxel(bounds.MinX), floorVoxel(bounds.MinZ), ceilVoxel(bounds.MaxX), ceilVoxel(bounds.MaxZ)
end

local function seaLevels(World: any): (number, number)
	local bedTop = floorVoxel(World.SeaFloorY) - VOXEL
	return bedTop - World.Sea.BedThicknessStuds, bedTop
end

local function reach(World: any, entry: any): Box
	local box: Box
	local top = entry.Y
	if entry.Shape == "rect" then
		box = table.clone(entry.Rect)
		top = math.max(entry.Y, entry.SlopeToY or entry.Y)
	else
		local circle = entry.Circle
		box = { circle[1] - circle[3], circle[2] - circle[3], circle[1] + circle[3], circle[2] + circle[3] }
	end
	local margin = 0
	if entry.Edge == "bank" then
		margin = (top - World.SeaFloorY) / World.BankSlope
	elseif entry.Edge == "shore" then
		margin = World.ShoreSkirtStuds + World.ShoreShelfStuds + (World.WaterY - World.ShoreSkirtDepthStuds - World.SeaFloorY) / World.BankSlope
	end
	return { box[1] - margin, box[2] - margin, box[3] + margin, box[4] + margin }
end

local function prepare(m: any)
	local World, Kit = m.World, m.Kit
	local terrain = workspace.Terrain
	terrain:Clear()
	local colored = 0
	for name, hex in m.Palette.Terrain do
		terrain:SetMaterialColor((Enum.Material :: any)[name], Kit.color(hex))
		colored += 1
	end
	local decoration = pcall(function()
		(terrain :: any).Decoration = false
	end)

	local x0, z0, x1, z1 = span(World)
	local margin = World.Sea.MarginStuds
	local bedBottom, bedTop = seaLevels(World)
	local depth = z1 - z0 + margin * 2
	local middleZ = (z0 + z1) / 2
	local strips = 0
	local from = x0 - margin
	while from < x1 + margin do
		local to = math.min(from + World.Sea.FillStripStuds, x1 + margin)
		local middleX, width = (from + to) / 2, to - from
		terrain:FillBlock(
			CFrame.new(middleX, (bedBottom + bedTop) / 2, middleZ),
			Vector3.new(width, bedTop - bedBottom, depth),
			(Enum.Material :: any)[World.Sea.BedMaterial]
		)
		terrain:FillBlock(
			CFrame.new(middleX, (bedTop + World.WaterY) / 2, middleZ),
			Vector3.new(width, World.WaterY - bedTop, depth),
			WATER
		)
		strips += 1
		from = to
		task.wait()
	end
	return { Step = "prepare", MaterialColors = colored, DecorationOff = decoration, SeaStrips = strips }
end

local function writeChunk(m: any, x0: number, z0: number, x1: number, z1: number): number
	local World, Ground, Layout = m.World, m.Ground, m.Layout
	local nx, nz = (x1 - x0) / VOXEL, (z1 - z0) / VOXEL
	local heights = table.create(nx)
	local materials = table.create(nx)
	local cache: { [string]: Enum.Material } = {}
	local highest = -math.huge
	local cutReach = World.CurbCornerRadius + World.RoadBuild.TerrainCutEndStuds
	local near: { any } = {}
	for _, deck in m.Decks do
		local bx0, bz0, bx1, bz1 = Layout.bounds(deck, cutReach)
		if x0 < bx1 and x1 > bx0 and z0 < bz1 and z1 > bz0 then
			table.insert(near, deck)
		end
	end
	local PathRoads = m.PathRoads
	local paths: { [string]: any } = {}
	local anyPath = false
	for id, path in m.Paths do
		local b = path.Bounds
		if x0 < b[3] and x1 > b[1] and z0 < b[4] and z1 > b[2] then
			paths[id] = path
			anyPath = true
		end
	end
	local graded = anyPath or #m.Holes > 0 or m.Notch ~= nil
	for ix = 1, nx do
		local x = x0 + (ix - 0.5) * VOXEL
		local hs, ms = table.create(nz), table.create(nz)
		for iz = 1, nz do
			local z = z0 + (iz - 0.5) * VOXEL
			local height, name, land = Ground.surfaceAt(World, x, z)
			local shaped = height
			if land and graded then
				shaped = PathRoads.ground(World, paths, m.Holes, m.Notch, x, z, height)
			end
			if shaped ~= height then
				height = shaped
			elseif land and #near > 0 then
				height -= Layout.cutAt(World, near, x, z)
			end
			local material = cache[name]
			if not material then
				material = (Enum.Material :: any)[name]
				cache[name] = material
			end
			hs[iz], ms[iz] = height, material
			if height > highest then
				highest = height
			end
		end
		heights[ix], materials[ix] = hs, ms
	end
	if highest <= World.SeaFloorY then
		return 0
	end

	local bottom = seaLevels(World)
	local top = ceilVoxel(highest + World.TerrainBuild.HeadroomStuds)
	local ny = (top - bottom) / VOXEL
	local offset = World.TerrainBuild.SurfaceOffsetStuds
	local waterY = World.WaterY
	local keepWater = World.Sea.ShallowKeepWaterBelow
	local waterOcc = table.create(ny)
	for iy = 1, ny do
		local y = bottom + (iy - 1) * VOXEL
		waterOcc[iy] = math.clamp((waterY - y) / VOXEL, 0, 1)
	end

	local mats, occs = table.create(nx), table.create(nx)
	for ix = 1, nx do
		local hs, ms = heights[ix], materials[ix]
		local matSlab, occSlab = table.create(ny), table.create(ny)
		for iy = 1, ny do
			matSlab[iy], occSlab[iy] = table.create(nz), table.create(nz)
		end
		for iz = 1, nz do
			local height, material = hs[iz], ms[iz]
			local filled = (height - offset - bottom) / VOXEL
			local full = math.floor(filled)
			local partial = filled - full
			for iy = 1, ny do
				local mat, occ = AIR, 0
				if iy <= full then
					mat, occ = material, 1
				elseif iy == full + 1 and partial > 0 and not (height < waterY and partial <= keepWater) then
					mat, occ = material, partial
				elseif waterOcc[iy] > 0 then
					mat, occ = WATER, waterOcc[iy]
				end
				matSlab[iy][iz], occSlab[iy][iz] = mat, occ
			end
		end
		mats[ix], occs[ix] = matSlab, occSlab
	end
	workspace.Terrain:WriteVoxels(
		Region3.new(Vector3.new(x0, bottom, z0), Vector3.new(x1, top, z1)),
		VOXEL,
		mats,
		occs
	)
	return nx * ny * nz
end

local function block(m: any, index: number)
	local World = m.World
	local x0, z0, x1, z1 = span(World)
	local size, chunk = World.TerrainBuild.BlockStuds, World.TerrainBuild.ChunkStuds
	local from = x0 + (index - 1) * size
	local to = math.min(from + size, x1)
	local boxes: { Box } = {}
	for _, entry in World.Land do
		if not entry.Floating then
			table.insert(boxes, reach(World, entry))
		end
	end
	local started = os.clock()
	local chunks, voxels, skipped = 0, 0, 0
	for cx = from, to - 1, chunk do
		for cz = z0, z1 - 1, chunk do
			local ex, ez = math.min(cx + chunk, to), math.min(cz + chunk, z1)
			local touches = false
			for _, box in boxes do
				if cx < box[3] and ex > box[1] and cz < box[4] and ez > box[2] then
					touches = true
					break
				end
			end
			if not touches then
				skipped += 1
				continue
			end
			local written = writeChunk(m, cx, cz, ex, ez)
			if written > 0 then
				chunks += 1
				voxels += written
			else
				skipped += 1
			end
			task.wait()
		end
	end
	return {
		Step = "block",
		Block = index,
		Chunks = chunks,
		Skipped = skipped,
		Voxels = voxels,
		Seconds = math.round((os.clock() - started) * 10) / 10,
	}
end

local function perimeter(World: any, entry: any, Kit: any): { Vector3 }
	local config = World.SeaWall
	local points: { Vector3 } = {}
	local y = entry.Y
	local function line(ax: number, az: number, bx: number, bz: number)
		local length = math.sqrt((bx - ax) ^ 2 + (bz - az) ^ 2)
		local count = math.max(1, math.ceil(length / config.SegmentStuds))
		for step = 0, count - 1 do
			local share = step / count
			table.insert(points, Vector3.new(ax + (bx - ax) * share, y, az + (bz - az) * share))
		end
	end
	local function arc(cx: number, cz: number, radius: number, fromDeg: number, toDeg: number)
		if radius <= 0 then
			return
		end
		local count = math.max(1, math.ceil((toDeg - fromDeg) / config.ArcSegmentDeg))
		for step = 0, count - 1 do
			local direction = Kit.direction(fromDeg + (toDeg - fromDeg) * step / count)
			table.insert(points, Vector3.new(cx + radius * direction.X, y, cz + radius * direction.Z))
		end
	end
	if entry.Shape == "circle" then
		local circle = entry.Circle
		arc(circle[1], circle[2], circle[3], 0, 360)
	else
		local rect = entry.Rect
		local r = entry.CornerRadius or 0
		line(rect[1] + r, rect[2], rect[3] - r, rect[2])
		arc(rect[3] - r, rect[2] + r, r, 0, 90)
		line(rect[3], rect[2] + r, rect[3], rect[4] - r)
		arc(rect[3] - r, rect[4] - r, r, 90, 180)
		line(rect[3] - r, rect[4], rect[1] + r, rect[4])
		arc(rect[1] + r, rect[4] - r, r, 180, 270)
		line(rect[1], rect[4] - r, rect[1], rect[2] + r)
		arc(rect[1] + r, rect[2] + r, r, 270, 360)
	end
	return points
end

-- The stretches of a wall run from a to b (distances along it) that no road crosses: each road leg that crosses the run
-- cuts out its width plus SeaWall.RoadGapStuds on both sides, measured along the wall.
local function openPieces(World: any, a: Vector3, b: Vector3, length: number): { { number } }
	local gap = World.SeaWall.RoadGapStuds
	local wx, wz = b.X - a.X, b.Z - a.Z
	local cuts: { { number } } = {}
	for _, road in World.Roads do
		local points = road.Points
		if not points then
			continue
		end
		for index = 1, #points - 1 do
			local px, pz = points[index][1], points[index][2]
			local rx, rz = points[index + 1][1] - px, points[index + 1][2] - pz
			local denom = wx * rz - wz * rx
			if math.abs(denom) < 1e-9 then
				continue
			end
			local qx, qz = px - a.X, pz - a.Z
			local t = (qx * rz - qz * rx) / denom
			local u = (qx * wz - qz * wx) / denom
			if u < 0 or u > 1 then
				continue
			end
			local fromY, toY = points[index][3] or 0, points[index + 1][3] or 0
			if fromY + (toY - fromY) * u > World.SeaWall.CapHeightStuds + World.SeaWall.RailHeightStuds + World.SeaWall.ClearUnderStuds then
				continue
			end
			local sine = math.abs(denom) / (length * math.sqrt(rx * rx + rz * rz))
			local half = (road.Width / 2 + gap) / math.max(sine, 0.2)
			-- A crossing just past this run's end still opens the part of the run inside the road's width.
			if t * length + half > 0 and t * length - half < length then
				table.insert(cuts, { t * length - half, t * length + half })
			end
		end
	end
	table.sort(cuts, function(x, y)
		return x[1] < y[1]
	end)
	local pieces: { { number } } = {}
	local from = 0
	for _, cut in cuts do
		if cut[1] > from then
			table.insert(pieces, { from, math.min(cut[1], length) })
		end
		from = math.max(from, cut[2])
	end
	if from < length then
		table.insert(pieces, { from, length })
	end
	return pieces
end

local function walls(m: any)
	local World, Kit, Ground, Zones, Palette = m.World, m.Kit, m.Ground, m.Zones, m.Palette
	local kit = Kit.new("BuildTerrain")
	local removed = kit:clear()
	local config = World.SeaWall
	local _, bedTop = seaLevels(World)
	local shift = config.ThicknessStuds / 2 - config.InsetStuds
	local segments = 0
	local models: { [string]: Model } = {}
	local parents: { [Model]: Instance } = {}

	for _, entry in World.Land do
		local sides = entry.SeaWallSides
		if entry.Floating or not (entry.Edge == "seawall" or sides) then
			continue
		end
		local centerX, centerZ
		if entry.Shape == "rect" then
			centerX, centerZ = (entry.Rect[1] + entry.Rect[3]) / 2, (entry.Rect[2] + entry.Rect[4]) / 2
		else
			centerX, centerZ = entry.Circle[1], entry.Circle[2]
		end
		local zone = Zones.at(World.Zones, centerX, entry.Y, centerZ)
		assert(zone, `BuildTerrain: the middle of {entry.Id} is in no zone`)
		local points = perimeter(World, entry, Kit)
		local count = #points
		for index = 1, count do
			local a, b = points[index], points[index % count + 1]
			local along = (b - a).Unit
			local out = Vector3.new(along.Z, 0, -along.X)
			local middle = (a + b) / 2
			if entry.Edge ~= "seawall" then
				local probe = middle + out
				local _, side = Ground.outside(World, entry, probe.X, probe.Z)
				if not table.find(sides, side) then
					continue
				end
			end
			local key = `{zone}/{entry.Id}`
			local model = models[key]
			if not model then
				model = kit:model("SeaWall_" .. entry.Id, nil)
				models[key] = model
				parents[model] = Kit.folder(zone, "Props")
			end

			local length = (b - a).Magnitude
			for _, piece in openPieces(World, a + out * shift, b + out * shift, length) do
				local pa, pb = a + along * piece[1], a + along * piece[2]
				local overlap = config.ThicknessStuds * 0.1
				local a3 = pa + out * shift - along * (if piece[1] <= 0 then overlap else 0)
				local b3 = pb + out * shift + along * (if piece[2] >= length then overlap else 0)
				local y = entry.Y
				local up = Vector3.yAxis
				Kit.beam(a3 + up * (bedTop - y) / 2, b3 + up * (bedTop - y) / 2, config.ThicknessStuds, y - bedTop, {
					Name = "Wall",
					Color = Palette.Concrete,
					Parent = model,
				})
				local capY = y + config.CapHeightStuds / 2
				Kit.beam(
					a3 + up * (capY - y),
					b3 + up * (capY - y),
					config.ThicknessStuds + config.CapOverhangStuds * 2,
					config.CapHeightStuds,
					{ Name = "Cap", Color = Palette.Curb, Parent = model }
				)
				local railBase = config.CapHeightStuds
				local a4, b4 = pa + out * shift, pb + out * shift
				Kit.part({
					Name = "Post",
					Size = Vector3.new(config.PostStuds, config.RailHeightStuds, config.PostStuds),
					CFrame = CFrame.lookAt(a4 + up * (railBase + config.RailHeightStuds / 2), b4 + up * (railBase + config.RailHeightStuds / 2)),
					Color = Palette.MetalDark,
					CastShadow = false,
					Decor = true,
					Parent = model,
				})
				if piece[2] < length then
					Kit.part({
						Name = "Post",
						Size = Vector3.new(config.PostStuds, config.RailHeightStuds, config.PostStuds),
						CFrame = CFrame.lookAt(b4 + up * (railBase + config.RailHeightStuds / 2), b4 + along + up * (railBase + config.RailHeightStuds / 2)),
						Color = Palette.MetalDark,
						CastShadow = false,
						Decor = true,
						Parent = model,
					})
				end
				for _, share in { 1, 0.5 } do
					local height = railBase + config.RailHeightStuds * share - config.RailBarStuds / 2
					Kit.beam(a4 + up * height, b4 + up * height, config.RailBarStuds, config.RailBarStuds, {
						Name = "Rail",
						Color = Palette.MetalDark,
						CastShadow = false,
						CanQuery = false,
						Parent = model,
					})
				end
				-- Rough stone at the foot of the wall: a bare white wall straight into the sea read as unfinished from the bridge.
				local riprap = config.Riprap
				if riprap and table.find(riprap.Lands, entry.Id) then
					local random = Random.new(riprap.Seed + index * 97 + math.floor(piece[1]))
					local span = (pb - pa).Magnitude
					local count = math.max(1, math.floor(span / riprap.EveryStuds))
					for step = 1, count do
						local size = random:NextNumber(riprap.SizeStuds[1], riprap.SizeStuds[2])
						local spot = pa + along * (span * (step - random:NextNumber()) / count) + out * (shift + config.ThicknessStuds / 2 + size * riprap.OutShare)
						Kit.part({
							Name = "Riprap",
							Size = Vector3.new(size, size * riprap.HeightShare, size * 0.85),
							CFrame = CFrame.new(spot.X, World.WaterY + riprap.LiftStuds, spot.Z)
								* CFrame.Angles(random:NextNumber(-0.35, 0.35), random:NextNumber(0, 2 * math.pi), random:NextNumber(-0.35, 0.35)),
							Color = Palette[riprap.Colors[random:NextInteger(1, #riprap.Colors)]],
							Material = Enum.Material.Slate,
							Parent = model,
						})
					end
				end
			end
			segments += 1
		end
		task.wait()
	end
	for model, parent in parents do
		model.Parent = parent
	end
	local report = kit:report()
	report.Step = "walls"
	report.Removed = removed
	report.Segments = segments
	return report
end

-- Flat tiles around the terrain sea, so the water never ends in a straight edge seen from high up.
local function sea(m: any)
	local World, Kit, Palette = m.World, m.Kit, m.Palette
	local config = World.SeaPlane
	local kit = Kit.new("BuildTerrain:sea")
	local removed = kit:clear()
	local model = kit:model("SeaPlane", nil)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local x0, z0, x1, z1 = span(World)
	local margin = World.Sea.MarginStuds
	x0, z0, x1, z1 = x0 - margin, z0 - margin, x1 + margin, z1 + margin
	local width, tile = config.WidthStuds, config.TileStuds
	local top = World.WaterY - config.DropStuds
	local tiles = 0
	local function fill(ax: number, az: number, bx: number, bz: number, at: number)
		local countX, countZ = math.ceil((bx - ax) / tile), math.ceil((bz - az) / tile)
		local stepX, stepZ = (bx - ax) / countX, (bz - az) / countZ
		for i = 0, countX - 1 do
			for j = 0, countZ - 1 do
				Kit.part({
					Name = "Sea",
					Size = Vector3.new(stepX, config.ThicknessStuds, stepZ),
					CFrame = CFrame.new(ax + (i + 0.5) * stepX, at - config.ThicknessStuds / 2, az + (j + 0.5) * stepZ),
					Color = Palette.SeaFar,
					CanCollide = false,
					CanQuery = false,
					CastShadow = false,
					Parent = model,
				})
				tiles += 1
			end
		end
	end
	fill(x0 - width, z0 - width, x0, z1 + width, top)
	fill(x1, z0 - width, x1 + width, z1 + width, top)
	fill(x0, z0 - width, x1, z0, top)
	fill(x0, z1, x1, z1 + width, top)

	-- Terrain past the streaming radius never reaches the client, so a high camera saw the void beside the loaded island. The backdrop lies inside the solid terrain and shows only where it has not streamed in; at the water line it would hide the sandy shelves.
	local floor = seaLevels(World) - config.DropStuds
	-- It runs on under the outer tiles: ending at their edge, it left a gap below the step that a steep view fell through (W33, G7.4 round 3).
	local under = config.UnderlapStuds
	fill(x0 - under, z0 - under, x1 + under, z1 + under, floor)
	local lands = 0
	for _, entry in World.Land do
		if entry.Floating or entry.Edge == "bank" or (entry.Shape ~= "rect" and entry.Shape ~= "circle") then
			continue
		end
		local landTop = math.min(entry.Y, entry.SlopeToY or entry.Y) - config.LandDropStuds
		local thickness = landTop - floor
		local function props()
			return {
				Name = "Land",
				Color = Palette.Terrain[entry.Material],
				Material = (Enum.Material :: any)[entry.Material],
				CanCollide = false,
				CanQuery = false,
				CastShadow = false,
				Parent = model,
			}
		end
		if entry.Shape == "circle" then
			local circle = entry.Circle
			Kit.disc(circle[1], circle[2], circle[3], landTop, thickness, props())
		else
			local rect = entry.Rect
			local radius = entry.CornerRadius or 0
			Kit.slab(rect[1] + radius, rect[2], rect[3] - radius, rect[4], landTop, thickness, props())
			if radius > 0 then
				Kit.slab(rect[1], rect[2] + radius, rect[1] + radius, rect[4] - radius, landTop, thickness, props())
				Kit.slab(rect[3] - radius, rect[2] + radius, rect[3], rect[4] - radius, landTop, thickness, props())
				for _, corner in { { rect[1], rect[2] }, { rect[3], rect[2] }, { rect[1], rect[4] }, { rect[3], rect[4] } } do
					local cx = corner[1] + (if corner[1] == rect[1] then radius else -radius)
					local cz = corner[2] + (if corner[2] == rect[2] then radius else -radius)
					Kit.disc(cx, cz, radius, landTop, thickness, props())
				end
			end
		end
		lands += 1
	end
	model.Parent = Kit.world()
	local report = kit:report()
	report.Step = "sea"
	report.Removed = removed
	report.Tiles = tiles
	report.Lands = lands
	return report
end

local function check(m: any)
	local World = m.World
	local function only(list: { Instance }): RaycastParams
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = list
		params.IgnoreWater = true
		return params
	end
	-- A check point on a road is met by the deck, since the terrain is cut under it, and a bridge over a check point must not hide the ground below.
	local surfaces = { only({ workspace.Terrain }), only(CollectionService:GetTagged(World.RoadBuild.DeckTag)) }
	local rows = {}
	local worst, failed = 0, 0
	for _, row in World.HeightChecks do
		local measured, off = nil, math.huge
		for _, params in surfaces do
			local hit = workspace:Raycast(Vector3.new(row.At[1], 1000, row.At[2]), Vector3.new(0, -2000, 0), params)
			if hit and math.abs(hit.Position.Y - row.Y) < off then
				measured = math.round(hit.Position.Y * 100) / 100
				off = math.abs(hit.Position.Y - row.Y)
			end
		end
		if off > World.HeightCheckToleranceStuds then
			failed += 1
		end
		worst = math.max(worst, off)
		table.insert(rows, `{row.Name}: want {row.Y}, got {measured}`)
	end
	return { Step = "check", Rows = rows, Worst = math.round(worst * 100) / 100, Failed = failed, Count = #rows }
end

-- Bands of another rock across a cliff face: one tone of Rock read as a bare faceted wedge into the sea (Westside, loop pass 2).
local function strata(m: any)
	local painted = 0
	for _, face in m.World.Strata or {} do
		local r = face.Region
		for _, band in face.Bands do
			local low, high = Vector3.new(r[1], band[1], r[2]), Vector3.new(r[3], band[2], r[4])
			workspace.Terrain:ReplaceMaterial(Region3.new(low, high):ExpandToGrid(4), 4, (Enum.Material :: any)[face.From], (Enum.Material :: any)[band[3]])
			painted += 1
		end
		task.wait()
	end
	return { Step = "strata", Bands = painted }
end

-- Boulders along a cliff's foot at the waterline: the Westside cliff dropped straight into the sea (loop pass 2).
local function rocks(m: any)
	local World, Kit, Palette = m.World, m.Kit, m.Palette
	local kit = Kit.new("BuildTerrain:rocks")
	local removed = kit:clear()
	local made = 0
	for index, line in World.ShoreRocks or {} do
		local model = kit:model("ShoreRocks_" .. index, nil)
		local random = Random.new(line.Seed)
		local a, b = Vector3.new(line.From[1], 0, line.From[2]), Vector3.new(line.To[1], 0, line.To[2])
		local along = (b - a).Unit
		local out = along:Cross(Vector3.yAxis) * line.Side
		local count = math.floor((b - a).Magnitude / line.EveryStuds)
		for step = 0, count do
			local size = random:NextNumber(line.SizeStuds[1], line.SizeStuds[2])
			local height = size * random:NextNumber(line.HeightShare[1], line.HeightShare[2])
			local spot = a + along * (step * line.EveryStuds + random:NextNumber(-2, 2)) + out * random:NextNumber(line.OutStuds[1], line.OutStuds[2])
			local path = line.Colors[random:NextInteger(1, #line.Colors)]
			local value: any = Palette
			for piece in string.gmatch(path, "[^%.]+") do
				value = value[tonumber(piece) or piece]
			end
			Kit.part({
				Name = "ShoreRock",
				Size = Vector3.new(size, height, size * random:NextNumber(0.7, 1)),
				CFrame = CFrame.new(spot.X, World.WaterY + height / 2 - line.SinkStuds, spot.Z) * CFrame.Angles(random:NextNumber(-0.3, 0.3), random:NextNumber(0, 2 * math.pi), random:NextNumber(-0.3, 0.3)),
				Color = value,
				Material = Enum.Material.Slate,
				Parent = model,
			})
			made += 1
		end
		model.Parent = Kit.folder(line.Zone, "Props")
	end
	-- Conifers down a bare cliff face, where a ray finds one of the grove's rocks between MinY and MaxY.
	for index, grove in World.CliffTrees or {} do
		local model = kit:model("CliffTrees_" .. index, nil)
		local random = Random.new(grove.Seed)
		local r = grove.Region
		local x = r[1]
		while x <= r[3] do
			local z = r[2]
			while z <= r[4] do
				local px = x + random:NextNumber(-1, 1) * grove.JitterStuds
				local pz = z + random:NextNumber(-1, 1) * grove.JitterStuds
				local hit = workspace:Raycast(Vector3.new(px, grove.ProbeTopY, pz), Vector3.new(0, -grove.ProbeTopY - 50, 0))
				local keep = random:NextNumber() < grove.Share
				if keep and hit and hit.Instance == workspace.Terrain and table.find(grove.Materials, hit.Material.Name) and hit.Position.Y >= grove.MinY and hit.Position.Y <= grove.MaxY then
					m.Props.conifer(m, model, hit.Position - Vector3.yAxis * grove.SinkStuds, random:NextInteger(1, 1000000))
					made += 1
				end
				z += grove.EveryStuds
			end
			x += grove.EveryStuds
			task.wait()
		end
		model.Parent = Kit.folder(grove.Zone, "Props")
	end
	local report = kit:report()
	report.Step = "rocks"
	report.Removed = removed
	report.Rocks = made
	return report
end

local function steps(ctx: Ctx): { Args }
	local World = modules(ctx).World
	local x0, _, x1 = span(World)
	local list: { Args } = { { Step = "prepare" } }
	for index = 1, math.ceil((x1 - x0) / World.TerrainBuild.BlockStuds) do
		table.insert(list, { Step = "block", Block = index })
	end
	table.insert(list, { Step = "strata" })
	table.insert(list, { Step = "rocks" })
	table.insert(list, { Step = "walls" })
	table.insert(list, { Step = "sea" })
	return list
end

local function run(ctx: Ctx, args: Args?)
	local m = modules(ctx)
	local step = if args then args.Step else "prepare"
	if step == "prepare" then
		return prepare(m)
	elseif step == "block" then
		return block(m, (args :: Args).Block :: number)
	elseif step == "strata" then
		return strata(m)
	elseif step == "rocks" then
		return rocks(m)
	elseif step == "walls" then
		return walls(m)
	elseif step == "sea" then
		return sea(m)
	elseif step == "check" then
		return check(m)
	end
	error("BuildTerrain: unknown step " .. tostring(step), 0)
end

return { run = run, steps = steps }

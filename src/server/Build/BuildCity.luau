--!strict
-- The main island's buildings and lots, one step per lot, dressed from Config/City in the lot's own frame.
type Ctx = { load: (ModuleScript) -> any }
type Args = { Step: string, Id: string }
type Props = { [string]: any }

local BUILDER = "BuildCity"
local UP = Vector3.yAxis

local function modules(ctx: Ctx)
	local Shared = game.ReplicatedStorage.Source.Shared
	local Build = game.ServerScriptService.Source.Build
	return {
		World = ctx.load(Shared.Config.World),
		City = ctx.load(Shared.Config.City),
		Palette = ctx.load(Shared.Config.WorldPalette),
		Lighting = ctx.load(Shared.Config.Lighting),
		Theme = ctx.load(Shared.Config.Theme),
		Text = ctx.load(Shared.Config.Text),
		Sprint = ctx.load(Shared.Config.Sprint),
		Callouts = ctx.load(Shared.Config.Callouts),
		Life = ctx.load(Shared.Config.Life),
		Physics = ctx.load(Shared.Config.VehiclePhysics),
		Kit = ctx.load(Build.Kit),
		Layout = ctx.load(Shared.RoadLayout),
		Props = ctx.load(Build.Props),
		Ground = ctx.load(Build.Ground),
		Custom = ctx.load(Build.CityCustom),
		FarLots = ctx.load(Shared.Config.FarLots),
		Far = ctx.load(Build.FarCustom),
		PathRoads = ctx.load(Shared.PathRoads),
		RoadPlan = ctx.load(Shared.RoadPlan),
	}
end

local function specOf(City: any, FarLots: any, id: string): any
	return City.Lots[id] or FarLots.Lots[id]
end

local function colorOf(palette: any, path: string): string
	if string.sub(path, 1, 1) == "#" then
		return path
	end
	local value = palette
	for piece in string.gmatch(path, "[^%.]+") do
		value = value[tonumber(piece) or piece]
	end
	assert(type(value) == "string", `BuildCity: no palette color {path}`)
	return value
end

local function rowOf(World: any, id: string): any
	for _, list in { World.Landmarks, World.Fillers } do
		for _, row in list do
			if row.Id == id then
				return row
			end
		end
	end
	error(`BuildCity: no lot {id} in World.Landmarks or World.Fillers`, 0)
end

export type Lot = {
	m: any,
	kit: any,
	id: string,
	row: any,
	spec: any,
	model: Model,
	frame: CFrame,
	top: number,
	hw: number,
	hd: number,
	folder: Instance,
	at: (x: number, y: number, z: number) -> Vector3,
	box: (x0: number, z0: number, x1: number, z1: number, y0: number, y1: number, props: Props) -> Part,
	shapes: (list: { any }, base: number, parent: Instance?) -> (),
	color: (path: string) -> string,
	tagPoint: (name: string, tag: string, position: Vector3, facing: Vector3, attributes: { [string]: any }) -> Part,
}

local function signFace(m: any, board: BasePart, face: Enum.NormalId, text: string, colorHex: string)
	m.Props.signFace(m, board, face, text, colorHex)
end

local function lotOf(m: any, kit: any, id: string, folder: Instance): Lot
	local World, Kit, City = m.World, m.Kit, m.City
	local row = rowOf(World, id)
	local spec = specOf(City, m.FarLots, id)
	assert(spec, `BuildCity: no Config/City.Lots or Config/FarLots.Lots entry for {id}`)
	local level = m.Layout.levels(World)
	local facing = spec.FrontDeg or 0
	-- The frame stays at height 0: every height in a lot is absolute, like top.
	local frame = Kit.facing(Vector3.new(row.Position[1], 0, row.Position[2]), facing)
	local swap = facing % 180 == 90
	local model = Kit.static(kit:model(id, nil))
	model:SetAttribute("LandmarkId", id)
	model:AddTag(World.ProxyBuild.LandmarkTag)
	local lot = {
		m = m,
		kit = kit,
		id = id,
		row = row,
		spec = spec,
		model = model,
		frame = frame,
		top = (row.Y or 0) + level.WalkTop - World.GroundY + World.LoopLots.PadLiftStuds,
		hw = (if swap then row.Size[2] else row.Size[1]) / 2,
		hd = (if swap then row.Size[1] else row.Size[2]) / 2,
		folder = folder,
	} :: any
	function lot.color(path: string): string
		return colorOf(m.Palette, path)
	end
	function lot.at(x: number, y: number, z: number): Vector3
		return frame * Vector3.new(x, y, z)
	end
	function lot.box(x0: number, z0: number, x1: number, z1: number, y0: number, y1: number, props: Props): Part
		props.Size = Vector3.new(math.abs(x1 - x0), y1 - y0, math.abs(z1 - z0))
		props.CFrame = frame * CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)
		props.Parent = props.Parent or model
		return Kit.part(props)
	end
	function lot.tagPoint(name: string, tag: string, position: Vector3, facingDirection: Vector3, attributes: { [string]: any }): Part
		local size = City.Shell.ServicePointStuds
		local point = Kit.part({
			Name = name,
			Size = Vector3.new(size, size, size),
			CFrame = CFrame.lookAt(position, position + facingDirection),
			Transparency = 1,
			Decor = true,
			CastShadow = false,
			Tag = tag,
			Parent = model,
		})
		for key, value in attributes do
			point:SetAttribute(key, value)
		end
		return point
	end
	function lot.shapes(list: { any }, base: number, parent: Instance?)
		local into = parent or model
		local function look(color: string, opts: any): Props
			opts = opts or {}
			local props: Props = {
				Name = opts.Name or "Detail",
				Color = lot.color(color),
				Parent = into,
			}
			if opts.Material then
				props.Material = (Enum.Material :: any)[opts.Material]
			elseif opts.Neon then
				props.Material = Enum.Material.Neon
			end
			if opts.Transparency then
				props.Transparency = opts.Transparency
			end
			if opts.Decor then
				props.Decor = true
			end
			if opts.Shadow == false then
				props.CastShadow = false
			end
			return props
		end
		local function finish(part: BasePart, opts: any)
			if opts and opts.Tag then
				part:AddTag(opts.Tag)
			end
			if opts and opts.Wind then
				part:AddTag(m.Life.Flags.Tag)
			end
			if opts and opts.Index then
				part:SetAttribute("Index", opts.Index)
			end
			for key, value in (opts and opts.Attributes) or {} do
				part:SetAttribute(key, value)
			end
			if opts and opts.Label then
				for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
					signFace(m, part, face, row.Name, lot.color(opts.Label))
				end
			end
		end
		for _, shape in list do
			local kind = shape[1]
			if kind == "box" then
				local p, s = shape[2], shape[3]
				local props = look(shape[4], shape[5])
				props.Size = Vector3.new(s[1], s[2], s[3])
				props.CFrame = frame * CFrame.new(p[1], base + p[2] + s[2] / 2, p[3]) * CFrame.Angles(0, math.rad((shape[5] and shape[5].Yaw) or 0), 0)
				finish(Kit.part(props), shape[5])
			elseif kind == "cyl" then
				local p, opts = shape[2], shape[6]
				local props = look(shape[5], opts)
				if opts and opts.Axis == "z" then
					local a = lot.at(p[1], base + p[2], p[3])
					finish(Kit.rod(a - frame.LookVector * (shape[3] / 2), a + frame.LookVector * (shape[3] / 2), shape[4], props), opts)
				else
					finish(Kit.column(lot.at(p[1], base + p[2], p[3]), shape[3], shape[4], props), opts)
				end
			elseif kind == "ball" then
				local p = shape[2]
				finish(Kit.ball(lot.at(p[1], base + p[2], p[3]), shape[3], look(shape[4], shape[5])), shape[5])
			elseif kind == "egg" then
				local p, s = shape[2], shape[3]
				local props = look(shape[4], shape[5])
				props.Size = Vector3.new(s[1], s[2], s[3])
				props.CFrame = frame * CFrame.new(p[1], base + p[2], p[3])
				local part = Kit.part(props)
				local mesh = Instance.new("SpecialMesh")
				mesh.MeshType = Enum.MeshType.Sphere
				mesh.Parent = part
				finish(part, shape[5])
			elseif kind == "rod" then
				local a, b = shape[2], shape[3]
				finish(Kit.rod(lot.at(a[1], base + a[2], a[3]), lot.at(b[1], base + b[2], b[3]), shape[4], look(shape[5], shape[6])), shape[6])
			elseif kind == "container" then
				local p = shape[2]
				m.Props.container(m, into, frame * CFrame.new(p[1], base + p[2], p[3]) * CFrame.Angles(0, -math.rad(shape[3]), 0), lot.color(shape[4]))
			elseif kind == "lantern" then
				local p = shape[2]
				m.Props.lantern(m, into, lot.at(p[1], base + p[2], p[3]))
			elseif kind == "car" then
				-- A parked car from the vehicle library, as scenery: anchored, seats shut, wheels on the floor.
				local p, opts = shape[2], shape[5] or {}
				local assets = game.ReplicatedStorage:FindFirstChild("Assets")
				local library = assets and assets:FindFirstChild(m.Physics.Folders.Library)
				local source = library and library:FindFirstChild(shape[4])
				if not source or not source:IsA("Model") then
					error(`BuildCity: no library car {tostring(shape[4])}; run BuildVehicleLibrary first`, 0)
				end
				local model = source:Clone()
				for _, item in model:GetDescendants() do
					if item:IsA("BasePart") then
						item.Anchored = true
						item.CanTouch = false
					end
					if item:IsA("Seat") or item:IsA("VehicleSeat") then
						item.Disabled = true
					end
				end
				for _, item in model:GetDescendants() do
					if item:IsA("Script") or item:IsA("LocalScript") or item:IsA("VectorForce") then
						item:Destroy()
					end
				end
				local spot = frame * CFrame.new(p[1], base + p[2], p[3]) * CFrame.Angles(0, -math.rad(shape[3]), 0)
				model:PivotTo(spot)
				local box, size = model:GetBoundingBox()
				model:PivotTo(model:GetPivot() + UP * (spot.Y - (box.Y - size.Y / 2)))
				model.Name = opts.Name or shape[4]
				model.Parent = into
			else
				error(`BuildCity: unknown shape {tostring(kind)}`, 0)
			end
		end
	end
	return lot :: Lot
end

local function pad(lot: Lot)
	local spec = lot.spec
	if not spec.Pad then
		return
	end
	local thickness = lot.m.World.LoopLots.PadThicknessStuds
	local rect = spec.PadRect or { -lot.hw, -lot.hd, lot.hw, lot.hd }
	local part = lot.box(rect[1], rect[2], rect[3], rect[4], lot.top - thickness, lot.top, { Name = "Pad", Color = lot.color(spec.Pad), CastShadow = false })
	lot.model.PrimaryPart = part
end

local function frontOf(lot: Lot): Vector3
	return lot.frame.LookVector
end

local function dressing(lot: Lot)
	local m, spec = lot.m, lot.spec
	local function standing(x: number, z: number, deg: number): CFrame
		return lot.frame * CFrame.new(x, lot.top, z) * CFrame.Angles(0, -math.rad(deg), 0)
	end
	for _, bench in spec.Benches or {} do
		m.Props.bench(m, lot.model, standing(bench[1], bench[2], bench[3]))
	end
	for _, bin in spec.Bins or {} do
		m.Props.bin(m, lot.model, lot.at(bin[1], lot.top, bin[2]))
	end
	local planter = m.World.LoopLots.corner_market.PlanterStuds
	for index, spot in spec.Planters or {} do
		lot.box(spot[1] - planter[2] / 2, spot[2] - planter[1] / 2, spot[1] + planter[2] / 2, spot[2] + planter[1] / 2, lot.top, lot.top + planter[3], {
			Name = "Planter",
			Color = lot.color("Wood"),
		})
		for step = -1, 1, 2 do
			m.Props.bush(m, lot.model, lot.at(spot[1], lot.top + planter[3] - 0.6, spot[2] + step * planter[1] / 4), #lot.id * 7 + index * 3 + step)
		end
	end
	for index, tree in spec.Trees or {} do
		m.Props.tree(m, lot.model, lot.at(tree[1], lot.top, tree[2]), #lot.id * 31 + index)
	end
	for index, spot in spec.LawnBeds or {} do
		m.Props.flowerBed(m, lot.model, lot.at(spot[1], lot.top, spot[2]), #lot.id * 17 + index)
	end
	if spec.Extras then
		lot.shapes(spec.Extras, lot.top)
	end
	local pennants = spec.Pennants
	if pennants then
		for _, span in pennants.Spans do
			local a = lot.frame * Vector3.new(span[1], lot.top + pennants.Y, pennants.Z)
			local b = lot.frame * Vector3.new(span[2], lot.top + pennants.Y, pennants.Z)
			m.Props.pennants(m, lot.model, a, b, pennants, lot.color)
		end
	end
	local fire = spec.FirePoint
	if fire then
		for _, row in m.World.Callouts.FirePoints do
			if row.Landmark == lot.id then
				local size = m.City.Shell.FireAnchorStuds
				local frame = lot.frame * CFrame.new(fire[1], lot.top + size / 2, fire[2]) * CFrame.Angles(0, -math.rad(fire[3]), 0)
				local anchor = m.Kit.part({
					Name = "FirePoint",
					Size = Vector3.new(size, size, size),
					CFrame = frame,
					Transparency = 1,
					Decor = true,
					CastShadow = false,
					Tag = "FirePoint",
					Parent = lot.model,
				})
				anchor:SetAttribute("Id", row.Id)
				anchor:SetAttribute("Zone", lot.row.Zone)
				anchor:SetAttribute("Prop", row.Prop)
			end
		end
	end
	local door = spec.DoorPoint
	if door then
		local size = m.City.Shell.DoorPointStuds
		local frame = lot.frame * CFrame.new(door[1], (door[4] or lot.top) + size / 2, door[2]) * CFrame.Angles(0, -math.rad(door[3]), 0)
		lot.tagPoint("DoorPoint", "DoorPoint", frame.Position, frame.LookVector, { Zone = lot.row.Zone })
	end
end

local function signBoard(lot: Lot, center: Vector3, width: number, height: number, text: string): Part
	local m, Kit = lot.m, lot.m.Kit
	local sign = m.City.Shell.Sign
	local board = Kit.part({
		Name = "Sign",
		Size = Vector3.new(width, height, sign.DepthStuds),
		CFrame = CFrame.lookAt(center, center + frontOf(lot)),
		Color = lot.color("SignBoard"),
		Parent = lot.model,
	})
	signFace(m, board, Enum.NormalId.Front, text, m.Palette.SignText)
	board:AddTag("NeonSign")
	-- The board keeps its dark face at night (only the text goes full bright), so a lit bar over it is what reads as a glowing sign.
	local bar = Kit.part({
		Name = "SignLight",
		Size = Vector3.new(width + sign.LightBarStuds[2], sign.LightBarStuds[1], sign.DepthStuds + sign.LightBarStuds[2]),
		CFrame = board.CFrame * CFrame.new(0, height / 2 + sign.LightBarStuds[1] / 2, 0),
		Color = lot.color("WindowLit"),
		Decor = true,
		CastShadow = false,
		Parent = lot.model,
	})
	bar:AddTag("NeonSign")
	return board
end

local function curbCuts(lot: Lot)
	local m, Kit = lot.m, lot.m.Kit
	local shell = m.City.Shell
	local level = m.Layout.levels(m.World)
	for _, cut in lot.spec.CurbCuts or {} do
		local x, width = cut[1], cut[2]
		local edge = -lot.hd - (lot.spec.FrontToDeckStuds or shell.FrontToDeckStuds)
		local foot = edge - (lot.spec.RampRunStuds or shell.RampRunStuds)
		local apronTop = level.CurbTop + shell.ApronLiftStuds
		local rise = apronTop - level.DeckTop
		local run = edge - foot
		local slope = math.atan2(rise, run)
		local length = math.sqrt(rise * rise + run * run)
		local thickness = m.World.RoadBuild.DeckThicknessStuds
		local middle = lot.frame * CFrame.new(x, (apronTop + level.DeckTop) / 2, (edge + foot) / 2)
		Kit.part({
			Name = "CurbRamp",
			Size = Vector3.new(width, thickness, length),
			CFrame = middle * CFrame.Angles(-slope, 0, 0) * CFrame.new(0, -thickness / 2, 0),
			Color = lot.color("Sidewalk"),
			Parent = lot.model,
		})
		lot.box(x - width / 2, edge, x + width / 2, -lot.hd, level.WalkTop - shell.BaseStuds, apronTop, { Name = "Apron", Color = lot.color("Concrete"), CastShadow = false })
	end
end

local function shell(lot: Lot)
	local m, Kit = lot.m, lot.m.Kit
	local spec, defaults = lot.spec, lot.m.City.Shell
	local body = spec.Body
	local x0, z0, x1, z1 = body[1], body[2], body[3], body[4]
	local top = lot.top
	local wallT = defaults.WallStuds
	local ground = spec.GroundStoryStuds or defaults.GroundStoryStuds
	local stories = math.max(1, spec.Floors or lot.row.Floors or 1)
	local height = ground + (stories - 1) * defaults.StoryStuds
	local wallColor, trimColor = lot.color(spec.Wall), lot.color(spec.Trim)
	local material = if spec.Material then (Enum.Material :: any)[spec.Material] else nil
	local glassBottom = defaults.GlassBottomStuds
	local glassTop = spec.GlassTopStuds or defaults.GlassTopStuds
	local doorHeight = defaults.DoorHeightStuds

	local function wall(ax0: number, az0: number, ax1: number, az1: number, y0: number, y1: number)
		if ax1 - ax0 < 0.05 or y1 - y0 < 0.05 then
			return
		end
		local props: Props = { Name = "Wall", Color = wallColor }
		if material then
			props.Material = material
		end
		lot.box(ax0, az0, ax1, az1, top + y0, top + y1, props)
	end

	-- The front wall, cut by its openings: glass from y glassBottom, doors and bays from the floor.
	local openings: { { number } } = {}
	local door = spec.Door
	if door then
		table.insert(openings, { door[1] - door[2] / 2, door[1] + door[2] / 2, 0, doorHeight, 0 })
	end
	for _, bay in spec.Bays or {} do
		table.insert(openings, { bay[1] - bay[2] / 2, bay[1] + bay[2] / 2, 0, bay[3], 1 })
	end
	local glass = spec.Glass
	if glass then
		local cuts = {}
		for _, opening in openings do
			table.insert(cuts, { opening[1] - defaults.FrameStuds, opening[2] + defaults.FrameStuds })
		end
		for _, piece in m.Layout.subtract(glass[1], glass[2], cuts) do
			table.insert(openings, { piece[1], piece[2], glassBottom, glassTop, 2 })
		end
	end
	table.sort(openings, function(a, b)
		return a[1] < b[1]
	end)
	local cursor = x0
	for _, opening in openings do
		wall(cursor, z0, opening[1], z0 + wallT, 0, ground)
		wall(opening[1], z0, opening[2], z0 + wallT, 0, opening[3])
		wall(opening[1], z0, opening[2], z0 + wallT, opening[4], ground)
		cursor = opening[2]
	end
	wall(cursor, z0, x1, z0 + wallT, 0, ground)
	if height > ground then
		wall(x0, z0, x1, z0 + wallT, ground, height)
	end
	wall(x0, z1 - wallT, x1, z1, 0, height)

	-- Side walls, with the side bays cut out.
	for _, side in { -1, 1 } do
		local xa = if side < 0 then x0 else x1 - wallT
		local xb = xa + wallT
		local zCursor = z0 + wallT
		local cuts = {}
		for _, bay in spec.SideBays or {} do
			if bay[1] == side then
				table.insert(cuts, bay)
			end
		end
		table.sort(cuts, function(a, b)
			return a[2] < b[2]
		end)
		for _, bay in cuts do
			local b0, b1 = bay[2] - bay[3] / 2, bay[2] + bay[3] / 2
			wall(xa, zCursor, xb, b0, 0, ground)
			wall(xa, b0, xb, b1, bay[4], ground)
			lot.box(xa - 0.1, b0, xb + 0.1, b1, top + bay[4] - defaults.RollDoorStuds[1], top + bay[4], { Name = "RollDoor", Color = trimColor, Decor = true, CastShadow = false })
			zCursor = b1
		end
		wall(xa, zCursor, xb, z1 - wallT, 0, ground)
		if height > ground then
			wall(xa, z0 + wallT, xb, z1 - wallT, ground, height)
		end
	end

	for _, opening in openings do
		local kind = opening[5]
		if kind == 2 then
			local pane = lot.box(opening[1], z0 + 0.35, opening[2], z0 + 0.65, top + opening[3], top + opening[4], {
				Name = "Glass",
				Color = lot.color("WindowDay"),
				Transparency = 0.45,
				CastShadow = false,
			})
			pane:AddTag("LitWindow")
			pane:SetAttribute("Storefront", true)
			local at = opening[1] + defaults.MullionEveryStuds
			while at < opening[2] - 0.5 do
				lot.box(at - defaults.MullionStuds / 2, z0 - 0.1, at + defaults.MullionStuds / 2, z0 + 0.4, top + opening[3], top + opening[4], {
					Name = "Mullion",
					Color = lot.color("MetalDark"),
					Decor = true,
					CastShadow = false,
				})
				at += defaults.MullionEveryStuds
			end
		elseif kind == 1 then
			lot.box(opening[1], z0 - 0.2, opening[2], z0 + wallT, top + opening[4] - defaults.RollDoorStuds[1], top + opening[4], { Name = "RollDoor", Color = trimColor, Decor = true, CastShadow = false })
			lot.box(opening[1] + 1, z0 - 0.3, opening[2] - 1, z0 - 0.1, top + opening[4] + 0.4, top + opening[4] + 0.9, { Name = "BayLight", Color = lot.color("WindowLit"), Decor = true, CastShadow = false, Tag = "NeonSign" })
		end
		for _, edge in { opening[1], opening[2] } do
			lot.box(edge - defaults.FrameStuds / 2, z0 - 0.15, edge + defaults.FrameStuds / 2, z0 + wallT, top + opening[3], top + opening[4], {
				Name = "Frame",
				Color = if kind == 2 then lot.color("MetalDark") else trimColor,
				Decor = true,
				CastShadow = false,
			})
		end
	end

	-- A blank side wall read as a dead block from the street corner (Phase 7, Main Street).
	local sideGlass = defaults.SideGlass
	for _, run in spec.SideGlass or {} do
		local side, from, to = run[1], run[2], run[3]
		local face = if side < 0 then x0 else x1
		local function slab(reach: number, za: number, zb: number, y0: number, y1: number, props: Props): BasePart
			local outer = face + side * reach
			return lot.box(math.min(face, outer), za, math.max(face, outer), zb, top + y0, top + y1, props)
		end
		local cuts = {}
		for _, bay in spec.SideBays or {} do
			if bay[1] == side then
				table.insert(cuts, { bay[2] - bay[3] / 2 - defaults.FrameStuds * 2, bay[2] + bay[3] / 2 + defaults.FrameStuds * 2 })
			end
		end
		for _, piece in m.Layout.subtract(from, to, cuts) do
			local za, zb = piece[1], piece[2]
			local count = math.max(1, math.round((zb - za) / sideGlass.EveryStuds))
			-- One pane per bay, lit at the storefront level: a single long pane bloomed to a white slab at night.
			for index = 0, count - 1 do
				local pane = slab(sideGlass.ProudStuds, za + index * (zb - za) / count, za + (index + 1) * (zb - za) / count, glassBottom, glassTop, { Name = "Glass", Color = lot.color("WindowDay"), CastShadow = false })
				pane:AddTag("LitWindow")
				pane:SetAttribute("Storefront", true)
			end
			for index = 0, count do
				local at = za + index * (zb - za) / count
				slab(sideGlass.MullionProudStuds, at - defaults.MullionStuds / 2, at + defaults.MullionStuds / 2, glassBottom, glassTop, { Name = "Mullion", Color = lot.color("MetalDark"), Decor = true, CastShadow = false })
			end
			for _, band in { { glassBottom - defaults.FrameStuds, glassBottom }, { glassTop, glassTop + defaults.FrameStuds } } do
				slab(sideGlass.MullionProudStuds, za - defaults.FrameStuds / 2, zb + defaults.FrameStuds / 2, band[1], band[2], { Name = "Frame", Color = trimColor, Decor = true, CastShadow = false })
			end
		end
	end

	-- Upper floors: window panes laid on the faces, a trim band at each floor.
	local window = spec.UpperWindow or defaults.UpperWindow
	local function panes(faceAxis: string, fixed: number, outward: number, from: number, to: number)
		for story = 2, stories do
			local base = ground + (story - 2) * defaults.StoryStuds
			local count = if window.Ribbon then 1 else math.floor((to - from - 2 * window.MarginStuds) / window.EveryStuds)
			if count < 1 then
				continue
			end
			local width = if window.Ribbon then to - from - 2 * window.MarginStuds else window.WidthStuds
			local start = (from + to) / 2 - (count - 1) * window.EveryStuds / 2
			for index = 0, count - 1 do
				local c = start + index * window.EveryStuds
				local y0, y1 = top + base + window.SillStuds, top + base + window.HeadStuds
				local pane
				if faceAxis == "z" then
					pane = lot.box(c - width / 2, fixed, c + width / 2, fixed + outward * window.ProudStuds, y0, y1, { Name = "Window", Color = lot.color("WindowDay"), CastShadow = false })
				else
					pane = lot.box(fixed, c - width / 2, fixed + outward * window.ProudStuds, c + width / 2, y0, y1, { Name = "Window", Color = lot.color("WindowDay"), CastShadow = false })
				end
				pane:AddTag("LitWindow")
				if spec.AllLit then
					pane:SetAttribute("AlwaysLit", true)
				end
				if not window.Ribbon then
					local trim = defaults.WindowTrim
					local half = width / 2 + trim.WideStuds
					for _, band in { { y0 - trim.HeightStuds, y0 }, { y1, y1 + trim.HeightStuds } } do
						local props = { Name = "WindowTrim", Color = trimColor, Decor = true, CastShadow = false }
						if faceAxis == "z" then
							lot.box(c - half, fixed, c + half, fixed + outward * trim.ProudStuds, band[1], band[2], props)
						else
							lot.box(fixed, c - half, fixed + outward * trim.ProudStuds, c + half, band[1], band[2], props)
						end
					end
				end
			end
			lot.box(x0 - 0.2, z0 - 0.2, x1 + 0.2, z1 + 0.2, top + base - defaults.BandStuds / 2, top + base + defaults.BandStuds / 2, { Name = "Band", Color = trimColor, Decor = true, CastShadow = false })
		end
	end
	panes("z", z0, -1, x0, x1)
	panes("z", z1, 1, x0, x1)
	panes("x", x0, -1, z0, z1)
	panes("x", x1, 1, z0, z1)

	local balcony = spec.Balconies
	if balcony then
		local rail = balcony.RailStuds
		local half = balcony.WidthStuds / 2
		local front = z0 - balcony.DepthStuds
		local slabColor, railColor = lot.color(balcony.Color), lot.color(balcony.Rail)
		for story = 2, stories do
			local floorY = top + ground + (story - 2) * defaults.StoryStuds
			for _, bx in balcony.X do
				if story == 2 and table.find(balcony.LowSkipX or {}, bx) then
					continue
				end
				lot.box(bx - half, front, bx + half, z0, floorY - balcony.SlabStuds, floorY, { Name = "Balcony", Color = slabColor })
				lot.box(bx - half, front, bx + half, front + rail[1], floorY, floorY + rail[2], { Name = "BalconyRail", Color = railColor })
				for _, side in { -1, 1 } do
					local sx = bx + side * (half - rail[1] / 2)
					lot.box(sx - rail[1] / 2, front + rail[1], sx + rail[1] / 2, z0, floorY, floorY + rail[2], { Name = "BalconyRail", Color = railColor, Decor = true })
				end
			end
		end
	end

	-- A ring under the walls, not a slab: a slab sat over the floor inside, hid the rug and bay lines and buried wheels and feet (Phase 7 station interior).
	local baseTop = top + defaults.BaseStuds
	local function plinth(ax0: number, az0: number, ax1: number, az1: number)
		lot.box(ax0, az0, ax1, az1, top, baseTop, { Name = "Base", Color = trimColor, Decor = true, CastShadow = false })
	end
	local frontCuts = {}
	for _, opening in openings do
		if opening[5] ~= 2 then
			table.insert(frontCuts, { opening[1], opening[2] })
		end
	end
	for _, piece in m.Layout.subtract(x0 - 0.15, x1 + 0.15, frontCuts) do
		plinth(piece[1], z0 - 0.15, piece[2], z0 + wallT)
	end
	plinth(x0 - 0.15, z1 - wallT, x1 + 0.15, z1 + 0.15)
	for _, side in { -1, 1 } do
		local sideCuts = {}
		for _, bay in spec.SideBays or {} do
			if bay[1] == side then
				table.insert(sideCuts, { bay[2] - bay[3] / 2, bay[2] + bay[3] / 2 })
			end
		end
		local xa = if side < 0 then x0 - 0.15 else x1 - wallT
		local xb = if side < 0 then x0 + wallT else x1 + 0.15
		for _, piece in m.Layout.subtract(z0 + wallT, z1 - wallT, sideCuts) do
			plinth(xa, piece[1], xb, piece[2])
		end
	end
	lot.box(x0, z0, x1, z1, top + height - defaults.CeilingStuds, top + height, { Name = "Roof", Color = lot.color("Concrete") })
	if height > ground then
		lot.box(x0 + wallT, z0 + wallT, x1 - wallT, z1 - wallT, top + ground - defaults.CeilingStuds, top + ground, { Name = "Ceiling", Color = lot.color("BuildingWhite"), CastShadow = false })
	end
	local cap = defaults.ParapetStuds
	local roofTop = top + height
	if not spec.NoParapet then
		lot.box(x0 - 0.3, z0 - 0.3, x1 + 0.3, z0 - 0.3 + cap[1], roofTop, roofTop + cap[2], { Name = "Parapet", Color = trimColor })
		lot.box(x0 - 0.3, z1 + 0.3 - cap[1], x1 + 0.3, z1 + 0.3, roofTop, roofTop + cap[2], { Name = "Parapet", Color = trimColor })
		lot.box(x0 - 0.3, z0 - 0.3, x0 - 0.3 + cap[1], z1 + 0.3, roofTop, roofTop + cap[2], { Name = "Parapet", Color = trimColor })
		lot.box(x1 + 0.3 - cap[1], z0 - 0.3, x1 + 0.3, z1 + 0.3, roofTop, roofTop + cap[2], { Name = "Parapet", Color = trimColor })
	end
	for _, unit in spec.RoofUnits or defaults.RoofUnits do
		lot.box(unit[1] - unit[3] / 2, unit[2] - unit[4] / 2, unit[1] + unit[3] / 2, unit[2] + unit[4] / 2, roofTop, roofTop + unit[5], { Name = "RoofUnit", Color = lot.color("Stone"), CastShadow = false })
	end

	-- Inside: the floor, a warm light, the counter and its ServicePoint, the furniture.
	lot.box(x0 + wallT, z0 + wallT, x1 - wallT, z1 - wallT, top, top + 0.1, { Name = "Floor", Color = lot.color("Sidewalk"), CastShadow = false })
	local lightConfig = defaults.Light
	local lamps = spec.Lamps or { { (x0 + x1) / 2, (z0 + z1) / 2 } }
	for _, at in lamps do
		local bulb = lot.box(at[1] - 0.5, at[2] - 0.5, at[1] + 0.5, at[2] + 0.5, top + ground - lightConfig.DropStuds - 0.5, top + ground - lightConfig.DropStuds, {
			Name = "Lamp",
			Transparency = 1,
			Decor = true,
			CastShadow = false,
		})
		local light = Instance.new("PointLight")
		light.Range = lightConfig.Range
		light.Brightness = lightConfig.Brightness
		light.Color = Kit.color(lot.color(lightConfig.Color))
		light.Shadows = false
		light.Parent = bulb
	end
	local floor = top + 0.1
	if spec.Furniture then
		lot.shapes(spec.Furniture, floor)
	end
	local counter = spec.Counter
	if counter then
		local cx, cz, cw, cd = counter[1], counter[2], counter[3], counter[4]
		local counterTop = if counter.Pad then floor + 0.2 else floor + defaults.Counter.HeightStuds
		if counter.Pad then
			lot.box(cx - cw / 2, cz - cd / 2, cx + cw / 2, cz + cd / 2, floor, counterTop, { Name = "ServicePad", Color = trimColor, Decor = true, CastShadow = false })
		elseif not counter.Wall then
			lot.box(cx - cw / 2, cz - cd / 2, cx + cw / 2, cz + cd / 2, floor, counterTop - defaults.Counter.TopStuds, { Name = "Counter", Color = lot.color("Wood") })
			lot.box(cx - cw / 2 - 0.2, cz - cd / 2 - 0.2, cx + cw / 2 + 0.2, cz + cd / 2 + 0.2, counterTop - defaults.Counter.TopStuds, counterTop, { Name = "CounterTop", Color = trimColor })
		end
		local service: any = nil
		for _, row in m.World.ServicePoints do
			if row.Landmark == lot.id then
				service = row
			end
		end
		assert(service, `BuildCity: {lot.id} has a counter and no World.ServicePoints row`)
		local size = defaults.ServicePointStuds
		lot.tagPoint("ServicePoint", "ServicePoint", lot.at(cx, counterTop + size / 2, cz - cd / 2), frontOf(lot), { Service = service.Service, Id = service.Id })
	end

	-- Gym treadmills behind the glass, runners facing the street.
	if spec.Treadmills then
		local t = defaults.Treadmill
		for index = 1, m.Sprint.GymBays do
			local x = spec.Treadmills.From[1] + (index - 1) * spec.Treadmills.StepX
			local z = spec.Treadmills.From[2]
			local deck = lot.box(x - t.DeckStuds[1] / 2, z, x + t.DeckStuds[1] / 2, z + t.DeckStuds[3], floor, floor + t.DeckStuds[2], { Name = "Treadmill", Color = lot.color("MetalDark") })
			deck:AddTag("TreadmillBay")
			deck:SetAttribute("Index", index)
			for _, side in { -1, 1 } do
				local px = x + side * (t.DeckStuds[1] / 2 - t.PostStuds[1])
				lot.box(px - t.PostStuds[1] / 2, z + 0.2, px + t.PostStuds[1] / 2, z + 0.2 + t.PostStuds[1], floor, floor + t.PostStuds[2], { Name = "Post", Color = lot.color("MetalDark"), Decor = true, CastShadow = false })
			end
			lot.box(x - t.ConsoleStuds[1] / 2, z, x + t.ConsoleStuds[1] / 2, z + t.ConsoleStuds[3], floor + t.PostStuds[2], floor + t.PostStuds[2] + t.ConsoleStuds[2], { Name = "Console", Color = trimColor, Decor = true, CastShadow = false })
		end
	end
	if spec.Turntables then
		local t = defaults.Turntable
		assert(#spec.Turntables == m.World.DealershipTurntables, "BuildCity: the dealership needs World.DealershipTurntables spots")
		for index, spot in spec.Turntables do
			local base = lot.at(spot[1], floor, spot[2])
			Kit.column(base, t.HeightStuds, t.DiameterStuds + t.RimStuds * 2, { Name = "TurntableRim", Color = trimColor, Parent = lot.model })
			local disc = Kit.column(base, t.HeightStuds + 0.05, t.DiameterStuds, { Name = "Turntable", Color = lot.color("BuildingWhite"), Parent = lot.model })
			disc:AddTag("Turntable")
			disc:SetAttribute("Index", index)
		end
	end

	-- The sign over the door or the glass, and the striped awning.
	local sign = spec.Sign
	if sign then
		local signX = spec.SignX or (if door then door[1] else 0)
		local bottom = if spec.SignBottomStuds then spec.SignBottomStuds elseif spec.SignAbove then height + defaults.Sign.LiftStuds else glassTop + defaults.Sign.LiftStuds
		if not spec.SignBottomStuds and not spec.SignAbove and spec.Bays and not spec.Glass then
			bottom = 0
			for _, bay in spec.Bays do
				bottom = math.max(bottom, bay[3])
			end
			bottom += defaults.Sign.LiftStuds + 1
		end
		local board = signBoard(lot, lot.at(signX, top + bottom + sign[2] / 2, z0 - defaults.Sign.DepthStuds / 2 - 0.05), sign[1], sign[2], spec.SignText or lot.row.Name)
		if spec.SignColor then
			board.Color = lot.m.Kit.color(lot.color(spec.SignColor))
		end
	end
	local awning = spec.Awning
	if awning then
		local a = defaults.Awning
		local count = math.max(1, math.floor((awning[2] - awning[1]) / a.StripeStuds))
		local each = (awning[2] - awning[1]) / count
		local slope = math.atan2(a.High - a.Low, a.Reach)
		local length = math.sqrt(a.Reach ^ 2 + (a.High - a.Low) ^ 2)
		for stripe = 1, count do
			local x = awning[1] + (stripe - 0.5) * each
			Kit.part({
				Name = "Awning",
				Size = Vector3.new(each, a.ThicknessStuds, length),
				CFrame = lot.frame * CFrame.new(x, top + (a.High + a.Low) / 2, z0 - a.Reach / 2) * CFrame.Angles(-slope, 0, 0),
				Color = if stripe % 2 == 1 then trimColor else lot.color("BuildingWhite"),
				Parent = lot.model,
			})
		end
	end

	if door then
		local size = defaults.DoorPointStuds
		lot.tagPoint("DoorPoint", "DoorPoint", lot.at(door[1], top + size / 2, z0 - size * 2), frontOf(lot), { Zone = lot.row.Zone })
	end
	if spec.TimeOutBench then
		local b = spec.TimeOutBench
		local frame = lot.frame * CFrame.new(b[1], top, b[2]) * CFrame.Angles(0, -math.rad(b[3]), 0)
		local bench = m.Props.bench(m, lot.model, frame, defaults.Bench.LengthStuds)
		bench.Name = "TimeOutBench"
		bench:AddTag("TimeOutBench")
		local seats = m.Callouts.Kinds.sneak.BenchSeats
		local each = defaults.Bench.SeatEveryStuds
		local seatY = m.World.ParkProps.Bench.SeatHeightStuds
		local holder = bench.PrimaryPart or bench:FindFirstChildWhichIsA("BasePart")
		for index = 1, seats do
			local attachment = Instance.new("Attachment")
			attachment.Name = `Seat{index}`
			attachment.Parent = holder
			attachment.WorldCFrame = frame * CFrame.new((index - (seats + 1) / 2) * each, seatY, 0)
		end
		local post = defaults.SignPost
		local signAt = frame * CFrame.new(defaults.Bench.LengthStuds / 2 + post.SizeStuds[1] / 2 + 1, 0, 0)
		Kit.part({
			Name = "TimeOutPost",
			Size = Vector3.new(post.PostStuds[1], post.PostStuds[2], post.PostStuds[1]),
			CFrame = signAt * CFrame.new(0, post.PostStuds[2] / 2, 0),
			Color = lot.color("Wood"),
			Parent = lot.model,
		})
		local center = (signAt * CFrame.new(0, post.PostStuds[2] + post.SizeStuds[2] / 2, 0)).Position
		local board = signBoard(lot, center, post.SizeStuds[1], post.SizeStuds[2], m.Text.Calls.World.TimeOut)
		board.Name = "TimeOutSign"
		board:RemoveTag("NeonSign")
	end
end

-- Invisible by day; HomeFx lights a share of them at night like every other LitWindow.
local function nightWindows(lot: Lot, name: string, base: CFrame, scale: number)
	local m = lot.m
	local grids = m.City.Mesh.Windows[name]
	if not grids then
		return
	end
	local thick: number = m.City.Mesh.WindowStuds
	local color = lot.color("WindowLitNeon")
	local function panel(frame: CFrame, size: { number })
		m.Kit.part({
			Name = "NightWindow",
			Size = Vector3.new(size[1] * scale, size[2] * scale, thick),
			CFrame = frame,
			Color = color,
			Transparency = 1,
			Decor = true,
			CastShadow = false,
			Tag = "LitWindow",
			Parent = lot.model,
		})
	end
	for _, grid in grids do
		if grid.Round then
			local round = grid.Round
			for step = 0, round.Count - 1 do
				local face = base * CFrame.Angles(0, math.rad(round.OffsetDeg + step * 360 / round.Count), 0)
				for _, y in grid.Rows do
					panel(face * CFrame.new(0, y * scale, -(round.RadiusStuds * scale + thick / 2)), grid.Size)
				end
			end
		else
			for _, yaw in grid.Yaws do
				local face = base * CFrame.Angles(0, math.rad(yaw), 0)
				for _, x in grid.Columns do
					for _, y in grid.Rows do
						panel(face * CFrame.new(x * scale, y * scale, -grid.Out * scale), grid.Size)
					end
				end
			end
		end
	end
end

-- White fins on the corners, a band every few floors and a crown in an accent color over a mesh tower's own footprint (size, at its scale).
local function towerDress(lot: Lot, base: CFrame, size: Vector3, scale: number, dress: any, crown: { any })
	local m = lot.m
	local white = lot.color(dress.Frame)
	local function piece(name: string, s: Vector3, y: number, x: number?, z: number?, color: Color3?)
		m.Kit.part({
			Name = name,
			Size = s,
			CFrame = base * CFrame.new(x or 0, y + s.Y / 2, z or 0),
			Color = color or white,
			Decor = true,
			Parent = lot.model,
		})
	end
	local f, proud = dress.FinStuds, dress.ProudStuds
	local w, d, h = size.X + proud * 2, size.Z + proud * 2, size.Y
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			piece("TowerFin", Vector3.new(f, h, f), 0, sx * (w / 2 - f / 2), sz * (d / 2 - f / 2))
		end
	end
	local every = dress.BandEveryStuds * scale
	local y = every
	while y < h - every / 2 do
		piece("TowerBand", Vector3.new(w, dress.BandStuds, d), y - dress.BandStuds / 2)
		y += every
	end
	local accent = lot.color(crown[1])
	piece("TowerAccent", Vector3.new(w, crown[4], d), h - crown[4], 0, 0, accent)
	piece("TowerCap", Vector3.new(w + 1, dress.CapStuds, d + 1), h)
	local top = h + dress.CapStuds
	piece("TowerCrown", Vector3.new(size.X * crown[2], crown[3], size.Z * crown[2]), top, 0, 0, accent)
	piece("TowerCrownCap", Vector3.new(size.X * crown[2] + 1, dress.CapStuds, size.Z * crown[2] + 1), top + crown[3])
	if crown[5] > 0 then
		piece("TowerMast", Vector3.new(f / 2, crown[5], f / 2), top + crown[3] + dress.CapStuds, 0, 0, accent)
	end
end

local function meshes(lot: Lot)
	local m = lot.m
	local library = game.ServerStorage:FindFirstChild("Library")
	assert(library, "BuildCity: run BuildLibrary first")
	local index: { [string]: Instance } = {}
	for _, item in library:GetDescendants() do
		if item:GetAttribute("Extent") then
			index[item.Name] = item
		end
	end
	for order, entry in lot.spec.Items do
		local source = index[entry[1]]
		assert(source, `BuildCity: no library item {entry[1]}`)
		local scale = entry[4] or 1
		local extent = source:GetAttribute("Extent") :: Vector3
		local copy = source:Clone() :: any
		copy:SetAttribute("Extent", nil)
		if scale ~= 1 then
			if copy:IsA("BasePart") then
				local pivot = copy.PivotOffset
				copy.Size *= scale
				copy.PivotOffset = CFrame.new(pivot.Position * scale) * pivot.Rotation
			else
				copy:ScaleTo(copy:GetScale() * scale)
			end
		end
		local base = lot.frame * CFrame.new(entry[2], lot.top, entry[3]) * CFrame.Angles(0, -math.rad(entry[5] or 0), 0)
		copy:PivotTo(base)
		copy.Parent = lot.model
		nightWindows(lot, entry[1], base, scale)
		local dress = lot.spec.Dress
		if dress then
			towerDress(lot, base, extent * scale, scale, dress, dress.Crowns[(order - 1) % #dress.Crowns + 1])
		end
		local size = m.City.Mesh.DoorPointStuds
		lot.tagPoint("DoorPoint", "DoorPoint", lot.at(entry[2], lot.top + size / 2, entry[3] - extent.Z * scale / 2 - size * 2), lot.frame.LookVector, { Zone = lot.row.Zone })
	end
end

local function run(ctx: Ctx, args: Args?)
	assert(args and args.Id, "BuildCity: give a lot id")
	local m = modules(ctx)
	local id = args.Id
	local row = rowOf(m.World, id)
	local kit = m.Kit.new(`{BUILDER}:{id}`)
	local removed = kit:clear()
	local folder = m.Kit.folder(row.Zone, "Landmarks")
	local lot = lotOf(m, kit, id, folder)
	pad(lot)
	local kind = lot.spec.Kind
	if kind == "shell" then
		shell(lot)
	elseif kind == "mesh" then
		meshes(lot)
	else
		local build = m.Custom[kind] or m.Far[kind]
		assert(build, `BuildCity: no builder for kind {kind}`)
		build(lot, { shell = shell, signBoard = signBoard })
	end
	dressing(lot)
	curbCuts(lot)
	lot.model.Parent = folder
	local report = kit:report()
	report.Step = "lot"
	report.Id = id
	report.Removed = removed
	return report
end

local function steps(ctx: Ctx): { Args }
	local City = ctx.load(game.ReplicatedStorage.Source.Shared.Config.City)
	local FarLots = ctx.load(game.ReplicatedStorage.Source.Shared.Config.FarLots)
	local World = ctx.load(game.ReplicatedStorage.Source.Shared.Config.World)
	local list: { Args } = {}
	for _, group in { World.Landmarks, World.Fillers } do
		for _, row in group do
			if specOf(City, FarLots, row.Id) then
				table.insert(list, { Step = "lot", Id = row.Id })
			end
		end
	end
	return list
end

return { run = run, steps = steps, lotOf = lotOf }

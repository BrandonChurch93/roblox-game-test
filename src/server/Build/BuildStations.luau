--!strict
type Ctx = { load: (ModuleScript) -> any }
type Args = { Step: string, Zone: string }

local BUILDER = "BuildStations"

local function modules(ctx: Ctx)
	local Shared = game.ReplicatedStorage.Source.Shared
	local Build = game.ServerScriptService.Source.Build
	return {
		World = ctx.load(Shared.Config.World),
		Palette = ctx.load(Shared.Config.WorldPalette),
		Lighting = ctx.load(Shared.Config.Lighting),
		Theme = ctx.load(Shared.Config.Theme),
		Kit = ctx.load(Build.Kit),
		Layout = ctx.load(Shared.RoadLayout),
		Plan = ctx.load(Shared.RoadPlan),
		Props = ctx.load(Build.Props),
	}
end

local function stationOf(World: any, zone: string): any
	for _, row in World.Stations do
		if row.Zone == zone then
			return row
		end
	end
	error(`BuildStations: no station for {zone}`, 0)
end

local function colorOf(m: any, path: string): Color3
	local value = m.Palette
	for piece in string.gmatch(path, "[^%.]+") do
		value = value[tonumber(piece) or piece]
	end
	assert(type(value) == "string", `BuildStations: no palette color {path}`)
	return m.Kit.color(value)
end

local function round(parent: Instance, radius: UDim)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = radius
	corner.Parent = parent
end

local function box(parent: Instance, name: string, center: Vector2, size: Vector2, color: Color3, rotation: number?): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromOffset(center.X, center.Y)
	frame.Size = UDim2.fromOffset(size.X, size.Y)
	frame.Rotation = rotation or 0
	frame.BackgroundColor3 = color
	frame.BorderSizePixel = 0
	frame.Parent = parent
	return frame
end

-- North is up on every board, so a player reads one map the same way at any station.
local function islandMap(m: any, gui: SurfaceGui, here: { number }, map: any)
	local World = m.World
	local c = World.StationBuild
	local rect = map.Rect
	local canvas = Vector2.new(c.BoardStuds[1], c.BoardStuds[2]) * c.BoardPixelsPerStud
	local spanX, spanZ = rect[3] - rect[1], rect[4] - rect[2]
	local height = canvas.Y * map.HeightShare
	local scale = height / spanZ
	local size = Vector2.new(spanX * scale, height)
	local holder = box(gui, "Map", Vector2.new(canvas.X / 2, canvas.Y * map.CenterShare), size, colorOf(m,map.Water))
	holder.ClipsDescendants = true
	round(holder, UDim.new(0, map.CornerPixels))
	local function at(x: number, z: number): Vector2
		return Vector2.new((x - rect[1]) * scale, (z - rect[2]) * scale)
	end
	local lands: { { number } } = {}
	for _, pair in map.Land do
		for _, entry in World.Land do
			if entry.Id ~= pair[1] then
				continue
			end
			if entry.Rect then
				local r = entry.Rect
				table.insert(lands, r)
				local land = box(holder, "Land", (at(r[1], r[2]) + at(r[3], r[4])) / 2, Vector2.new(r[3] - r[1], r[4] - r[2]) * scale, colorOf(m, pair[2]))
				round(land, UDim.new(0, (entry.CornerRadius or 0) * scale))
			else
				local circle = entry.Circle
				table.insert(lands, { circle[1] - circle[3], circle[2] - circle[3], circle[1] + circle[3], circle[2] + circle[3] })
				local land = box(holder, "Land", at(circle[1], circle[2]), Vector2.one * (circle[3] * 2 * scale), colorOf(m, pair[2]))
				round(land, UDim.new(0.5, 0))
			end
		end
	end
	local road = colorOf(m,map.Road)
	local function inside(p: { number }): boolean
		return p[1] >= rect[1] and p[1] <= rect[3] and p[2] >= rect[2] and p[2] <= rect[4]
	end
	local roads: { [string]: any } = {}
	for _, row in World.Roads do
		roads[row.Id] = row
	end
	for _, planned in m.Plan.Roads do
		local row = roads[planned.Id]
		if not row or table.find(map.SkipKinds, row.Kind) then
			continue
		end
		local thickness = math.max(row.Width * scale, map.RoadMinPixels)
		if row.Kind == "ring" then
			local ring = box(holder, "Ring", at(row.Center[1], row.Center[2]), Vector2.one * (row.Radius * 2 * scale), road)
			ring.BackgroundTransparency = 1
			round(ring, UDim.new(0.5, 0))
			local stroke = Instance.new("UIStroke")
			stroke.Color = road
			stroke.Thickness = thickness
			stroke.Parent = ring
		elseif row.Points then
			local count = math.min(#row.Points, m.Plan.PointLimits[row.Id] or #row.Points)
			local all = true
			for index = 1, count do
				all = all and inside(row.Points[index])
			end
			if all then
				for index = 1, count - 1 do
					local a, b = at(row.Points[index][1], row.Points[index][2]), at(row.Points[index + 1][1], row.Points[index + 1][2])
					local delta = b - a
					box(holder, "Road", (a + b) / 2, Vector2.new(delta.Magnitude + thickness, thickness), road, math.deg(math.atan2(delta.Y, delta.X)))
				end
			end
		end
	end
	local function onLand(p: { number }): boolean
		for _, r in lands do
			if p[1] >= r[1] and p[1] <= r[3] and p[2] >= r[2] and p[2] <= r[4] then
				return true
			end
		end
		return false
	end
	for _, row in World.Stations do
		if onLand(row.Position) and (row.Position[1] ~= here[1] or row.Position[2] ~= here[2]) then
			local dot = box(holder, "Station", at(row.Position[1], row.Position[2]), Vector2.one * map.StationPixels, colorOf(m,map.StationColor))
			round(dot, UDim.new(0.5, 0))
		end
	end
	local dot = box(holder, "Here", at(here[1], here[2]), Vector2.one * map.HerePixels, colorOf(m,map.HereColor))
	round(dot, UDim.new(0.5, 0))
	local stroke = Instance.new("UIStroke")
	stroke.Color = colorOf(m,map.HereStroke)
	stroke.Thickness = map.HereStrokePixels
	stroke.Parent = dot
end

local function board(m: any, model: Model, frame: CFrame, name: string, here: { number }, map: any)
	local Kit, Palette, Theme = m.Kit, m.Palette, m.Theme
	local c = m.World.StationBuild
	local size = c.BoardStuds
	for _, side in { -1, 1 } do
		local foot = frame * Vector3.new(side * (size[1] / 2 - 0.3), 0, 0)
		Kit.column(foot, c.BoardBottomStuds + size[2], 0.5, { Name = "BoardPost", Color = Palette.MetalDark, Parent = model })
	end
	local part = Kit.part({
		Name = "MapBoard",
		Size = Vector3.new(size[1], size[2], size[3]),
		CFrame = frame * CFrame.new(0, c.BoardBottomStuds + size[2] / 2, 0),
		Color = Palette.SignBoard,
		Parent = model,
	})
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Face"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = c.BoardPixelsPerStud
	gui.LightInfluence = 1
	gui.Parent = part
	part:AddTag("NeonSign")
	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.BackgroundTransparency = 1
	title.AnchorPoint = Vector2.new(0.5, 0)
	title.Position = UDim2.fromScale(0.5, 0.06)
	title.Size = UDim2.fromScale(0.9, c.BoardTextShare / 2)
	title.Text = name
	title.TextScaled = true
	title.TextColor3 = Kit.color(Palette.SignText)
	title.FontFace = Font.fromName(Theme.Font.Family, (Enum.FontWeight :: any)[Theme.Font.Display])
	title.Parent = gui
	islandMap(m, gui, here, map)
end

local function station(m: any, kit: any, zone: string)
	local World, Kit, Palette = m.World, m.Kit, m.Palette
	local c = World.StationBuild
	local row = stationOf(World, zone)
	local extra = c.Rows[zone]
	assert(extra, `BuildStations: StationBuild.Rows has no {zone}`)
	local level = m.Layout.levels(World)
	local y = if row.Y then row.Y elseif extra.BaseY then extra.BaseY else level.WalkTop
	local padTop = y + World.ParkProps.PavingLiftStuds
	local thickness = World.ParkProps.PavingThicknessStuds
	local frame = Kit.facing(Vector3.new(row.Position[1], padTop, row.Position[2]), extra.FacingDeg)
	local folder = Kit.folder(zone, "Props")
	local model = Kit.static(kit:model("Station", nil))

	local pad = c.PadStuds
	local root = Kit.part({
		Name = "Pad",
		Size = Vector3.new(pad[1], thickness, pad[2]),
		CFrame = frame * CFrame.new(0, -thickness / 2, 0),
		Color = Palette.Concrete,
		CastShadow = false,
		Tag = "Station",
		Parent = model,
	})
	root:SetAttribute("Zone", zone)
	model.PrimaryPart = root

	local roof = c.RoofStuds
	local px, pz = roof[1] / 2 - 2, roof[2] / 2 - 2.5
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			Kit.column(frame * Vector3.new(sx * px, 0, sz * pz), c.HeightStuds, c.PostStuds, { Name = "Post", Color = Palette.BuildingWhite, Parent = model })
		end
	end
	Kit.part({
		Name = "Roof",
		Size = Vector3.new(roof[1], roof[3], roof[2]),
		CFrame = frame * CFrame.new(0, c.HeightStuds + roof[3] / 2, 0),
		Color = Palette.Awning[2],
		Parent = model,
	})
	Kit.part({
		Name = "Fascia",
		Size = Vector3.new(roof[1] + 0.4, c.FasciaStuds, roof[2] + 0.4),
		CFrame = frame * CFrame.new(0, c.HeightStuds - c.FasciaStuds / 2, 0),
		Color = Palette.BuildingWhite,
		Decor = true,
		CastShadow = false,
		Parent = model,
	})
	m.Props.bench(m, model, frame * CFrame.new(-3, 0, pz - 1.5))
	board(m, model, frame * CFrame.new(px - 3.5, 0, -pz + 1), row.Name, row.Position, if extra.WorldMap then c.WorldMap else c.Map)
	m.Props.lantern(m, model, frame * Vector3.new(-px - 2, 0, -pz - 1))

	local path = extra.Path
	for index = 1, #path - 1 do
		local a, b = path[index], path[index + 1]
		Kit.beam(Vector3.new(a[1], padTop - thickness / 2 - 0.01, a[2]), Vector3.new(b[1], padTop - thickness / 2 - 0.01, b[2]), c.PathWidthStuds, thickness, {
			Name = "Path",
			Color = Palette.PathGravel,
			CastShadow = false,
			Parent = model,
		})
		if index > 1 then
			Kit.disc(a[1], a[2], c.PathWidthStuds / 2, padTop - 0.01, thickness, { Name = "PathJoint", Color = Palette.PathGravel, CastShadow = false, Parent = model })
		end
	end
	model.Parent = folder
end

local function steps(ctx: Ctx): { Args }
	local World = ctx.load(game.ReplicatedStorage.Source.Shared.Config.World)
	local list: { Args } = {}
	for _, row in World.Stations do
		if World.StationBuild.Rows[row.Zone] then
			table.insert(list, { Step = "station", Zone = row.Zone })
		end
	end
	return list
end

local function run(ctx: Ctx, args: Args?)
	assert(args and args.Zone, "BuildStations: give a zone")
	local m = modules(ctx)
	local kit = m.Kit.new(`{BUILDER}:{args.Zone}`)
	local removed = kit:clear()
	station(m, kit, args.Zone)
	local report = kit:report()
	report.Step = "station"
	report.Zone = args.Zone
	report.Removed = removed
	return report
end

return { run = run, steps = steps }

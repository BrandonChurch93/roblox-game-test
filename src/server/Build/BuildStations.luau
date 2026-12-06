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
		Layout = ctx.load(Build.RoadLayout),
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

local function board(m: any, model: Model, frame: CFrame, name: string)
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
	local ring = Instance.new("Frame")
	ring.Name = "Loop"
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.fromScale(0.5, 0.64)
	ring.Size = UDim2.fromScale(0.4, 0.4)
	ring.BackgroundColor3 = Kit.color(Palette.Foliage[1])
	ring.Parent = gui
	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.Parent = ring
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = ring
	local stroke = Instance.new("UIStroke")
	stroke.Color = Kit.color(Palette.Asphalt)
	stroke.Thickness = 10
	stroke.Parent = ring
	local pond = Instance.new("Frame")
	pond.Name = "Pond"
	pond.AnchorPoint = Vector2.new(0.5, 0.5)
	pond.Position = UDim2.fromScale(0.5, 0.5)
	pond.Size = UDim2.fromScale(0.36, 0.36)
	pond.BackgroundColor3 = Kit.color(Palette.Water)
	pond.Parent = ring
	local pondCorner = Instance.new("UICorner")
	pondCorner.CornerRadius = UDim.new(0.5, 0)
	pondCorner.Parent = pond
	local here = Instance.new("Frame")
	here.Name = "Here"
	here.AnchorPoint = Vector2.new(0.5, 0.5)
	here.Position = UDim2.fromScale(0.92, 0.08)
	here.Size = UDim2.fromScale(0.18, 0.18)
	here.BackgroundColor3 = Kit.color(Palette.Awning[1])
	here.Parent = ring
	local hereCorner = Instance.new("UICorner")
	hereCorner.CornerRadius = UDim.new(0.5, 0)
	hereCorner.Parent = here
end

local function station(m: any, kit: any, zone: string)
	local World, Kit, Palette = m.World, m.Kit, m.Palette
	local c = World.StationBuild
	local row = stationOf(World, zone)
	local extra = c.Rows[zone]
	assert(extra, `BuildStations: StationBuild.Rows has no {zone}`)
	local level = m.Layout.levels(World)
	local y = if row.Y then row.Y else level.WalkTop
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
	board(m, model, frame * CFrame.new(px - 3.5, 0, -pz + 1), row.Name)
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

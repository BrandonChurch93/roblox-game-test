--!strict
type Ctx = { load: (ModuleScript) -> any }
type Args = { Source: string?, Columns: number?, Match: string?, Clear: boolean?, Turn: number? }

local STAGE = "Stage"
-- A SurfaceGui on a Top face runs its width along the part's Z, so the plate is built long in Z and turned.
local LABEL_TURN = CFrame.Angles(0, -math.pi / 2, 0)
local FACE_CAMERA = CFrame.Angles(0, math.pi, 0)

local function resolve(path: string): Instance
	local current: Instance = game
	for name in path:gmatch("[^%.]+") do
		if name ~= "game" then
			local found = current:FindFirstChild(name)
			assert(found, `BuildStage: nothing at {path} ({name} is missing)`)
			current = found
		end
	end
	return current
end

local function extentOf(item: Instance): Vector3
	local stored = item:GetAttribute("Extent")
	if typeof(stored) == "Vector3" then
		return stored
	end
	if item:IsA("Model") then
		return item:GetExtentsSize()
	elseif item:IsA("BasePart") then
		return item.Size
	end
	return Vector3.one
end

local function run(ctx: Ctx, args: Args?)
	local Shared = game.ReplicatedStorage.Source.Shared
	local Kit = ctx.load(game.ServerScriptService.Source.Build.Kit)
	local World = ctx.load(Shared.Config.World)
	local Palette = ctx.load(Shared.Config.WorldPalette)
	local config = World.Stage

	local old = workspace:FindFirstChild(STAGE)
	if old then
		old:Destroy()
	end
	if not args or args.Clear or not args.Source then
		return { Cleared = old ~= nil }
	end

	local items: { Instance } = {}
	for _, item in resolve(args.Source):GetChildren() do
		if (item:IsA("Model") or item:IsA("BasePart")) and (not args.Match or item.Name:find(args.Match)) then
			table.insert(items, item)
		end
	end
	table.sort(items, function(a, b)
		return a.Name < b.Name
	end)
	local count = #items
	assert(count > 0, "BuildStage: nothing to show at " .. args.Source)

	local widest, deepest, tallest = 0, 0, 0
	for _, item in items do
		local extent = extentOf(item)
		widest = math.max(widest, extent.X)
		deepest = math.max(deepest, extent.Z)
		tallest = math.max(tallest, extent.Y)
	end
	local cellX = widest + config.GapStuds
	local cellZ = deepest + config.GapStuds + config.LabelDepthStuds
	local columns = args.Columns or math.max(1, math.ceil(math.sqrt(count * config.ColumnsBias * cellZ / cellX)))
	local rows = math.ceil(count / columns)
	local origin = Vector3.new(config.Origin[1], config.Origin[2], config.Origin[3])
	local width, depth = columns * cellX, rows * cellZ

	local stage = Instance.new("Model")
	stage.Name = STAGE
	Kit.part({
		Name = "Floor",
		Size = Vector3.new(width + config.GapStuds * 2, config.FloorThicknessStuds, depth + config.GapStuds * 2),
		CFrame = CFrame.new(origin + Vector3.new(width / 2, -config.FloorThicknessStuds / 2, depth / 2)),
		Color = Palette.Concrete,
		Parent = stage,
	})

	local labelHeight = math.clamp(cellX * config.LabelShare, config.LabelMinStuds, config.LabelDepthStuds)
	for index, item in items do
		local column = (index - 1) % columns
		local row = (index - 1) // columns
		local spot = origin + Vector3.new((column + 0.5) * cellX, 0, row * cellZ + config.GapStuds / 2 + deepest / 2)
		local clone = item:Clone()
		if clone:IsA("PVInstance") then
			clone:PivotTo(CFrame.new(spot) * FACE_CAMERA * CFrame.Angles(0, math.rad(args.Turn or 0), 0))
		end
		clone.Parent = stage

		local plate = Kit.part({
			Name = "Label",
			Size = Vector3.new(labelHeight, config.LabelThicknessStuds, cellX - config.GapStuds / 2),
			CFrame = CFrame.new(
				spot + Vector3.new(0, config.LabelThicknessStuds / 2, deepest / 2 + config.GapStuds / 2 + labelHeight / 2)
			) * LABEL_TURN,
			Color = Palette.SignBoard,
			Decor = true,
			CastShadow = false,
			Parent = stage,
		})
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Top
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = config.LabelPixelsPerStud
		gui.LightInfluence = 0
		gui.Parent = plate
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Text = item.Name
		label.TextScaled = true
		label.TextColor3 = Kit.color(Palette.SignText)
		label.FontFace = Font.fromName("BuilderSans", Enum.FontWeight.Bold)
		label.Parent = gui
		if index % config.YieldEvery == 0 then
			task.wait()
		end
	end
	stage.Parent = workspace

	local center = origin + Vector3.new(width / 2, 0, depth / 2)
	local back = math.max(depth, width * config.CameraAspect) * config.CameraDistanceShare + tallest
	return {
		Items = count,
		Columns = columns,
		Rows = rows,
		Cell = { cellX, cellZ },
		Tallest = tallest,
		Center = { center.X, center.Y, center.Z },
		Camera = {
			center.X,
			center.Y + back * config.CameraHeightShare + tallest,
			center.Z + depth / 2 + back * config.CameraBackShare,
		},
		RowDepth = cellZ,
		Width = width,
		Depth = depth,
		Origin = config.Origin,
	}
end

return { run = run }

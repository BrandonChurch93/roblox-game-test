--!strict
type Ctx = { load: (ModuleScript) -> any }
type Args = { Step: string }
type Props = { [string]: any }

local BUILDER = "BuildPlots"
local FOLDER = "Plots"
local UP = Vector3.yAxis

local function modules(ctx: Ctx)
	local Shared = game.ReplicatedStorage.Source.Shared
	local Build = game.ServerScriptService.Source.Build
	return {
		World = ctx.load(Shared.Config.World),
		Palette = ctx.load(Shared.Config.WorldPalette),
		PlotFrame = ctx.load(Shared.PlotFrame),
		Kit = ctx.load(Build.Kit),
		Layout = ctx.load(Shared.RoadLayout),
		Plan = ctx.load(Shared.RoadPlan),
	}
end

local function plotsFolder(): Instance
	local found = workspace:FindFirstChild(FOLDER)
	if not found then
		local made = Instance.new("Folder")
		made.Name = FOLDER
		made.Parent = workspace
		return made
	end
	return found
end

local function dress(m: any, kit: any, plot: any, ring: any, mouths: { any }, level: { [string]: number }): Model
	local World, Kit, Palette, Frame = m.World, m.Kit, m.Palette, m.PlotFrame
	local layout, build = World.PlotLayout, World.PlotBuild
	local frame: CFrame = Frame.cframe(plot, 0)
	local half = plot.Width / 2
	local ground = level.WalkTop
	local paveTop = ground + build.PavingLiftStuds
	local paveThickness = build.PavingThicknessStuds

	local model: Model = kit:model(string.format("Plot%02d", plot.Index), nil)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic

	local function box(x0: number, z0: number, x1: number, z1: number, top: number, thickness: number, props: Props): Part
		props.Size = Vector3.new(math.abs(x1 - x0), thickness, math.abs(z1 - z0))
		props.CFrame = frame * CFrame.new((x0 + x1) / 2, top - thickness / 2, -(z0 + z1) / 2)
		props.Parent = props.Parent or model
		return Kit.part(props)
	end

	-- Tagged Lamp: the nearest lamps get real light, which is what lights the showcased pets and the walk at night.
	local function lamp(name: string, parent: Instance, at: Vector3, diameter: number, look: { Range: number, Brightness: number }?): Model
		local holder = Instance.new("Model")
		holder.Name = name
		holder.Parent = parent
		local bulb = Kit.ball(at, diameter, { Name = "Bulb", Color = Palette.LampOff, Decor = true, CastShadow = false, Parent = holder })
		local light = Instance.new("PointLight")
		light.Name = "Light"
		light.Enabled = false
		light.Shadows = false
		if look then
			light:SetAttribute("Range", look.Range)
			light:SetAttribute("Brightness", look.Brightness)
		end
		light.Parent = bulb
		holder.PrimaryPart = bulb
		holder:AddTag("Lamp")
		return holder
	end

	local centerX, centerZ = Frame.toLocal(plot, ring.CX, ring.CZ)
	local function arcZ(radius: number, x: number): number
		return centerZ + math.sqrt(radius * radius - (x - centerX) ^ 2)
	end
	local walkOuter = ring.Outer + World.SidewalkWidth
	local function reach(x0: number, x1: number): number
		return math.min(arcZ(walkOuter, x0), arcZ(walkOuter, x1)) - build.SidewalkLapStuds
	end

	local anchor = Kit.part({
		Name = "Anchor",
		Size = Vector3.one * build.AnchorSizeStuds,
		CFrame = Frame.cframe(plot, ground),
		Transparency = 1,
		Decor = true,
		CastShadow = false,
		Tag = "Plot",
		Parent = model,
	})
	anchor:SetAttribute("Index", plot.Index)
	model.PrimaryPart = anchor

	box(-half, 0, half, plot.Depth, ground, build.LawnThicknessStuds, {
		Name = "Lawn",
		Color = Palette.Foliage[1],
		Material = Enum.Material.Grass,
		CastShadow = false,
	})

	local drive = layout.Driveway
	box(drive[1], reach(drive[1], drive[3]), drive[3], drive[2], paveTop, paveThickness, {
		Name = "Apron",
		Color = Palette.Sidewalk,
		CastShadow = false,
	})
	box(drive[1], drive[2], drive[3], drive[4], paveTop, paveThickness, {
		Name = "Driveway",
		Color = Palette.Concrete,
		CastShadow = false,
	})
	local driveX = (drive[1] + drive[3]) / 2
	local curbX, curbZ = Frame.toWorld(plot, driveX, arcZ(ring.Outer, driveX))
	local bearing = math.deg(math.atan2(curbX - ring.CX, -(curbZ - ring.CZ)))
	local halfDeg = math.deg((drive[3] - drive[1] + build.ApronFlareStuds * 2) / 2 / ring.Outer)
	local low, high = bearing - halfDeg, bearing + halfDeg
	for _, mouth in mouths do
		local offset = (mouth.BearingDeg - bearing + 180) % 360 - 180
		if offset < 0 then
			low = math.max(low, bearing + offset + mouth.HalfDeg)
		else
			high = math.min(high, bearing + offset - mouth.HalfDeg)
		end
	end
	local out: Vector3 = Kit.direction((low + high) / 2)
	local rise = level.CurbTop - level.DeckTop
	local run = build.ApronRampRunStuds
	local rampCenter = Vector3.new(ring.CX, level.DeckTop + rise / 2, ring.CZ) + out * (ring.Outer + build.ApronTuckStuds - run / 2)
	Kit.wedge({
		Name = "Ramp",
		Size = Vector3.new(2 * ring.Outer * math.tan(math.rad(high - low) / 2), rise, run),
		CFrame = CFrame.fromMatrix(rampCenter, UP:Cross(out), UP, out),
		-- The ramp lies on the road past the curve of the curb; in concrete it read as a slab dropped on the asphalt.
		Color = Palette.Asphalt,
		CastShadow = false,
		Parent = model,
	})

	local width = build.HedgeWidthStuds
	local function hedge(x0: number, z0: number, x1: number, z1: number)
		local capHeight, inset = build.HedgeCapHeightStuds, build.HedgeCapInsetStuds
		local bodyHeight = build.HedgeHeightStuds - capHeight
		box(x0, z0, x1, z1, ground + bodyHeight, bodyHeight, { Name = "Hedge", Color = Palette.Foliage[2] })
		box(x0 + inset, z0 + inset, x1 - inset, z1 - inset, ground + build.HedgeHeightStuds, capHeight, {
			Name = "HedgeTop",
			Color = Palette.Foliage[1],
			Decor = true,
			CastShadow = false,
		})
	end
	local function fence(x0: number, x1: number, z: number)
		local post = build.FencePostStuds
		local count = math.max(1, math.ceil((x1 - x0 - post) / build.FencePostSpacingStuds))
		local each = (x1 - x0 - post) / count
		for index = 0, count do
			local x = x0 + post / 2 + index * each
			box(x - post / 2, z - post / 2, x + post / 2, z + post / 2, ground + build.FenceHeightStuds, build.FenceHeightStuds, {
				Name = "FencePost",
				Color = Palette.BuildingWhite,
			})
		end
		local rail = build.FenceRailStuds
		for _, height in build.FenceRailHeightsStuds do
			box(x0, z - rail[1] / 2, x1, z + rail[1] / 2, ground + height + rail[2] / 2, rail[2], {
				Name = "FenceRail",
				Color = Palette.BuildingWhite,
				CastShadow = false,
			})
		end
	end

	hedge(-half, 0, -half + width, plot.Depth)
	hedge(half - width, 0, half, plot.Depth)
	hedge(-half + width, plot.Depth - width, half - width, plot.Depth)

	local gate, lock = layout.FrontGate, layout.GateLockButton
	local post = build.GatePostStuds
	local postX = build.GateOpeningStuds / 2 + post / 2
	local line = build.FrontLineStuds
	local frontRuns = {
		{ drive[3], gate[1] - postX - post / 2 },
		{ lock[1] + build.LockClearStuds, half - width },
	}
	local fenced = plot.Index % build.FrontFenceEvery == 0
	for _, span in frontRuns do
		if fenced then
			fence(span[1], span[2], line)
		else
			hedge(span[1], line - width / 2, span[2], line + width / 2)
		end
	end

	local gateModel = Instance.new("Model")
	gateModel.Name = "Gate"
	gateModel.Parent = model
	local postHeight = build.GatePostHeightStuds
	local cap, beam, plate = build.GateCapStuds, build.GateBeamStuds, build.NamePlateStuds
	local lantern = build.GateLanternStuds
	for _, side in { -1, 1 } do
		local x = gate[1] + side * postX
		box(x - post / 2, gate[2] - post / 2, x + post / 2, gate[2] + post / 2, ground + postHeight, postHeight, {
			Name = "Post",
			Color = Palette.BuildingWhite,
			Parent = gateModel,
		})
		box(x - cap[1] / 2, gate[2] - cap[1] / 2, x + cap[1] / 2, gate[2] + cap[1] / 2, ground + postHeight + cap[2], cap[2], {
			Name = "Cap",
			Color = Palette.Wood,
			Decor = true,
			CastShadow = false,
			Parent = gateModel,
		})
		local baseTop = ground + postHeight + cap[2] + lantern[2]
		local holder = lamp("GateLamp", gateModel, (frame * CFrame.new(x, baseTop + lantern[1] / 2, -gate[2])).Position, lantern[1], nil)
		box(x - lantern[3] / 2, gate[2] - lantern[3] / 2, x + lantern[3] / 2, gate[2] + lantern[3] / 2, baseTop, lantern[2], {
			Name = "Base",
			Color = Palette.MetalDark,
			Decor = true,
			CastShadow = false,
			Parent = holder,
		})
	end
	local beamTop = ground + postHeight - cap[2]
	local beamReach = postX + post / 2 + build.GateBeamOverhangStuds
	box(gate[1] - beamReach, gate[2] - beam[1] / 2, gate[1] + beamReach, gate[2] + beam[1] / 2, beamTop, beam[2], {
		Name = "Beam",
		Color = Palette.Wood,
		Parent = gateModel,
	})
	box(gate[1] - plate[1] / 2, gate[2] - plate[3] / 2, gate[1] + plate[1] / 2, gate[2] + plate[3] / 2, beamTop - beam[2], plate[2], {
		Name = "NamePlate",
		Color = Palette.SignBoard,
		CastShadow = false,
		Parent = gateModel,
	}):AddTag("NeonSign")
	local lockPost, lockButton = build.LockPostStuds, build.LockButtonStuds
	box(lock[1] - lockPost[1] / 2, lock[2] - lockPost[1] / 2, lock[1] + lockPost[1] / 2, lock[2] + lockPost[1] / 2, ground + lockPost[2], lockPost[2], {
		Name = "LockPost",
		Color = Palette.MetalDark,
		Parent = gateModel,
	})
	box(lock[1] - lockButton[1] / 2, lock[2] - lockButton[1] / 2, lock[1] + lockButton[1] / 2, lock[2] + lockButton[1] / 2, ground + lockPost[2] + lockButton[2], lockButton[2], {
		Name = "LockButton",
		Color = Palette.Awning[2],
		Parent = gateModel,
	})

	local path = layout.PathFromGate
	local pathWidth = build.PathWidthStuds
	local middleY = paveTop - paveThickness / 2
	for index = 1, #path - 1 do
		local from, to = path[index], path[index + 1]
		local fromZ = from[2]
		if index == 1 then
			fromZ = reach(from[1] - pathWidth / 2, from[1] + pathWidth / 2)
		end
		Kit.beam(Frame.point(plot, middleY, from[1], fromZ), Frame.point(plot, middleY, to[1], to[2]), pathWidth, paveThickness, {
			Name = "Path",
			Color = Palette.PathGravel,
			CastShadow = false,
			Parent = model,
		})
		local jointX, jointZ = Frame.toWorld(plot, to[1], to[2])
		Kit.disc(jointX, jointZ, build.PathJointStuds / 2, paveTop, paveThickness, {
			Name = "PathJoint",
			Color = Palette.PathGravel,
			CastShadow = false,
			Parent = model,
		})
	end
	local pathLamp = build.PathLamp
	local bollard = pathLamp.PostStuds
	for _, z in pathLamp.AtZ do
		for _, side in { -1, 1 } do
			local x = path[1][1] + side * (pathWidth / 2 + pathLamp.OffsetStuds)
			local holder = lamp("PathLamp", model, (frame * CFrame.new(x, ground + bollard[2] + pathLamp.BulbStuds / 2, -z)).Position, pathLamp.BulbStuds, pathLamp.Light)
			box(x - bollard[1] / 2, z - bollard[1] / 2, x + bollard[1] / 2, z + bollard[1] / 2, ground + bollard[2], bollard[2], {
				Name = "Post",
				Color = Palette.BuildingWhite,
				Decor = true,
				CastShadow = false,
				Parent = holder,
			})
		end
	end

	-- Hidden pads so a character never spawns over the pond; PlotService still carries each player to their own plot.
	local pad = build.SpawnPadStuds
	local spot = layout.SpawnPoint
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Size = Vector3.new(pad[1], pad[2], pad[1])
	spawn.CFrame = frame.Rotation + Frame.point(plot, ground - pad[2] / 2, spot[1], spot[2])
	spawn.Anchored = true
	spawn.CanCollide = false
	spawn.CanQuery = false
	spawn.CanTouch = false
	spawn.CastShadow = false
	spawn.Transparency = 1
	spawn.Duration = 0
	spawn.Neutral = true
	spawn.AllowTeamChangeOnTouch = false
	spawn:SetAttribute("Plot", plot.Index)
	spawn.Parent = model

	return model
end

local function plots(m: any)
	local World, Kit, Layout = m.World, m.Kit, m.Layout
	local folder = plotsFolder()
	local kit = Kit.new(BUILDER)
	local removed = kit:clear({ folder })
	local ids: { string } = {}
	for _, row in m.Plan.Roads do
		table.insert(ids, row.Id)
	end
	local decks = Layout.decks(World, ids, m.Plan.PointLimits)
	local ring: any = nil
	for _, deck in decks do
		if deck.Id == World.PlotBuild.StreetRoad then
			ring = deck
		end
	end
	assert(ring, "BuildPlots: the plots' street is not in Shared/RoadPlan")
	local mouths = Layout.mouths(World, decks, ring)
	local level = Layout.levels(World)
	local count = 0
	for _, plot in World.Plots do
		dress(m, kit, plot, ring, mouths, level).Parent = folder
		count += 1
	end
	local report = kit:report({ folder })
	report.Step = "plots"
	report.Removed = removed
	report.Plots = count
	return report
end

local function steps(_ctx: Ctx): { Args }
	return { { Step = "plots" } }
end

local function run(ctx: Ctx, _args: Args?)
	return plots(modules(ctx))
end

return { run = run, steps = steps }

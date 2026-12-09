--!strict
local CollectionService = game:GetService("CollectionService")

type Ctx = { load: (ModuleScript) -> any }
type Args = { Step: string, Route: string }

local BUILDER = "BuildRaces"
local UP = Vector3.yAxis

local function modules(ctx: Ctx)
	local Shared = game.ReplicatedStorage.Source.Shared
	local Build = game.ServerScriptService.Source.Build
	return {
		World = ctx.load(Shared.Config.World),
		Races = ctx.load(Shared.Config.Races),
		Palette = ctx.load(Shared.Config.WorldPalette),
		Theme = ctx.load(Shared.Config.Theme),
		Kit = ctx.load(Build.Kit),
		RaceRoads = ctx.load(Build.RaceRoads),
		PathRoads = ctx.load(Shared.PathRoads),
		Plan = ctx.load(Shared.RoadPlan),
	}
end

local function colorOf(m: any, path: string): Color3
	local value = m.Palette
	for piece in string.gmatch(path, "[^%.]+") do
		value = value[tonumber(piece) or piece]
	end
	assert(type(value) == "string", `BuildRaces: no palette color {path}`)
	return m.Kit.color(value)
end

local function routeOf(m: any, id: string): any
	for _, row in m.Races.Routes do
		if row.Id == id then
			return row
		end
	end
	error(`BuildRaces: no route {id}`, 0)
end

local function deckTop(x: number, z: number): number
	local params = RaycastParams.new()
	params.IncludeInstances = CollectionService:GetTagged("RoadDeck")
	local hit = workspace:Raycast(Vector3.new(x, 200, z), Vector3.new(0, -400, 0), params)
	assert(hit, `BuildRaces: no road deck at {math.floor(x)}, {math.floor(z)}`)
	return hit.Position.Y
end

local function groundTop(x: number, z: number, fallback: number): number
	local params = RaycastParams.new()
	local world = workspace:FindFirstChild("World")
	local proxies = world and world:FindFirstChild("Proxies")
	params.ExcludeInstances = if proxies then { proxies } else {}
	local hit = workspace:Raycast(Vector3.new(x, 200, z), Vector3.new(0, -400, 0), params)
	return if hit then hit.Position.Y else fallback
end

local function blockers(frame: CFrame, size: Vector3, ignore: { Instance }): { string }
	local params = OverlapParams.new()
	local exclude: { Instance } = table.clone(ignore)
	local world = workspace:FindFirstChild("World")
	local proxies = world and world:FindFirstChild("Proxies")
	if proxies then
		table.insert(exclude, proxies)
	end
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = exclude
	local names: { string } = {}
	for _, part in workspace:GetPartBoundsInBox(frame, size, params) do
		if part:HasTag("RoadDeck") or part.Name == "Sidewalk" or part.Name == "Curb" then
			continue
		end
		table.insert(names, part:GetFullName())
	end
	return names
end

local function innerOffset(m: any, road: any): number
	return if road.Kind == "boulevard" then m.World.MedianWidth / 2 else 0
end

-- A start arch over the travel lanes to the right of travel: a pylon on the right walk, a beam to the road's middle, a banner, start lights and a checkered line.
local function arch(m: any, kit: any, route: any, at: Vector3, travel: Vector3, width: number, inner: number, folder: Instance): { string }
	local Kit = m.Kit
	local c = m.World.RaceBuild
	local a = c.Arch
	local right = Vector3.new(-travel.Z, 0, travel.X)
	local deck = deckTop(at.X, at.Z)
	local model = Kit.static(kit:model(`Start_{route.Id}`, nil))
	model:SetAttribute("Route", route.Id)
	model:AddTag(c.StartTag)
	local pylonAt = at + right * (width / 2 + a.CurbOffsetStuds)
	local ground = groundTop(pylonAt.X, pylonAt.Z, deck)
	local top = deck + a.HeightStuds
	local sink = 0.5
	local look = CFrame.lookAt(Vector3.zero, travel)
	local pylon = Kit.part({
		Name = "Pylon",
		Size = Vector3.new(a.PylonStuds[1], top - ground + sink, a.PylonStuds[2]),
		CFrame = CFrame.new(pylonAt.X, (top + ground - sink) / 2, pylonAt.Z) * look,
		Color = colorOf(m, a.Body),
		Parent = model,
	})
	model.PrimaryPart = pylon
	Kit.part({
		Name = "PylonCap",
		Size = Vector3.new(a.PylonStuds[1] + 0.4, 0.6, a.PylonStuds[2] + 0.4),
		CFrame = CFrame.new(pylonAt.X, top + 0.3, pylonAt.Z) * look,
		Color = colorOf(m, a.Trim),
		Parent = model,
	})
	Kit.part({
		Name = "PylonFoot",
		Size = Vector3.new(a.PylonStuds[1] + 0.6, 1, a.PylonStuds[2] + 0.6),
		CFrame = CFrame.new(pylonAt.X, ground + 0.5, pylonAt.Z) * look,
		Color = colorOf(m, a.Trim),
		Parent = model,
	})
	local beamY = top - a.BeamStuds[2] / 2
	local outerEnd = Vector3.new(pylonAt.X, beamY, pylonAt.Z) + right * (a.PylonStuds[1] / 2)
	local innerEnd = Vector3.new(at.X, beamY, at.Z) + right * (inner - 0.6)
	Kit.beam(outerEnd, innerEnd, a.BeamStuds[1], a.BeamStuds[2], { Name = "Beam", Color = colorOf(m, a.Body), Parent = model })
	local braceTop = Vector3.new(pylonAt.X, beamY - a.BeamStuds[2] / 2, pylonAt.Z) - right * (a.BraceStuds[1] + a.PylonStuds[1] / 2)
	local braceFoot = Vector3.new(pylonAt.X, beamY - a.BeamStuds[2] / 2 - a.BraceStuds[1], pylonAt.Z) - right * (a.PylonStuds[1] / 2)
	Kit.rod(braceFoot, braceTop, a.BraceStuds[2], { Name = "Brace", Color = colorOf(m, a.Trim), Parent = model })

	local spanIn, spanOut = inner + 1, width / 2 + a.CurbOffsetStuds - a.PylonStuds[1] / 2 - 1.5
	local b = a.Banner
	local bannerTop = beamY - a.BeamStuds[2] / 2 - b.DropStuds
	local bannerMid = Vector3.new(at.X, bannerTop - b.HeightStuds / 2, at.Z) + right * ((spanIn + spanOut) / 2)
	local banner = Kit.part({
		Name = "Banner",
		Size = Vector3.new(spanOut - spanIn, b.HeightStuds, b.DepthStuds),
		CFrame = CFrame.lookAt(bannerMid, bannerMid - travel),
		Color = colorOf(m, b.Board),
		Tag = "NeonSign",
		Parent = model,
	})
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local gui = Instance.new("SurfaceGui")
		gui.Name = face.Name
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = b.PixelsPerStud
		gui.LightInfluence = 1
		gui.Parent = banner
		local label = Instance.new("TextLabel")
		label.Name = "Title"
		label.BackgroundTransparency = 1
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		label.Position = UDim2.fromScale(0.5, 0.5)
		label.Size = UDim2.fromScale(0.9, b.TextShare)
		label.Text = route.Name
		label.TextScaled = true
		label.TextColor3 = colorOf(m, b.Text)
		label.FontFace = Font.fromName(m.Theme.Font.Family, (Enum.FontWeight :: any)[m.Theme.Font.Display])
		label.Parent = gui
	end
	for index = 1, a.Lights.Count do
		local share = index / (a.Lights.Count + 1)
		local p = Vector3.new(at.X, beamY, at.Z) + right * (spanIn + (spanOut - spanIn) * share) - travel * (a.BeamStuds[1] / 2 + a.Lights.Studs / 4)
		local light = Kit.ball(p, a.Lights.Studs, { Name = "StartLight", Color = colorOf(m, a.Lights.Color), CastShadow = false, Tag = c.LightTag, Parent = model })
		light:SetAttribute("Route", route.Id)
		light:SetAttribute("Index", index)
	end
	local checker = a.Checker
	local square = checker.SquareStuds
	local lineIn, lineOut = inner, width / 2 - 0.5
	local columns = math.floor((lineOut - lineIn) / square)
	local first = lineIn + ((lineOut - lineIn) - columns * square) / 2
	-- A light band under the dark squares, so the dark ones read against the asphalt.
	local bandMid = at + right * (first + columns * square / 2)
	Kit.part({
		Name = "StartLine",
		Size = Vector3.new(columns * square, 0.05, checker.Rows * square),
		CFrame = CFrame.new(bandMid.X, deck + checker.LiftStuds, bandMid.Z) * look,
		Color = colorOf(m, checker.Colors[1]),
		Decor = true,
		CastShadow = false,
		Parent = model,
	})
	for row = 1, checker.Rows do
		for column = 1, columns do
			if (row + column) % 2 == 0 then
				continue
			end
			local center = at + right * (first + (column - 0.5) * square) + travel * ((row - (checker.Rows + 1) / 2) * square)
			Kit.part({
				Name = "StartSquare",
				Size = Vector3.new(square, 0.05, square),
				CFrame = CFrame.new(center.X, deck + checker.LiftStuds + 0.02, center.Z) * look,
				Color = colorOf(m, checker.Colors[2]),
				Decor = true,
				CastShadow = false,
				Parent = model,
			})
		end
	end
	local zoneMid = at + right * ((lineIn + lineOut) / 2)
	local zone = Kit.part({
		Name = "StartZone",
		Size = Vector3.new(lineOut - lineIn, a.ZoneStuds[1], a.ZoneStuds[2]),
		CFrame = CFrame.new(zoneMid.X, deck + a.ZoneStuds[1] / 2, zoneMid.Z) * look,
		Transparency = 1,
		Decor = true,
		CastShadow = false,
		Parent = model,
	})
	zone:SetAttribute("Route", route.Id)
	model.Parent = folder
	return blockers(pylon.CFrame, pylon.Size + Vector3.new(0.4, -1.2, 0.4), { model })
end

local function checkpoint(m: any, kit: any, route: any, index: number, finish: boolean, at: Vector3, travel: Vector3, across: number, depth: number, folder: Instance)
	local c = m.World.RaceBuild.Checkpoint
	local deck = deckTop(at.X, at.Z)
	local part = m.Kit.part({
		Name = `Checkpoint{index}`,
		Size = Vector3.new(across, c.HeightStuds, depth),
		CFrame = CFrame.new(at.X, deck + c.HeightStuds / 2, at.Z) * CFrame.lookAt(Vector3.zero, travel),
		Transparency = 1,
		Decor = true,
		CastShadow = false,
		Tag = m.World.RaceBuild.CheckpointTag,
		Parent = folder,
	})
	kit:own(part)
	part:SetAttribute("Route", route.Id)
	part:SetAttribute("Index", index)
	part:SetAttribute("Finish", finish)
end

local function ringRoute(m: any, kit: any, route: any, extra: any, folder: Instance): { [string]: any }
	local c = m.World.RaceBuild
	local ring = route.Ring
	local road: any = nil
	for _, row in m.World.Roads do
		if row.Kind == "ring" and row.Center[1] == ring.Center[1] and row.Center[2] == ring.Center[2] then
			road = row
		end
	end
	assert(road, `BuildRaces: no ring road for {route.Id}`)
	local sense = if extra.Counterclockwise then -1 else 1
	local center = Vector3.new(ring.Center[1], 0, ring.Center[2])
	local function at(bearing: number): (Vector3, Vector3)
		local r = math.rad(bearing)
		local position = center + Vector3.new(math.sin(r), 0, -math.cos(r)) * ring.Radius
		local travel = Vector3.new(math.cos(r), 0, math.sin(r)) * sense
		return position, travel
	end
	local startAt, startTravel = at(extra.StartBearingDeg)
	local blocked = arch(m, kit, route, startAt, startTravel, road.Width, 0, folder)
	local count = c.RingCheckpoints
	local across = road.Width + c.Checkpoint.MarginStuds
	for index = 1, count do
		local bearing = extra.StartBearingDeg + sense * 360 * index / count
		local position, travel = at(bearing)
		checkpoint(m, kit, route, index, index == count, position, travel, across, c.Checkpoint.DepthStuds, folder)
	end
	return { Checkpoints = count, Blocked = blocked }
end

local function pointsRoute(m: any, kit: any, route: any, extra: any, folder: Instance): { [string]: any }
	local c = m.World.RaceBuild
	local points: { Vector3 } = {}
	for _, p in route.Points do
		table.insert(points, Vector3.new(p[1], 0, p[2]))
	end
	local roads: { any } = {}
	for index = 1, #points - 1 do
		roads[index] = m.RaceRoads.leg(m.World, points[index], points[index + 1])
	end
	local firstTravel = (points[2] - points[1]).Unit
	local startAt = points[1] + firstTravel * extra.StartInsetStuds
	local blocked = arch(m, kit, route, startAt, firstTravel, roads[1].Width, innerOffset(m, roads[1]), folder)
	local closed = (points[#points] - points[1]).Magnitude < 1
	local margin = c.Checkpoint.MarginStuds
	local index = 0
	for segment = 1, #points - 1 do
		local a, b = points[segment], points[segment + 1]
		local length = (b - a).Magnitude
		local travel = (b - a).Unit
		local road = roads[segment]
		local splits = math.ceil(length / c.SplitOverStuds)
		for k = 1, splits - 1 do
			index += 1
			checkpoint(m, kit, route, index, false, a + travel * (length * k / splits), travel, road.Width + margin, c.Checkpoint.DepthStuds, folder)
		end
		index += 1
		if segment < #points - 1 then
			local size = math.max(road.Width, roads[segment + 1].Width) + margin
			checkpoint(m, kit, route, index, false, b, travel, size, size, folder)
		elseif closed then
			checkpoint(m, kit, route, index, true, startAt, firstTravel, roads[1].Width + margin, c.Checkpoint.DepthStuds, folder)
		else
			local size = road.Width + margin
			checkpoint(m, kit, route, index, true, b, travel, size, size, folder)
		end
	end
	return { Checkpoints = index, Blocked = blocked, Start = string.format("%.1f, %.1f", startAt.X, startAt.Z) }
end

-- A route along a path road's built centerline: the arch at the start inset, a checkpoint every PathSplitStuds along the bends, the finish at the end.
local function pathRoute(m: any, kit: any, route: any, extra: any, folder: Instance): { [string]: any }
	local c = m.World.RaceBuild
	local path = m.PathRoads.build(m.World, m.Plan)[extra.Path]
	assert(path, `BuildRaces: {extra.Path} is not a built path`)
	local width = path.Half * 2
	local from, to = m.RaceRoads.span(path, extra)
	local startAt, startTravel = m.RaceRoads.frame(m.PathRoads, path, from)
	local blocked = arch(m, kit, route, startAt, startTravel, width, 0, folder)
	local count = math.ceil((to - from) / c.PathSplitStuds)
	local across = width + c.Checkpoint.MarginStuds
	for index = 1, count do
		local at, travel = m.RaceRoads.frame(m.PathRoads, path, from + (to - from) * index / count)
		local depth = if index == count then across else c.Checkpoint.DepthStuds
		checkpoint(m, kit, route, index, index == count, at, travel, across, depth, folder)
	end
	return { Checkpoints = count, Blocked = blocked, Start = string.format("%.1f, %.1f", startAt.X, startAt.Z), Length = to - from }
end

local function steps(ctx: Ctx): { Args }
	local World = ctx.load(game.ReplicatedStorage.Source.Shared.Config.World)
	local Races = ctx.load(game.ReplicatedStorage.Source.Shared.Config.Races)
	local list: { Args } = {}
	for _, route in Races.Routes do
		if World.RaceBuild.Routes[route.Id] then
			table.insert(list, { Step = "race", Route = route.Id })
		end
	end
	return list
end

local function run(ctx: Ctx, args: Args?)
	assert(args and args.Route, "BuildRaces: give a route")
	local m = modules(ctx)
	local route = routeOf(m, args.Route)
	local extra = m.World.RaceBuild.Routes[args.Route]
	assert(extra, `BuildRaces: RaceBuild.Routes has no {args.Route}`)
	local kit = m.Kit.new(`{BUILDER}:{args.Route}`)
	local removed = kit:clear()
	local folder = m.Kit.folder(route.Zone, "Props")
	local notes = if route.Ring then ringRoute(m, kit, route, extra, folder) elseif extra.Path then pathRoute(m, kit, route, extra, folder) else pointsRoute(m, kit, route, extra, folder)
	local report = kit:report()
	report.Step = "race"
	report.Route = args.Route
	report.Removed = removed
	report.Notes = notes
	return report
end

return { run = run, steps = steps }

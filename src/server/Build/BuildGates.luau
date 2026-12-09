--!strict
type Ctx = { load: (ModuleScript) -> any }
type Args = { Step: string, District: string }

local BUILDER = "BuildGates"

local function modules(ctx: Ctx)
	local Shared = game.ReplicatedStorage.Source.Shared
	local Build = game.ServerScriptService.Source.Build
	return {
		World = ctx.load(Shared.Config.World),
		Districts = ctx.load(Shared.Config.Districts),
		Text = ctx.load(Shared.Config.Text),
		Palette = ctx.load(Shared.Config.WorldPalette),
		Theme = ctx.load(Shared.Config.Theme),
		Kit = ctx.load(Build.Kit),
		Layout = ctx.load(Shared.RoadLayout),
		PathRoads = ctx.load(Shared.PathRoads),
		RoadPlan = ctx.load(Shared.RoadPlan),
	}
end

local function colorOf(m: any, path: string): string
	local value = m.Palette
	for piece in string.gmatch(path, "[^%.]+") do
		value = value[tonumber(piece) or piece]
	end
	assert(type(value) == "string", `BuildGates: no palette color {path}`)
	return value
end

local function number(value: number): string
	if value == math.floor(value) then
		return tostring(math.floor(value))
	end
	return string.format("%.1f", value)
end

-- Shared.Copy waits for its Config sibling, which a loaded clone does not have.
local function named(text: string, values: { [string]: string }): string
	local result = string.gsub(text, "{(%w+)}", function(name: string): string?
		return values[name]
	end)
	return result
end

local function gateOf(World: any, district: string): any
	for _, row in World.Gates do
		if row.District == district then
			return row
		end
	end
	error(`BuildGates: no gate for {district}`, 0)
end

local function roadOf(World: any, id: string): any
	for _, row in World.Roads do
		if row.Id == id then
			return row
		end
	end
	error(`BuildGates: no road {id}`, 0)
end

local function placeName(World: any, service: string): string
	for _, point in World.ServicePoints do
		if point.Service == service then
			for _, row in World.Landmarks do
				if row.Id == point.Landmark then
					return row.Name
				end
			end
		end
	end
	error(`BuildGates: no landmark gives {service}`, 0)
end

local function label(m: any, parent: Instance, name: string, text: string, share: number, color: string, weight: string, order: number): TextLabel
	local line = Instance.new("TextLabel")
	line.Name = name
	line.BackgroundTransparency = 1
	line.Size = UDim2.fromScale(1, share)
	line.Text = text
	line.TextScaled = true
	line.TextColor3 = m.Kit.color(colorOf(m, color))
	line.FontFace = Font.fromName(m.Theme.Font.Family, (Enum.FontWeight :: any)[weight])
	line.LayoutOrder = order
	line.Parent = parent
	return line
end

local function face(m: any, part: BasePart, side: Enum.NormalId): Frame
	local sign = m.World.GateBuild.Sign
	local gui = Instance.new("SurfaceGui")
	gui.Name = side.Name
	gui.Face = side
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = sign.PixelsPerStud
	gui.LightInfluence = 1
	gui.Parent = part
	local body = Instance.new("Frame")
	body.Name = "Body"
	body.BackgroundTransparency = 1
	body.AnchorPoint = Vector2.new(0.5, 0.5)
	body.Position = UDim2.fromScale(0.5, 0.5)
	body.Size = UDim2.fromScale(1 - sign.PadShare * 2, 1 - sign.PadShare * 2)
	body.Parent = gui
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Vertical
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = body
	return body
end

local function gate(m: any, kit: any, district: string)
	local World, Kit = m.World, m.Kit
	local c = World.GateBuild
	local row = gateOf(World, district)
	local info = m.Districts.ById[district]
	assert(info, `BuildGates: no district {district}`)
	local road = roadOf(World, row.Road)
	local level = m.Layout.levels(World)
	-- A gate on a bridge ramp stands at the deck's height there; its pylons stand on plinths hung from the deck's sides.
	-- Redwood Road's gate stands on its plain deck, before the path part begins.
	local rise = 0
	local path = m.PathRoads.build(World, m.RoadPlan)[row.Road]
	local found = path and m.PathRoads.locate(path, row.Position[1], row.Position[2])
	if found and found.Beyond == 0 then
		rise = found.Y
	else
		path = nil
	end
	local ground = World.GroundY + rise
	local frame = Kit.facing(Vector3.new(row.Position[1], ground, row.Position[2]), row.FacingDeg)
	local folder = Kit.folder(district, "Props")
	local model = Kit.static(kit:model(`Gate_{district}`, nil))
	model:SetAttribute("District", district)
	model:AddTag(c.Tag)

	local half = (row.Width or road.Width) / 2
	local pylon = c.PylonStuds
	local inner = half + c.PylonGapStuds
	local px = inner + pylon[1] / 2
	local body, trim = colorOf(m, c.Body), colorOf(m, c.Trim)
	local primary = info.Palette.Primary
	if path and path.Kind == "bridge" then
		local plinth = c.Plinth
		local thickness = World.PathBuild.DeckThicknessStuds.bridge
		for _, side in { -1, 1 } do
			local x0, x1 = half - plinth.InsetStuds, px + pylon[1] / 2 + plinth.MarginStuds
			local depth = pylon[2] + plinth.MarginStuds * 2
			local top = level.DeckTop
			local bottom = top - thickness - plinth.DropStuds
			Kit.part({
				Name = "Plinth",
				Size = Vector3.new(x1 - x0, top - bottom, depth),
				CFrame = frame * CFrame.new(side * (x0 + x1) / 2, (top + bottom) / 2, 0),
				Color = colorOf(m, plinth.Color),
				Parent = model,
			})
		end
	end
	for _, side in { -1, 1 } do
		local root = Kit.part({
			Name = "Pylon",
			Size = Vector3.new(pylon[1], pylon[3] + c.PylonSinkStuds, pylon[2]),
			CFrame = frame * CFrame.new(side * px, (pylon[3] - c.PylonSinkStuds) / 2, 0),
			Color = body,
			Parent = model,
		})
		if side == -1 then
			model.PrimaryPart = root
		end
		for _, at in { c.PylonBandStuds[2], pylon[3] - c.PylonBandStuds[2] } do
			Kit.part({
				Name = "Band",
				Size = Vector3.new(pylon[1] + 0.2, c.PylonBandStuds[1], pylon[2] + 0.2),
				CFrame = frame * CFrame.new(side * px, at, 0),
				Color = primary,
				Decor = true,
				Parent = model,
			})
		end
		Kit.part({
			Name = "Cap",
			Size = Vector3.new(c.CapStuds[1], c.CapStuds[2], c.CapStuds[3]),
			CFrame = frame * CFrame.new(side * px, pylon[3] + c.CapStuds[2] / 2, 0),
			Color = trim,
			Parent = model,
		})
	end

	local beam = c.BeamStuds
	local beamY = c.BeamBottomStuds + beam[1] / 2
	Kit.part({
		Name = "Beam",
		Size = Vector3.new(px * 2 + pylon[1], beam[1], beam[2]),
		CFrame = frame * CFrame.new(0, beamY, 0),
		Color = body,
		Parent = model,
	})
	Kit.part({
		Name = "BeamBand",
		Size = Vector3.new(px * 2 + pylon[1] + 0.2, c.PylonBandStuds[1], beam[2] + 0.2),
		CFrame = frame * CFrame.new(0, c.BeamBottomStuds + beam[1] - c.PylonBandStuds[1] / 2, 0),
		Color = primary,
		Decor = true,
		Parent = model,
	})

	local scanner = c.Scanner
	Kit.part({
		Name = "Scanner",
		Size = Vector3.new(inner * 2, scanner.Studs[1], scanner.Studs[2]),
		CFrame = frame * CFrame.new(0, c.BeamBottomStuds - scanner.DropStuds - scanner.Studs[1] / 2, 0),
		Color = colorOf(m, scanner.Color),
		Material = Enum.Material.Neon,
		Decor = true,
		CastShadow = false,
		Tag = c.ScannerTag,
		Parent = model,
	})

	local lights = c.Lights
	local lightColor = colorOf(m, lights.Color)
	for index = 1, lights.Count do
		local x = -inner + (index - 0.5) * (inner * 2 / lights.Count)
		local lamp = Kit.part({
			Name = "Light",
			Size = Vector3.new(lights.Studs[1], lights.Studs[2], lights.Studs[3]),
			CFrame = frame * CFrame.new(x, c.BeamBottomStuds + beam[1] / 2, beam[2] / 2 + lights.Studs[3] / 2),
			Color = lightColor,
			Material = Enum.Material.Neon,
			Decor = true,
			CastShadow = false,
			Tag = c.LightTag,
			Parent = model,
		})
		lamp:SetAttribute("Index", index)
	end

	local sign = c.Sign
	local board = Kit.part({
		Name = "Sign",
		Size = Vector3.new(sign.Studs[1], sign.Studs[2], sign.Studs[3]),
		CFrame = frame * CFrame.new(0, c.BeamBottomStuds + beam[1] + sign.LiftStuds + sign.Studs[2] / 2, 0),
		Color = colorOf(m, sign.Board),
		Parent = model,
	})
	board:AddTag("NeonSign")
	local copy = m.Text.Gate
	local speed = number(info.MinCarSpeed)
	local need = if info.MinRank > 0
		then named(copy.NeedRank, { speed = speed, rank = number(info.MinRank) })
		else named(copy.Need, { speed = speed })
	local front = face(m, board, Enum.NormalId.Back)
	label(m, front, "Title", info.Name, sign.TitleShare, sign.Text, m.Theme.Font.Display, 1)
	label(m, front, "Need", need, sign.LineShare, sign.Need, m.Theme.Font.Heading, 2)
	if info.RecommendedSprintLevel > 0 then
		label(m, front, "Sprint", named(copy.Sprint, { level = number(info.RecommendedSprintLevel) }), sign.LineShare, sign.Text, m.Theme.Font.Heading, 3)
	end
	local best = label(m, front, "Best", "", sign.LineShare, sign.Text, m.Theme.Font.Body, 4)
	best.Visible = false
	label(m, front, "Where", named(copy.Where, { place = placeName(World, "dealership") }), sign.LineShare, sign.Text, m.Theme.Font.Body, 5)
	local back = face(m, board, Enum.NormalId.Front)
	label(m, back, "Title", info.Name, sign.TitleShare, sign.Text, m.Theme.Font.Display, 1)

	local barrier = c.Barrier
	local barrierModel = Kit.group("Barrier", model)
	barrierModel:AddTag(c.BarrierTag)
	barrierModel:SetAttribute("District", district)
	local width = inner * 2
	local count = math.ceil(width / barrier.StripeStuds)
	local stripe = width / count
	local bottom = level.DeckTop
	local height = barrier.HeightStuds
	for index = 1, count do
		Kit.part({
			Name = "Stripe",
			Size = Vector3.new(stripe, height, barrier.ThicknessStuds),
			CFrame = frame * CFrame.new(-inner + (index - 0.5) * stripe, bottom + height / 2, 0),
			Color = colorOf(m, barrier.Colors[(index - 1) % #barrier.Colors + 1]),
			Parent = barrierModel,
		})
	end
	Kit.part({
		Name = "Rail",
		Size = Vector3.new(width, barrier.RailStuds, barrier.ThicknessStuds + 0.2),
		CFrame = frame * CFrame.new(0, bottom + height + barrier.RailStuds / 2, 0),
		Color = colorOf(m, barrier.Rail),
		Parent = barrierModel,
	})
	local lamps = math.floor(width / barrier.LampEveryStuds)
	for index = 1, lamps do
		Kit.ball(frame * Vector3.new(-inner + (index - 0.5) * (width / lamps), bottom + height + barrier.RailStuds + barrier.LampStuds / 2, 0), barrier.LampStuds, {
			Name = "BarrierLamp",
			Color = colorOf(m, barrier.Lamp),
			Material = Enum.Material.Neon,
			Decor = true,
			CastShadow = false,
			Parent = barrierModel,
		})
	end
	model.Parent = folder
end

local function steps(ctx: Ctx): { Args }
	local World = ctx.load(game.ReplicatedStorage.Source.Shared.Config.World)
	local list: { Args } = {}
	for _, district in World.GateBuild.Districts do
		table.insert(list, { Step = "gate", District = district })
	end
	return list
end

local function run(ctx: Ctx, args: Args?)
	assert(args and args.District, "BuildGates: give a district")
	local m = modules(ctx)
	local kit = m.Kit.new(`{BUILDER}:{args.District}`)
	local removed = kit:clear()
	gate(m, kit, args.District)
	local report = kit:report()
	report.Step = "gate"
	report.District = args.District
	report.Removed = removed
	return report
end

return { run = run, steps = steps }

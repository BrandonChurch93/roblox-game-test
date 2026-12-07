--!strict
type Ctx = { load: (ModuleScript) -> any }
type Args = { Step: string, Tier: number? }
type Props = { [string]: any }
type Home = {
	Kit: any,
	Build: any,
	Spec: any,
	Row: any,
	Layout: any,
	Palette: any,
	Shared: any,
	Theme: any,
	Colors: { [string]: string },
	Model: Model,
	FloorY: number,
	Props: any,
	PropModules: any,
}

local BUILDER = "BuildHomeLibrary"
local HALF_TURN = CFrame.Angles(0, math.pi, 0)

local function modules(ctx: Ctx)
	local Shared = game.ReplicatedStorage.Source.Shared
	local Build = game.ServerScriptService.Source.Build
	return {
		World = ctx.load(Shared.Config.World),
		Homes = ctx.load(Shared.Config.Homes),
		HomeBuild = ctx.load(Shared.Config.HomeBuild),
		HomePalette = ctx.load(Shared.Config.HomePalette),
		HomePaint = ctx.load(Shared.HomePaint),
		Palette = ctx.load(Shared.Config.WorldPalette),
		Balance = ctx.load(Shared.Config.Balance),
		Monetization = ctx.load(Shared.Config.Monetization),
		Budgets = ctx.load(Shared.Config.Budgets),
		Theme = ctx.load(Shared.Config.Theme),
		Kit = ctx.load(Build.Kit),
		Props = ctx.load(Build.Props),
	}
end

-- A point of the plot frame as a position of the model, whose pivot is the plot anchor.
local function P(x: number, y: number, z: number): Vector3
	return Vector3.new(x, y, -z)
end

local function prepare(h: Home, props: Props): string?
	local paint = props.Paint
	props.Paint = nil
	props.Parent = props.Parent or h.Model
	if paint then
		props.Color = h.Colors[paint]
	end
	return paint
end

local function painted<T>(part: T, paint: string?): T
	if paint then
		(part :: any):SetAttribute("Paint", paint)
	end
	return part
end

local function box(h: Home, x0: number, z0: number, x1: number, z1: number, y0: number, y1: number, props: Props): Part
	local paint = prepare(h, props)
	props.Size = Vector3.new(math.abs(x1 - x0), math.abs(y1 - y0), math.abs(z1 - z0))
	props.CFrame = CFrame.new(P((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2))
	return painted(h.Kit.part(props), paint)
end

-- A box on a wall line: r runs along the wall, p across it.
local function across(h: Home, axis: string, r0: number, r1: number, p0: number, p1: number, y0: number, y1: number, props: Props): Part
	if axis == "x" then
		return box(h, r0, p0, r1, p1, y0, y1, props)
	end
	return box(h, p0, r0, p1, r1, y0, y1, props)
end

local function column(h: Home, x: number, z: number, y0: number, height: number, diameter: number, props: Props): Part
	local paint = prepare(h, props)
	return painted(h.Kit.column(P(x, y0, z), height, diameter, props), paint)
end

local function ball(h: Home, x: number, y: number, z: number, diameter: number, props: Props): Part
	local paint = prepare(h, props)
	return painted(h.Kit.ball(P(x, y, z), diameter, props), paint)
end

local function beam(h: Home, a: Vector3, b: Vector3, width: number, height: number, props: Props): Part
	local paint = prepare(h, props)
	return painted(h.Kit.beam(a, b, width, height, props), paint)
end

local function rod(h: Home, a: Vector3, b: Vector3, diameter: number, props: Props): Part
	local paint = prepare(h, props)
	return painted(h.Kit.rod(a, b, diameter, props), paint)
end

-- Tagged Lamp: the night switch turns the bulb Neon, and the light budget gives the nearest ones real light.
type LampLook = { Range: number, Brightness: number, Priority: boolean?, LiftStuds: number?, Kind: string?, AngleDeg: number? }

local function lampOn(model: Model, bulb: BasePart, look: LampLook?): Light
	local light: Light
	if look and look.Kind == "Spot" then
		local spot = Instance.new("SpotLight")
		spot.Face = Enum.NormalId.Bottom
		spot.Angle = look.AngleDeg or spot.Angle
		light = spot
	else
		light = Instance.new("PointLight")
	end
	light.Name = "Light"
	light.Enabled = false
	light.Shadows = false
	local holder: Instance = bulb
	if look then
		light:SetAttribute("Range", look.Range)
		light:SetAttribute("Brightness", look.Brightness)
		if look.Priority then
			light:SetAttribute("Priority", true)
		end
		if look.LiftStuds then
			local point = Instance.new("Attachment")
			point.Name = "LightPoint"
			point.Parent = bulb
			point.WorldCFrame = CFrame.new(bulb.Position + Vector3.yAxis * look.LiftStuds)
			holder = point
		end
	end
	light.Parent = holder
	model.PrimaryPart = bulb
	model:AddTag("Lamp")
	return light
end

local function wedge(h: Home, size: Vector3, cframe: CFrame, props: Props): WedgePart
	local paint = prepare(h, props)
	props.Size = size
	props.CFrame = cframe
	return painted(h.Kit.wedge(props), paint)
end

local function group(h: Home, name: string, slot: number?, extra: boolean?): Model
	local model = Instance.new("Model")
	model.Name = name
	if slot then
		model:SetAttribute("Slot", slot)
		model:SetAttribute("Extra", extra == true)
	end
	model.Parent = h.Model
	return model
end

local function point(part: BasePart, name: string, world: Vector3)
	local attachment = Instance.new("Attachment")
	attachment.Name = name
	attachment.Parent = part
	attachment.WorldCFrame = CFrame.new(world)
end

local function lifted(openings: { { number } }, by: number): { { number } }
	local list: { { number } } = {}
	for _, opening in openings do
		table.insert(list, { opening[1], opening[2], opening[3] + by, opening[4] + by })
	end
	return list
end

-- A wall that starts at `at` and is as thick as Config says toward `inward`. Openings are { from, to, sill, head }.
local function wall(h: Home, axis: string, from: number, to: number, at: number, inward: number, y0: number, y1: number, openings: { { number } }, lined: boolean)
	local config = h.Build.Wall
	local skin = if lined then config.ThicknessStuds - config.LiningStuds else config.ThicknessStuds
	local sorted = table.clone(openings)
	table.sort(sorted, function(a, b)
		return a[1] < b[1]
	end)
	local list: { { number } } = {}
	local cursor = from
	for _, opening in sorted do
		if opening[1] > cursor then
			table.insert(list, { cursor, opening[1], y0, y1 })
		end
		if opening[3] > y0 then
			table.insert(list, { opening[1], opening[2], y0, opening[3] })
		end
		if opening[4] < y1 then
			table.insert(list, { opening[1], opening[2], opening[4], y1 })
		end
		cursor = opening[2]
	end
	if cursor < to then
		table.insert(list, { cursor, to, y0, y1 })
	end
	for _, piece in list do
		across(h, axis, piece[1], piece[2], at, at + inward * skin, piece[3], piece[4], { Name = "Wall", Paint = "Wall" })
		if lined then
			across(h, axis, piece[1], piece[2], at + inward * skin, at + inward * config.ThicknessStuds, piece[3], piece[4], {
				Name = "Lining",
				Color = h.Shared.InteriorWall,
				CastShadow = false,
			})
		end
	end
end

local function window(h: Home, axis: string, at: number, inward: number, opening: { number }, alwaysLit: boolean?)
	local config = h.Build.Window
	local frame = config.FrameStuds
	local outer = at - inward * config.FrameProudStuds
	local inner = outer + inward * config.FrameDepthStuds
	local r0, r1, sill, head = opening[1], opening[2], opening[3], opening[4]
	local function bar(a: number, b: number, low: number, high: number)
		across(h, axis, a, b, outer, inner, low, high, { Name = "Frame", Paint = "Trim", Decor = true, CastShadow = false })
	end
	bar(r0, r1, head - frame, head)
	bar(r0, r0 + frame, sill, head - frame)
	bar(r1 - frame, r1, sill, head - frame)
	across(h, axis, r0 - config.SillReachStuds, r1 + config.SillReachStuds, at - inward * config.SillProudStuds, inner, sill, sill + config.SillHeightStuds, {
		Name = "Sill",
		Paint = "Trim",
		Decor = true,
		CastShadow = false,
	})
	if r1 - r0 >= config.MullionFromStuds then
		local middle = (r0 + r1) / 2
		bar(middle - config.MullionStuds / 2, middle + config.MullionStuds / 2, sill + config.SillHeightStuds, head - frame)
	end
	local center = at + inward * h.Build.Wall.ThicknessStuds / 2
	local pane = across(h, axis, r0 + frame, r1 - frame, center - config.PaneThicknessStuds / 2, center + config.PaneThicknessStuds / 2, sill, head - frame, {
		Name = "Pane",
		Material = Enum.Material.Glass,
		Color = h.Palette.WindowDay,
		Transparency = config.PaneTransparency,
		CastShadow = false,
		Tag = "LitWindow",
	})
	if alwaysLit then
		pane:SetAttribute("AlwaysLit", true)
	end
end

local function door(h: Home, at: number, inward: number, opening: { number })
	local config = h.Build.Door
	local frame = config.FrameStuds
	local thickness = h.Build.Wall.ThicknessStuds
	local outer, inner = at - inward * config.FrameProudStuds, at + inward * thickness
	local x0, x1, low, high = opening[1], opening[2], opening[3], opening[4]
	local trim = { Name = "DoorFrame", Paint = "Trim", Decor = true, CastShadow = false }
	box(h, x0, outer, x0 + frame, inner, low, high, table.clone(trim))
	box(h, x1 - frame, outer, x1, inner, low, high, table.clone(trim))
	box(h, x0 + frame, outer, x1 - frame, inner, high - frame, high, table.clone(trim))
	-- Open flat against the wall, clear of the wainscot rail: swung into the room it hid the lounge.
	local leaf = x1 - x0 - frame * 2
	local hinge = x0 + frame
	local back = inner + inward * h.Build.Wainscot.RailStuds[2]
	local face = back + inward * config.LeafThicknessStuds
	box(h, hinge - leaf, back, hinge, face, low, high - frame, {
		Name = "Door",
		Color = h.Shared.Door,
		Decor = true,
		CastShadow = false,
	})
	local panel = config.PanelStuds
	local height = high - frame - low
	for _, band in { { panel[2], height * 0.45 }, { height * 0.55, height - panel[2] } } do
		box(h, hinge - leaf + panel[2], face, hinge - panel[2], face + inward * panel[1], low + band[1], low + band[2], {
			Name = "DoorPanel",
			Color = h.Shared.DoorPanel,
			Decor = true,
			CastShadow = false,
		})
	end
	ball(h, hinge - leaf + config.KnobStuds, low + config.KnobHeightStuds, face + inward * config.KnobStuds / 2, config.KnobStuds, {
		Name = "Knob",
		Color = h.Palette.MetalDark,
		Decor = true,
		CastShadow = false,
	})
end

local function gableRoof(h: Home, rect: { number }, eaveY: number, roof: any)
	local config = h.Build.Roof
	local thickness = config.ThicknessStuds
	local x0, z0, x1, z1 = rect[1], rect[2], rect[3], rect[4]
	local xm, zm = (x0 + x1) / 2, (z0 + z1) / 2
	local over = roof.Overhang
	local alongX = roof.Kind == "gable_x"
	local half = if alongX then (z1 - z0) / 2 else (x1 - x0) / 2
	local slope = roof.Rise / half
	local lift = thickness / 2 * math.sqrt(1 + slope * slope)
	local lowY = eaveY - slope * over + lift
	local ridgeY = eaveY + roof.Rise + lift
	local ridge = config.RidgeStuds
	local gable = h.Build.Wall.GableThicknessStuds
	local middleY = eaveY + roof.Rise / 2
	local size = Vector3.new(gable, roof.Rise, half)
	if alongX then
		local width = x1 - x0 + over * 2
		beam(h, P(xm, lowY, z0 - over), P(xm, ridgeY, zm), width, thickness, { Name = "Roof", Paint = "Roof" })
		beam(h, P(xm, lowY, z1 + over), P(xm, ridgeY, zm), width, thickness, { Name = "Roof", Paint = "Roof" })
		box(h, x0 - over, zm - ridge[1] / 2, x1 + over, zm + ridge[1] / 2, ridgeY - ridge[2] / 2, ridgeY + ridge[2] / 2, {
			Name = "Ridge",
			Paint = "Trim",
			Decor = true,
			CastShadow = false,
		})
		for _, x in { x0 + gable / 2, x1 - gable / 2 } do
			wedge(h, size, CFrame.new(P(x, middleY, z0 + half / 2)) * HALF_TURN, { Name = "Gable", Paint = "Wall" })
			wedge(h, size, CFrame.new(P(x, middleY, z1 - half / 2)), { Name = "Gable", Paint = "Wall" })
		end
	else
		local width = z1 - z0 + over * 2
		beam(h, P(x0 - over, lowY, zm), P(xm, ridgeY, zm), width, thickness, { Name = "Roof", Paint = "Roof" })
		beam(h, P(x1 + over, lowY, zm), P(xm, ridgeY, zm), width, thickness, { Name = "Roof", Paint = "Roof" })
		box(h, xm - ridge[1] / 2, z0 - over, xm + ridge[1] / 2, z1 + over, ridgeY - ridge[2] / 2, ridgeY + ridge[2] / 2, {
			Name = "Ridge",
			Paint = "Trim",
			Decor = true,
			CastShadow = false,
		})
		for _, z in { z0 + gable / 2, z1 - gable / 2 } do
			wedge(h, size, CFrame.new(P(x0 + half / 2, middleY, z)) * CFrame.Angles(0, math.pi / 2, 0), { Name = "Gable", Paint = "Wall" })
			wedge(h, size, CFrame.new(P(x1 - half / 2, middleY, z)) * CFrame.Angles(0, -math.pi / 2, 0), { Name = "Gable", Paint = "Wall" })
		end
		local battens = roof.Battens
		if battens then
			local band = config.GableBandStuds
			box(h, x0, z0 - band[2], x1, z0, eaveY, eaveY + band[1], { Name = "GableBand", Paint = "Trim", Decor = true, CastShadow = false })
			for x = xm - math.floor(half / battens.EveryStuds) * battens.EveryStuds, xm + half, battens.EveryStuds do
				local top = eaveY + roof.Rise * (1 - math.abs(x - xm) / half) - battens.EveryStuds * slope / 2
				if top > eaveY + band[1] then
					box(h, x - battens.WidthStuds / 2, z0 - battens.ProudStuds, x + battens.WidthStuds / 2, z0, eaveY + band[1], top, {
						Name = "Batten",
						Paint = "Trim",
						Decor = true,
						CastShadow = false,
					})
				end
			end
		end
		local attic = roof.AtticWindow
		if attic then
			local frame = h.Build.Window.FrameStuds
			local low = eaveY + attic[3]
			box(h, xm - attic[1] / 2 - frame, z0 - h.Build.Window.FrameProudStuds, xm + attic[1] / 2 + frame, z0, low - frame, low + attic[2] + frame, {
				Name = "Frame",
				Paint = "Trim",
				Decor = true,
				CastShadow = false,
			})
			-- Always lit: an unlit attic read as a dark hole at the crown of the gable at night.
			box(h, xm - attic[1] / 2, z0 - h.Build.Window.FrameProudStuds - h.Build.Window.PaneThicknessStuds, xm + attic[1] / 2, z0 - h.Build.Window.FrameProudStuds, low, low + attic[2], {
				Name = "Pane",
				Material = Enum.Material.Glass,
				Color = h.Palette.WindowDay,
				Decor = true,
				CastShadow = false,
				Tag = "LitWindow",
			}):SetAttribute("AlwaysLit", true)
		end
	end
end

local function shell(h: Home)
	local spec, build = h.Spec, h.Build
	local body = spec.Body
	local x0, z0, x1, z1 = body[1], body[2], body[3], body[4]
	local floorY = h.FloorY
	local eaveY = floorY + spec.WallHeight
	local thickness = build.Wall.ThicknessStuds
	local lip = build.Floor.FoundationLipStuds

	box(h, x0 - lip, z0 - lip, x1 + lip, z1 + lip, -build.Floor.FoundationSinkStuds, floorY, { Name = "Foundation", Color = h.Shared.Foundation })
	box(h, x0 + thickness, z0 + thickness, x1 - thickness, z1 - thickness, floorY, floorY + build.Floor.ThicknessStuds, {
		Name = "Floor",
		Color = h.Shared.Floor,
		CastShadow = false,
	})
	local seam = build.Floor.SeamStuds
	local floorTop = floorY + build.Floor.ThicknessStuds
	for x = x0 + thickness + build.Floor.SeamEveryStuds, x1 - thickness - seam[1], build.Floor.SeamEveryStuds do
		box(h, x - seam[1] / 2, z0 + thickness, x + seam[1] / 2, z1 - thickness, floorTop, floorTop + seam[2], {
			Name = "FloorSeam",
			Color = h.Shared.FloorSeam,
			Decor = true,
			CastShadow = false,
		})
	end
	box(h, x0 + thickness, z0 + thickness, x1 - thickness, z1 - thickness, eaveY - build.Ceiling.ThicknessStuds, eaveY, {
		Name = "Ceiling",
		Color = h.Shared.Ceiling,
	})

	local windows = spec.Windows
	local front = lifted(windows.Front, floorY)
	local doorway = { spec.Door[1], spec.Door[2], floorY, floorY + spec.Door[3] }
	local frontOpenings = table.clone(front)
	table.insert(frontOpenings, doorway)
	wall(h, "x", x0, x1, z0, 1, floorY, eaveY, frontOpenings, true)
	wall(h, "x", x0, x1, z1, -1, floorY, eaveY, lifted(windows.Back, floorY), true)
	wall(h, "z", z0 + thickness, z1 - thickness, x0, 1, floorY, eaveY, lifted(windows.Left, floorY), true)
	wall(h, "z", z0 + thickness, z1 - thickness, x1, -1, floorY, eaveY, lifted(windows.Right, floorY), true)
	for _, opening in front do
		window(h, "x", z0, 1, opening, spec.FrontAlwaysLit)
	end
	for _, opening in lifted(windows.Back, floorY) do
		window(h, "x", z1, -1, opening)
	end
	for _, opening in lifted(windows.Left, floorY) do
		window(h, "z", x0, 1, opening)
	end
	for _, opening in lifted(windows.Right, floorY) do
		window(h, "z", x1, -1, opening)
	end
	door(h, z0, 1, doorway)

	if spec.FlowerBoxes then
		local flower = build.FlowerBox
		for index, opening in front do
			local a, b = opening[1] + flower.InsetStuds, opening[2] - flower.InsetStuds
			local top = opening[3] - build.Window.SillHeightStuds
			box(h, a, z0 - flower.DepthStuds, b, z0, top - flower.HeightStuds, top, { Name = "FlowerBox", Color = h.Palette.Wood, Decor = true })
			local count = math.max(1, math.floor((b - a) / flower.BloomEveryStuds))
			for bloom = 1, count do
				local x = a + (bloom - 0.5) * (b - a) / count
				ball(h, x, top + flower.BloomStuds * 0.2, z0 - flower.DepthStuds / 2, flower.BloomStuds, {
					Name = "Bloom",
					Color = h.Palette.Blossom[(bloom + index) % #h.Palette.Blossom + 1],
					Decor = true,
					CastShadow = false,
				})
			end
		end
	end
	if spec.Shutters then
		local shutter = build.Shutter
		for _, opening in front do
			for _, side in { -1, 1 } do
				local edge = if side < 0 then opening[1] else opening[2]
				box(h, edge + side * build.Window.SillReachStuds, z0 - shutter.ThicknessStuds, edge + side * (build.Window.SillReachStuds + shutter.WidthStuds), z0, opening[3], opening[4], {
					Name = "Shutter",
					Paint = "Trim",
					Decor = true,
					CastShadow = false,
				})
			end
		end
	end

	gableRoof(h, body, eaveY, spec.Roof)

	local chimney = spec.Chimney
	local reach = chimney[3] / 2
	box(h, chimney[1] - reach, chimney[2] - reach, chimney[1] + reach, chimney[2] + reach, eaveY, eaveY + chimney[4], {
		Name = "Chimney",
		Color = h.Shared.Foundation,
	})
	box(h, chimney[1] - reach - lip, chimney[2] - reach - lip, chimney[1] + reach + lip, chimney[2] + reach + lip, eaveY + chimney[4], eaveY + chimney[4] + lip * 2, {
		Name = "ChimneyCap",
		Paint = "Trim",
		Decor = true,
		CastShadow = false,
	})
end

-- Tagged Lamp like the street lamps, so the night switch lights each front door with the rest of the town.
local function wallLamp(h: Home, name: string, x: number, wallZ: number, y: number)
	local config = h.Build.PorchLight
	local plate, cap = config.PlateStuds, config.CapStuds
	local globeZ = wallZ - plate[3] - config.ArmStuds
	local model = group(h, name)
	local back = box(h, x - plate[1] / 2, wallZ - plate[3], x + plate[1] / 2, wallZ, y - plate[2] / 2, y + plate[2] / 2, {
		Name = "Plate",
		Color = h.Palette.MetalDark,
		Decor = true,
		CastShadow = false,
		Parent = model,
	})
	box(h, x - cap[2] / 2, globeZ, x + cap[2] / 2, wallZ - plate[3], y + plate[2] / 2 - cap[2], y + plate[2] / 2, {
		Name = "Arm",
		Color = h.Palette.MetalDark,
		Decor = true,
		CastShadow = false,
		Parent = model,
	})
	local bulb = ball(h, x, y, globeZ, config.GlobeStuds, { Name = "Bulb", Color = h.Palette.LampOff, Decor = true, CastShadow = false, Parent = model })
	column(h, x, globeZ, y + config.GlobeStuds / 2 - cap[2], cap[2], cap[1], {
		Name = "Cap",
		Color = h.Palette.MetalDark,
		Decor = true,
		CastShadow = false,
		Parent = model,
	})
	local light = Instance.new("PointLight")
	light.Name = "Light"
	light.Enabled = false
	light.Shadows = false
	light.Parent = bulb
	model.PrimaryPart = back
	model:AddTag("Lamp")
end

local function garage(h: Home)
	local spec, build = h.Spec.Garage, h.Build
	local rect = spec.Rect
	local x0, z0, x1, z1 = rect[1], rect[2], rect[3], rect[4]
	local thickness = build.Wall.ThicknessStuds
	local top = spec.WallHeight
	local opening = spec.Opening
	local floorTop = build.Floor.ThicknessStuds
	box(h, x0, h.Layout.GarageDoor[2], x1, z1, -build.Floor.FoundationSinkStuds, floorTop, { Name = "GarageFloor", Color = h.Shared.Foundation, CastShadow = false })
	wall(h, "x", x0, x1, z0, 1, floorTop, top, { { opening[1], opening[2], floorTop, opening[3] } }, false)
	wall(h, "x", x0, x1, z1, -1, floorTop, top, {}, false)
	wall(h, "z", z0 + thickness, z1 - thickness, x0, 1, floorTop, top, {}, false)
	local over = spec.Overhang
	box(h, x0 - over, z0 - over, x1, z1 + over, top, top + build.Roof.FlatThicknessStuds, { Name = "GarageRoof", Paint = "Roof" })
	local fascia = build.Roof.FasciaStuds
	box(h, x0 - over, z0 - over - fascia[1], x1, z0 - over, top - fascia[2] + build.Roof.FlatThicknessStuds, top + build.Roof.FlatThicknessStuds, {
		Name = "Fascia",
		Paint = "Trim",
		Decor = true,
		CastShadow = false,
	})
	box(h, opening[1], z0 + thickness * 0.3, opening[2], z0 + thickness * 0.7, opening[3] - build.Garage.LipStuds, opening[3], {
		Name = "GarageDoor",
		Color = h.Shared.GarageDoor,
		Decor = true,
		CastShadow = false,
	})
	local lip, seam = build.Garage.LipStuds, build.Garage.SeamStuds
	for index = 1, build.Garage.Seams do
		local y = opening[3] - index * lip / (build.Garage.Seams + 1)
		box(h, opening[1], z0 + thickness * 0.3 - seam[2], opening[2], z0 + thickness * 0.3, y - seam[1] / 2, y + seam[1] / 2, {
			Name = "DoorSeam",
			Paint = "Trim",
			Decor = true,
			CastShadow = false,
		})
	end
	wallLamp(h, "GarageLamp", (opening[1] + opening[2]) / 2, z0, opening[3] + (top - opening[3]) / 2)
	local shelf = build.Garage.ShelfStuds
	local middle = (x0 + x1) / 2
	for _, height in build.Garage.ShelfHeightsStuds do
		box(h, middle - shelf[1] / 2, z1 - thickness - shelf[3], middle + shelf[1] / 2, z1 - thickness, height, height + shelf[2], {
			Name = "Shelf",
			Color = h.Palette.Wood,
			Decor = true,
			CastShadow = false,
		})
	end
end

local function railing(h: Home, ax: number, az: number, bx: number, bz: number, baseY: number, heights: { number }, every: number, postSize: number, railSize: number, skipFirst: boolean?)
	local length = math.sqrt((bx - ax) ^ 2 + (bz - az) ^ 2)
	local count = math.max(1, math.ceil(length / every))
	local top = heights[#heights]
	for index = if skipFirst then 1 else 0, count do
		local share = index / count
		local x, z = ax + (bx - ax) * share, az + (bz - az) * share
		box(h, x - postSize / 2, z - postSize / 2, x + postSize / 2, z + postSize / 2, baseY, baseY + top + railSize, {
			Name = "RailPost",
			Paint = "Trim",
			CastShadow = false,
		})
	end
	for _, height in heights do
		beam(h, P(ax, baseY + height, az), P(bx, baseY + height, bz), railSize, railSize, {
			Name = "Rail",
			Paint = "Trim",
			Decor = true,
			CastShadow = false,
		})
	end
end

local function porch(h: Home)
	local porchSpec = h.Spec.Porch
	local floorY = h.FloorY
	local deck, step = porchSpec.Deck, porchSpec.Step
	local frontZ = h.Spec.Body[2]
	box(h, deck[1], deck[2], deck[3], deck[4], -h.Build.Floor.FoundationSinkStuds, floorY, { Name = "PorchDeck", Color = h.Shared.Porch })
	box(h, step[1], step[2], step[3], step[4], -h.Build.Floor.FoundationSinkStuds, floorY / 2, { Name = "PorchStep", Color = h.Shared.Porch })
	local size = porchSpec.PostStuds
	for _, x in porchSpec.PostX do
		box(h, x - size / 2, porchSpec.PostZ - size / 2, x + size / 2, porchSpec.PostZ + size / 2, floorY, porchSpec.RoofLow + 0.4, {
			Name = "PorchPost",
			Paint = "Trim",
		})
	end
	local reach = porchSpec.RoofReach
	local middle = (deck[1] + deck[3]) / 2
	beam(h, P(middle, porchSpec.RoofLow, deck[2] - reach), P(middle, porchSpec.RoofHigh, frontZ), deck[3] - deck[1] + reach * 2, h.Build.Roof.ThicknessStuds, {
		Name = "PorchRoof",
		Paint = "Roof",
	})
	for _, run in porchSpec.Rails do
		for _, height in porchSpec.RailHeights do
			box(h, run[1], porchSpec.PostZ - porchSpec.RailStuds / 2, run[2], porchSpec.PostZ + porchSpec.RailStuds / 2, floorY + height, floorY + height + porchSpec.RailStuds, {
				Name = "Rail",
				Paint = "Trim",
				Decor = true,
				CastShadow = false,
			})
		end
	end
end

local function deck(h: Home)
	local spec = h.Spec.Deck
	local floorY = h.FloorY
	local board = spec.BoardStuds
	local front, side, stairs = spec.Front, spec.Side, spec.Stairs
	local wood = h.Shared.Porch
	box(h, front[1], front[2], front[3], front[4], floorY - board, floorY, { Name = "Deck", Color = wood })
	box(h, side[1], side[2], side[3], side[4], floorY - board, floorY, { Name = "Deck", Color = wood })
	local skirt = spec.SkirtStuds
	local low, high = -h.Build.Floor.FoundationSinkStuds, floorY - board
	local function panel(xa: number, za: number, xb: number, zb: number)
		box(h, xa, za, xb, zb, low, high, { Name = "Skirt", Paint = "Trim", CastShadow = false })
	end
	panel(front[1], front[2], stairs[1], front[2] + skirt)
	panel(stairs[3], front[2], front[3], front[2] + skirt)
	panel(front[3] - skirt, front[2], front[3], side[4])
	panel(side[1], side[4] - skirt, side[3], side[4])
	panel(front[1], front[2], front[1] + skirt, front[4])

	local steps = stairs[5]
	local rise = floorY / (steps + 1)
	local run = (stairs[4] - stairs[2]) / steps
	for index = 1, steps do
		box(h, stairs[1], stairs[2] + (index - 1) * run, stairs[3], stairs[4], low, index * rise, { Name = "Stair", Color = wood })
	end

	local inset = spec.PostStuds / 2
	local function rail(ax: number, az: number, bx: number, bz: number, skipFirst: boolean?)
		railing(h, ax, az, bx, bz, floorY, spec.RailHeights, spec.PostEveryStuds, spec.PostStuds, spec.RailStuds, skipFirst)
	end
	local frontZ, rightX = front[2] + inset, front[3] - inset
	rail(front[1] + inset, frontZ, stairs[1], frontZ)
	rail(stairs[3], frontZ, rightX, frontZ)
	rail(rightX, frontZ, rightX, side[4] - inset, true)
	rail(rightX, side[4] - inset, side[1], side[4] - inset, true)
	rail(front[1] + inset, frontZ, front[1] + inset, front[4], true)

	local awning = h.Spec.Awning
	local wallZ = h.Spec.Body[2]
	local each = (awning.To - awning.From) / awning.Stripes
	for index = 1, awning.Stripes do
		local x = awning.From + (index - 0.5) * each
		beam(h, P(x, floorY + awning.High, wallZ), P(x, floorY + awning.Low, wallZ - awning.Reach), each, awning.ThicknessStuds, {
			Name = "Awning",
			Color = if index % 2 == 1 then h.Palette.Awning[1] else h.Palette.BuildingWhite,
			Decor = true,
			CastShadow = index % 2 == 1,
		})
	end
	for _, x in { awning.From + awning.PoleStuds, awning.To - awning.PoleStuds } do
		column(h, x, wallZ - awning.Reach + awning.PoleStuds, floorY, awning.Low, awning.PoleStuds, {
			Name = "AwningPole",
			Paint = "Trim",
			CastShadow = false,
		})
	end
	-- Tagged NeonSign: the bulbs glow at night, the tier's mark from the street after dark. The middle one is a Lamp, for a warm spill on the deck.
	local bulbs = awning.Bulbs
	local edgeZ = wallZ - awning.Reach
	local middle = (awning.From + awning.To) / 2
	for x = awning.From + bulbs.EveryStuds / 2, awning.To, bulbs.EveryStuds do
		local holder = if math.abs(x - middle) < bulbs.EveryStuds / 2 then group(h, "AwningLamp") else nil
		local bulb = ball(h, x, floorY + awning.Low - bulbs.DropStuds, edgeZ, bulbs.Studs, {
			Name = if holder then "Bulb" else "AwningBulb",
			Color = h.Palette.WindowLit,
			Decor = true,
			CastShadow = false,
			Tag = if holder then nil else "NeonSign",
			Parent = holder,
		})
		if holder then
			lampOn(holder, bulb)
		end
	end
end

local function stand(h: Home, slot: number, x: number, z: number, extra: boolean)
	local config = h.Build.Stand
	local model = group(h, "Stand", slot, extra)
	local base = column(h, x, z, 0, config.BaseStuds[2], config.BaseStuds[1], { Name = "Base", Paint = "Trim", Parent = model, CastShadow = false })
	local plinthHeight = config.PlinthStuds[2]
	column(h, x, z, 0, plinthHeight, config.PlinthStuds[1], { Name = "Plinth", Color = h.Shared.Plinth, Parent = model })
	-- The coral band is a Lamp's bulb: the nearest stands get a real spot over the pet at night.
	local glow = Instance.new("Model")
	glow.Name = "StandLamp"
	glow.Parent = model
	local band = column(h, x, z, plinthHeight - config.RingDropStuds - config.RingStuds[2], config.RingStuds[2], config.RingStuds[1], {
		Name = "Bulb",
		Color = h.Shared.StandRing,
		Transparency = config.RingTransparency,
		Decor = true,
		CastShadow = false,
		Parent = glow,
	})
	band:SetAttribute("NightColor", h.Kit.color(h.Shared.StandGlow))
	local light = lampOn(glow, band, config.Light)
	light:SetAttribute("Color", h.Kit.color(h.Shared.StandSpot))
	light:SetAttribute("Pool", false)
	local cushion = config.CushionStuds
	column(h, x, z, plinthHeight, cushion[2], cushion[1], { Name = "Cushion", Color = h.Shared.PetPad, Decor = true, CastShadow = false, Parent = model })
	local plate = config.PlateStuds
	h.Kit.part({
		Name = "Plate",
		Size = Vector3.new(plate[1], plate[2], plate[3]),
		CFrame = CFrame.new(P(x, config.PlateCenterStuds, z - config.PlinthStuds[1] / 2 - plate[3] / 2 + config.PlateSinkStuds)) * HALF_TURN,
		Color = h.Shared.StandRing,
		Decor = true,
		CastShadow = false,
		Parent = model,
	})
	point(base, "PetPoint", P(x, plinthHeight + cushion[2], z))
	model.PrimaryPart = base
end

local function incubator(h: Home, slot: number, x: number, z: number, extra: boolean)
	local config = h.Build.Incubator
	local y = h.FloorY
	local model = group(h, "Incubator", slot, extra)
	local baseHeight = config.BaseStuds[2]
	local base = column(h, x, z, y, baseHeight, config.BaseStuds[1], { Name = "Base", Paint = "Trim", Parent = model })
	column(h, x, z, y + baseHeight, config.CollarStuds[2], config.CollarStuds[1], {
		Name = "Collar",
		Color = h.Shared.Plinth,
		Decor = true,
		CastShadow = false,
		Parent = model,
	})
	local top = y + baseHeight + config.CollarStuds[2]
	local glow = Instance.new("Model")
	glow.Name = "IncubatorLamp"
	glow.Parent = model
	local heater = column(h, x, z, top, config.LampStuds[2], config.LampStuds[1], {
		Name = "Bulb",
		Material = Enum.Material.Neon,
		Color = h.Shared.IncubatorLamp,
		Decor = true,
		CastShadow = false,
		Parent = glow,
	})
	lampOn(glow, heater, config.Light)
	ball(h, x, top, z, config.DomeStuds, {
		Name = "Dome",
		Color = h.Shared.IncubatorGlass,
		Transparency = config.DomeTransparency,
		Decor = true,
		CastShadow = false,
		Parent = model,
	})
	column(h, x, z, y + baseHeight - config.RingDropStuds - config.RingStuds[2], config.RingStuds[2], config.RingStuds[1], {
		Name = "Ring",
		Color = h.Shared.StandRing,
		Decor = true,
		CastShadow = false,
		Parent = model,
	})
	point(base, "EggPoint", P(x, top + config.EggLiftStuds, z))
	model.PrimaryPart = base
end

local function pad(h: Home, slot: number, x: number, z: number)
	local config = h.Build.Pad
	local y = h.FloorY + h.Build.Floor.ThicknessStuds
	local model = group(h, "Pad", slot, false)
	local base = column(h, x, z, y, config.BaseStuds[2], config.BaseStuds[1], { Name = "Base", Paint = "Trim", Parent = model, CastShadow = false })
	column(h, x, z, y, config.CushionStuds[2], config.CushionStuds[1], { Name = "Cushion", Color = h.Shared.PetPad, Parent = model, CastShadow = false })
	point(base, "PetPoint", P(x, y + config.CushionStuds[2], z))
	model.PrimaryPart = base
end

local function mailbox(h: Home)
	local config = h.Build.Mailbox
	local at = h.Layout.Mailbox
	local x, z = at[1], at[2]
	local model = group(h, "Mailbox")
	local post, size, flag = config.PostStuds, config.BoxStuds, config.FlagStuds
	local base = box(h, x - post[1] / 2, z - post[1] / 2, x + post[1] / 2, z + post[1] / 2, 0, post[2], { Name = "Post", Color = h.Palette.Wood, Parent = model })
	-- A round top, so it reads as a mailbox and not a sign box.
	local body = size[2] - size[1] / 2
	box(h, x - size[1] / 2, z - size[3] / 2, x + size[1] / 2, z + size[3] / 2, post[2], post[2] + body, { Name = "Box", Color = h.Shared.Mailbox, Parent = model })
	rod(h, P(x, post[2] + body, z - size[3] / 2), P(x, post[2] + body, z + size[3] / 2), size[1], { Name = "Top", Color = h.Shared.Mailbox, Parent = model })
	box(h, x - size[1] / 2 + config.DoorStuds, z - size[3] / 2 - config.DoorStuds, x + size[1] / 2 - config.DoorStuds, z - size[3] / 2, post[2] + config.DoorStuds, post[2] + body, {
		Name = "Door",
		Paint = "Trim",
		Decor = true,
		CastShadow = false,
		Parent = model,
	})
	box(h, x + size[1] / 2, z - flag[3] / 2, x + size[1] / 2 + flag[1], z + flag[3] / 2, post[2] + size[2] - flag[2] / 2, post[2] + size[2] + flag[2] / 2, {
		Name = "Flag",
		Color = h.Shared.Door,
		Decor = true,
		CastShadow = false,
		Parent = model,
	})
	model.PrimaryPart = base
end

local function porchLights(h: Home)
	local config = h.Build.PorchLight
	local door = h.Spec.Door
	local y = h.FloorY + config.HeightStuds
	local reach = h.Build.Door.FrameStuds + config.DoorGapStuds
	for _, x in { door[1] - reach, door[2] + reach } do
		wallLamp(h, "PorchLamp", x, h.Spec.Body[2], y)
	end
end

local function sign(h: Home)
	local config = h.Build.Sign
	local at = h.Layout.HomeSign
	local x, z = at[1], at[2]
	local model = group(h, "HomeSign")
	local post, size = config.PostStuds, config.BoardStuds
	for _, side in { -1, 1 } do
		local px = x + side * config.PostGapStuds / 2
		box(h, px - post[1] / 2, z - post[1] / 2, px + post[1] / 2, z + post[1] / 2, 0, post[2], { Name = "Post", Color = h.Palette.Wood, Parent = model })
	end
	local board = h.Kit.part({
		Name = "Board",
		Size = Vector3.new(size[1], size[2], size[3]),
		CFrame = CFrame.new(P(x, config.BoardBottomStuds + size[2] / 2, z)) * HALF_TURN,
		Color = h.Palette.SignBoard,
		Tag = "NeonSign",
		Parent = model,
	})
	box(h, x - size[1] / 2 - 0.2, z - size[3] / 2 - 0.1, x + size[1] / 2 + 0.2, z + size[3] / 2 + 0.1, config.BoardBottomStuds + size[2], config.BoardBottomStuds + size[2] + 0.4, {
		Name = "Cap",
		Paint = "Trim",
		Decor = true,
		CastShadow = false,
		Parent = model,
	})
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Face"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = config.PixelsPerStud
	gui.LightInfluence = 1
	gui.Parent = board
	local label = Instance.new("TextLabel")
	label.Name = "Title"
	label.BackgroundTransparency = 1
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.Size = UDim2.fromScale(0.9, config.TextShare)
	label.Text = h.Row.Name
	label.TextScaled = true
	label.TextColor3 = h.Kit.color(h.Palette.SignText)
	label.FontFace = Font.fromName(h.Theme.Font.Family, (Enum.FontWeight :: any)[h.Theme.Font.Display])
	label.Parent = gui
	model.PrimaryPart = board
end

local function interior(h: Home)
	local spec, build = h.Spec, h.Build
	local body = spec.Body
	local thickness = build.Wall.ThicknessStuds
	local floor = h.FloorY + build.Floor.ThicknessStuds
	local furniture = build.Furniture
	local pads = spec.Pads
	local margin = build.Pad.RugMarginStuds
	local rx0, rz0, rx1, rz1 = pads.Columns[1] - margin, pads.Rows[1] - margin, pads.Columns[#pads.Columns] + margin, pads.Rows[#pads.Rows] + margin
	local rugBorder, rugThickness = build.Pad.RugBorderStuds, build.Pad.RugThicknessStuds
	box(h, rx0, rz0, rx1, rz1, floor, floor + rugThickness, { Name = "Rug", Paint = "Trim", Decor = true, CastShadow = false })
	box(h, rx0 + rugBorder, rz0 + rugBorder, rx1 - rugBorder, rz1 - rugBorder, floor, floor + rugThickness * 1.5, {
		Name = "Rug",
		Color = h.Shared.Rug,
		Decor = true,
		CastShadow = false,
	})
	local stripe = build.Pad.RugStripeStuds
	local inset = stripe[1] + stripe[2]
	box(h, rx0 + stripe[1], rz0 + stripe[1], rx1 - stripe[1], rz1 - stripe[1], floor, floor + rugThickness * 1.7, { Name = "RugStripe", Color = h.Shared.PetPad, Decor = true, CastShadow = false })
	box(h, rx0 + inset, rz0 + inset, rx1 - inset, rz1 - inset, floor, floor + rugThickness * 1.9, { Name = "Rug", Color = h.Shared.Rug, Decor = true, CastShadow = false })
	-- The wainscot takes the owner's wall paint, so the room matches the house outside; it stops under the lowest sill.
	local wains = build.Wainscot
	local ix0, iz0, ix1, iz1 = body[1] + thickness, body[2] + thickness, body[3] - thickness, body[4] - thickness
	local function band(axis: string, at: number, inward: number, from: number, to: number)
		local top = floor + wains.HeightStuds
		across(h, axis, from, to, at, at + inward * wains.ProudStuds, floor, top, { Name = "Wainscot", Paint = "Wall", Decor = true, CastShadow = false })
		across(h, axis, from, to, at, at + inward * wains.RailStuds[2], top, top + wains.RailStuds[1], { Name = "Rail", Paint = "Trim", Decor = true, CastShadow = false })
	end
	local door, doorFrame = spec.Door, build.Door.FrameStuds
	band("x", iz0, 1, ix0, door[1] - doorFrame)
	band("x", iz0, 1, door[2] + doorFrame, ix1)
	band("x", iz1, -1, ix0, ix1)
	band("z", ix0, 1, iz0, iz1)
	band("z", ix1, -1, iz0, iz1)

	local crown = build.Crown
	local ceilingY = h.FloorY + spec.WallHeight - build.Ceiling.ThicknessStuds
	local function crownRun(axis: string, at: number, inward: number, from: number, to: number)
		across(h, axis, from, to, at, at + inward * crown.ProudStuds, ceilingY - crown.HeightStuds, ceilingY, { Name = "Crown", Paint = "Trim", Decor = true, CastShadow = false })
	end
	crownRun("x", iz0, 1, ix0, ix1)
	crownRun("x", iz1, -1, ix0, ix1)
	crownRun("z", ix0, 1, iz0, iz1)
	crownRun("z", ix1, -1, iz0, iz1)

	local curtain = build.Curtain
	local railTop = floor + wains.HeightStuds + wains.RailStuds[1]
	local function curtains(axis: string, at: number, inward: number, openings: { { number } })
		local face = at + inward * thickness
		local front, back = face + inward * curtain.DepthStuds, face + inward * (curtain.DepthStuds + curtain.RodStuds)
		for _, opening in lifted(openings, h.FloorY) do
			local low, high = math.max(opening[3] - curtain.DropStuds, railTop), opening[4] + curtain.RiseStuds
			local width, overlap = curtain.WidthStuds, curtain.OverlapStuds
			across(h, axis, opening[1] - width + overlap, opening[1] + overlap, face, front, low, high, { Name = "Curtain", Color = h.Shared.Curtain, Decor = true, CastShadow = false })
			across(h, axis, opening[2] - overlap, opening[2] + width - overlap, face, front, low, high, { Name = "Curtain", Color = h.Shared.Curtain, Decor = true, CastShadow = false })
			local reach = width - overlap + curtain.RodReachStuds
			across(h, axis, opening[1] - reach, opening[2] + reach, front, back, high - curtain.RodStuds, high, { Name = "CurtainRod", Color = h.Palette.Wood, Decor = true, CastShadow = false })
		end
	end
	curtains("x", body[2], 1, spec.Windows.Front)
	curtains("x", body[4], -1, spec.Windows.Back)
	curtains("z", body[1], 1, spec.Windows.Left)
	curtains("z", body[3], -1, spec.Windows.Right)

	local slot = 0
	for _, z in pads.Rows do
		for _, x in pads.Columns do
			slot += 1
			pad(h, slot, x, z)
		end
	end

	local living = spec.Living
	local sofa = furniture.Sofa
	local sx, sz = living.Sofa[1], living.Sofa[2]
	local halfLength, halfDepth = sofa.LengthStuds / 2, sofa.DepthStuds / 2
	box(h, sx - halfDepth, sz - halfLength, sx + halfDepth, sz + halfLength, floor, floor + sofa.SeatStuds, { Name = "SofaSeat", Paint = "Trim" })
	box(h, sx - halfDepth, sz - halfLength, sx - halfDepth + sofa.ArmStuds, sz + halfLength, floor, floor + sofa.BackStuds, { Name = "SofaBack", Paint = "Trim" })
	for _, side in { -1, 1 } do
		local edge = sz + side * halfLength
		box(h, sx - halfDepth, edge - side * sofa.ArmStuds, sx + halfDepth, edge, floor, floor + sofa.SeatStuds + sofa.ArmStuds, { Name = "SofaArm", Paint = "Trim", CastShadow = false })
		ball(h, sx, floor + sofa.SeatStuds + sofa.ArmStuds * 0.6, sz + side * (halfLength - sofa.ArmStuds * 2.2), sofa.ArmStuds * 2, {
			Name = "Cushion",
			Color = h.Shared.PetPad,
			Decor = true,
			CastShadow = false,
		})
	end
	local rug = furniture.Rug
	box(h, sx + halfDepth - rug.MarginStuds, sz - halfLength - rug.MarginStuds, sx + halfDepth + rug.ReachStuds, sz + halfLength + rug.MarginStuds, floor, floor + build.Pad.RugThicknessStuds, {
		Name = "Rug",
		Color = h.Shared.PetPad,
		Decor = true,
		CastShadow = false,
	})
	local art = furniture.Art
	local wallFace = body[1] + thickness
	local count = #art.SizesStuds
	for index, size in art.SizesStuds do
		local z = sz + (index - (count + 1) / 2) * art.GapStuds
		local width, height = size[1], size[2]
		local low = floor + art.CenterStuds - height / 2
		box(h, wallFace, z - width / 2, wallFace + art.ThicknessStuds, z + width / 2, low, low + height, {
			Name = "ArtFrame",
			Color = h.Palette.Wood,
			Decor = true,
			CastShadow = false,
		})
		local canvas = wallFace + art.ThicknessStuds * 1.5
		local c0, c1 = z - width / 2 + art.FrameStuds, z + width / 2 - art.FrameStuds
		local bottom, top = low + art.FrameStuds, low + height - art.FrameStuds
		box(h, wallFace + art.ThicknessStuds, c0, canvas, c1, bottom, top, {
			Name = "Art",
			Color = h.Palette.Awning[index % #h.Palette.Awning + 1],
			Decor = true,
			CastShadow = false,
		})
		local motif = art.Motifs[index]
		local face = canvas + art.MotifThicknessStuds
		if motif.Sea then
			box(h, canvas, c0, face, c1, bottom, bottom + (top - bottom) * art.SeaShare, { Name = "ArtSea", Color = h.Shared.ArtSea, Decor = true, CastShadow = false })
		end
		if motif.Sun then
			local sunY = top - art.SunStuds * 0.75
			local sunZ = c1 - art.SunStuds * 0.75
			rod(h, P(canvas, sunY, sunZ), P(face, sunY, sunZ), art.SunStuds, { Name = "ArtSun", Color = h.Shared.ArtSun, Decor = true, CastShadow = false })
		end
	end
	local tableTop = furniture.Table.TopStuds
	local tx, tz = living.Table[1], living.Table[2]
	box(h, tx - tableTop[3] / 2, tz - tableTop[1] / 2, tx + tableTop[3] / 2, tz + tableTop[1] / 2, floor + furniture.Table.HeightStuds - tableTop[2], floor + furniture.Table.HeightStuds, {
		Name = "TableTop",
		Color = h.Palette.Wood,
		CastShadow = false,
	})
	box(h, tx - tableTop[3] / 4, tz - tableTop[1] / 4, tx + tableTop[3] / 4, tz + tableTop[1] / 4, floor, floor + furniture.Table.HeightStuds - tableTop[2], {
		Name = "TableBase",
		Color = h.Palette.Wood,
		Decor = true,
		CastShadow = false,
	})
	local chair = furniture.Armchair
	local ax, az = living.Armchair[1], living.Armchair[2]
	local halfWidth, halfChair = chair.WidthStuds / 2, chair.DepthStuds / 2
	box(h, ax - halfWidth, az - halfChair, ax + halfWidth, az + halfChair, floor, floor + chair.SeatStuds, { Name = "ChairSeat", Color = h.Shared.Armchair })
	box(h, ax - halfWidth, az - halfChair, ax + halfWidth, az - halfChair + chair.ArmStuds, floor, floor + chair.BackStuds, { Name = "ChairBack", Color = h.Shared.Armchair })
	for _, side in { -1, 1 } do
		local edge = ax + side * halfWidth
		box(h, edge - side * chair.ArmStuds, az - halfChair, edge, az + halfChair, floor, floor + chair.SeatStuds + chair.ArmStuds, {
			Name = "ChairArm",
			Color = h.Shared.Armchair,
			CastShadow = false,
		})
	end
	local lamp = furniture.FloorLamp
	column(h, living.FloorLamp[1], living.FloorLamp[2], floor, lamp.PoleStuds[2], lamp.PoleStuds[1], { Name = "LampPole", Color = h.Palette.MetalDark, Decor = true, CastShadow = false })
	column(h, living.FloorLamp[1], living.FloorLamp[2], floor + lamp.PoleStuds[2] - lamp.ShadeStuds[2] / 2, lamp.ShadeStuds[2], lamp.ShadeStuds[1], {
		Name = "LampShade",
		Material = Enum.Material.Neon,
		Color = h.Shared.IncubatorLamp,
		Decor = true,
		CastShadow = false,
	})
	local plant = furniture.Plant
	column(h, living.Plant[1], living.Plant[2], floor, plant.PotStuds[2], plant.PotStuds[1], { Name = "Pot", Color = h.Shared.Plinth, CastShadow = false })
	ball(h, living.Plant[1], floor + plant.PotStuds[2] + plant.LeafStuds * 0.35, living.Plant[2], plant.LeafStuds, { Name = "Leaves", Color = h.Palette.Foliage[2], Decor = true, CastShadow = false })
	ball(h, living.Plant[1] + plant.LeafStuds * 0.2, floor + plant.PotStuds[2] + plant.LeafStuds, living.Plant[2] - plant.LeafStuds * 0.15, plant.LeafStuds * 0.7, {
		Name = "Leaves",
		Color = h.Palette.Foliage[1],
		Decor = true,
		CastShadow = false,
	})
	local big, palm = furniture.BigPlant, furniture.Palm
	for _, at in living.BigPlants do
		column(h, at[1], at[2], floor, big.PotStuds[2], big.PotStuds[1], { Name = "Pot", Paint = "Trim", CastShadow = false })
		local y = floor + big.PotStuds[2]
		for index, size in big.LeafStuds do
			y += size * (if index == 1 then 0.35 else 0.6)
			ball(h, at[1], y, at[2], size, { Name = "Leaves", Color = h.Palette.Foliage[(index - 1) % 2 + 1], Decor = true, CastShadow = false })
		end
	end
	local palmAt = living.Palm
	if palmAt then
		column(h, palmAt[1], palmAt[2], floor, palm.PotStuds[2], palm.PotStuds[1], { Name = "Pot", Paint = "Trim", CastShadow = false })
		local crown = floor + palm.PotStuds[2] + palm.TrunkStuds[2]
		column(h, palmAt[1], palmAt[2], floor + palm.PotStuds[2], palm.TrunkStuds[2], palm.TrunkStuds[1], { Name = "Trunk", Color = h.Palette.Wood, Decor = true, CastShadow = false })
		ball(h, palmAt[1], crown, palmAt[2], palm.CrownStuds, { Name = "Leaves", Color = h.Palette.Foliage[1], Decor = true, CastShadow = false })
		-- A wedge on its side tapers from the crown to the tip: flat planks read as an umbrella frame.
		local frond = palm.FrondStuds
		for index = 1, palm.Fronds do
			wedge(h, Vector3.new(frond[2], frond[1], frond[3]), CFrame.new(P(palmAt[1], crown, palmAt[2]))
				* CFrame.Angles(0, math.rad(index * 360 / palm.Fronds), 0)
				* CFrame.Angles(-math.rad(palm.DroopDeg), 0, 0)
				* CFrame.new(0, 0, -frond[3] / 2)
				* CFrame.Angles(0, 0, math.pi / 2), {
				Name = "Frond",
				Color = h.Palette.Foliage[index % 2 + 1],
				Decor = true,
				CastShadow = false,
			})
		end
	end
	local porthole = living.Porthole
	if porthole then
		local look = furniture.Porthole
		local y = floor + porthole[2]
		rod(h, P(wallFace, y, porthole[1]), P(wallFace + look.RingStuds[2], y, porthole[1]), look.RingStuds[1], { Name = "PortholeRing", Color = h.Shared.Brass, Decor = true, CastShadow = false })
		rod(h, P(wallFace, y, porthole[1]), P(wallFace + look.RingStuds[2] * 1.3, y, porthole[1]), look.GlassStuds, { Name = "PortholeGlass", Color = h.Shared.Porthole, Decor = true, CastShadow = false })
	end
	if living.Surfboard then
		local surf = furniture.Surfboard
		local size = surf.SizeStuds
		local lean = math.asin(surf.LeanStuds / size[3])
		local board = CFrame.new(P(wallFace + surf.LeanStuds / 2 + size[2], floor + size[3] * math.cos(lean) / 2, living.Surfboard)) * CFrame.Angles(0, 0, lean)
		h.Kit.part({
			Name = "Surfboard",
			Size = Vector3.new(size[2], size[3], size[1]),
			CFrame = board,
			Color = h.Shared.Surfboard,
			CastShadow = false,
			Parent = h.Model,
		})
		h.Kit.part({
			Name = "SurfStripe",
			Size = Vector3.new(size[2] * 1.2, size[3] * 0.9, surf.StripeStuds),
			CFrame = board,
			Color = h.Shared.SurfStripe,
			Decor = true,
			CastShadow = false,
			Parent = h.Model,
		})
	end
	local shelf = furniture.Shelf
	local shx, shz = living.Shelf[1], living.Shelf[2]
	box(h, shx - shelf.DepthStuds / 2, shz - shelf.WidthStuds / 2, shx + shelf.DepthStuds / 2, shz + shelf.WidthStuds / 2, floor, floor + shelf.HeightStuds, {
		Name = "Bookshelf",
		Color = h.Palette.Wood,
		CastShadow = false,
	})
	for index = 1, shelf.Boards do
		local y = floor + index * shelf.HeightStuds / (shelf.Boards + 1)
		box(h, shx + shelf.DepthStuds / 2, shz - shelf.WidthStuds / 2 + 0.4, shx + shelf.DepthStuds / 2 + 0.3, shz + shelf.WidthStuds / 2 - 0.4, y - 0.7, y + 0.7, {
			Name = "Books",
			Color = h.Palette.Awning[(index - 1) % #h.Palette.Awning + 1],
			Decor = true,
			CastShadow = false,
		})
	end

	local trophy = furniture.Trophy
	local backFace = body[4] - thickness
	local cx = spec.TrophyX
	local low = floor + trophy.BottomStuds
	box(h, cx - trophy.WidthStuds / 2, backFace - 0.3, cx + trophy.WidthStuds / 2, backFace, low, low + trophy.HeightStuds, {
		Name = "TrophyFrame",
		Color = h.Palette.Wood,
		Decor = true,
		CastShadow = false,
	})
	box(h, cx - trophy.WidthStuds / 2 + trophy.FrameStuds, backFace - 0.4, cx + trophy.WidthStuds / 2 - trophy.FrameStuds, backFace - 0.3, low + trophy.FrameStuds, low + trophy.HeightStuds - trophy.FrameStuds, {
		-- In the floor wood the empty wall read as one brown slab, and in the wall paint it vanished into the cream wall: the trim color.
		Name = "TrophyBoard",
		Paint = spec.TrophyPaint or "Trim",
		Decor = true,
		CastShadow = false,
	})
	for index = 1, trophy.Shelves do
		local y = low + index * trophy.HeightStuds / (trophy.Shelves + 1)
		box(h, cx - trophy.WidthStuds / 2 + trophy.FrameStuds, backFace - 0.4 - trophy.ShelfDepthStuds, cx + trophy.WidthStuds / 2 - trophy.FrameStuds, backFace - 0.4, y - 0.15, y + 0.15, {
			Name = "TrophyShelf",
			Color = h.Palette.Wood,
			Decor = true,
			CastShadow = false,
		})
	end
	local border = trophy.BorderStuds
	box(h, cx - trophy.WidthStuds / 2 - border, backFace - 0.15, cx + trophy.WidthStuds / 2 + border, backFace, low - border, low + trophy.HeightStuds + border, {
		Name = "TrophyBorder",
		Paint = "Trim",
		Decor = true,
		CastShadow = false,
	})
	local stripTop = low + trophy.HeightStuds - trophy.FrameStuds
	box(h, cx - trophy.WidthStuds / 2 + trophy.FrameStuds, backFace - 0.4 - trophy.StripStuds, cx + trophy.WidthStuds / 2 - trophy.FrameStuds, backFace - 0.4, stripTop - trophy.StripStuds, stripTop, {
		Name = "TrophyStrip",
		Material = Enum.Material.Neon,
		Color = h.Shared.RoomLight,
		Decor = true,
		CastShadow = false,
	})
	local plaque = trophy.PlaqueStuds
	local plaqueLow = low + trophy.HeightStuds + border
	box(h, cx - plaque[1] / 2, backFace - plaque[3], cx + plaque[1] / 2, backFace, plaqueLow, plaqueLow + plaque[2], {
		Name = "TrophyPlaque",
		Paint = "Trim",
		Decor = true,
		CastShadow = false,
	})
	ball(h, cx, plaqueLow + plaque[2] / 2, backFace - plaque[3], trophy.EmblemStuds, {
		Name = "TrophyEmblem",
		Color = h.Shared.IncubatorLamp,
		Decor = true,
		CastShadow = false,
	})

	local rafter = build.Beam
	for _, x in spec.Beams do
		box(h, x - rafter.WidthStuds / 2, iz0, x + rafter.WidthStuds / 2, iz1, ceilingY - rafter.DepthStuds, ceilingY, { Name = "CeilingBeam", Color = h.Shared.Floor, Decor = true, CastShadow = false })
	end

	local bench = build.Bench
	local benchBack = iz1 - wains.ProudStuds
	local benchFront = benchBack - bench.DepthStuds
	local seat = floor + bench.HeightStuds
	box(h, spec.Bench[1], benchFront, spec.Bench[2], benchBack, floor, seat, { Name = "Bench", Paint = "Trim", CastShadow = false })
	local benchMiddle = (spec.Bench[1] + spec.Bench[2]) / 2
	local inset = bench.CushionInsetStuds
	for _, span in { { spec.Bench[1] + inset, benchMiddle - inset / 2 }, { benchMiddle + inset / 2, spec.Bench[2] - inset } } do
		box(h, span[1], benchFront + inset, span[2], benchBack - inset, seat, seat + bench.CushionStuds, { Name = "BenchCushion", Color = h.Shared.PetPad, Decor = true, CastShadow = false })
	end

	local light = build.Light
	local ceiling = h.FloorY + spec.WallHeight - build.Ceiling.ThicknessStuds
	for _, at in spec.Lights do
		column(h, at[1], at[2], ceiling - light.DropStuds, light.DropStuds, light.CordStuds, {
			Name = "LightCord",
			Color = h.Palette.MetalDark,
			Decor = true,
			CastShadow = false,
		})
		local fixture = column(h, at[1], at[2], ceiling - light.DropStuds - light.FixtureStuds[2], light.FixtureStuds[2], light.FixtureStuds[1], {
			Name = "CeilingLight",
			Material = Enum.Material.Neon,
			Color = h.Shared.RoomLight,
			Decor = true,
			CastShadow = false,
		})
		local glow = Instance.new("PointLight")
		glow.Name = "Light"
		glow.Range = light.Range
		glow.Brightness = light.Brightness
		glow.Color = h.Kit.color(h.Shared.RoomLight)
		glow.Shadows = false
		glow.Parent = fixture
	end
end

local function garden(h: Home)
	local spec = h.Spec
	for index, at in spec.Bushes do
		h.Props.bush(h.PropModules, h.Model, P(at[1], 0, at[2]), h.Row.Tier * 100 + index)
	end
	for index, at in spec.Trees do
		h.Props.tree(h.PropModules, h.Model, P(at[1], 0, at[2]), h.Row.Tier * 200 + index)
	end
	local patio = spec.Patio
	box(h, patio[1], patio[2], patio[3], patio[4], -h.Build.Floor.FoundationSinkStuds, h.Build.Floor.ThicknessStuds, {
		Name = "Patio",
		Color = h.Palette.Stone,
		CastShadow = false,
	})
	-- The strip between the driveway and the gate path, outside the showcase yard, so a bed never blocks a stand.
	local bed = h.Build.Bed
	for _, rect in spec.Beds do
		local edge = bed.EdgeStuds
		box(h, rect[1], rect[2], rect[3], rect[4], 0, bed.EdgeHeightStuds, { Name = "BedEdge", Color = h.Palette.Stone, CastShadow = false })
		local soilTop = bed.EdgeHeightStuds + bed.SoilRiseStuds
		box(h, rect[1] + edge, rect[2] + edge, rect[3] - edge, rect[4] - edge, bed.EdgeHeightStuds - bed.SoilRiseStuds, soilTop, {
			Name = "BedSoil",
			Color = h.Palette.Wood,
			Decor = true,
			CastShadow = false,
		})
		local ix = 0
		for x = rect[1] + edge + bed.EveryStuds / 2, rect[3] - edge, bed.EveryStuds do
			ix += 1
			local iz = 0
			for z = rect[2] + edge + bed.EveryStuds / 2, rect[4] - edge, bed.EveryStuds do
				iz += 1
				local size = bed.MoundStuds[(ix + iz * 2) % #bed.MoundStuds + 1]
				ball(h, x, soilTop + size * 0.3, z, size, {
					Name = "BedLeaf",
					Color = h.Palette.Foliage[(ix + iz) % 2 + 1],
					Decor = true,
					CastShadow = false,
				})
				if (ix + iz) % bed.LeafEvery ~= 0 then
					ball(h, x + size * 0.15, soilTop + size * 0.75, z - size * 0.1, bed.BloomStuds, {
						Name = "BedBloom",
						Color = h.Palette.Blossom[(ix * 2 + iz) % bed.BloomColors + 1],
						Decor = true,
						CastShadow = false,
					})
				end
			end
		end
	end
end

local function colorsFor(m: any, tier: number): { [string]: string }
	return m.HomePaint.forTier(m.HomePalette, tier)
end

local function folder(m: any): Instance
	local assets = game.ServerStorage:FindFirstChild("Assets")
	if not assets then
		assets = Instance.new("Folder")
		assets.Name = "Assets"
		assets.Parent = game.ServerStorage
	end
	local homes = (assets :: Instance):FindFirstChild(m.HomeBuild.Folder)
	if not homes then
		homes = Instance.new("Folder")
		homes.Name = m.HomeBuild.Folder
		homes.Parent = assets
	end
	return homes :: Instance
end

local function tier(m: any, index: number)
	local spec: any = nil
	for _, row in m.HomeBuild.Tiers do
		if row.Tier == index then
			spec = row
		end
	end
	assert(spec, `BuildHomeLibrary: no build spec for tier {index}`)
	local row = m.Homes.Tiers[index]
	local homes = folder(m)
	local kit = m.Kit.new(`{BUILDER}:{index}`)
	local removed = kit:clear({ homes })
	local model: Model = kit:model(string.format(m.HomeBuild.ModelName, index), nil)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:SetAttribute("Tier", index)
	local h: Home = {
		Kit = m.Kit,
		Build = m.HomeBuild,
		Spec = spec,
		Row = row,
		Layout = m.World.PlotLayout,
		Palette = m.Palette,
		Shared = m.HomePalette.Shared,
		Theme = m.Theme,
		Colors = colorsFor(m, index),
		Model = model,
		FloorY = spec.FloorY,
		Props = m.Props,
		PropModules = { Kit = m.Kit, World = m.World, Palette = m.Palette },
	}
	local root = m.Kit.part({
		Name = "Root",
		Size = Vector3.one,
		CFrame = CFrame.identity,
		Transparency = 1,
		Decor = true,
		CastShadow = false,
		Parent = model,
	})
	model.PrimaryPart = root

	shell(h)
	garage(h)
	if spec.Porch then
		porch(h)
	end
	if spec.Deck then
		deck(h)
	end
	interior(h)
	garden(h)
	mailbox(h)
	sign(h)
	porchLights(h)

	local stands = row.ShowcaseSlots + m.Monetization.ProductLimits.showcase_slot
	assert(#spec.Stands == stands, `BuildHomeLibrary: tier {index} needs {stands} stand places`)
	for slot, place in spec.Stands do
		stand(h, slot, m.HomeBuild.Stand.ColumnX[place[2]], m.HomeBuild.Stand.RowZ[place[1]], slot > row.ShowcaseSlots)
	end
	local incubators = row.Incubators + m.Balance.PassExtraIncubators + m.Monetization.Subscription.ExtraIncubators
	assert(#spec.Incubators == incubators, `BuildHomeLibrary: tier {index} needs {incubators} incubator places`)
	for slot, place in spec.Incubators do
		incubator(h, slot, place[1], place[2], slot > row.Incubators)
	end
	assert(#spec.Pads.Columns * #spec.Pads.Rows == row.InteriorSlots, `BuildHomeLibrary: tier {index} needs {row.InteriorSlots} pads`)

	model.Parent = homes
	local report = kit:report({ homes })
	report.Step = "tier"
	report.Tier = index
	report.Removed = removed
	local limit = if index >= m.Budgets.HomePartsHighFromTier then m.Budgets.HomePartsMax.High else m.Budgets.HomePartsMax.Low
	report.Limit = limit
	report.Inside = report.Parts <= limit
	return report
end

local function steps(ctx: Ctx): { Args }
	local list: { Args } = {}
	for _, row in ctx.load(game.ReplicatedStorage.Source.Shared.Config.HomeBuild).Tiers do
		table.insert(list, { Step = "tier", Tier = row.Tier })
	end
	return list
end

local function run(ctx: Ctx, args: Args?)
	assert(args and args.Tier, "BuildHomeLibrary: give a tier")
	return tier(modules(ctx), args.Tier)
end

return { run = run, steps = steps }

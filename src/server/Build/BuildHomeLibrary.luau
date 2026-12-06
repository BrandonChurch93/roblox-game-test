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
	Random: Random,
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
		Palette = ctx.load(Shared.Config.WorldPalette),
		Balance = ctx.load(Shared.Config.Balance),
		Monetization = ctx.load(Shared.Config.Monetization),
		Budgets = ctx.load(Shared.Config.Budgets),
		Theme = ctx.load(Shared.Config.Theme),
		Kit = ctx.load(Build.Kit),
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
	attachment.WorldPosition = world
	attachment.Parent = part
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

local function window(h: Home, axis: string, at: number, inward: number, opening: { number })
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
	across(h, axis, r0 + frame, r1 - frame, center - config.PaneThicknessStuds / 2, center + config.PaneThicknessStuds / 2, sill, head - frame, {
		Name = "Pane",
		Material = Enum.Material.Glass,
		Color = h.Palette.WindowDay,
		Transparency = config.PaneTransparency,
		CastShadow = false,
		Tag = "LitWindow",
	})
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
	local leaf = x1 - x0 - frame * 2
	box(h, x0 + frame, inner, x0 + frame + config.LeafThicknessStuds, inner + inward * leaf, low, high - frame, {
		Name = "Door",
		Color = h.Shared.Door,
		Decor = true,
		CastShadow = false,
	})
	ball(h, x0 + frame + config.LeafThicknessStuds + config.KnobStuds / 2, low + config.KnobHeightStuds, inner + inward * (leaf - config.KnobStuds), config.KnobStuds, {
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
			box(h, xm - attic[1] / 2, z0 - h.Build.Window.FrameProudStuds - h.Build.Window.PaneThicknessStuds, xm + attic[1] / 2, z0 - h.Build.Window.FrameProudStuds, low, low + attic[2], {
				Name = "Pane",
				Material = Enum.Material.Glass,
				Color = h.Palette.WindowDay,
				Decor = true,
				CastShadow = false,
				Tag = "LitWindow",
			})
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
		window(h, "x", z0, 1, opening)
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
end

local function stand(h: Home, slot: number, x: number, z: number, extra: boolean)
	local config = h.Build.Stand
	local model = group(h, "Stand", slot, extra)
	local base = column(h, x, z, 0, config.BaseStuds[2], config.BaseStuds[1], { Name = "Base", Paint = "Trim", Parent = model, CastShadow = false })
	local plinthHeight = config.PlinthStuds[2]
	column(h, x, z, 0, plinthHeight, config.PlinthStuds[1], { Name = "Plinth", Color = h.Shared.Plinth, Parent = model })
	column(h, x, z, plinthHeight - config.RingDropStuds - config.RingStuds[2], config.RingStuds[2], config.RingStuds[1], {
		Name = "Ring",
		Color = h.Shared.GateBeam,
		Transparency = config.RingTransparency,
		Decor = true,
		CastShadow = false,
		Parent = model,
	})
	local plate = config.PlateStuds
	h.Kit.part({
		Name = "Plate",
		Size = Vector3.new(plate[1], plate[2], plate[3]),
		CFrame = CFrame.new(P(x, plate[2] / 2 + config.BaseStuds[2], z - config.PlinthStuds[1] / 2 - plate[3]))
			* HALF_TURN
			* CFrame.Angles(math.rad(config.PlateTiltDeg), 0, 0),
		Color = h.Palette.SignBoard,
		Decor = true,
		CastShadow = false,
		Parent = model,
	})
	point(base, "PetPoint", P(x, plinthHeight, z))
	model.PrimaryPart = base
end

local function incubator(h: Home, slot: number, x: number, z: number, extra: boolean)
	local config = h.Build.Incubator
	local y = h.FloorY
	local model = group(h, "Incubator", slot, extra)
	local baseHeight = config.BaseStuds[2]
	local base = column(h, x, z, y, baseHeight, config.BaseStuds[1], { Name = "Base", Color = h.Shared.IncubatorBase, Parent = model })
	column(h, x, z, y + baseHeight, config.CollarStuds[2], config.CollarStuds[1], {
		Name = "Collar",
		Paint = "Trim",
		Decor = true,
		CastShadow = false,
		Parent = model,
	})
	local top = y + baseHeight + config.CollarStuds[2]
	column(h, x, z, top, config.LampStuds[2], config.LampStuds[1], {
		Name = "Lamp",
		Material = Enum.Material.Neon,
		Color = h.Shared.IncubatorLamp,
		Decor = true,
		CastShadow = false,
		Parent = model,
	})
	ball(h, x, top, z, config.DomeStuds, {
		Name = "Dome",
		Material = Enum.Material.Glass,
		Color = h.Palette.WindowDay,
		Transparency = config.DomeTransparency,
		Decor = true,
		CastShadow = false,
		Parent = model,
	})
	column(h, x, z, y + baseHeight - config.RingDropStuds - config.RingStuds[2], config.RingStuds[2], config.RingStuds[1], {
		Name = "Ring",
		Color = h.Shared.GateBeam,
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
	box(h, x - size[1] / 2, z - size[3] / 2, x + size[1] / 2, z + size[3] / 2, post[2], post[2] + size[2], { Name = "Box", Paint = "Trim", Parent = model })
	box(h, x - size[1] / 2 + config.DoorStuds, z - size[3] / 2 - config.DoorStuds, x + size[1] / 2 - config.DoorStuds, z - size[3] / 2, post[2] + config.DoorStuds, post[2] + size[2] - config.DoorStuds, {
		Name = "Door",
		Color = h.Shared.Plinth,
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
	box(h, pads.Columns[1] - margin, pads.Rows[1] - margin, pads.Columns[#pads.Columns] + margin, pads.Rows[#pads.Rows] + margin, floor, floor + build.Pad.RugThicknessStuds, {
		Name = "Rug",
		Paint = "Wall",
		Decor = true,
		CastShadow = false,
	})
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
	for index, side in { -1, 1 } do
		local z = sz + side * art.GapStuds / 2
		local low = floor + art.BottomStuds
		box(h, wallFace, z - art.SizeStuds / 2, wallFace + art.ThicknessStuds, z + art.SizeStuds / 2, low, low + art.SizeStuds, {
			Name = "ArtFrame",
			Color = h.Palette.Wood,
			Decor = true,
			CastShadow = false,
		})
		box(h, wallFace + art.ThicknessStuds, z - art.SizeStuds / 2 + art.FrameStuds, wallFace + art.ThicknessStuds * 1.5, z + art.SizeStuds / 2 - art.FrameStuds, low + art.FrameStuds, low + art.SizeStuds - art.FrameStuds, {
			Name = "Art",
			Color = h.Palette.Awning[index + 1],
			Decor = true,
			CastShadow = false,
		})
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
		Name = "TrophyBoard",
		Color = h.Shared.Floor,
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
			Color = h.Shared.IncubatorLamp,
			Decor = true,
			CastShadow = false,
		})
		local glow = Instance.new("PointLight")
		glow.Name = "Light"
		glow.Range = light.Range
		glow.Brightness = light.Brightness
		glow.Color = h.Kit.color(h.Shared.IncubatorLamp)
		glow.Shadows = false
		glow.Parent = fixture
	end
end

local function garden(h: Home)
	local config = h.Build.Garden
	local spec = h.Spec
	local library = game.ServerStorage:FindFirstChild(config.Library)
	assert(library, "BuildHomeLibrary: run BuildLibrary first, gardens use its plants")
	local function plant(name: string, paths: { string }, index: number, at: { number })
		local path = paths[(index - 1) % #paths + 1]
		local node: Instance = library
		for _, piece in string.split(path, "/") do
			local found = node:FindFirstChild(piece)
			assert(found, `BuildHomeLibrary: the Library has no {path}`)
			node = found
		end
		local clone = node:Clone() :: PVInstance
		clone.Name = name
		clone:SetAttribute("Builder", nil)
		clone:PivotTo(CFrame.new(P(at[1], 0, at[2])) * CFrame.Angles(0, h.Random:NextNumber(0, math.pi * 2), 0))
		for _, part in { clone, table.unpack(clone:GetDescendants()) } do
			if part:IsA("BasePart") then
				part.Anchored = true
				part.CanCollide = false
				part.CanQuery = false
				part.CanTouch = false
			end
		end
		clone.Parent = h.Model
	end
	for index, at in spec.Bushes do
		plant("Bush", config.Bushes, index, at)
	end
	for index, at in spec.Trees do
		plant("Tree", config.Trees, index, at)
	end
	local patio = spec.Patio
	box(h, patio[1], patio[2], patio[3], patio[4], -h.Build.Floor.FoundationSinkStuds, h.Build.Floor.ThicknessStuds, {
		Name = "Patio",
		Color = h.Palette.Stone,
		CastShadow = false,
	})
end

local function colorsFor(m: any, tier: number): { [string]: string }
	local choice = m.HomePalette.TierDefaults[tier]
	local colors: { [string]: string } = {}
	for _, row in m.HomePalette.Walls do
		if row.Id == choice.Wall then
			colors.Wall = row.Hex
		end
	end
	for _, row in m.HomePalette.Trims do
		if row.Id == choice.Trim then
			colors.Trim = row.Hex
			colors.Roof = row.Roof
		end
	end
	assert(colors.Wall and colors.Trim, `BuildHomeLibrary: tier {tier} has no default paint`)
	return colors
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
		Random = Random.new(index),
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

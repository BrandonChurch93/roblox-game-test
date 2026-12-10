--!strict
type Ctx = { load: (ModuleScript) -> any }
type Args = { Step: string }
type Props = { [string]: any }

local BUILDER = "BuildProxies"

local function modules(ctx: Ctx)
	local Shared = game.ReplicatedStorage.Source.Shared
	local Build = game.ServerScriptService.Source.Build
	return {
		World = ctx.load(Shared.Config.World),
		Palette = ctx.load(Shared.Config.WorldPalette),
		Kit = ctx.load(Build.Kit),
	}
end

local function find(list: { any }, key: string, id: string): any
	for _, row in list do
		if row[key] == id then
			return row
		end
	end
	return nil
end

local function colorOf(palette: any, path: string): string
	local value = palette
	for piece in string.gmatch(path, "[^%.]+") do
		value = value[tonumber(piece) or piece]
	end
	assert(type(value) == "string", `BuildProxies: no palette color {path}`)
	return value
end

-- Far stand-ins: no collision, no query, no shadow. Style "Neon" glows always, "Glow" only at night (the client switches NeonSign parts).
local function look(m: any, color: string, style: string?, model: Model): Props
	return {
		Name = "Proxy",
		Color = colorOf(m.Palette, color),
		Material = if style == "Neon" then Enum.Material.Neon else Enum.Material.SmoothPlastic,
		Tag = if style == "Glow" then "NeonSign" else nil,
		CanCollide = false,
		CanQuery = false,
		CastShadow = false,
		Parent = model,
	}
end

local function shapes(m: any, model: Model, frame: CFrame, list: { any })
	local Kit = m.Kit
	local function at(p: { number }): Vector3
		return frame * Vector3.new(p[1], p[2], p[3])
	end
	for _, shape in list do
		local kind = shape[1]
		if kind == "box" then
			local p, s = shape[2], shape[3]
			local props = look(m, shape[4], shape[5], model)
			props.Size = Vector3.new(s[1], s[2], s[3])
			props.CFrame = frame * CFrame.new(p[1], p[2] + s[2] / 2, p[3])
			Kit.part(props)
		elseif kind == "cyl" then
			Kit.column(at(shape[2]), shape[3], shape[4], look(m, shape[5], shape[6], model))
		elseif kind == "ball" or kind == "lens" then
			local made
			if kind == "ball" then
				made = Kit.ball(at(shape[2]), shape[3], look(m, shape[4], shape[5], model))
			else
				-- A flattened sphere (width, height): from the side a glowing ball under a cloud read as an orb hung below it.
				local props = look(m, shape[4], shape[5], model)
				local s = shape[3]
				props.Size = Vector3.new(s[1], s[2], s[1])
				props.CFrame = CFrame.new(at(shape[2]))
				made = Kit.part(props)
				local mesh = Instance.new("SpecialMesh")
				mesh.MeshType = Enum.MeshType.Sphere
				mesh.Parent = made
			end
			local night = shape[6]
			if night then
				if night.Color then
					made:SetAttribute("NightColor", Color3.fromHex(colorOf(m.Palette, night.Color)))
				end
				if night.Transparency then
					made:SetAttribute("NightTransparency", night.Transparency)
				end
			end
		elseif kind == "rod" then
			Kit.rod(at(shape[2]), at(shape[3]), shape[4], look(m, shape[5], shape[6], model))
		elseif kind == "ring" then
			local c, radius, pieces = shape[2], shape[3], shape[4]
			for step = 1, pieces do
				local a0, a1 = (step - 1) * 2 * math.pi / pieces, step * 2 * math.pi / pieces
				local pa = { c[1] + radius * math.sin(a0), c[2] + radius * math.cos(a0), c[3] }
				local pb = { c[1] + radius * math.sin(a1), c[2] + radius * math.cos(a1), c[3] }
				Kit.rod(at(pa), at(pb), shape[5], look(m, shape[6], nil, model))
			end
		elseif kind == "block" then
			-- A far building in one line: body, a glass band through both street faces, a lit strip per floor, an awning band and a roof cap.
			local p, s, body, band, floors = shape[2], shape[3], shape[4], shape[5], shape[6]
			local style = m.World.ProxyBuild.Block
			local function slab(y: number, size: Vector3, color: string, glow: string?)
				local props = look(m, color, glow, model)
				props.Size = size
				props.CFrame = frame * CFrame.new(p[1], p[2] + y + size.Y / 2, p[3])
				Kit.part(props)
			end
			slab(0, Vector3.new(s[1], s[2], s[3]), body)
			local glassTop = s[2] - style.BandStuds - style.GlassInsetStuds
			slab(style.GlassInsetStuds, Vector3.new(s[1] - 2 * style.GlassInsetStuds, glassTop - style.GlassInsetStuds, s[3] + 1), "WindowDay")
			local storey = glassTop / floors
			for floor = 1, floors do
				slab(storey * (floor - 0.5), Vector3.new(s[1] - 2 * style.GlassInsetStuds + 0.4, style.LitStuds, s[3] + 1.4), "WindowLit", "Glow")
			end
			slab(s[2] - style.BandStuds, Vector3.new(s[1] + 1, style.BandStuds, s[3] + 2), band)
			slab(s[2], Vector3.new(s[1] + 2, style.CapStuds, s[3] + 2), "Stone")
		elseif kind == "tower" then
			local p, s, body, crown, options = shape[2], shape[3], shape[4], shape[5], shape[6] or {}
			local style = m.World.ProxyBuild.Tower
			local function slab(y: number, size: Vector3, color: string, glow: string?)
				local props = look(m, color, glow, model)
				props.Size = size
				props.CFrame = frame * CFrame.new(p[1], p[2] + y + size.Y / 2, p[3])
				Kit.part(props)
			end
			local w, h, d = s[1], s[2], s[3]
			local inset = style.GlassInsetStuds
			local setbacks = table.move(style.Setbacks, 1, options.Tiers or #style.Setbacks, 1, {})
			local shares = 0
			for _, tier in setbacks do
				shares += tier.Share
			end
			local y, tw, td = 0, w, d
			for index, tier in setbacks do
				tw, td = w * tier.Scale, d * tier.Scale
				local th = h * tier.Share / shares
				local glassHeight = th - 2 * inset
				slab(y, Vector3.new(tw, th, td), body)
				slab(y + inset, Vector3.new(tw + 0.6, glassHeight, td * style.GlassShare), "TowerGlass")
				slab(y + inset, Vector3.new(tw * style.GlassShare, glassHeight, td + 0.6), "TowerGlass")
				for band = 1, math.floor(glassHeight / style.BandEveryStuds) do
					slab(y + inset + band * style.BandEveryStuds - style.LitStuds, Vector3.new(tw + 1, style.LitStuds, td + 1), "WindowLitNeon", "Glow")
				end
				y += th
				if index < #setbacks then
					slab(y, Vector3.new(tw + style.LedgeStuds[1], style.LedgeStuds[2], td + style.LedgeStuds[1]), crown)
				end
			end
			slab(y, Vector3.new(tw + 3, style.CrownStuds, td + 3), crown)
			slab(y + style.CrownStuds, Vector3.new(tw * 0.5, style.RoofStuds, td * 0.5), body)
			local top = y + style.CrownStuds + style.RoofStuds
			if options.Spire then
				local spire = style.Spire
				local piece = spire.Studs / #spire.Diameters
				for index, diameter in spire.Diameters do
					Kit.column(at({ p[1], p[2] + top + (index - 1) * piece, p[3] }), piece, diameter, look(m, if index == 1 then crown else "MetalDark", nil, model))
				end
				top += spire.Studs
			else
				Kit.rod(at({ p[1], p[2] + top, p[3] }), at({ p[1], p[2] + top + style.MastStuds, p[3] }), style.MastDiameterStuds, look(m, "MetalDark", nil, model))
				top += style.MastStuds
			end
			Kit.ball(at({ p[1], p[2] + top, p[3] }), style.BeaconStuds, look(m, "Awning.1", "Neon", model))
		elseif kind == "ballring" then
			local c, radius, count = shape[2], shape[3], shape[4]
			for step = 1, count do
				local angle = step * 2 * math.pi / count
				Kit.ball(at({ c[1] + radius * math.sin(angle), c[2], c[3] + radius * math.cos(angle) }), shape[5], look(m, shape[6], nil, model))
			end
		else
			error(`BuildProxies: unknown shape {kind}`, 0)
		end
	end
end

-- Ground proxies sit at least ProxyInsetStuds inside the finished ground everywhere, so the real terrain always covers them.
local function hills(m: any, model: Model, color: string)
	local World, Kit = m.World, m.Kit
	local inset = World.ProxyInsetStuds + World.ProxyBuild.Terrain.MarginStuds
	local bottom = World.ProxyBuild.Terrain.BottomY
	local plateau = find(World.Land, "Id", "hills_plateau")
	local r = plateau.Rect
	local x0, z0, x1, z1 = r[1] + inset, r[2] + inset, r[3] - inset, r[4] - inset
	local corner = (plateau.CornerRadius or 0) - inset
	local top = plateau.Y - inset
	local function box(ax0: number, az0: number, ax1: number, az1: number, y0: number, y1: number)
		local props = look(m, color, nil, model)
		props.Size = Vector3.new(ax1 - ax0, y1 - y0, az1 - az0)
		props.CFrame = CFrame.new((ax0 + ax1) / 2, (y0 + y1) / 2, (az0 + az1) / 2)
		Kit.part(props)
	end
	box(x0 + corner, z0, x1 - corner, z1, bottom, top)
	box(x0, z0 + corner, x1, z1 - corner, bottom, top)
	for _, cx in { x0 + corner, x1 - corner } do
		for _, cz in { z0 + corner, z1 - corner } do
			Kit.disc(cx, cz, corner, top, top - bottom, look(m, color, nil, model))
		end
	end

	local knoll = find(World.Land, "Id", "observatory_knoll")
	local kc = knoll.Circle
	Kit.disc(kc[1], kc[2], knoll.TopRadius - inset, knoll.TopY - inset, knoll.TopY - top, look(m, color, nil, model))

	local slope = find(World.Land, "Id", "hills_slope")
	local s = slope.Rect
	assert(slope.SlopeLowSide == "east", "BuildProxies: the hills slope proxy expects its low side east")
	local high = slope.Y - inset - 1
	local westX = s[1]
	local run = (s[3] - s[1]) * (high - bottom) / (slope.Y - slope.SlopeToY)
	local eastX = westX + run - inset
	local sz0, sz1 = s[2] + inset, s[4] - inset
	local center = Vector3.new((westX + eastX) / 2, bottom + (high - bottom) / 2, (sz0 + sz1) / 2)
	local props = look(m, color, nil, model)
	props.Size = Vector3.new(sz1 - sz0, high - bottom, eastX - westX)
	props.CFrame = CFrame.lookAt(center, center + Vector3.xAxis)
	Kit.wedge(props)
end

local function volcano(m: any, model: Model, color: string)
	local World, Kit = m.World, m.Kit
	local config = World.ProxyBuild.Terrain
	local cone = find(World.Land, "Id", "ember_cone")
	local road = find(World.Roads, "Id", config.VolcanoShelfRoad)
	local inset = World.ProxyInsetStuds + config.MarginStuds
	local flankInset = road.Width / 2 + inset + 2
	local c = cone.Circle
	local radius = c[3]
	local ceiling = cone.CraterY - inset
	local bottom = config.BottomY
	local top = cone.Y
	while bottom < ceiling do
		local flank = radius * (1 - (top - cone.Y) / (cone.PeakY - cone.Y))
		local r = math.min(flank, radius) - flankInset
		Kit.disc(c[1], c[2], r, top, top - bottom, look(m, color, nil, model))
		bottom = top
		top = math.min(top + config.VolcanoStepStuds, ceiling)
	end
end

local function build(m: any, kit: any): { [string]: number }
	local World, Kit = m.World, m.Kit
	local config = World.ProxyBuild
	local folder = Kit.world():FindFirstChild(config.Folder) or Instance.new("Folder")
	folder.Name = config.Folder
	folder.Parent = Kit.world()
	local made: { [string]: number } = {}
	for _, row in World.Proxies do
		local model = kit:model(row.Id, nil)
		model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
		model:SetAttribute("For", row.For)
		local terrainColor = config.Terrain.Color[row.For]
		if row.For == "hills_plateau" then
			hills(m, model, terrainColor)
		elseif row.For == "ember_cone" then
			volcano(m, model, terrainColor)
		else
			local list = config.Shapes[row.For]
			assert(list, `BuildProxies: no shapes for {row.For}`)
			local landmark = find(World.Landmarks, "Id", row.For)
			local frame: CFrame
			if row.At then
				frame = Kit.facing(Vector3.new(row.At[1], World.GroundY, row.At[2]), row.At[3] or 0)
			elseif landmark then
				frame = Kit.facing(Vector3.new(landmark.Position[1], landmark.Y, landmark.Position[2]), landmark.RotationDeg)
			else
				local land = find(World.Land, "Id", row.For)
				assert(land, `BuildProxies: {row.For} is neither a landmark nor land`)
				frame = CFrame.new(land.Circle[1], land.Y, land.Circle[2])
			end
			shapes(m, model, frame, list)
		end
		local count = 0
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") then
				count += 1
			end
		end
		assert(count <= row.MaxParts, `BuildProxies: {row.Id} has {count} parts, MaxParts is {row.MaxParts}`)
		model.PrimaryPart = model:FindFirstChildWhichIsA("BasePart")
		model.Parent = folder
		made[row.Id] = count
	end
	return made
end

local function steps(_ctx: Ctx): { Args }
	return { { Step = "proxies" } }
end

local function run(ctx: Ctx, _args: Args?)
	local m = modules(ctx)
	local kit = m.Kit.new(BUILDER)
	local removed = kit:clear()
	local made = build(m, kit)
	local report = kit:report()
	report.Step = "proxies"
	report.Removed = removed
	report.Each = made
	return report
end

return { run = run, steps = steps }

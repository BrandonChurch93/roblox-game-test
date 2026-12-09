--!strict
-- Cloud Garden's ground: the floating entries of World.Land as soft white parts, rainbow bridges to the islets, and the net under them.
type Ctx = { load: (ModuleScript) -> any }
type Args = { Step: string, Land: string? }

local BUILDER = "BuildClouds"

local function modules(ctx: Ctx)
	local Shared = game.ReplicatedStorage.Source.Shared
	local Build = game.ServerScriptService.Source.Build
	return {
		World = ctx.load(Shared.Config.World),
		Palette = ctx.load(Shared.Config.WorldPalette),
		Kit = ctx.load(Build.Kit),
	}
end

local function colorOf(m: any, path: string): string
	local value = m.Palette
	for piece in string.gmatch(path, "[^%.]+") do
		value = value[tonumber(piece) or piece]
	end
	assert(type(value) == "string", `BuildClouds: no palette color {path}`)
	return value
end

local function floating(World: any): { any }
	local list = {}
	for _, entry in World.Land do
		if entry.Floating then
			table.insert(list, entry)
		end
	end
	return list
end

local function find(World: any, id: string): any
	for _, entry in World.Land do
		if entry.Id == id then
			return entry
		end
	end
	error(`BuildClouds: no land {id}`, 0)
end

local function bearingOf(dx: number, dz: number): number
	return math.deg(math.atan2(dx, -dz)) % 360
end

-- Every rim gap of an entry as { bearing, half angle in degrees }: its own gaps and one where each bridge meets it.
local function gapsOf(World: any, entry: any): { { number } }
	local config = World.CloudBuild
	local radius = entry.Circle[3]
	local list: { { number } } = {}
	for _, gap in config.Gaps[entry.Id] or {} do
		table.insert(list, { gap.BearingDeg, math.deg(gap.HalfStuds / radius) })
	end
	local main = find(World, config.Main)
	local half = config.Bridge.WidthStuds / 2 + config.BridgeGapStuds
	local function toward(other: any)
		table.insert(list, { bearingOf(other.Circle[1] - entry.Circle[1], other.Circle[2] - entry.Circle[2]), math.deg(half / radius) })
	end
	if entry.Id == main.Id then
		for _, islet in floating(World) do
			if islet.Id ~= main.Id then
				toward(islet)
			end
		end
	else
		toward(main)
	end
	return list
end

local function inGap(gaps: { { number } }, bearing: number): boolean
	for _, gap in gaps do
		local d = math.abs((bearing - gap[1] + 180) % 360 - 180)
		if d <= gap[2] then
			return true
		end
	end
	return false
end

local function island(m: any, id: string)
	local World, Kit = m.World, m.Kit
	local config = World.CloudBuild
	local entry = find(World, id)
	assert(entry.Floating, `BuildClouds: {id} is not floating`)
	local kit = Kit.new(`{BUILDER}:{id}`)
	local removed = kit:clear()
	local model = Kit.static(kit:model(id, nil))
	-- The main island stands for the Cloud Garden proxy: the client hides the proxy while this model is streamed in.
	if id == config.Main then
		model:SetAttribute("LandmarkId", id)
		model:AddTag(World.ProxyBuild.LandmarkTag)
	end
	local random = Random.new(config.Seed + math.round(entry.Circle[1] + entry.Circle[2]))
	local cx, cz, radius = entry.Circle[1], entry.Circle[2], entry.Circle[3]
	local top = entry.Y
	local white, shade = colorOf(m, config.Top), colorOf(m, config.Shade)

	Kit.disc(cx, cz, radius, top, config.TopThicknessStuds, { Name = "Top", Color = white, Parent = model })

	local rim = config.Rim
	local gaps = gapsOf(World, entry)
	local ring = radius - rim.InsetStuds
	local count = math.max(6, math.floor(2 * math.pi * ring / rim.SpacingStuds))
	local puffs = 0
	for k = 1, count do
		local bearing = (k - 0.5) * 360 / count + random:NextNumber(-0.3, 0.3) * 360 / count
		local diameter = random:NextNumber(rim.DiameterStuds[1], rim.DiameterStuds[2])
		if inGap(gaps, bearing) then
			continue
		end
		local at = Vector3.new(cx, top + rim.AboveStuds - diameter / 2, cz) + Kit.direction(bearing) * ring
		Kit.ball(at, diameter, { Name = "Puff", Color = white, Parent = model })
		puffs += 1
	end

	for _, layer in config.Belly do
		local diameter = radius * 2 * layer.DiameterShare
		local at = radius * layer.RadiusShare
		local pieces = if at <= 0 then 1 else math.max(4, math.floor(2 * math.pi * at / (diameter * 0.7)))
		for k = 1, pieces do
			local bearing = (k - 0.5) * 360 / pieces
			local center = Vector3.new(cx, top - layer.DropStuds - diameter / 2, cz) + Kit.direction(bearing) * at
			Kit.ball(center, diameter, { Name = "Belly", Color = shade, CastShadow = false, Parent = model })
		end
	end

	if id == config.Main then
		local mounds = config.Mounds
		for k = 1, mounds.Count do
			local bearing = (k - 0.5) * 360 / mounds.Count + random:NextNumber(-12, 12)
			if inGap(gaps, bearing) then
				continue
			end
			local diameter = random:NextNumber(mounds.DiameterStuds[1], mounds.DiameterStuds[2])
			local at = radius * random:NextNumber(mounds.FromShare, mounds.ToShare)
			local center = Vector3.new(cx, top + mounds.AboveStuds - diameter / 2, cz) + Kit.direction(bearing) * at
			Kit.ball(center, diameter, { Name = "Mound", Color = white, Parent = model })
		end
	end

	model.Parent = Kit.folder(config.Zone, "Land")
	local report = kit:report()
	report.Step = "island"
	report.Land = id
	report.Removed = removed
	report.Puffs = puffs
	return report
end

-- A short arched rainbow from the main island's edge to each islet, with gold rails.
local function bridges(m: any)
	local World, Kit = m.World, m.Kit
	local config = World.CloudBuild
	local look, railLook = config.Bridge, config.BridgeRail
	local kit = Kit.new(`{BUILDER}:bridges`)
	local removed = kit:clear()
	local model = Kit.static(kit:model("RainbowBridges", nil))
	local main = find(World, config.Main)
	local gold = colorOf(m, railLook.Color)
	local made = 0
	for _, islet in floating(World) do
		if islet.Id == main.Id then
			continue
		end
		local dx, dz = islet.Circle[1] - main.Circle[1], islet.Circle[2] - main.Circle[2]
		local flat = Vector3.new(dx, 0, dz).Unit
		local a = Vector3.new(main.Circle[1], main.Y, main.Circle[2]) + flat * (main.Circle[3] - look.OverlapStuds)
		local b = Vector3.new(islet.Circle[1], islet.Y, islet.Circle[2]) - flat * (islet.Circle[3] - look.OverlapStuds)
		local across = Vector3.new(-flat.Z, 0, flat.X)
		local function point(t: number): Vector3
			local p = a:Lerp(b, t)
			return p + Vector3.yAxis * (look.ArchStuds * 4 * t * (1 - t))
		end
		local stripes = #look.Colors
		local stripe = look.WidthStuds / stripes
		for piece = 1, look.Pieces do
			local p0, p1 = point((piece - 1) / look.Pieces), point(piece / look.Pieces)
			for s = 1, stripes do
				local offset = -look.WidthStuds / 2 + (s - 0.5) * stripe
				local shift = across * offset - Vector3.yAxis * (look.ThicknessStuds / 2)
				Kit.beam(p0 + shift, p1 + shift, stripe + 0.02, look.ThicknessStuds, {
					Name = "Deck",
					Color = colorOf(m, look.Colors[s]),
					Parent = model,
				})
			end
			for _, side in { -1, 1 } do
				local edge = across * side * (look.WidthStuds / 2 - railLook.BarStuds / 2)
				Kit.beam(p0 + edge + Vector3.yAxis * railLook.HeightStuds, p1 + edge + Vector3.yAxis * railLook.HeightStuds, railLook.BarStuds, railLook.BarStuds, {
					Name = "Rail",
					Color = gold,
					CastShadow = false,
					Parent = model,
				})
				Kit.column(p0 + edge, railLook.HeightStuds, railLook.PostStuds, { Name = "Post", Color = gold, CastShadow = false, Parent = model })
				if piece == look.Pieces then
					Kit.column(p1 + edge, railLook.HeightStuds, railLook.PostStuds, { Name = "Post", Color = gold, CastShadow = false, Parent = model })
				end
			end
		end
		made += 1
	end
	model.Parent = Kit.folder(config.Zone, "Land")
	local report = kit:report()
	report.Step = "bridges"
	report.Removed = removed
	report.Bridges = made
	return report
end

-- One invisible slab under every floating entry; the server returns whoever reaches it to Temple Station.
local function net(m: any)
	local World, Kit = m.World, m.Kit
	local config = World.CloudBuild.Net
	local kit = Kit.new(`{BUILDER}:net`)
	local removed = kit:clear()
	local x0, z0, x1, z1, low = math.huge, math.huge, -math.huge, -math.huge, math.huge
	for _, entry in floating(World) do
		local c = entry.Circle
		x0, z0 = math.min(x0, c[1] - c[3]), math.min(z0, c[2] - c[3])
		x1, z1 = math.max(x1, c[1] + c[3]), math.max(z1, c[2] + c[3])
		low = math.min(low, entry.Y)
	end
	local margin = config.MarginStuds
	local model = kit:model("CloudNet", nil)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	Kit.slab(x0 - margin, z0 - margin, x1 + margin, z1 + margin, low - config.DropStuds, config.ThicknessStuds, {
		Name = "Net",
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CanTouch = true,
		CastShadow = false,
		Tag = config.Tag,
		Parent = model,
	})
	model.Parent = Kit.folder(World.CloudBuild.Zone, "Land")
	local report = kit:report()
	report.Step = "net"
	report.Removed = removed
	report.NetY = low - config.DropStuds
	return report
end

local function steps(ctx: Ctx): { Args }
	local World = ctx.load(game.ReplicatedStorage.Source.Shared.Config.World)
	local list: { Args } = {}
	for _, entry in floating(World) do
		table.insert(list, { Step = "island", Land = entry.Id })
	end
	table.insert(list, { Step = "bridges" })
	table.insert(list, { Step = "net" })
	return list
end

local function run(ctx: Ctx, args: Args?)
	assert(args, "BuildClouds: give a step")
	local m = modules(ctx)
	if args.Step == "island" then
		return island(m, args.Land :: string)
	elseif args.Step == "bridges" then
		return bridges(m)
	elseif args.Step == "net" then
		return net(m)
	end
	error("BuildClouds: unknown step " .. tostring(args.Step), 0)
end

return { run = run, steps = steps }

--!strict
type Ctx = { load: (ModuleScript) -> any }
type Args = { Step: string, Zone: string }

local BUILDER = "BuildNature"

local function modules(ctx: Ctx)
	local Shared = game.ReplicatedStorage.Source.Shared
	local Build = game.ServerScriptService.Source.Build
	return {
		World = ctx.load(Shared.Config.World),
		Palette = ctx.load(Shared.Config.WorldPalette),
		Lighting = ctx.load(Shared.Config.Lighting),
		Kit = ctx.load(Build.Kit),
		Props = ctx.load(Build.Props),
	}
end

local function onRing(m: any, radius: number, bearingDeg: number, y: number): Vector3
	local c = m.World.LoopCenter
	return Vector3.new(c[1], y, c[2]) + m.Kit.direction(bearingDeg) * radius
end

local function green(m: any, kit: any)
	local World, Kit = m.World, m.Kit
	local folder = Kit.folder("green", "Nature")
	local ground = World.GroundY
	local config = World.Green
	local wedge = config.Wedge
	for index, spoke in config.Paths.Spokes do
		local start = spoke[1]
		local seed = config.TreeSeedBase + index * 10
		local model = Kit.static(kit:model(`Grove{index}`, nil))
		for step, tree in wedge.Trees do
			m.Props.tree(m, model, onRing(m, tree[2], start + tree[1], ground), seed + step)
		end
		m.Props.flowerBed(m, model, onRing(m, wedge.FlowerBed[2], start + wedge.FlowerBed[1], ground), seed)
		for step, bush in wedge.BedBushes do
			m.Props.bush(m, model, onRing(m, bush[2], start + bush[1], ground), seed + 5 + step)
		end
		local bushes = config.SpokeBushes
		for step, side in { -1, 1 } do
			local across = Kit.direction(start + 90) * side * (spoke[2] / 2 + bushes.SideStuds)
			m.Props.bush(m, model, onRing(m, bushes.RadiusStuds, start, ground) + across, seed + 7 + step)
		end
		model.Parent = folder
	end
end

-- Fills the open lawns of a zone with clumps, keeping clear of every part already built there.
local function groves(m: any, kit: any, zone: string, config: any)
	local World, Kit = m.World, m.Kit
	local folder = Kit.folder(zone, "Nature")
	local ground = World.GroundY
	local center = World.LoopCenter
	local random = Random.new(config.Seed)
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { workspace.Terrain }
	local below = RaycastParams.new()
	below.FilterType = Enum.RaycastFilterType.Include
	below.FilterDescendantsInstances = { workspace.Terrain }
	local function onGrass(spot: Vector3): boolean
		local hit = workspace:Raycast(spot + Vector3.yAxis * config.ProbeLiftStuds, Vector3.yAxis * -config.ProbeLiftStuds * 2, below)
		return hit ~= nil and hit.Material == Enum.Material.Grass
	end
	local quarters: { Model } = {}
	local function quarter(x: number, z: number): Model
		local index = (if x < 0 then 1 else 2) + (if z < 0 then 0 else 2)
		local model = quarters[index]
		if not model then
			model = Kit.static(kit:model(`LoopGrove{index}`, nil))
			model.Parent = folder
			params:AddToFilter(model)
			quarters[index] = model
		end
		return model
	end
	local function clear(spot: Vector3): boolean
		local probe = Vector3.new(spot.X, ground + config.ProbeLiftStuds, spot.Z)
		return #workspace:GetPartBoundsInRadius(probe, config.ClearStuds, params) == 0
	end
	local area, cell = config.Area, config.CellStuds
	local trees = 0
	for x = area[1] + cell / 2, area[3], cell do
		for z = area[2] + cell / 2, area[4], cell do
			local jitterX = random:NextNumber(-1, 1) * config.JitterStuds
			local jitterZ = random:NextNumber(-1, 1) * config.JitterStuds
			local seed = random:NextInteger(1, 100000)
			local bushRoll = random:NextNumber()
			local bushBearing = random:NextNumber(0, 360)
			local bushReach = random:NextNumber(config.BushOffsetStuds[1], config.BushOffsetStuds[2])
			local px, pz = center[1] + x + jitterX, center[2] + z + jitterZ
			if math.sqrt((px - center[1]) ^ 2 + (pz - center[2]) ^ 2) < (config.InnerRadiusStuds or 0) then
				continue
			end
			if math.noise(px / config.NoiseScaleStuds, pz / config.NoiseScaleStuds, config.Seed / 1000) < config.NoiseKeep then
				continue
			end
			local spot = Vector3.new(px, ground, pz)
			if not clear(spot) or (config.GrassOnly and not onGrass(spot)) then
				continue
			end
			local model = quarter(px - center[1], pz - center[2])
			m.Props.tree(m, model, spot, seed)
			trees += 1
			if bushRoll < config.BushShare then
				local bushSpot = spot + Kit.direction(bushBearing) * bushReach
				if clear(bushSpot) then
					m.Props.bush(m, model, bushSpot, seed + 1)
				end
			end
		end
		task.wait()
	end
	assert(trees > 0, `BuildNature: the {zone} groves found no open ground`)
end

local builders: { [string]: (m: any, kit: any) -> () } = {
	green = green,
	loop = function(m: any, kit: any)
		groves(m, kit, "loop", m.World.LoopGroves)
	end,
}

local function builderFor(World: any, zone: string): ((m: any, kit: any) -> ())?
	local placeholder = World.PlaceholderGroves[zone]
	if placeholder then
		return function(m: any, kit: any)
			groves(m, kit, zone, placeholder)
		end
	end
	return builders[zone]
end

local function steps(ctx: Ctx): { Args }
	local list: { Args } = {}
	for zone in builders do
		table.insert(list, { Step = "nature", Zone = zone })
	end
	for zone in modules(ctx).World.PlaceholderGroves do
		table.insert(list, { Step = "nature", Zone = zone })
	end
	table.sort(list, function(a, b)
		return a.Zone < b.Zone
	end)
	return list
end

local function run(ctx: Ctx, args: Args?)
	assert(args and args.Zone, "BuildNature: give a zone")
	local m = modules(ctx)
	local build = builderFor(m.World, args.Zone)
	assert(build, `BuildNature: no nature for {args.Zone}`)
	local kit = m.Kit.new(`{BUILDER}:{args.Zone}`)
	local removed = kit:clear()
	build(m, kit)
	local report = kit:report()
	report.Step = "nature"
	report.Zone = args.Zone
	report.Removed = removed
	return report
end

return { run = run, steps = steps }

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

local builders: { [string]: (m: any, kit: any) -> () } = {
	green = green,
}

local function steps(_ctx: Ctx): { Args }
	local list: { Args } = {}
	for zone in builders do
		table.insert(list, { Step = "nature", Zone = zone })
	end
	table.sort(list, function(a, b)
		return a.Zone < b.Zone
	end)
	return list
end

local function run(ctx: Ctx, args: Args?)
	assert(args and args.Zone, "BuildNature: give a zone")
	local build = builders[args.Zone]
	assert(build, `BuildNature: no nature for {args.Zone}`)
	local m = modules(ctx)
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

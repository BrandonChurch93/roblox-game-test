--!strict
type Ctx = { load: (ModuleScript) -> any }
export type Step = { Generator: string, Args: { [string]: any }? }

-- Asset builders first, so the world generators that clone from the libraries get the new ones. Nature after everything it must keep clear of; job points after nature, since strays sit in its trees and need clear ground; dressing last, as it fills only the ground every other step left open.
local ORDER = {
	"BuildLibrary",
	"BuildHomeLibrary",
	"BuildHomePreviews",
	"BuildPetLibrary",
	"BuildEggLibrary",
	"BuildGuardianLibrary",
	"BuildPersonLibrary",
	"BuildLifeLibrary",
	"BuildVehicleLibrary",
	"BuildVfxLibrary",
	"BuildPropLibrary",
	"BuildTestTrack",
	"BuildTerrain",
	"BuildClouds",
	"BuildRoads",
	"BuildPaths",
	"BuildPlots",
	"BuildHabitats",
	"BuildProps",
	"BuildLandmarks",
	"BuildCity",
	"BuildStations",
	"BuildGates",
	"BuildRaces",
	"BuildFun",
	"BuildNature",
	"BuildJobPoints",
	"BuildLawnBoards",
	"BuildDress",
	"BuildProxies",
	"BuildLighting",
}

local function generator(ctx: Ctx, name: string): any
	local module = game.ServerScriptService.Source.Build:FindFirstChild(name)
	assert(module and module:IsA("ModuleScript"), `BuildAll: no generator {name}`)
	return ctx.load(module)
end

local function steps(ctx: Ctx): { Step }
	local list: { Step } = {}
	for _, name in ORDER do
		local built = generator(ctx, name)
		if built.steps then
			for _, args in built.steps(ctx) do
				table.insert(list, { Generator = name, Args = args })
			end
		else
			table.insert(list, { Generator = name })
		end
	end
	return list
end

local function run(ctx: Ctx, index: number)
	local list = steps(ctx)
	local step = list[index]
	assert(step, `BuildAll: no step {index} of {#list}`)
	local report = generator(ctx, step.Generator).run(ctx, step.Args)
	return { Index = index, Total = #list, Generator = step.Generator, Args = step.Args, Report = report }
end

return { steps = steps, run = run, Order = ORDER }

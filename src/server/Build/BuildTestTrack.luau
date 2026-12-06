--!strict
-- The flat track the telemetry tests drive on. It is kept in ServerStorage and cloned into the world only while a test runs.
type Ctx = { load: (ModuleScript) -> any }
type Args = { Step: string? }

local BUILDER = "BuildTestTrack"

local function run(ctx: Ctx, _args: Args?)
	local Shared = game.ReplicatedStorage.Source.Shared
	local Kit = ctx.load(game.ServerScriptService.Source.Build.Kit)
	local Physics = ctx.load(Shared.Config.VehiclePhysics)
	local World = ctx.load(Shared.Config.World)
	local Palette = ctx.load(Shared.Config.WorldPalette)
	local track = Physics.TestTrack
	local lanes = track.Lanes
	local name = Physics.Folders.TestTrack

	local old = game.ServerStorage:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local model = Instance.new("Model")
	model.Name = name
	model:SetAttribute("Builder", BUILDER)

	local origin = Vector3.new(track.Origin[1], track.Origin[2], track.Origin[3])
	local top = origin.Y
	local margin = track.DeckMarginStuds
	local x0 = origin.X - margin
	local x1 = origin.X + lanes.Corner + track.CornerRadiusStuds + track.CornerExitStuds + margin
	local z0 = origin.Z + margin
	local z1 = origin.Z - track.StraightLengthStuds - margin
	local tile = track.TileStuds
	local parts = 0
	local x = x0
	while x < x1 do
		local z = z0
		local nextX = math.min(x + tile, x1)
		while z > z1 do
			local nextZ = math.max(z - tile, z1)
			Kit.slab(x, z, nextX, nextZ, top, track.DeckThicknessStuds, { Name = "Deck", Color = Palette.Asphalt, Parent = model })
			parts += 1
			z = nextZ
		end
		x = nextX
	end

	local mark = track.MarkStuds
	local function stripe(laneX: number, from: number, to: number)
		Kit.slab(origin.X + laneX - mark[1] / 2, origin.Z - from, origin.X + laneX + mark[1] / 2, origin.Z - to, top + mark[2], mark[2], {
			Name = "Mark",
			Color = Palette.Concrete,
			Decor = true,
			Parent = model,
		})
		parts += 1
	end
	stripe(lanes.Straight, 0, track.StraightLengthStuds)
	stripe(lanes.Ramp, 0, track.RampAtStuds)
	stripe(lanes.Curb, 0, track.CurbAtStuds * 2)
	stripe(lanes.Slalom, 0, track.SlalomAtStuds)

	local angle = math.rad(track.RampAngleDeg)
	local length = track.RampLengthStuds
	local thickness = track.RampThicknessStuds
	local startZ = origin.Z - track.RampAtStuds
	local centerY = top - math.cos(angle) * thickness / 2 + math.sin(angle) * length / 2
	local centerZ = startZ - math.cos(angle) * length / 2 - math.sin(angle) * thickness / 2
	Kit.part({
		Name = "Ramp",
		Size = Vector3.new(track.RampWidthStuds, thickness, length),
		CFrame = CFrame.new(origin.X + lanes.Ramp, centerY, centerZ) * CFrame.Angles(angle, 0, 0),
		Color = Palette.Concrete,
		Parent = model,
	})
	parts += 1

	local curbHeight = World.CurbHeight
	Kit.part({
		Name = "Curb",
		Size = Vector3.new(track.CurbWidthStuds, curbHeight, track.CurbLengthStuds),
		CFrame = CFrame.new(origin.X + lanes.Curb, top + curbHeight / 2, origin.Z - track.CurbAtStuds) * CFrame.Angles(0, math.rad(track.CurbAngleDeg), 0),
		Color = Palette.Concrete,
		Parent = model,
	})
	parts += 1

	local cone = track.ConeStuds
	for index = 0, track.ConeCount - 1 do
		Kit.part({
			Name = "Cone",
			Size = Vector3.new(cone[1], cone[2], cone[3]),
			CFrame = CFrame.new(origin.X + lanes.Slalom, top + cone[2] / 2, origin.Z - track.SlalomAtStuds - index * track.ConeSpacingStuds),
			Color = Palette.Cone or Palette.Concrete,
			Decor = true,
			Parent = model,
		})
		parts += 1
	end

	local radius = track.CornerRadiusStuds
	local cornerX = origin.X + lanes.Corner
	local turnZ = origin.Z - track.CornerApproachStuds
	stripe(lanes.Corner, 0, track.CornerApproachStuds)
	local segments = 12
	for index = 0, segments - 1 do
		local a = math.pi / 2 * index / segments
		local b = math.pi / 2 * (index + 1) / segments
		local pa = Vector3.new(cornerX + radius - radius * math.cos(a), top + mark[2] / 2, turnZ - radius * math.sin(a))
		local pb = Vector3.new(cornerX + radius - radius * math.cos(b), top + mark[2] / 2, turnZ - radius * math.sin(b))
		Kit.beam(pa, pb, mark[1], mark[2], { Name = "Mark", Color = Palette.Concrete, Decor = true, Parent = model })
		parts += 1
	end
	Kit.slab(cornerX + radius, turnZ - radius - mark[1] / 2, cornerX + radius + track.CornerExitStuds, turnZ - radius + mark[1] / 2, top + mark[2], mark[2], {
		Name = "Mark",
		Color = Palette.Concrete,
		Decor = true,
		Parent = model,
	})
	parts += 1

	model.Parent = game.ServerStorage
	return { Step = "track", Parts = parts, Extent = { x1 - x0, z0 - z1 } }
end

local function steps(_ctx: Ctx): { Args }
	return { { Step = "track" } }
end

return { run = run, steps = steps }

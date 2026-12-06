--!strict
type Ctx = { load: (ModuleScript) -> any }
type Args = { Step: string, District: string? }
type Props = { [string]: any }

local BUILDER = "BuildEggLibrary"

local function modules(ctx: Ctx)
	local Shared = game.ReplicatedStorage.Source.Shared
	return {
		Districts = ctx.load(Shared.Config.Districts),
		Eggs = ctx.load(Shared.Config.Eggs),
		Build = ctx.load(Shared.Config.EggBuild),
		Budgets = ctx.load(Shared.Config.Budgets),
		Theme = ctx.load(Shared.Config.Theme),
		Kit = ctx.load(game.ServerScriptService.Source.Build.Kit),
	}
end

local function vec(list: { number }): Vector3
	return Vector3.new(list[1], list[2], list[3])
end

local function sphere(part: BasePart)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
end

local function emitter(config: any, texture: string, color: Color3, lightEmission: number, parent: Instance, name: string): ParticleEmitter
	local particles = Instance.new("ParticleEmitter")
	particles.Name = name
	particles.Texture = texture
	particles.Color = ColorSequence.new(color)
	particles.Rate = config.Rate
	particles.Lifetime = NumberRange.new(config.Lifetime[1], config.Lifetime[2])
	particles.Speed = NumberRange.new(config.Speed[1], config.Speed[2])
	particles.Size = NumberSequence.new(config.Size[1], config.Size[2])
	particles.Transparency = NumberSequence.new(config.Transparency or 0, 1)
	particles.LightEmission = lightEmission
	particles.Shape = Enum.ParticleEmitterShape.Sphere
	particles.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	particles.Parent = parent
	return particles
end

local function build(m: any, kit: any, id: string, kind: string, palette: { [string]: string }, folder: Instance): { [string]: any }
	local Kit, config = m.Kit, m.Build
	local look = config.Looks[kind]
	assert(look, `BuildEggLibrary: no look {kind}`)
	local shell = config.Shell
	local radii = Vector3.new(shell.Width / 2, shell.Height / 2, shell.Width / 2)
	local frame = CFrame.new(0, shell.Height / 2 - shell.SinkStuds, 0)
	local count = 0

	local model: Model = kit:model(id, nil)
	local function part(props: Props): Part
		props.Decor = true
		props.Parent = model
		count += 1
		return Kit.part(props)
	end
	local root = Kit.part({
		Name = "Root",
		Size = Vector3.one,
		CFrame = CFrame.identity,
		Transparency = 1,
		Decor = true,
		CastShadow = false,
		Parent = model,
	})
	model.PrimaryPart = root

	local bodyHex = look.BodyHex or palette[look.Body]
	assert(bodyHex, `BuildEggLibrary: {id} has no body color`)
	local bodyColor = Kit.color(bodyHex)
	if look.Darken then
		local h, s, v = bodyColor:ToHSV()
		bodyColor = Color3.fromHSV(h, s, v * look.Darken)
	end
	local body = part({
		Name = "Shell",
		Size = radii * 2,
		CFrame = frame,
		Color = bodyColor,
		Material = (Enum.Material :: any)[look.Material],
		Reflectance = look.Reflectance,
	})
	sphere(body)
	if look.Taper then
		local base = config.Base
		local swell = part({
			Name = "ShellBase",
			Size = Vector3.new(radii.X * base.WidthShare, radii.Y * base.HeightShare, radii.Z * base.WidthShare) * 2,
			CFrame = frame * CFrame.new(0, -radii.Y * base.DropShare, 0),
			Color = bodyColor,
			Material = (Enum.Material :: any)[look.Material],
			Reflectance = look.Reflectance,
		})
		sphere(swell)
	end

	local speckleHex = look.SpeckleHex or (look.Speckle and palette[look.Speckle])
	if speckleHex then
		local speckles = config.Speckles
		local base = vec(speckles.Size)
		for index = 1, speckles.Count do
			local pitch = speckles.PitchMin + (speckles.PitchMax - speckles.PitchMin) * (index - 0.5) / speckles.Count
			local point, normal = Kit.onEllipsoid(frame, radii, index * speckles.YawStep, pitch)
			local scale = 1 - speckles.Shrink * ((index - 1) % 3) / 2
			local speck = part({
				Name = "Speckle",
				Size = base * Vector3.new(scale, scale, 1),
				CFrame = Kit.onSurface(point, normal, speckles.SinkStuds),
				Color = speckleHex,
				Material = if look.SpeckleGlow then Enum.Material.Neon else Enum.Material.SmoothPlastic,
				CastShadow = false,
			})
			sphere(speck)
		end
	end

	if look.Shine then
		local shine = config.Shine
		local point, normal = Kit.onEllipsoid(frame, radii, shine.Yaw, shine.Pitch)
		local gloss = part({
			Name = "Shine",
			Size = vec(shine.Size),
			CFrame = Kit.onSurface(point, normal, 0),
			Color = m.Theme.Color[shine.Role],
			Transparency = shine.Transparency,
			CastShadow = false,
		})
		sphere(gloss)
	end

	local crackHex = look.Cracks and palette[look.Cracks]
	if crackHex then
		local size = config.CrackStuds
		for _, crack in config.Cracks do
			local yaw, pitch = crack.Yaw, crack.Pitch
			local from, normal = Kit.onEllipsoid(frame, radii, yaw, pitch)
			for step = 1, crack.Steps do
				local heading = math.rad(crack.Heading + crack.Zig * (if step % 2 == 0 then -1 else 1))
				pitch += config.CrackStepDeg * math.cos(heading)
				yaw += config.CrackStepDeg * math.sin(heading) / math.max(math.cos(math.rad(pitch)), 0.3)
				local to, nextNormal = Kit.onEllipsoid(frame, radii, yaw, pitch)
				local up = (normal + nextNormal).Unit
				local middle = (from + to) / 2 - up * config.CrackSinkStuds
				part({
					Name = "Crack",
					Size = Vector3.new(size[1], size[2], (to - from).Magnitude + size[1]),
					CFrame = CFrame.lookAt(middle, middle + (to - from), up),
					Color = crackHex,
					Material = Enum.Material.Neon,
					CastShadow = false,
				})
				from, normal = to, nextNormal
			end
		end
	end

	local glowHex = speckleHex or crackHex or bodyHex
	local glow = Kit.color(glowHex)
	local fx = Instance.new("Attachment")
	fx.Name = "Fx"
	fx.Position = frame.Position
	fx.Parent = root
	if look.Light then
		local light = Instance.new("PointLight")
		light.Name = "EggLight"
		light.Color = glow
		light.Range = look.Light.Range
		light.Brightness = look.Light.Brightness
		light.Shadows = false
		light.Parent = fx
	end
	if look.Sparkle then
		emitter(look.Sparkle, config.Texture, glow, config.ParticleLightEmission, body, "Sparkle")
	end
	if look.Smoke then
		local smoke = emitter(look.Smoke, config.SmokeTexture, Kit.color(look.Smoke.ColorHex), 0, body, "Trail")
		smoke.Enabled = false
	end
	if look.Shaft then
		local shaft = look.Shaft
		local hub = Kit.part({
			Name = "ShaftHub",
			Size = Vector3.one * 0.2,
			CFrame = frame,
			Transparency = 1,
			Decor = true,
			CastShadow = false,
			Parent = model,
		})
		local base = Instance.new("Attachment")
		base.Name = "ShaftBase"
		base.Parent = hub
		local lean = math.tan(math.rad(shaft.LeanDeg)) * shaft.HeightStuds
		for index = 1, shaft.Count do
			local angle = (index - 1) * 2 * math.pi / shaft.Count
			local tip = Instance.new("Attachment")
			tip.Name = "ShaftTip"
			tip.Position = Vector3.new(math.sin(angle) * lean, shaft.HeightStuds, math.cos(angle) * lean)
			tip.Parent = hub
			local beam = Instance.new("Beam")
			beam.Name = "Shaft"
			beam.Attachment0 = base
			beam.Attachment1 = tip
			beam.Color = ColorSequence.new(Kit.color(shaft.ColorHex))
			beam.Transparency = NumberSequence.new(shaft.Transparency[1], shaft.Transparency[2])
			beam.Width0 = shaft.Width[1]
			beam.Width1 = shaft.Width[2]
			beam.LightEmission = 1
			beam.FaceCamera = true
			beam.Segments = 1
			beam.Parent = hub
		end
		model:SetAttribute("SpinSeconds", shaft.SpinSeconds)
	end

	local budget = m.Budgets.EggParts
	assert(count <= budget.Max, `BuildEggLibrary: {id} has {count} parts, the budget is {budget.Max}`)
	local row = m.Eggs.ById[id]
	model:SetAttribute("EggId", id)
	model:SetAttribute("Kind", row.Kind)
	model:SetAttribute("District", row.District)
	model:SetAttribute("Parts", count)
	model:SetAttribute("Height", shell.Height - shell.SinkStuds)
	model.Parent = folder
	return { Parts = count, Kind = kind }
end

local function folderOf(m: any): Instance
	local assets = game.ReplicatedStorage:FindFirstChild("Assets")
	if not assets then
		assets = Instance.new("Folder")
		assets.Name = "Assets"
		assets.Parent = game.ReplicatedStorage
	end
	local eggs = (assets :: Instance):FindFirstChild(m.Build.Folder)
	if not eggs then
		eggs = Instance.new("Folder")
		eggs.Name = m.Build.Folder
		eggs.Parent = assets
	end
	return eggs :: Instance
end

local function district(m: any, id: string)
	local row = m.Districts.ById[id]
	assert(row, `BuildEggLibrary: no district {id}`)
	local folder = folderOf(m)
	local kit = m.Kit.new(`{BUILDER}:{id}`)
	local removed = kit:clear({ folder })
	local each: { [string]: any } = {}
	for _, kind in m.Build.Kinds do
		local eggId = row.Eggs[kind]
		assert(eggId and m.Eggs.ById[eggId], `BuildEggLibrary: {id} has no {kind} egg`)
		each[eggId] = build(m, kit, eggId, kind, row.Palette, folder)
	end
	local report = kit:report({ folder })
	report.Step = "district"
	report.District = id
	report.Removed = removed
	report.Each = each
	return report
end

local function steps(ctx: Ctx): { Args }
	local list: { Args } = {}
	for _, id in ctx.load(game.ReplicatedStorage.Source.Shared.Config.EggBuild).Districts do
		table.insert(list, { Step = "district", District = id })
	end
	return list
end

local function run(ctx: Ctx, args: Args?)
	assert(args and args.District, "BuildEggLibrary: give a district")
	return district(modules(ctx), args.District)
end

return { run = run, steps = steps }

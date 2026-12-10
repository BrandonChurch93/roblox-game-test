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

local function lookOf(config: any, district: string, kind: string): any
	local base = config.Looks[kind]
	assert(base, `BuildEggLibrary: no look {kind}`)
	local over = config.DistrictLooks and config.DistrictLooks[district] and config.DistrictLooks[district][kind]
	if not over then
		return base
	end
	local look = table.clone(base)
	for key, value in over do
		look[key] = value
	end
	return look
end

local function topper(config: any, crown: { any }, rule: any): { any }
	local list = {}
	for _, piece in crown do
		local copy = table.clone(piece)
		if piece.At[2] >= config.Toppers.ScaleAboveStuds then
			copy.At = { piece.At[1] * rule.Scale, piece.At[2] * rule.Scale, piece.At[3] * rule.Scale }
			copy.Size = { piece.Size[1] * rule.Scale, piece.Size[2] * rule.Scale, piece.Size[3] * rule.Scale }
			if rule.ColorHex then
				copy.ColorHex = rule.ColorHex
			elseif rule.Dim and piece.ColorHex then
				local h, s, v = Color3.fromHex(piece.ColorHex):ToHSV()
				copy.ColorHex = "#" .. Color3.fromHSV(h, s, v * rule.Dim):ToHex()
			end
			if rule.Glow ~= nil then
				copy.Glow = rule.Glow
			end
		end
		table.insert(list, copy)
	end
	return list
end

local function districtLook(config: any, district: string, kind: string): any
	local look = lookOf(config, district, kind)
	local rule = config.Toppers and config.Toppers[kind]
	if not rule then
		return look
	end
	look = table.clone(look)
	local day = lookOf(config, district, "Day")
	look.Crown = topper(config, day.Crown or {}, rule)
	if rule.BeltFromDay and look.Belt and day.BodyHex then
		look.Belt = table.clone(look.Belt)
		look.Belt.ColorHex = day.BodyHex
	end
	if rule.Tint and day.BodyHex then
		look.BodyHex = "#" .. Color3.fromHex(look.BodyHex):Lerp(Color3.fromHex(day.BodyHex), rule.Tint.Share):ToHex()
	end
	if rule.DayBand and day.Bands and day.Bands[1] then
		local band = table.clone(day.Bands[1])
		band.ColorHex = rule.DayBand.ColorHex
		band.Glow = rule.DayBand.Glow
		local bands = table.clone(look.Bands or {})
		table.insert(bands, band)
		look.Bands = bands
	end
	if rule.TurnStep then
		look.Turn = (table.find(config.Districts, district) or 1) * rule.TurnStep
	end
	local own = config.DistrictLooks and config.DistrictLooks[district] and config.DistrictLooks[district][kind]
	if rule.Shell and day.BodyHex and not (own and own.BodyHex) then
		look.BodyHex = "#" .. Color3.fromHex(day.BodyHex):Lerp(Color3.fromHex(rule.Shell.MixHex), rule.Shell.Share):ToHex()
	end
	if rule.LumpShare and look.BodyHex then
		look.LumpHex = "#" .. Color3.fromHex(look.BodyHex):Lerp(Color3.fromHex(rule.Shell.MixHex), rule.LumpShare):ToHex()
	end
	return look
end

local function build(m: any, kit: any, id: string, kind: string, look: any, palette: { [string]: string }, folder: Instance): { [string]: any }
	local Kit, config = m.Kit, m.Build
	local shell = config.Shell
	if look.Shape then
		shell = { Width = look.Shape.Width, Height = look.Shape.Height, SinkStuds = config.Shell.SinkStuds }
	end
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
	local body = part({
		Name = "Shell",
		Size = radii * 2,
		CFrame = frame,
		Color = bodyColor,
		Material = (Enum.Material :: any)[look.Material],
		Reflectance = look.Reflectance,
	})
	sphere(body)

	local speckleHex = look.SpeckleHex or (look.Speckle and palette[look.Speckle])
	if speckleHex then
		local speckles = config.Speckles
		local base = vec(speckles.Size) * Vector3.new(look.SpeckleScale or 1, look.SpeckleScale or 1, 1)
		local total = look.SpeckleCount or speckles.Count
		for index = 1, total do
			local pitch = speckles.PitchMin + (speckles.PitchMax - speckles.PitchMin) * (index - 0.5) / total
			local point, normal = Kit.onEllipsoid(frame, radii, index * speckles.YawStep, pitch)
			local scale = 1 - speckles.Shrink * ((index - 1) % 3) / 2
			local at = Kit.onSurface(point, normal, speckles.SinkStuds)
			local arms = if look.Star then { look.Star.TurnDeg, look.Star.TurnDeg + 90 } else { 0 }
			for _, turn in arms do
				local speck = part({
					Name = "Speckle",
					Size = if look.Star
						then Vector3.new(look.Star.Thin * scale, look.Star.Long * scale, speckles.Size[3])
						else base * Vector3.new(scale, scale, 1),
					CFrame = at * CFrame.Angles(0, 0, math.rad(turn)),
					Color = speckleHex,
					Material = if look.SpeckleGlow then Enum.Material.Neon else Enum.Material.SmoothPlastic,
					CastShadow = false,
				})
				sphere(speck)
			end
		end
	end

	for _, belt in look.Belts or (if look.Belt then { look.Belt } else {}) do
		local lift = belt.LiftStuds or 0
		local width = if belt.Fit then radii.X * 2 * math.sqrt(math.max(1 - (lift / radii.Y) ^ 2, 0)) else radii.X * 2
		local reach = width + belt.OverhangStuds * 2
		part({
			Name = "Belt",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(belt.Studs, reach, reach),
			CFrame = frame
				* CFrame.new(0, belt.LiftStuds or 0, 0)
				* CFrame.Angles(math.rad(belt.TiltDeg or 0), 0, 0)
				* CFrame.Angles(0, 0, math.pi / 2),
			Color = belt.ColorHex,
			Material = if belt.Glow then Enum.Material.Neon else Enum.Material.SmoothPlastic,
			Transparency = belt.Transparency or 0,
			CastShadow = false,
		})
	end
	local top = CFrame.new(0, shell.Height - shell.SinkStuds, 0)
	for _, piece in look.Crown or {} do
		local turn = piece.Turn or { 0, 0, 0 }
		local copies = piece.Ring or 1
		for copy = 1, copies do
			local yaw = math.rad((piece.Yaw or 0) + (copy - 1) * 360 / copies)
			local leaf = part({
				Name = "Crown",
				Size = vec(piece.Size),
				CFrame = top
					* CFrame.Angles(0, yaw, 0)
					* CFrame.new(vec(piece.At))
					* CFrame.Angles(math.rad(turn[1]), math.rad(turn[2]), math.rad(turn[3])),
				Color = piece.ColorHex,
				Material = if piece.Glow then Enum.Material.Neon else Enum.Material.SmoothPlastic,
				CastShadow = not piece.Glow,
			})
			if not piece.Block then
				sphere(leaf)
			end
		end
	end
	if look.Skin then
		local skin = part({
			Name = "Skin",
			Size = radii * 2 + Vector3.one * look.Skin.GrowStuds,
			CFrame = frame,
			Color = look.Skin.ColorHex,
			Material = Enum.Material.Neon,
			Transparency = look.Skin.Transparency,
			CastShadow = false,
		})
		sphere(skin)
	end
	for _, lump in look.Lumps or {} do
		local point, normal = Kit.onEllipsoid(frame, radii, lump.Yaw + (look.Turn or 0), lump.Pitch)
		part({
			Name = "Lump",
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * lump.Studs,
			CFrame = CFrame.new(point - normal * lump.Studs * config.LumpSinkShare),
			Color = if look.LumpHex then Kit.color(look.LumpHex) else bodyColor,
			Material = (Enum.Material :: any)[look.Material],
		})
	end
	for _, band in look.Bands or {} do
		for index = 1, band.Count do
			local yaw = (band.YawOffset or 0) + (index - 1) * 360 / band.Count
			local point = Kit.onEllipsoid(frame, radii, yaw, band.Pitch)
			part({
				Name = "Band",
				Shape = Enum.PartType.Ball,
				Size = Vector3.one * band.Studs,
				CFrame = CFrame.new(point),
				Color = band.ColorHex,
				Material = if band.Glow then Enum.Material.Neon else Enum.Material.SmoothPlastic,
				CastShadow = false,
			})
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

	local crackHex = look.CrackHex or (look.Cracks and palette[look.Cracks])
	if crackHex then
		local size = config.CrackStuds
		for _, crack in config.Cracks do
			local yaw, pitch = crack.Yaw + (look.Turn or 0), crack.Pitch
			local from, normal = Kit.onEllipsoid(frame, radii, yaw, pitch)
			for step = 1, crack.Steps do
				local heading = math.rad(crack.Heading + crack.Zig * (if step % 2 == 0 then -1 else 1))
				pitch += config.CrackStepDeg * math.cos(heading)
				yaw += config.CrackStepDeg * math.sin(heading) / math.max(math.cos(math.rad(pitch)), 0.3)
				local to, nextNormal = Kit.onEllipsoid(frame, radii, yaw, pitch)
				local up = (normal + nextNormal).Unit
				local middle = (from + to) / 2 - up * config.CrackSinkStuds
				local width = size[1] * (1 - config.CrackTaper * (step - 1) / math.max(crack.Steps - 1, 1))
				part({
					Name = "Crack",
					Size = Vector3.new(width, size[2], (to - from).Magnitude + width),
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
		local holder: Attachment = fx
		if look.Light.LiftStuds then
			holder = Instance.new("Attachment")
			holder.Name = "LightPoint"
			holder.Position = Vector3.new(0, shell.Height - shell.SinkStuds + look.Light.LiftStuds, 0)
			holder.Parent = root
		end
		local light = Instance.new("PointLight")
		light.Name = "EggLight"
		light.Color = if look.Light.ColorHex then Kit.color(look.Light.ColorHex) else glow
		light.Range = look.Light.Range
		light.Brightness = look.Light.Brightness
		light.Shadows = false
		light.Parent = holder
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
			local keys = {}
			for key, value in shaft.Transparency do
				table.insert(keys, NumberSequenceKeypoint.new((key - 1) / (#shaft.Transparency - 1), value))
			end
			beam.Transparency = NumberSequence.new(keys)
			beam.Width0 = shaft.Width[1]
			beam.Width1 = shaft.Width[2]
			beam.LightEmission = shaft.LightEmission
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
		each[eggId] = build(m, kit, eggId, kind, districtLook(m.Build, id, kind), row.Palette, folder)
	end
	local report = kit:report({ folder })
	report.Step = "district"
	report.District = id
	report.Removed = removed
	report.Each = each
	return report
end

local function premium(m: any)
	local folder = folderOf(m)
	local kit = m.Kit.new(`{BUILDER}:premium`)
	local removed = kit:clear({ folder })
	local each: { [string]: any } = {}
	for eggId, look in m.Build.Premium do
		assert(m.Eggs.ById[eggId], `BuildEggLibrary: no egg {eggId}`)
		each[eggId] = build(m, kit, eggId, m.Eggs.ById[eggId].Kind, look, {}, folder)
	end
	local report = kit:report({ folder })
	report.Step = "premium"
	report.Removed = removed
	report.Each = each
	return report
end

local function steps(ctx: Ctx): { Args }
	local list: { Args } = {}
	for _, id in ctx.load(game.ReplicatedStorage.Source.Shared.Config.EggBuild).Districts do
		table.insert(list, { Step = "district", District = id })
	end
	table.insert(list, { Step = "premium" })
	return list
end

local function run(ctx: Ctx, args: Args?)
	assert(args, "BuildEggLibrary: give a step")
	if args.Step == "premium" then
		return premium(modules(ctx))
	end
	assert(args.District, "BuildEggLibrary: give a district")
	return district(modules(ctx), args.District)
end

return { run = run, steps = steps }

--!strict
-- Builds the effect templates in `ReplicatedStorage.Assets.Vfx` (`05-ART-DIRECTION.md` section 12).
-- Every emitter is built at rate 0; `UI/Vfx` clones a template, sets its color and emits.
type Ctx = { load: (ModuleScript) -> any }

local function color(theme: any, name: string): Color3
	return Color3.fromHex(theme.Color[name])
end

local function range(list: { number }): NumberRange
	return NumberRange.new(list[1], list[2])
end

local function bare(part: BasePart)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
end

local function emitter(parent: Instance, name: string, texture: string): ParticleEmitter
	local particles = Instance.new("ParticleEmitter")
	particles.Name = name
	particles.Texture = texture
	particles.Rate = 0
	particles.LightEmission = 1
	particles.LightInfluence = 0
	particles.Parent = parent
	return particles
end

local function holder(folder: Instance, name: string): Attachment
	local attachment = Instance.new("Attachment")
	attachment.Name = name
	attachment.Parent = folder
	return attachment
end

local function folderOf(name: string): Folder
	local assets = game.ReplicatedStorage:FindFirstChild("Assets")
	if not assets then
		local made = Instance.new("Folder")
		made.Name = "Assets"
		made.Parent = game.ReplicatedStorage
		assets = made
	end
	local old = (assets :: Instance):FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = assets
	return folder
end

local function run(ctx: Ctx): { [string]: any }
	local Shared = game.ReplicatedStorage.Source.Shared
	local Vfx = ctx.load(Shared.Config.Vfx)
	local Theme = ctx.load(Shared.Config.Theme)
	local folder = folderOf(Vfx.Folder)
	local texture: string = Vfx.SparkTexture

	local coin = Vfx.Coin
	local coins = emitter(holder(folder, "Coin"), "Coins", texture)
	coins.Color = ColorSequence.new(color(Theme, coin.Color), color(Theme, coin.Rim))
	coins.Size = NumberSequence.new(coin.SizeStuds, coin.SizeStuds * 0.6)
	coins.Speed = range(coin.Speed)
	coins.Lifetime = range(coin.LifeSeconds)
	coins.SpreadAngle = Vector2.new(coin.SpreadDeg, coin.SpreadDeg)
	coins.LightEmission = coin.LightEmission
	coins.EmissionDirection = Enum.NormalId.Top
	coins.Acceleration = Vector3.new(0, -coin.Gravity, 0)
	coins.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.7, 0), NumberSequenceKeypoint.new(1, 1) })

	local hatch = Vfx.Hatch
	local sparks = emitter(holder(folder, "HatchSparks"), "Sparks", texture)
	sparks.Size = NumberSequence.new(hatch.SparkSize[2], hatch.SparkSize[1] * 0.4)
	sparks.Speed = range(hatch.SparkSpeed)
	sparks.Lifetime = range(hatch.SparkLifeSeconds)
	sparks.SpreadAngle = Vector2.new(180, 180)
	sparks.Drag = hatch.SparkDrag
	sparks.LightEmission = hatch.SparkLightEmission
	sparks.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(hatch.SparkSolidShare, 0), NumberSequenceKeypoint.new(1, 1) })

	local rays = emitter(holder(folder, "HatchRays"), "Rays", texture)
	rays.Size = NumberSequence.new(hatch.RaySize[1], hatch.RaySize[2])
	rays.Squash = NumberSequence.new(hatch.RaySquash)
	rays.Orientation = Enum.ParticleOrientation.VelocityParallel
	rays.Speed = range(hatch.RaySpeed)
	rays.Lifetime = range(hatch.RayLifeSeconds)
	rays.SpreadAngle = Vector2.new(180, 180)
	rays.Drag = hatch.RayDrag
	rays.LightEmission = hatch.SparkLightEmission
	rays.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.6, 0), NumberSequenceKeypoint.new(1, 1) })

	local piece = Instance.new("Part")
	piece.Name = "ConfettiPiece"
	piece.Size = Vector3.new(hatch.ConfettiPieceStuds[1], hatch.ConfettiPieceStuds[2], hatch.ConfettiPieceStuds[3])
	bare(piece)
	piece.Material = Enum.Material.SmoothPlastic
	piece.Parent = folder

	-- A Sun face proud of a SunDeep rim on each side; both share one centre, so one CFrame moves the pair.
	local coinPiece = Instance.new("Model")
	coinPiece.Name = "CoinPiece"
	local thick, across = coin.PieceStuds[1], coin.PieceStuds[2]
	for _, row in { { "Rim", coin.Rim, thick, across }, { "Face", coin.Color, thick * 1.3, across * coin.FaceShare } } do
		local part = Instance.new("Part")
		part.Name = row[1]
		part.Shape = Enum.PartType.Cylinder
		part.Size = Vector3.new(row[3], row[4], row[4])
		bare(part)
		part.Material = Enum.Material.SmoothPlastic
		part.Color = color(Theme, row[2])
		part.Parent = coinPiece
	end
	coinPiece.Parent = folder

	local segment = Instance.new("Part")
	segment.Name = "WaveSegment"
	segment.Size = Vector3.new(hatch.WaveSegmentStuds[2], hatch.WaveSegmentStuds[1], 1)
	bare(segment)
	segment.Parent = folder

	local ring = Instance.new("Part")
	ring.Name = "HatchRing"
	ring.Shape = Enum.PartType.Ball
	ring.Size = Vector3.one * hatch.RingFromStuds
	bare(ring)
	ring.Parent = folder

	local flash = Instance.new("Part")
	flash.Name = "HatchFlash"
	flash.Shape = Enum.PartType.Ball
	flash.Size = Vector3.one
	bare(flash)
	local flashLight = Instance.new("PointLight")
	flashLight.Name = "Light"
	flashLight.Brightness = 0
	flashLight.Shadows = false
	flashLight.Parent = flash
	flash.Parent = folder

	local stars = Vfx.BonkStars
	local starModel = Instance.new("Model")
	starModel.Name = "BonkStars"
	for index = 1, stars.Count do
		local star = Instance.new("Part")
		star.Name = "Star" .. index
		star.Shape = Enum.PartType.Ball
		star.Size = Vector3.one * stars.SizeStuds
		star.Color = color(Theme, stars.Color)
		bare(star)
		star.Parent = starModel
		local glint = emitter(star, "Glint", texture)
		glint.Color = ColorSequence.new(color(Theme, stars.Color))
		glint.Size = NumberSequence.new(stars.GlintStuds, stars.GlintStuds * 0.3)
		glint.Lifetime = NumberRange.new(stars.GlintLifeSeconds)
		glint.Speed = NumberRange.new(0)
		glint.LockedToPart = true
		glint.Rotation = NumberRange.new(0, 90)
		glint.Rate = stars.GlintRate
	end
	starModel.Parent = folder

	local dust = Vfx.Dust
	local puff = emitter(holder(folder, "Dust"), "Dust", dust.Texture)
	puff.Color = ColorSequence.new(color(Theme, dust.Color))
	puff.Size = NumberSequence.new(dust.SizeStuds[1], dust.SizeStuds[2])
	puff.Lifetime = range(dust.LifeSeconds)
	puff.Speed = range(dust.Speed)
	puff.SpreadAngle = Vector2.new(dust.SpreadDeg, dust.SpreadDeg)
	puff.EmissionDirection = Enum.NormalId.Top
	puff.Rotation = NumberRange.new(0, 360)
	puff.LightEmission = 0
	puff.LightInfluence = 1
	puff.Transparency = NumberSequence.new(dust.Transparency, 1)

	local beam = Vfx.SkyBeam
	local beamModel = Instance.new("Model")
	beamModel.Name = "SkyBeam"
	local base = Instance.new("Part")
	base.Name = "Base"
	base.Size = Vector3.one
	base.Transparency = 1
	bare(base)
	base.Parent = beamModel
	beamModel.PrimaryPart = base
	local bottom = Instance.new("Attachment")
	bottom.Name = "Bottom"
	bottom.Parent = base
	local top = Instance.new("Attachment")
	top.Name = "Top"
	top.Position = Vector3.new(0, beam.HeightStuds, 0)
	top.Parent = base
	for _, layer in beam.Layers do
		local made = Instance.new("Beam")
		made.Name = layer.Name
		made.Attachment0 = bottom
		made.Attachment1 = top
		made.Width0 = layer.WidthStuds
		made.Width1 = layer.WidthStuds * beam.TopWidthShare
		made.FaceCamera = true
		made.LightEmission = beam.LightEmission
		made.LightInfluence = 0
		made.Segments = beam.Segments
		made.Texture = ""
		made.Transparency = NumberSequence.new(1)
		made.Enabled = false
		made:SetAttribute("Shown", layer.Transparency)
		made:SetAttribute("Paint", layer.Color or "")
		made.Parent = base
	end
	local motes = emitter(bottom, "Motes", texture)
	motes.Size = NumberSequence.new(beam.MoteSize[1], beam.MoteSize[2])
	motes.Speed = range(beam.MoteSpeed)
	motes.Lifetime = range(beam.MoteLifeSeconds)
	motes.SpreadAngle = Vector2.new(beam.MoteSpreadDeg, beam.MoteSpreadDeg)
	motes.EmissionDirection = Enum.NormalId.Top
	motes.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.7, 0.2), NumberSequenceKeypoint.new(1, 1) })
	local footLight = Instance.new("PointLight")
	footLight.Name = "Light"
	footLight.Range = beam.LightRangeStuds
	footLight.Brightness = 0
	footLight.Shadows = false
	footLight.Parent = base
	beamModel.Parent = folder

	local count = 0
	for _ in folder:GetDescendants() do
		count += 1
	end
	return { Templates = #folder:GetChildren(), Instances = count }
end

return { run = run }

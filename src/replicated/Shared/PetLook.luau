--!strict
local Shared = script.Parent
local PetBuild = require(Shared.Config.PetBuild) :: any
local Finishes = require(Shared.Config.Finishes) :: any
local Theme = require(Shared.Config.Theme) :: any

local PetLook = {}

local FINISH_FX = "FinishFx"
local GLOW = "Glow"
PetLook.GlintName = "Glint"

function PetLook.scale(sizeId: string): number
	for _, row in Finishes.Sizes do
		if row.Id == sizeId then
			return row.Scale
		end
	end
	error(`PetLook: no size {sizeId}`, 0)
end

local function toned(model: Model): { BasePart }
	local list: { BasePart } = {}
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") and item:GetAttribute("Tone") then
			table.insert(list, item)
		end
	end
	return list
end

local function hex(value: string): Color3
	return Color3.fromHex(if string.sub(value, 1, 1) == "#" then value else Theme.Color[value])
end

-- One hue band runs along the body and slides with time; glowing parts take a richer cut of it, every other tone a paler one.
function PetLook.hue(tone: string, share: number, seconds: number): Color3
	local rainbow = PetBuild.FinishLooks.Rainbow
	local hue = (seconds / rainbow.CycleSeconds + share * rainbow.Spread) % 1
	local glow = tone == GLOW
	local color = Color3.fromHSV(hue, if glow then rainbow.GlowSaturation else rainbow.Saturation, if glow then rainbow.GlowValue else rainbow.Value)
	if glow then
		return color
	end
	return color:Lerp(hex("Paper"), if tone == "Body" then rainbow.BodyLift else rainbow.PatternLift)
end

function PetLook.tint(model: Model, seconds: number)
	local rainbow = PetBuild.FinishLooks.Rainbow
	local pivot = model:GetPivot()
	local height = (model:GetAttribute("Height") :: number? or PetBuild.HeightStuds) * model:GetScale()
	local reach = model:GetAttribute("RainbowReach") :: number?
	if not reach then
		local measured: number = model:GetExtentsSize().Magnitude / 2
		model:SetAttribute("RainbowReach", measured)
		reach = measured
	end
	local axis = (pivot.LookVector * rainbow.Axis.Forward + pivot.UpVector * rainbow.Axis.Up).Unit
	local center = pivot.Position + pivot.UpVector * (height / 2)
	for _, part in toned(model) do
		local share = math.clamp(0.5 + (part.Position - center):Dot(axis) / (2 * (reach :: number)), 0, 1)
		local tone = if part.Material == Enum.Material.Neon then GLOW else part:GetAttribute("Tone") :: string
		local kept = rainbow.KeepTones[tone]
		part.Color = if kept then hex(kept) else PetLook.hue(tone, share, seconds)
	end
	local root = model.PrimaryPart
	local glow = root and root:FindFirstChild(FINISH_FX)
	if glow and glow:IsA("PointLight") and rainbow.Light and rainbow.Light.FollowHue then
		glow.Color = PetLook.hue("Body", 0.5, seconds)
	end
end

local function light(model: Model, config: any)
	local root = model.PrimaryPart
	if not root then
		return
	end
	local glow = Instance.new("PointLight")
	glow.Name = FINISH_FX
	glow.Color = hex(config.Color)
	glow.Brightness = config.Brightness
	glow.Range = config.Range * model:GetScale()
	glow.Shadows = false
	glow.Parent = root
end

local function sparkle(model: Model, look: any, scale: number)
	local root = model.PrimaryPart
	local fx = root and root:FindFirstChild("Fx")
	if not fx then
		return
	end
	local config = PetBuild.Sparkles
	local particles = Instance.new("ParticleEmitter")
	particles.Name = FINISH_FX
	particles.Texture = config.Texture
	if look.Sparkle == "Rainbow" then
		local keys = {}
		local count = PetBuild.RainbowKeys
		for index = 0, count - 1 do
			table.insert(keys, ColorSequenceKeypoint.new(index / (count - 1), Color3.fromHSV(index / count, look.Saturation, look.Value)))
		end
		particles.Color = ColorSequence.new(keys)
	else
		particles.Color = ColorSequence.new(hex(look.Sparkle))
	end
	particles.Rate = look.SparkleRate or config.Rate
	particles.Lifetime = NumberRange.new(config.Lifetime[1], config.Lifetime[2])
	particles.Speed = NumberRange.new(config.Speed[1], config.Speed[2])
	particles.Size = NumberSequence.new((look.SparkleStuds or config.Size[1]) * scale, config.Size[2])
	particles.SpreadAngle = Vector2.new(look.SparkleSpread, look.SparkleSpread)
	particles.Transparency = NumberSequence.new(0, 1)
	particles.LightEmission = look.SparkleGlow or PetBuild.ParticleLightEmission
	particles.Parent = fx
end

local function lift(model: Model, config: any)
	local highlight = Instance.new("Highlight")
	highlight.Name = FINISH_FX
	highlight.FillColor = hex(config.Fill)
	highlight.FillTransparency = config.FillTransparency
	highlight.OutlineColor = hex(config.Outline)
	highlight.OutlineTransparency = config.OutlineTransparency
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.Adornee = model
	highlight.Parent = model
end

-- Small bright dots on the upper front of the biggest pieces, so a still frame reads as cut stone.
local function glints(model: Model, config: any, scale: number)
	local parts = toned(model)
	table.sort(parts, function(a: BasePart, b: BasePart)
		return a.Size.Magnitude > b.Size.Magnitude
	end)
	local direction = Vector3.new(config.Direction[1], config.Direction[2], config.Direction[3]).Unit
	local color = hex(config.Color)
	for index = 1, math.min(config.Count, #parts) do
		local part = parts[index]
		local glint = Instance.new("Part")
		glint.Name = PetLook.GlintName
		glint.Shape = Enum.PartType.Ball
		glint.Size = Vector3.one * config.Studs * scale
		glint.CFrame = CFrame.new(part.CFrame * (direction * part.Size / 2))
		glint.Color = color
		glint.Material = Enum.Material.Neon
		glint.Anchored = true
		glint.CanCollide = false
		glint.CanQuery = false
		glint.CanTouch = false
		glint.CastShadow = false
		glint.Parent = model
	end
end

-- A fan of stretched, turned cubes across the top of the biggest piece reads as a crystal cluster from the front.
local function crystals(model: Model, config: any, scale: number)
	local parts = toned(model)
	table.sort(parts, function(a: BasePart, b: BasePart)
		return a.Size.Magnitude > b.Size.Magnitude
	end)
	local base = parts[1]
	if not base then
		return
	end
	local color = hex(config.Color)
	local count: number = config.Count
	for index = 1, count do
		local offset = index - (count + 1) / 2
		local share = 1 - math.abs(offset) / math.max(count / 2, 1)
		local side = (config.Studs[1] + (config.Studs[2] - config.Studs[1]) * share) * scale
		local seat = base.CFrame * CFrame.new(offset * base.Size.X * config.SideShare, base.Size.Y / 2 * config.TopShare, base.Size.Z / 2 * config.BackShare)
		local crystal = Instance.new("Part")
		crystal.Name = "Crystal"
		crystal.Size = Vector3.new(side, side * config.Stretch, side)
		crystal.CFrame = seat * CFrame.Angles(math.rad(config.TiltBackDeg), 0, math.rad(-offset * config.FanDeg)) * CFrame.new(0, side * config.LiftShare, 0) * CFrame.Angles(0, math.rad(45), 0)
		crystal.Color = color
		crystal.Material = (Enum.Material :: any)[config.Material]
		crystal.Anchored = true
		crystal.CanCollide = false
		crystal.CanQuery = false
		crystal.CanTouch = false
		crystal.CastShadow = false
		crystal.Parent = model
	end
end

-- Call once on a fresh clone of a template.
function PetLook.apply(model: Model, finish: string, size: string)
	local scale = PetLook.scale(size)
	if scale ~= 1 then
		model:ScaleTo(scale)
	end
	model:SetAttribute("Finish", finish)
	model:SetAttribute("Size", size)
	local look = PetBuild.FinishLooks[finish]
	if not look then
		return
	end
	if look.TintAll then
		for _, item in model:GetDescendants() do
			local role = item:GetAttribute("Role")
			if item:IsA("BasePart") and role and not look.KeepRoles[role] and not item:GetAttribute("Tone") and not item:GetAttribute("Fx") and item.Material ~= Enum.Material.Neon then
				item:SetAttribute("Tone", look.TintTone or "Accent")
			end
		end
	end
	for _, part in toned(model) do
		local tone = part:GetAttribute("Tone") :: string
		if look[tone] then
			part.Color = Color3.fromHex(look[tone])
		end
		if part.Material ~= Enum.Material.Neon then
			part.Material = if look.GlowTones and look.GlowTones[tone] then Enum.Material.Neon else (Enum.Material :: any)[look.Material]
			part.Reflectance = look.Reflectance
			part.Transparency = look.Transparency or 0
		end
	end
	if look.Glow then
		local glow = hex(look.Glow)
		for _, item in model:GetDescendants() do
			if item:IsA("BasePart") and item.Material == Enum.Material.Neon and not item:GetAttribute("Fx") then
				item.Color = glow
			end
		end
	end
	if finish == "Rainbow" then
		PetLook.tint(model, 0)
	end
	if look.Sparkle then
		sparkle(model, look, scale)
	end
	if look.Glints then
		glints(model, look.Glints, scale)
	end
	if look.Light then
		light(model, look.Light)
	end
	if look.Lift then
		lift(model, look.Lift)
	end
	if look.Crystals then
		crystals(model, look.Crystals, scale)
	end
end

-- Call after apply on a model that will draw inside a ViewportFrame.
function PetLook.forViewport(model: Model)
	local look = PetBuild.FinishLooks[model:GetAttribute("Finish") :: string]
	local viewport = look and look.Viewport
	if not viewport then
		return
	end
	local material = (Enum.Material :: any)[viewport.Material]
	for _, part in toned(model) do
		if part.Material ~= Enum.Material.Neon then
			part.Material = material
		end
	end
end

return PetLook

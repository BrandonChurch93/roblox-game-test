--!strict
local Shared = script.Parent
local PetBuild = require(Shared.Config.PetBuild) :: any
local Finishes = require(Shared.Config.Finishes) :: any

local PetLook = {}

local FINISH_FX = "FinishFx"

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

function PetLook.hue(tone: string, seconds: number): Color3
	local rainbow = PetBuild.FinishLooks.Rainbow
	local shift = if tone == "Accent" then rainbow.AccentShift elseif tone == "Belly" then rainbow.BellyShift else 0
	return Color3.fromHSV((seconds / rainbow.CycleSeconds + shift) % 1, rainbow.Saturation, rainbow.Value)
end

function PetLook.tint(model: Model, seconds: number)
	for _, part in toned(model) do
		part.Color = PetLook.hue(part:GetAttribute("Tone") :: string, seconds)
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
	if finish == "Rainbow" then
		PetLook.tint(model, 0)
		return
	end
	local look = PetBuild.FinishLooks[finish]
	if not look then
		return
	end
	for _, part in toned(model) do
		part.Color = Color3.fromHex(look[part:GetAttribute("Tone") :: string])
		if look.Reflectance then
			part.Reflectance = look.Reflectance
		end
		if look.Material and part.Material ~= Enum.Material.Neon then
			part.Material = (Enum.Material :: any)[look.Material]
			part.Transparency = look.Transparency
		end
	end
	if look.Sparkle then
		local root = model.PrimaryPart
		local fx = root and root:FindFirstChild("Fx")
		if fx then
			local config = PetBuild.Sparkles
			local particles = Instance.new("ParticleEmitter")
			particles.Name = FINISH_FX
			particles.Texture = config.Texture
			particles.Color = ColorSequence.new(Color3.fromHex(look.Sparkle))
			particles.Rate = config.Rate
			particles.Lifetime = NumberRange.new(config.Lifetime[1], config.Lifetime[2])
			particles.Speed = NumberRange.new(config.Speed[1], config.Speed[2])
			particles.Size = NumberSequence.new(config.Size[1] * scale, config.Size[2])
			particles.SpreadAngle = Vector2.new(look.SparkleSpread, look.SparkleSpread)
			particles.Transparency = NumberSequence.new(0, 1)
			particles.LightEmission = PetBuild.ParticleLightEmission
			particles.Parent = fx
		end
	end
end

return PetLook

--!strict
local Shared = script.Parent
local PetBuild = require(Shared.Config.PetBuild) :: any
local Finishes = require(Shared.Config.Finishes) :: any
local Theme = require(Shared.Config.Theme) :: any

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

local function hex(value: string): Color3
	return Color3.fromHex(if string.sub(value, 1, 1) == "#" then value else Theme.Color[value])
end

-- One hue band runs up the whole body and slides with time; bellies keep a paler cut of it.
function PetLook.hue(tone: string, heightShare: number, seconds: number): Color3
	local rainbow = PetBuild.FinishLooks.Rainbow
	local hue = (seconds / rainbow.CycleSeconds + heightShare * rainbow.Spread) % 1
	local saturation = if tone == "Belly" then rainbow.BellySaturation else rainbow.Saturation
	return Color3.fromHSV(hue, saturation, rainbow.Value)
end

function PetLook.tint(model: Model, seconds: number)
	local base = model:GetPivot().Y
	local height = (model:GetAttribute("Height") :: number? or PetBuild.HeightStuds) * model:GetScale()
	for _, part in toned(model) do
		local share = math.clamp((part.Position.Y - base) / height, 0, 1)
		part.Color = PetLook.hue(part:GetAttribute("Tone") :: string, share, seconds)
	end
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
	particles.Size = NumberSequence.new(config.Size[1] * scale, config.Size[2])
	particles.SpreadAngle = Vector2.new(look.SparkleSpread, look.SparkleSpread)
	particles.Transparency = NumberSequence.new(0, 1)
	particles.LightEmission = PetBuild.ParticleLightEmission
	particles.Parent = fx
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
		glint.Name = "Glint"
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
				item:SetAttribute("Tone", "Accent")
			end
		end
	end
	for _, part in toned(model) do
		local tone = part:GetAttribute("Tone") :: string
		if look[tone] then
			part.Color = Color3.fromHex(look[tone])
		end
		if part.Material ~= Enum.Material.Neon then
			part.Material = (Enum.Material :: any)[look.Material]
			part.Reflectance = look.Reflectance
			part.Transparency = look.Transparency or 0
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
end

return PetLook

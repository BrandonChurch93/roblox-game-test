--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local VfxConfig = require(Shared.Config.Vfx) :: any
local Motion = require(script.Parent.Motion)
local Theme = require(script.Parent.Theme)

local AuraFx = {}

local CONFIG = VfxConfig.Auras
local HOLDER = "AuraLoop"

function AuraFx.key(auras: any): string
	if type(auras) ~= "table" then
		return ""
	end
	return table.concat(auras, ",")
end

local function textureOf(look: any): string
	return if look.Texture == "Soft" then CONFIG.SoftTexture else VfxConfig.SparkTexture
end

-- One emitter per aura held, at the body's center, sized to the pet so a small pet and a big one read alike.
function AuraFx.attach(model: Model, auras: any): Attachment?
	if type(auras) ~= "table" or #auras == 0 then
		return nil
	end
	local root = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	if not root then
		return nil
	end
	local box, size = model:GetBoundingBox()
	local reach = math.max(size.X, size.Y, size.Z)
	local share = if Motion.isReduced() then VfxConfig.Weather.ReducedShare else 1
	local holder = Instance.new("Attachment")
	holder.Name = HOLDER
	holder.Parent = root
	holder.WorldPosition = box.Position
	for _, auraId in auras do
		local look = CONFIG[auraId]
		if type(look) ~= "table" then
			continue
		end
		local emitter = Instance.new("ParticleEmitter")
		emitter.Name = auraId
		emitter.Texture = textureOf(look)
		emitter.Color = ColorSequence.new(Theme.color(look.Colors[1]), Theme.color(look.Colors[2]))
		emitter.Size = NumberSequence.new(look.SizeShare[1] * reach, look.SizeShare[2] * reach)
		emitter.Transparency = NumberSequence.new(look.Transparency[1], look.Transparency[2])
		emitter.Lifetime = NumberRange.new(look.LifeSeconds[1], look.LifeSeconds[2])
		emitter.Speed = NumberRange.new(look.Speed[1] * reach, look.Speed[2] * reach)
		emitter.SpreadAngle = Vector2.new(180, 180)
		emitter.Acceleration = Vector3.yAxis * look.Lift * reach
		emitter.Drag = CONFIG.DragSeconds
		emitter.LightEmission = look.LightEmission
		emitter.LightInfluence = 0
		emitter.Rotation = NumberRange.new(0, 360)
		emitter.RotSpeed = NumberRange.new(-CONFIG.SpinDeg, CONFIG.SpinDeg)
		emitter.Rate = look.Rate * share
		emitter.Parent = holder
	end
	return holder
end

return AuraFx

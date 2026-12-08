--!strict
-- Puts a saved tune on a car model: paint and finish, rims, underglow, and the horn and trail names the client reads.
-- The server calls it on a spawned car and the Tune screen on its preview, so both show the same car.
local CollectionService = game:GetService("CollectionService")

local Shared = script.Parent
local Cosmetics = require(Shared.Config.VehicleCosmetics) :: any
local Looks = require(Shared.Config.VehicleLooks) :: any
local Types = require(Shared.Types)
local VehiclePaint = require(Shared.VehiclePaint)

local VehicleTune = {}

local NAMES = Looks.Parts
local RIM = Looks.RimBuild
local GLOW = Looks.Underglow
local BASE_COLOR = "TuneBaseColor"
local BASE_SEEN = "TuneBaseSeen"

function VehicleTune.paintHex(name: string?): string?
	for _, row in Cosmetics.PaintColors do
		if row.Name == name then
			return row.Color
		end
	end
	return nil
end

-- A tuned part keeps the look it was built with, so switching back to stock restores the car's own hub colors.
local function remember(part: BasePart)
	if not part:GetAttribute(BASE_SEEN) then
		part:SetAttribute(BASE_SEEN, true)
		part:SetAttribute(BASE_COLOR, part.Color)
	end
	part.Color = part:GetAttribute(BASE_COLOR) :: Color3
	part.Material = Enum.Material.SmoothPlastic
	part.Reflectance = 0
	part.Transparency = 0
end

local function attach(part: BasePart, to: BasePart, parent: Instance)
	part.Anchored = to.Anchored
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = to
	weld.Part1 = part
	weld.Parent = part
	part.Parent = parent
end

local function rims(model: Model, id: string, paint: Color3)
	local style = Looks.RimStyles[id] or Looks.RimStyles.stock
	local chassis = model.PrimaryPart
	for _, key in Looks.WheelKeys do
		local wheel = model:FindFirstChild(string.format(NAMES.Wheel, key))
		if not (wheel and wheel:IsA("Model")) then
			continue
		end
		local tire = wheel.PrimaryPart
		local rim = wheel:FindFirstChild(NAMES.Rim)
		local hub = wheel:FindFirstChild(NAMES.Hub)
		local ring = wheel:FindFirstChild(RIM.HubRingName)
		if not (tire and rim and rim:IsA("BasePart")) then
			continue
		end
		local old = wheel:FindFirstChild(RIM.FolderName)
		if old then
			old:Destroy()
		end
		remember(rim)
		if hub and hub:IsA("BasePart") then
			remember(hub)
			if style.HubColor then
				hub.Color = Color3.fromHex(style.HubColor)
				hub.Material = (Enum.Material :: any)[style.Material or "SmoothPlastic"]
				hub.Reflectance = style.Reflectance or 0
			end
		end
		if ring and ring:IsA("BasePart") then
			remember(ring)
			if style.HubRing then
				ring.Color = Color3.fromHex(style.HubRing)
			end
			if style.Spokes or style.Bars then
				ring.Transparency = 1
			end
		end
		if style.FacePaint then
			rim.Color = paint
		elseif style.Face then
			rim.Color = Color3.fromHex(style.Face)
		end
		if not (style.Spokes or style.Bars) and style.Reflectance then
			rim.Reflectance = style.Reflectance
		end
		if not (style.Spokes or style.Bars) then
			continue
		end

		local d = tire.Size.Y
		local side = if chassis then math.sign(chassis.CFrame:PointToObjectSpace(tire.Position).X) else 1
		local face = tire.CFrame * CFrame.new((if side == 0 then 1 else side) * (tire.Size.X / 2 + RIM.SpokeLiftStuds), 0, 0)
		local reach = rim.Size.Y / 2
		local color = Color3.fromHex(style.Color or Looks.Colors.Rim)
		local material = (Enum.Material :: any)[style.Material or "SmoothPlastic"]
		local folder = Instance.new("Folder")
		folder.Name = RIM.FolderName
		local function spoke(length: number, frame: CFrame)
			local part = Instance.new("Part")
			part.Name = "Spoke"
			part.Size = Vector3.new(RIM.SpokeThickStuds, length, d * style.Width)
			part.CFrame = frame
			part.Color = color
			part.Material = material
			part.Reflectance = style.Reflectance or 0
			attach(part, tire, folder)
		end
		if style.Spokes then
			local offset = (style.OffsetShare or 0) * d * style.Width
			local tilt = math.rad(style.TiltDegrees or 0)
			for index = 0, style.Spokes - 1 do
				local angle = 2 * math.pi * index / style.Spokes
				spoke(reach, face * CFrame.Angles(angle, 0, 0) * CFrame.new(0, reach / 2, offset) * CFrame.Angles(tilt, 0, 0))
			end
		else
			for index = 0, style.Bars - 1 do
				spoke(2 * reach, face * CFrame.Angles(math.pi * index / style.Bars, 0, 0))
			end
		end
		folder.Parent = wheel
	end
end

local function underglow(model: Model, id: string)
	local old = model:FindFirstChild(GLOW.FolderName)
	if old then
		old:Destroy()
	end
	local body = model:FindFirstChild(NAMES.Body)
	local point = body and body:FindFirstChild(NAMES.Underglow)
	local oldLight = point and point:FindFirstChild(GLOW.LightName)
	if oldLight then
		oldLight:Destroy()
	end
	local hex: string? = GLOW.Colors[id]
	local rainbow = id == GLOW.Rainbow
	local chassis = model.PrimaryPart
	if not (hex or rainbow) or not (body and body:IsA("BasePart") and point and point:IsA("Attachment") and chassis) then
		return
	end
	local color = if hex then Color3.fromHex(hex) else Color3.fromHSV(0, 0.7, 1)
	local light = Instance.new("PointLight")
	light.Name = GLOW.LightName
	light.Range = GLOW.LightRange
	light.Brightness = GLOW.LightBrightness
	light.Color = color
	light.Parent = point
	local folder = Instance.new("Folder")
	folder.Name = GLOW.FolderName
	local wheel = model:FindFirstChild(string.format(NAMES.Wheel, Looks.WheelKeys[1]))
	local tire = wheel and wheel:IsA("Model") and wheel.PrimaryPart
	if tire then
		local pool = Instance.new("Part")
		pool.Name = "Pool"
		pool.Size = Vector3.new(chassis.Size.X * GLOW.Pool.WidthShare, GLOW.Pool.Studs, chassis.Size.Z * GLOW.Pool.LengthShare)
		pool.CFrame = body.CFrame * CFrame.new(0, -tire.Size.Y / 2 + GLOW.Pool.LiftStuds, 0)
		pool.Color = color
		pool.Material = Enum.Material.Neon
		pool.Transparency = GLOW.Pool.Transparency
		pool.CastShadow = false
		attach(pool, body, folder)
		if rainbow then
			CollectionService:AddTag(pool, GLOW.RainbowTag)
		end
	end
	for _, side in { -1, 1 } do
		local strip = Instance.new("Part")
		strip.Name = "Strip"
		strip.Size = Vector3.new(GLOW.StripStuds[1], GLOW.StripStuds[2], chassis.Size.Z * GLOW.StripLengthShare)
		strip.CFrame = body.CFrame * CFrame.new(side * chassis.Size.X / 2 * GLOW.StripWidthShare, point.Position.Y - GLOW.StripDropStuds, 0)
		strip.Color = color
		strip.Material = Enum.Material.Neon
		strip.CastShadow = false
		attach(strip, body, folder)
		if rainbow then
			CollectionService:AddTag(strip, GLOW.RainbowTag)
		end
	end
	if rainbow then
		CollectionService:AddTag(light, GLOW.RainbowTag)
	end
	folder.Parent = model
end

function VehicleTune.apply(model: Model, id: string, look: Types.VehicleLook?)
	local row = Looks.Cars[id]
	if not row then
		return
	end
	local hex = (look and VehicleTune.paintHex(look.Paint)) or VehicleTune.paintHex(row.Paint) or Looks.Colors.Rim
	local finish = (look and Looks.Finishes[look.Finish]) or Looks.Finishes.gloss
	VehiclePaint.apply(model, { Color = hex, Finish = finish, Accent = row.Accent }, Looks)
	rims(model, if look then look.Rims else "stock", Color3.fromHex(hex))
	underglow(model, if look then look.Underglow else "none")
	model:SetAttribute(Looks.TuneAttributes.Horn, if look then look.Horn else nil)
	model:SetAttribute(Looks.TuneAttributes.Trail, if look then look.Trail else nil)
end

return VehicleTune

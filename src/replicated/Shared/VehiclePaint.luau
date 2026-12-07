--!strict
-- Paints a car model from data. Pure: the caller passes the Config rows, so the generators and the game share it.
local VehiclePaint = {}

export type Look = { Color: string, Finish: { [string]: any }, Accent: string }

local function shifted(color: Color3, hue: number, value: number): Color3
	local h, s, v = color:ToHSV()
	return Color3.fromHSV((h + hue) % 1, s, math.clamp(v + value, 0, 1))
end

function VehiclePaint.apply(model: Model, look: Look, looks: any)
	local finish = look.Finish
	local raw = Color3.fromHex(look.Color)
	local base = raw
	local accent = Color3.fromHex(look.Accent)
	if finish.Lighten then
		base = base:Lerp(Color3.fromHex(looks.Colors.Rim), finish.Lighten)
	end
	if finish.Darken then
		base = base:Lerp(Color3.fromHex(looks.Colors.Trim), finish.Darken)
	end
	if finish.Desaturate then
		local h, s, v = base:ToHSV()
		base = Color3.fromHSV(h, s * (1 - finish.Desaturate), v)
	end
	local material = (Enum.Material :: any)[finish.Material]
	local paint = model:FindFirstChild(looks.Groups.Paint)
	if paint then
		local parts = {}
		for _, part in paint:GetDescendants() do
			if part:IsA("BasePart") then
				table.insert(parts, part)
			end
		end
		local toned: { [string]: boolean } = {}
		for _, name in finish.ToneParts or {} do
			toned[name] = true
		end
		local tone = if finish.ShiftHue then shifted(base, finish.ShiftHue, finish.ShiftValue) else base
		for _, part in parts do
			part.Color = if toned[part.Name] then tone else base
			part.Material = material
			part.Reflectance = finish.Reflectance
		end
	end
	local accents = model:FindFirstChild(looks.Groups.Accent)
	if accents then
		for _, part in accents:GetDescendants() do
			if part:IsA("BasePart") then
				if finish.NeonAccent then
					-- Neon trim glows in the paint's own color over the darkened body.
					part.Color = raw
					part.Material = Enum.Material.Neon
					part.Reflectance = 0
				elseif finish.ChromeAccent then
					part.Color = Color3.fromHex(looks.Colors.Rim)
					part.Material = (Enum.Material :: any)[finish.Material]
					part.Reflectance = finish.Reflectance
				else
					part.Color = accent
					part.Material = Enum.Material.SmoothPlastic
					part.Reflectance = 0
				end
			end
		end
	end
end

return VehiclePaint

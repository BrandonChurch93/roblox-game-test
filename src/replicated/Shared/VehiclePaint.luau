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
	local base = Color3.fromHex(look.Color)
	local accent = Color3.fromHex(look.Accent)
	if finish.Lighten then
		base = base:Lerp(Color3.fromHex(looks.Colors.Rim), finish.Lighten)
	end
	if finish.Darken then
		base = base:Lerp(Color3.fromHex(looks.Colors.Trim), finish.Darken)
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
		table.sort(parts, function(a, b)
			return a.Position.Z < b.Position.Z
		end)
		for index, part in parts do
			local color = base
			if finish.ShiftHue then
				local t = if #parts > 1 then (index - 1) / (#parts - 1) else 0
				color = shifted(base, finish.ShiftHue * t, finish.ShiftValue * t)
			end
			part.Color = color
			part.Material = material
			part.Reflectance = finish.Reflectance
		end
	end
	local accents = model:FindFirstChild(looks.Groups.Accent)
	if accents then
		for _, part in accents:GetDescendants() do
			if part:IsA("BasePart") then
				part.Color = accent
				part.Material = if finish.NeonAccent then Enum.Material.Neon else Enum.Material.SmoothPlastic
			end
		end
	end
end

return VehiclePaint

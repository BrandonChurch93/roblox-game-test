--!strict
-- Home paint: palette ids to colors, and painting a home model's `Paint` parts. Takes the palette from the caller.
local HomePaint = {}

export type Colors = { Wall: string, Trim: string, Roof: string }

function HomePaint.colors(palette: any, wallId: string, trimId: string): Colors?
	local wall: string?, trim: string?, roof: string? = nil, nil, nil
	for _, row in palette.Walls do
		if row.Id == wallId then
			wall = row.Hex
		end
	end
	for _, row in palette.Trims do
		if row.Id == trimId then
			trim = row.Hex
			roof = row.Roof
		end
	end
	if wall and trim and roof then
		return { Wall = wall, Trim = trim, Roof = roof }
	end
	return nil
end

-- The owner's chosen paint when both ids are valid, otherwise the tier's default.
function HomePaint.forTier(palette: any, tier: number, wallId: string?, trimId: string?): Colors
	local chosen = if wallId and trimId then HomePaint.colors(palette, wallId, trimId) else nil
	if chosen then
		return chosen
	end
	local default = palette.TierDefaults[tier] or palette.TierDefaults[1]
	local colors = HomePaint.colors(palette, default.Wall, default.Trim)
	assert(colors, `HomePaint: tier {tier} has no default paint`)
	return colors
end

-- A Designer style's colors in the paint slots' shape, or nil for an unknown id.
function HomePaint.styleColors(palette: any, styleId: string): Colors?
	local style = palette.Styles[styleId]
	if not style then
		return nil
	end
	return { Wall = style.Wall.Hex, Trim = style.Trim.Hex, Roof = style.Roof.Hex }
end

-- Sets a style's materials on the house body's paint parts; the kept models (stands, pads and the like) stay as built.
function HomePaint.applyMaterials(model: Instance, palette: any, styleId: string): number
	local style = palette.Styles[styleId]
	if not style then
		return 0
	end
	local changed = 0
	for _, part in model:GetDescendants() do
		local slot = part:GetAttribute("Paint")
		if not slot or not part:IsA("BasePart") then
			continue
		end
		local holder = part:FindFirstAncestorWhichIsA("Model")
		while holder and holder ~= model and not table.find(palette.StyleKeep, holder.Name) do
			holder = holder:FindFirstAncestorWhichIsA("Model")
		end
		local look = style[slot]
		if holder == model and look then
			part.Material = (Enum.Material :: any)[look.Material]
			changed += 1
		end
	end
	return changed
end

function HomePaint.apply(model: Instance, colors: Colors): number
	local painted = 0
	for _, part in model:GetDescendants() do
		local slot = part:GetAttribute("Paint")
		if slot and part:IsA("BasePart") then
			local hex = (colors :: any)[slot]
			if hex then
				part.Color = Color3.fromHex(hex)
				painted += 1
			end
		end
	end
	return painted
end

-- Furniture parts carry a `Theme` role; a role whose value names a paint slot follows the owner's paint.
function HomePaint.applyDecor(model: Instance, theme: { [string]: string }, colors: Colors): number
	local painted = 0
	for _, part in model:GetDescendants() do
		local role = part:GetAttribute("Theme")
		if role and part:IsA("BasePart") then
			local value = theme[role]
			local hex = if value then ((colors :: any)[value] or value) else nil
			if hex then
				part.Color = Color3.fromHex(hex)
				painted += 1
			end
		end
	end
	return painted
end

return HomePaint

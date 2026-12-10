--!strict
-- Resolves a guardian kind to its full spec. A variant names a Base and a Scale: its joints, pieces and the
-- stud lengths of its motion are the base's, scaled; anything else it sets replaces the base's value.
-- RaiseStuds lifts a guardian's joints and pieces: scaled down, a floating guardian sank toward the ground.
-- A guardian with no Base may set it too, and its variants inherit the lift, scaled.
-- JointScales grows the pieces of a joint around its pivot: a straight half size copy read as a small adult, not a baby.
-- A variant's Colors replace the base's colors of the same name only.
local GuardianSpecs = {}

-- AddPieces are a variant's own pieces, in its final frame (after scale, lift and growth), added to the base's.
local VARIANT_KEYS = { Base = true, Scale = true, RaiseStuds = true, JointScales = true, AddPieces = true }

local function around(point: { number }?, pivot: { number }, grow: number): { number }?
	if not point then
		return nil
	end
	return {
		pivot[1] + (point[1] - pivot[1]) * grow,
		pivot[2] + (point[2] - pivot[2]) * grow,
		pivot[3] + (point[3] - pivot[3]) * grow,
	}
end

local MOTION_STUDS = { "BobStuds", "CrouchStuds", "HopStuds", "LiftStuds" }

local cache: { [any]: { [string]: any } } = {}

local function scaled(list: { number }?, scale: number, raise: number?): { number }?
	if not list then
		return nil
	end
	local out = table.create(#list)
	for index, value in list do
		out[index] = value * scale
	end
	if raise and out[2] then
		out[2] += raise
	end
	return out
end

local function scaleMotion(motion: { [string]: any }, scale: number): { [string]: any }
	local out = {}
	for key, value in motion do
		if type(value) == "table" then
			local row = table.clone(value)
			for _, name in MOTION_STUDS do
				if type(row[name]) == "number" then
					row[name] *= scale
				end
			end
			out[key] = row
		else
			out[key] = value
		end
	end
	return out
end

local function build(guardians: { [string]: any }, kind: string): { [string]: any }?
	local row = guardians[kind]
	if not row then
		return nil
	end
	local base: { [string]: any }
	if row.Base then
		base = build(guardians, row.Base)
		if not base then
			return nil
		end
	elseif row.RaiseStuds then
		base = row
	else
		return row
	end
	local scale = row.Scale or 1
	local raise = row.RaiseStuds
	local spec = table.clone(base)
	for key in VARIANT_KEYS do
		spec[key] = nil
	end
	local joints = {}
	for name, joint in base.Joints do
		local copy = table.clone(joint)
		copy.Pivot = scaled(joint.Pivot, scale, raise)
		joints[name] = copy
	end
	-- A grown joint carries its child joints with it (the jaw grows with the head), around the grown joint's pivot.
	local function growthOf(name: string): (number?, { number }?)
		local current: string? = name
		while current do
			local grow = row.JointScales and row.JointScales[current]
			if grow then
				return grow, joints[current].Pivot
			end
			current = base.Joints[current] and base.Joints[current].Parent
		end
		return nil, nil
	end
	local moved = {}
	for name, joint in joints do
		local parent = base.Joints[name].Parent
		if parent then
			local grow, pivot = growthOf(parent)
			if grow and pivot then
				moved[name] = around(joint.Pivot, pivot, grow)
			end
		end
	end
	for name, pivot in moved do
		joints[name].Pivot = pivot
	end
	spec.Joints = joints
	local pieces = table.create(#base.Pieces)
	for index, piece in base.Pieces do
		local copy = table.clone(piece)
		copy.At = scaled(piece.At, scale, raise)
		copy.From = scaled(piece.From, scale, raise)
		copy.To = scaled(piece.To, scale, raise)
		copy.Size = scaled(piece.Size, scale)
		if piece.Radius then
			copy.Radius = piece.Radius * scale
		end
		local grow, pivot = growthOf(piece.Joint)
		if grow and pivot then
			copy.At = around(copy.At, pivot, grow)
			copy.From = around(copy.From, pivot, grow)
			copy.To = around(copy.To, pivot, grow)
			copy.Size = scaled(copy.Size, grow)
			if copy.Radius then
				copy.Radius *= grow
			end
		end
		pieces[index] = copy
	end
	if base ~= row and row.AddPieces then
		for _, piece in row.AddPieces do
			table.insert(pieces, piece)
		end
	end
	spec.Pieces = pieces
	spec.Motion = scaleMotion(base.Motion, scale)
	if base.MarkLiftStuds then
		spec.MarkLiftStuds = base.MarkLiftStuds * scale
	end
	if base == row then
		return spec
	end
	for key, value in row do
		if key == "Colors" then
			local colors = table.clone(base.Colors)
			for name, hex in value do
				colors[name] = hex
			end
			spec.Colors = colors
		elseif not VARIANT_KEYS[key] then
			spec[key] = value
		end
	end
	return spec
end

function GuardianSpecs.resolve(config: any, kind: string): { [string]: any }?
	local byKind = cache[config]
	if not byKind then
		byKind = {}
		cache[config] = byKind
	end
	local found = byKind[kind]
	if found == nil then
		found = build(config.Guardians, kind)
		byKind[kind] = found
	end
	return found
end

-- Post 1 of a district holds its own guardian; a district with an escort fills its other posts with it.
function GuardianSpecs.kindFor(config: any, district: string, index: number): string?
	local escort = config.Escorts and config.Escorts[district]
	if escort and index > 1 then
		return escort
	end
	return config.ByDistrict[district]
end

function GuardianSpecs.kinds(config: any): { string }
	local seen: { [string]: boolean } = {}
	local list: { string } = {}
	for _, map in { config.ByDistrict, config.Escorts or {} } do
		for _, kind in map do
			if not seen[kind] then
				seen[kind] = true
				table.insert(list, kind)
			end
		end
	end
	table.sort(list)
	return list
end

return GuardianSpecs

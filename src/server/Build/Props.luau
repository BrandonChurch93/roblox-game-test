--!strict
-- Code built street props shared by the generators. Takes its modules from the caller.
local Props = {}

export type Modules = { Kit: any, World: any, Palette: any, Lighting: any }

local UP = Vector3.yAxis

-- A street lamp standing on base, its arm reaching out along the bearing.
function Props.lamp(m: Modules, kit: any, name: string, base: Vector3, bearingDeg: number, parent: Instance): Model
	local Kit, palette = m.Kit, m.Palette
	local config, light = m.World.StreetLamp, m.Lighting.Lamp
	local model: Model = kit:model(name, nil)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local out = Kit.direction(bearingDeg)

	Kit.column(base, config.BaseHeightStuds, config.BaseDiameterStuds, {
		Name = "Base",
		Color = palette.MetalDark,
		CastShadow = false,
		Parent = model,
	})
	local post = Kit.column(base, config.HeightStuds, config.PostDiameterStuds, {
		Name = "Post",
		Color = palette.MetalDark,
		Parent = model,
	})
	local head = config.HeadSizeStuds
	local bulb = config.BulbSizeStuds
	local top = base + UP * (config.HeightStuds - config.ArmThicknessStuds / 2)
	Kit.beam(top - out * (config.PostDiameterStuds / 2), top + out * config.ArmLengthStuds, config.ArmThicknessStuds, config.ArmThicknessStuds, {
		Name = "Arm",
		Color = palette.MetalDark,
		Decor = true,
		CastShadow = false,
		Parent = model,
	})
	local headCenter = top + out * (config.ArmLengthStuds + head[3] / 2 - config.ArmThicknessStuds)
	local headFrame = CFrame.lookAt(headCenter, headCenter + out)
	Kit.part({
		Name = "Head",
		Size = Vector3.new(head[1], head[2], head[3]),
		CFrame = headFrame,
		Color = palette.MetalDark,
		Decor = true,
		CastShadow = false,
		Parent = model,
	})
	local glow = Kit.part({
		Name = "Bulb",
		Size = Vector3.new(bulb[1], bulb[2], bulb[3]),
		CFrame = headFrame * CFrame.new(0, -(head[2] + bulb[2]) / 2, 0),
		Color = palette.LampOff,
		Decor = true,
		CastShadow = false,
		Parent = model,
	})
	local point = Instance.new("PointLight")
	point.Name = "Light"
	point.Enabled = false
	point.Range = light.Range
	point.Brightness = light.Brightness
	point.Color = Kit.color(light.Color)
	point.Shadows = false
	point.Parent = glow

	model.PrimaryPart = post
	model:AddTag("Lamp")
	model.Parent = parent
	return model
end

-- A palm with a curved trunk. The seed fixes its height, lean and turn, so a rebuild gives the same tree.
function Props.palm(m: Modules, kit: any, name: string, base: Vector3, seed: number, parent: Instance): Model
	local Kit, palette = m.Kit, m.Palette
	local config = m.World.Palm
	local random = Random.new(seed)
	local height = random:NextNumber(config.HeightStuds[1], config.HeightStuds[2])
	local lean = math.rad(random:NextNumber(config.LeanDeg[1], config.LeanDeg[2]))
	local heading = random:NextNumber(0, math.pi * 2)
	local side = Vector3.new(math.cos(heading), 0, math.sin(heading))

	local model: Model = kit:model(name, nil)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic

	local segments = config.TrunkSegments
	local each = height / segments
	local point = base
	local first: Part? = nil
	for index = 1, segments do
		local angle = lean * index / segments * 2
		local direction = UP * math.cos(angle) + side * math.sin(angle)
		local share = (index - 0.5) / segments
		local diameter = config.TrunkBaseStuds + (config.TrunkTopStuds - config.TrunkBaseStuds) * share
		local next = point + direction * each
		local piece = Kit.rod(point - direction * (diameter / 4), next + direction * (diameter / 4), diameter, {
			Name = "Trunk",
			Color = palette.PalmTrunk,
			Parent = model,
		})
		first = first or piece
		point = next
	end

	Kit.ball(point, config.CrownDiameterStuds, {
		Name = "Crown",
		Color = palette.Foliage[2],
		Decor = true,
		CastShadow = false,
		Parent = model,
	})
	for index = 1, config.Coconuts do
		local turn = heading + index * math.pi * 2 / config.Coconuts
		local offset = Vector3.new(math.cos(turn), -0.9, math.sin(turn)) * (config.CrownDiameterStuds / 2)
		Kit.ball(point + offset, config.CoconutStuds, {
			Name = "Coconut",
			Color = palette.Wood,
			Decor = true,
			CastShadow = false,
			Parent = model,
		})
	end

	local tones = { palette.Foliage[2], palette.Foliage[1], palette.Foliage[3] }
	local pieces = config.FrondSegments
	for frond = 1, config.Fronds do
		local turn = heading + (frond - 1 + random:NextNumber(-0.18, 0.18)) * math.pi * 2 / config.Fronds
		local flat = Vector3.new(math.cos(turn), 0, math.sin(turn))
		local lift = random:NextNumber(-5, 5)
		local from = point
		for level, piece in pieces do
			local pitch = math.rad(piece[3] + lift)
			local direction = flat * math.cos(pitch) + UP * math.sin(pitch)
			local to = from + direction * piece[1]
			Kit.beam(from - direction * 0.3, to, piece[2], config.FrondThicknessStuds, {
				Name = "Frond",
				Color = tones[math.min(level, #tones)],
				Decor = true,
				CastShadow = level < #pieces,
				Parent = model,
			})
			from = to
		end
	end

	model.PrimaryPart = first
	model.Parent = parent
	return model
end

local function puffs(m: Modules, parent: Instance, name: string, center: Vector3, size: number, heading: number, list: { { number } })
	local side = Vector3.new(math.cos(heading), 0, math.sin(heading))
	local across = Vector3.new(-side.Z, 0, side.X)
	for index, puff in list do
		m.Kit.ball(center + (side * puff[2] + UP * puff[3] + across * puff[4]) * size, size * puff[1], {
			Name = name,
			Color = m.Palette.Foliage[puff[5]],
			Decor = true,
			CastShadow = index == 1,
			Parent = parent,
		})
	end
end

-- A round tree in the palette's greens, built into parent. The seed fixes its size and turn.
function Props.tree(m: Modules, parent: Instance, base: Vector3, seed: number)
	local config = m.World.Tree
	local random = Random.new(seed)
	local height = random:NextNumber(config.TrunkHeightStuds[1], config.TrunkHeightStuds[2])
	local crown = random:NextNumber(config.CrownStuds[1], config.CrownStuds[2])
	local heading = random:NextNumber(0, math.pi * 2)
	m.Kit.column(base, height + crown * config.CrownLift, config.TrunkStuds, {
		Name = "Trunk",
		Color = m.Palette.PalmTrunk,
		Parent = parent,
	})
	puffs(m, parent, "Crown", base + UP * (height + crown * config.CrownLift), crown, heading, config.Puffs)
end

function Props.bush(m: Modules, parent: Instance, base: Vector3, seed: number)
	local config = m.World.Bush
	local random = Random.new(seed)
	local size = random:NextNumber(config.SizeStuds[1], config.SizeStuds[2])
	puffs(m, parent, "Bush", base, size, random:NextNumber(0, math.pi * 2), config.Puffs)
end

return Props

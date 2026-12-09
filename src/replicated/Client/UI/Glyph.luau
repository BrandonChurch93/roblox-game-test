--!strict
local Make = require(script.Parent.Make)
local Theme = require(script.Parent.Theme)

local Glyph = {}

type Clip = { number }
type Prim = { any }

local GRID: number = Theme.Component.GlyphGrid
local WEIGHT: number = Theme.Component.GlyphWeight
local MIN_STROKE: number = Theme.Component.GlyphMinStroke
local SMALL_WEIGHT: number = Theme.Component.GlyphWeightSmall
local SMALL_SIZE: number = Theme.Component.GlyphWeightSmallSize
local FULL_SIZE: number = Theme.Component.GlyphWeightFullSize
local FULL_TURN = 360
local HALF = 0.5

local function L(x1: number, y1: number, x2: number, y2: number): Prim
	return { "L", x1, y1, x2, y2 }
end

local function C(cx: number, cy: number, r: number, clip: Clip?): Prim
	return { "C", cx, cy, r, clip }
end

local function D(cx: number, cy: number, r: number, clip: Clip?): Prim
	return { "D", cx, cy, r, clip }
end

local function R(x: number, y: number, w: number, h: number, radius: number, rotation: number?, clip: Clip?): Prim
	return { "R", x, y, w, h, radius, rotation or 0, clip }
end

local function F(x: number, y: number, w: number, h: number, radius: number, rotation: number?): Prim
	return { "F", x, y, w, h, radius, rotation or 0 }
end

local function P(points: { number }, closed: boolean?): Prim
	return { "P", points, closed == true }
end

local function T(text: string, cx: number, cy: number, size: number): Prim
	return { "T", text, cx, cy, size }
end

local function star(cx: number, cy: number, outer: number, inner: number, tips: number): Prim
	local points = {}
	for index = 0, tips * 2 - 1 do
		local radius = if index % 2 == 0 then outer else inner
		local angle = math.rad(index * FULL_TURN / (tips * 2) - FULL_TURN / 4)
		table.insert(points, cx + radius * math.cos(angle))
		table.insert(points, cy + radius * math.sin(angle))
	end
	return P(points, true)
end

-- The star filled by strokes fanned from its centre to every edge.
local function starSolid(cx: number, cy: number, outer: number, inner: number, tips: number, steps: number): { Prim }
	local corners = {}
	for index = 0, tips * 2 - 1 do
		local radius = if index % 2 == 0 then outer else inner
		local angle = math.rad(index * FULL_TURN / (tips * 2) - FULL_TURN / 4)
		table.insert(corners, Vector2.new(cx + radius * math.cos(angle), cy + radius * math.sin(angle)))
	end
	local list = { star(cx, cy, outer, inner, tips) }
	for index, from in corners do
		local to = corners[index % #corners + 1]
		for step = 0, steps do
			local point = from:Lerp(to, step / steps)
			table.insert(list, L(cx, cy, point.X, point.Y))
		end
	end
	return list
end

local function rays(list: { Prim }, cx: number, cy: number, from: number, to: number, count: number)
	for index = 0, count - 1 do
		local angle = math.rad(index * FULL_TURN / count)
		local cosine, sine = math.cos(angle), math.sin(angle)
		table.insert(list, L(cx + from * cosine, cy + from * sine, cx + to * cosine, cy + to * sine))
	end
end

local function withRays(list: { Prim }, cx: number, cy: number, from: number, to: number, count: number): { Prim }
	rays(list, cx, cy, from, to, count)
	return list
end

-- A closed outline filled by strokes from one corner to points along the rest of it, close enough to merge into a solid shape.
local function solid(tipX: number, tipY: number, rest: { number }, steps: number): { Prim }
	local outline = { tipX, tipY }
	for _, value in rest do
		table.insert(outline, value)
	end
	local list = { P(outline, true) }
	for index = 1, #rest / 2 - 1 do
		local ax, ay = rest[index * 2 - 1], rest[index * 2]
		local bx, by = rest[index * 2 + 1], rest[index * 2 + 2]
		for step = 0, steps do
			local share = step / steps
			table.insert(list, L(tipX, tipY, ax + (bx - ax) * share, ay + (by - ay) * share))
		end
	end
	return list
end

local function joined(list: { Prim }, extra: { Prim }): { Prim }
	for _, prim in extra do
		table.insert(list, prim)
	end
	return list
end

local function withTeeth(list: { Prim }, cx: number, cy: number, radius: number, count: number, width: number, height: number): { Prim }
	for index = 0, count - 1 do
		local degrees = index * FULL_TURN / count
		local angle = math.rad(degrees)
		local x, y = cx + radius * math.cos(angle), cy + radius * math.sin(angle)
		table.insert(list, F(x - width / 2, y - height / 2, width, height, 1, degrees + FULL_TURN / 4))
	end
	return list
end

local function turned(list: { Prim }, px: number, py: number, degrees: number): { Prim }
	local angle = math.rad(degrees)
	local cosine, sine = math.cos(angle), math.sin(angle)
	local function spin(x: number, y: number): (number, number)
		local dx, dy = x - px, y - py
		return px + dx * cosine - dy * sine, py + dx * sine + dy * cosine
	end
	local out: { Prim } = {}
	for index, prim in list do
		local kind = prim[1]
		if kind == "L" then
			local x1, y1 = spin(prim[2], prim[3])
			local x2, y2 = spin(prim[4], prim[5])
			out[index] = L(x1, y1, x2, y2)
		elseif kind == "P" then
			local points = {}
			for at = 1, #prim[2], 2 do
				local x, y = spin(prim[2][at], prim[2][at + 1])
				table.insert(points, x)
				table.insert(points, y)
			end
			out[index] = P(points, prim[3])
		elseif kind == "R" or kind == "F" then
			local cx, cy = spin(prim[2] + prim[4] / 2, prim[3] + prim[5] / 2)
			local copy = table.clone(prim)
			copy[2], copy[3], copy[7] = cx - prim[4] / 2, cy - prim[5] / 2, prim[7] + degrees
			out[index] = copy
		else
			error("Glyph: cannot turn a " .. tostring(kind))
		end
	end
	return out
end

local function wave(): { Prim }
	local list = turned({
		R(6, 11, 10, 9.5, 3),
		L(7.4, 11, 5.4, 5.2),
		L(11, 11, 11, 3.4),
		L(14.6, 11, 16.6, 5.2),
		L(6, 15.6, 2.8, 12.4),
	}, 11, 13, -12)
	table.insert(list, P({ 18.6, 2.8, 20.4, 4.6, 21.6, 6.8 }))
	return list
end

local function car(): { Prim }
	return {
		R(2.5, 10.5, 19, 6, 2.6),
		P({ 6, 10.5, 8.5, 5.5, 14.5, 5.5, 18, 10.5 }),
		L(11.5, 5.5, 11.5, 10.5),
		D(7.5, 17.6, 2.6),
		D(16.5, 17.6, 2.6),
	}
end

local function taxi(): { Prim }
	local list = car()
	table.insert(list, F(7.7, 1.4, 7.6, 3.1, 1.1))
	return list
end

local GLYPHS: { [string]: { Prim } } = {
	coin = { C(12, 12, 9), T("$", 12, 12, 14) },
	gem = { P({ 8, 5, 16, 5, 20.5, 10, 12, 20, 3.5, 10 }, true), L(3.5, 10, 20.5, 10) },
	token = { C(12, 12, 9), T("★", 12, 12, 16) },
	paw = { F(7, 12.5, 10, 7.5, 3.6), D(5.5, 10.5, 2), D(9.5, 6.5, 2.1), D(14.5, 6.5, 2.1), D(18.5, 10.5, 2) },
	egg = {
		C(12, 13.5, 7, { 0, 10.93, 24, 13.07 }),
		C(12, 8.6, 5.2, { 0, 0, 24, 6.69 }),
		L(5.49, 10.93, 7.16, 6.69),
		L(18.51, 10.93, 16.84, 6.69),
		P({ 7.2, 9.6, 9.5, 11.4, 12, 9.2, 14.5, 11.4, 16.8, 9.6 }),
	},
	car = car(),
	home = { P({ 3.5, 11.5, 12, 4, 20.5, 11.5 }), P({ 6, 10.5, 6, 19.5, 18, 19.5, 18, 10.5 }), R(10, 14, 4, 5.5, 1) },
	book = {
		L(12, 7.5, 12, 19.5),
		P({ 12, 7.5, 9.5, 5.5, 3.5, 5.5, 3.5, 17.5, 9.5, 17.5, 12, 19.5 }),
		P({ 12, 7.5, 14.5, 5.5, 20.5, 5.5, 20.5, 17.5, 14.5, 17.5, 12, 19.5 }),
	},
	scroll = {
		R(5, 3.5, 14, 17, 2.5),
		L(9, 8.5, 15, 8.5),
		L(9, 12, 15, 12),
		L(9, 15.5, 12.5, 15.5),
	},
	cart = { P({ 2.5, 4.5, 5.5, 4.5, 8, 15, 18.5, 15, 20.5, 8, 6.5, 8 }), D(9.5, 19, 1.8), D(17, 19, 1.8) },
	grid = { R(4.5, 4.5, 6, 6, 2), R(13.5, 4.5, 6, 6, 2), R(4.5, 13.5, 6, 6, 2), R(13.5, 13.5, 6, 6, 2) },
	pin = { C(12, 10, 6.2, { 0, 0, 24, 13.6 }), D(12, 10, 2), L(6.95, 13.6, 12, 21), L(17.05, 13.6, 12, 21) },
	swap = {
		L(4, 8.5, 19.5, 8.5),
		P({ 16, 5, 19.5, 8.5, 16, 12 }),
		L(20, 15.5, 4.5, 15.5),
		P({ 8, 12, 4.5, 15.5, 8, 19 }),
	},
	trophy = {
		L(7, 4, 17, 4),
		L(7, 4, 7, 9.5),
		L(17, 4, 17, 9.5),
		C(12, 9.5, 5, { 0, 9.5, 24, 14.5 }),
		L(12, 14.5, 12, 18),
		L(8, 20, 16, 20),
		C(7, 7.5, 3, { 0, 0, 7, 24 }),
		C(17, 7.5, 3, { 17, 0, 7, 24 }),
	},
	gear = withTeeth({ C(12, 12, 6) }, 12, 12, 8.2, 6, 3.6, 3),
	gift = { R(3.5, 7, 17, 4, 1.5), R(5, 11, 14, 9.5, 2), L(12, 7, 12, 20.5), L(12, 7, 8.5, 3.5), L(12, 7, 15.5, 3.5) },
	clock = { C(12, 12, 9), P({ 12, 7, 12, 12, 15.5, 14 }) },
	lock = { R(5.5, 10.5, 13, 10, 2.5), R(8, 4, 8, 12, 4, 0, { 0, 0, 24, 10.5 }), D(12, 15.5, 1.7) },
	unlock = {
		R(3.5, 10.5, 13, 10, 2.5),
		L(12.5, 10.5, 12.5, 7.5),
		C(16.5, 7.5, 4, { 0, 0, 24, 7.5 }),
		L(20.5, 7.5, 20.5, 9.5),
		D(10, 15.5, 1.7),
	},
	shield = {
		P({ 5, 11.5, 5, 6, 12, 3.5, 19, 6, 19, 11.5 }),
		C(17.5, 9, 12.75, { 0, 11.5, 12, 12.5 }),
		C(6.5, 9, 12.75, { 12, 11.5, 12, 12.5 }),
	},
	star = { star(12, 12.5, 9.5, 4.4, 5) },
	star_solid = starSolid(12, 12.5, 9.5, 4.4, 5, 4),
	bolt = { P({ 13.5, 3, 6.5, 13.5, 11.5, 13.5, 10, 21, 17.5, 10, 12.5, 10 }, true) },
	heart = {
		C(8, 9, 4, { 0, 0, 24, 9 }),
		C(16, 9, 4, { 0, 0, 24, 9 }),
		P({ 4, 9, 4.6, 12, 6.8, 15, 12, 20, 17.2, 15, 19.4, 12, 20, 9 }),
	},
	check = { P({ 5, 12.5, 10, 17.5, 19.5, 7 }) },
	close = { L(6, 6, 18, 18), L(18, 6, 6, 18) },
	plus = { L(12, 5, 12, 19), L(5, 12, 19, 12) },
	minus = { L(5, 12, 19, 12) },
	arrow_left = { L(19.5, 12, 5, 12), P({ 11, 6, 5, 12, 11, 18 }) },
	arrow_right = { L(4.5, 12, 19, 12), P({ 13, 6, 19, 12, 13, 18 }) },
	arrow_up = { L(12, 19.5, 12, 5), P({ 6, 11, 12, 5, 18, 11 }) },
	arrow_down = { L(12, 4.5, 12, 19), P({ 6, 13, 12, 19, 18, 13 }) },
	info = { C(12, 12, 9), D(12, 7.8, 1.4), L(12, 11.5, 12, 16.5) },
	key = { C(7, 12, 4.2), L(11.2, 12, 20.5, 12), L(16.5, 12, 16.5, 15.6), L(20.5, 12, 20.5, 15) },
	crown = {
		P({ 5, 17, 3.5, 9.5, 8.5, 12.5, 12, 6.5, 15.5, 12.5, 20.5, 9.5, 19, 17 }, true),
		D(3.5, 7.6, 1.5),
		D(12, 4.6, 1.5),
		D(20.5, 7.6, 1.5),
		L(5.5, 20.5, 18.5, 20.5),
	},
	flame = {
		C(12, 14.5, 6.2, { 0, 14.5, 24, 9.5 }),
		P({ 5.8, 14.5, 5.6, 11, 6.5, 5.8, 9.6, 10.4, 11.2, 6.4, 14, 2.4, 15, 6.2, 17.4, 9.4, 18.2, 12, 18.2, 14.5 }),
	},
	sparkle = { P({ 12, 3, 13.9, 10.1, 21, 12, 13.9, 13.9, 12, 21, 10.1, 13.9, 3, 12, 10.1, 10.1 }, true) },
	gauge = { C(12, 14, 9, { 0, 0, 24, 17.5 }), L(12, 14, 16, 9.6), D(12, 14, 1.7) },
	trunk = {
		R(3.5, 4.5, 17, 13, 6, 0, { 0, 0, 24, 11 }),
		R(3.5, 7, 17, 13, 2, 0, { 0, 11, 24, 13 }),
		L(3.5, 11, 20.5, 11),
		F(10.4, 8.9, 3.2, 4.6, 1),
	},
	backpack = {
		R(6, 6.5, 12, 14.5, 5.5, 0, { 0, 0, 24, 13 }),
		R(6, 6.5, 12, 14.5, 2.5, 0, { 0, 13, 24, 11 }),
		C(12, 6.5, 2.6, { 0, 0, 24, 6.5 }),
		L(9.4, 15.6, 14.6, 15.6),
		L(4.2, 11, 4.2, 15),
		L(19.8, 11, 19.8, 15),
	},
	shoe = {
		F(2.8, 16.4, 18.8, 3.6, 1.8),
		P({ 4.6, 16.4, 4.6, 8, 7.4, 10.6, 10.2, 7.4, 12.2, 11.2, 17.4, 13.2 }),
		C(17.4, 16.6, 3.4, { 17.4, 0, 6.6, 16.6 }),
	},
	mallet = { F(7.5, 4.8, 14, 8, 2, 45), F(2.85, 12.95, 11.2, 3.2, 1.6, -45) },
	camera = { R(3.5, 7.5, 17, 12, 3), C(12, 13.5, 3.2), P({ 8.5, 7.5, 10, 5, 14, 5, 15.5, 7.5 }) },
	music = { L(10, 6, 10, 17), P({ 10, 6, 18, 4.5, 18, 15 }), D(7.8, 17, 2.7), D(15.8, 15, 2.7) },
	speaker = {
		P({ 4, 9.5, 8, 9.5, 13, 5, 13, 19, 8, 14.5, 4, 14.5 }, true),
		C(13.5, 12, 4, { 15.5, 0, 8.5, 24 }),
		C(13.5, 12, 7.5, { 18, 0, 6, 24 }),
	},
	bell = {
		C(12, 10.5, 6, { 0, 0, 24, 10.5 }),
		L(6, 10.5, 6, 15),
		L(18, 10.5, 18, 15),
		P({ 6, 15, 4, 17.5, 20, 17.5, 18, 15 }),
		D(12, 20.3, 1.6),
	},
	flag = { L(6, 3.5, 6, 20.5), P({ 6, 4.5, 18.5, 4.5, 15.5, 8.5, 18.5, 12.5, 6, 12.5 }) },
	parcel = {
		P({ 12, 3, 20, 7.5, 20, 16.5, 12, 21, 4, 16.5, 4, 7.5 }, true),
		P({ 4, 7.5, 12, 12, 20, 7.5 }),
		L(12, 12, 12, 21),
	},
	taxi = taxi(),
	badge = { C(12, 9, 6), D(12, 9, 2), P({ 8.8, 14.4, 8, 20.5, 12, 18, 16, 20.5, 15.2, 14.4 }) },
	mask = {
		P({ 2.5, 8.5, 12, 7, 21.5, 8.5, 21.5, 12.5, 18, 16.5, 14.5, 16.5, 12, 13.6, 9.5, 16.5, 6, 16.5, 2.5, 12.5 }, true),
		L(6.9, 11.8, 8.9, 11.8),
		L(15.1, 11.8, 17.1, 11.8),
	},
	wrench = {
		C(16, 8, 4.2, { 0, 0, 16, 24 }),
		C(16, 8, 4.2, { 16, 8, 8, 8 }),
		F(3.35, 13.5, 11.3, 3, 1.5, -45),
	},
	hanger = {
		C(12, 5, 2.6, { 0, 0, 24, 5 }),
		C(12, 5, 2.6, { 12, 5, 12, 5 }),
		L(12, 7.6, 12, 10.5),
		P({ 2.5, 18, 12, 10.5, 21.5, 18 }, true),
	},
	people = {
		C(8.5, 8, 3),
		C(8.5, 19.5, 6, { 0, 12, 24, 7.5 }),
		C(17, 9.5, 2.4),
		C(17, 19.5, 4.6, { 14.8, 13.5, 9.2, 6 }),
	},
	potion = {
		L(9, 3.5, 15, 3.5),
		P({ 10.2, 3.5, 10.2, 9, 5.2, 18.4, 6.6, 20.5, 17.4, 20.5, 18.8, 18.4, 13.8, 9, 13.8, 3.5 }),
		L(7.4, 15.5, 16.6, 15.5),
		D(12.3, 12.4, 1),
	},
	calendar = {
		R(4, 5.5, 16, 15, 2.5),
		L(4, 10, 20, 10),
		L(8.5, 3.5, 8.5, 7),
		L(15.5, 3.5, 15.5, 7),
		D(8.5, 14.5, 1.3),
		D(12, 14.5, 1.3),
		D(15.5, 14.5, 1.3),
	},
	hourglass = {
		L(5.5, 3.5, 18.5, 3.5),
		L(5.5, 20.5, 18.5, 20.5),
		P({ 7.5, 3.5, 7.5, 7, 12, 12, 16.5, 7, 16.5, 3.5 }),
		P({ 7.5, 20.5, 7.5, 17, 12, 12, 16.5, 17, 16.5, 20.5 }),
	},
	eye = { C(12, 15.5, 9, { 0, 0, 24, 12 }), C(12, 8.5, 9, { 0, 12, 24, 12 }), D(12, 12, 3) },
	moon = {
		C(12, 12, 8, { 0, 0, 12, 24 }),
		C(12, 12, 8, { 12, 12, 12, 12 }),
		C(16.5, 7.5, 5.7, { 9.5, 5, 10.3, 9.5 }),
		D(20, 12, 1.2),
	},
	sun = withRays({ C(12, 12, 4) }, 12, 12, 7.6, 9.6, 8),
	rain = {
		C(7.2, 8.6, 3.7, { 0, 0, 7.7, 24 }),
		C(16.8, 8.6, 3.7, { 16.3, 0, 7.7, 24 }),
		L(7.2, 12.3, 16.8, 12.3),
		C(12, 6.6, 4.6, { 0, 0, 24, 5 }),
		L(8, 16.6, 6.9, 20.2),
		L(12.4, 16.6, 11.3, 20.2),
		L(16.8, 16.6, 15.7, 20.2),
	},
	alert = { P({ 12, 4, 21, 19.5, 3, 19.5 }, true), L(12, 10, 12, 14), D(12, 17, 1.3) },
	play = { P({ 7.5, 4.5, 19.5, 12, 7.5, 19.5 }, true) },
	-- Solid: drawn as an outline it lost its point below about 24 px and read as aiming the wrong way.
	heading = solid(12, 3, { 18.5, 20.5, 12, 14.5, 5.5, 20.5 }, 5),
	-- Heading without a shaft read as the letter V inside a disc.
	pointer = joined(solid(12, 2, { 20.5, 12.5, 3.5, 12.5 }, 8), { F(8.5, 11, 7, 10.5, 1.5) }),
	pause = { L(8.5, 5, 8.5, 19), L(15.5, 5, 15.5, 19) },
	handbrake = { C(12, 12, 6.4), T("P", 12, 12.2, 9), C(12, 12, 10, { 0, 0, 4.6, 24 }), C(12, 12, 10, { 19.4, 0, 4.6, 24 }) },
	search = { C(10.5, 10.5, 6), L(15, 15, 20, 20) },
	filter = { P({ 4, 5.5, 20, 5.5, 14, 12.5, 14, 19, 10, 17, 10, 12.5 }, true) },
	sort = {
		L(8, 5, 8, 19),
		P({ 4.5, 8.5, 8, 5, 11.5, 8.5 }),
		L(16, 5, 16, 19),
		P({ 12.5, 15.5, 16, 19, 19.5, 15.5 }),
	},
	exit = { P({ 11, 4.5, 5.5, 4.5, 5.5, 19.5, 11, 19.5 }), L(10.5, 12, 20, 12), P({ 16, 8, 20, 12, 16, 16 }) },
	wave = wave(),
	laugh = {
		C(12, 12, 9),
		D(8.6, 9.2, 1.5),
		D(15.4, 9.2, 1.5),
		D(12, 12.8, 5, { 0, 12.8, 24, 11.2 }),
	},
	thumbs_up = {
		R(3, 10.5, 4, 10, 1.5),
		P({ 7, 10.5, 9.2, 10.5, 12, 4, 13.4, 3.4, 14.6, 4.6, 14, 10.5, 18.6, 10.5, 20.2, 11.4, 20.4, 13, 19, 19, 18, 20.2, 16.6, 20.5, 7, 20.5 }),
	},
	question = {
		C(12, 12, 9),
		C(12, 10, 2.7, { 0, 0, 24, 10 }),
		C(12, 10, 2.7, { 12, 10, 12, 4 }),
		L(12, 12.7, 12, 13.6),
		D(12, 16.9, 1.4),
	},
	sorry = { C(12, 12, 9), D(8.6, 10.3, 1.3), D(15.4, 10.3, 1.3), C(12, 18.6, 4, { 0, 0, 24, 16.2 }) },
	cap = { C(10.5, 15, 7.5, { 0, 0, 24, 15 }), L(3, 15, 21.5, 15), L(18, 15, 21.5, 17.5), D(10.5, 7, 1.3) },
	hair = {
		C(12, 12.5, 8.5, { 0, 0, 24, 12.5 }),
		L(3.5, 12.5, 3.5, 20),
		L(20.5, 12.5, 20.5, 20),
		P({ 6.5, 12, 9.5, 8.5, 12, 11, 15, 8, 17.5, 12 }),
		C(12, 14.5, 5, { 0, 13, 24, 11 }),
	},
	glasses = {
		C(7, 13, 4),
		C(17, 13, 4),
		P({ 11, 12.2, 12, 11.2, 13, 12.2 }),
		L(3, 12, 1.5, 8.5),
		L(21, 12, 22.5, 8.5),
	},
	shirt = { P({ 8.5, 3.5, 3, 7, 1.5, 11.5, 5.5, 12.5, 5.5, 20.5, 18.5, 20.5, 18.5, 12.5, 22.5, 11.5, 21, 7, 15.5, 3.5, 12, 6.5 }, true) },
	pants = { P({ 6, 3.5, 18, 3.5, 19.5, 20.5, 14.5, 20.5, 12, 9.5, 9.5, 20.5, 4.5, 20.5 }, true), L(5.8, 6.8, 18.2, 6.8) },
	robux = { P({ 12, 2.5, 20.2, 7.25, 20.2, 16.75, 12, 21.5, 3.8, 16.75, 3.8, 7.25 }, true), R(8.5, 8.5, 7, 7, 1.5) },
}

-- Every part is placed by scale inside its parent. A pixel offset is a whole number, and a bar moved by
-- up to a pixel leaves a notch where two strokes meet.
type Scope = { Parent: Instance, X: number, Y: number, Width: number, Height: number }

local function place(scope: Scope, cx: number, cy: number, width: number, height: number): (UDim2, UDim2)
	return UDim2.fromScale((cx - scope.X) / scope.Width, (cy - scope.Y) / scope.Height),
		UDim2.fromScale(width / scope.Width, height / scope.Height)
end

local function round(radius: number, width: number, height: number): UDim
	return UDim.new(math.min(radius / math.min(width, height), HALF), 0)
end

local function holder(root: Scope, clip: Clip?, unit: number): Scope
	if not clip then
		return root
	end
	local x, y, width, height = clip[1] * unit, clip[2] * unit, clip[3] * unit, clip[4] * unit
	local frame = Make.frame({
		Position = UDim2.fromScale(x / root.Width, y / root.Height),
		Size = UDim2.fromScale(width / root.Width, height / root.Height),
		ClipsDescendants = true,
	}, root.Parent)
	return { Parent = frame, X = x, Y = y, Width = width, Height = height }
end

local function line(scope: Scope, x1: number, y1: number, x2: number, y2: number, weight: number, color: Color3)
	-- A bar and its mirror image must turn by opposite angles, or pixel rounding puts a kink on one side of a symmetric shape.
	if x2 < x1 or (x2 == x1 and y2 < y1) then
		x1, y1, x2, y2 = x2, y2, x1, y1
	end
	local dx, dy = x2 - x1, y2 - y1
	local position, size = place(scope, (x1 + x2) / 2, (y1 + y2) / 2, math.sqrt(dx * dx + dy * dy) + weight, weight)
	local bar = Make.new("Frame", {
		AnchorPoint = Vector2.new(HALF, HALF),
		Position = position,
		Size = size,
		Rotation = math.deg(math.atan2(dy, dx)),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
	}, scope.Parent)
	Make.corner(bar, "Full")
end

local function outline(scope: Scope, cx: number, cy: number, width: number, height: number, radius: number, rotation: number, weight: number, color: Color3)
	local position, size = place(scope, cx, cy, width, height)
	local frame = Make.frame({
		AnchorPoint = Vector2.new(HALF, HALF),
		Position = position,
		Size = size,
		Rotation = rotation,
	}, scope.Parent)
	Make.new("UICorner", { CornerRadius = round(radius, width, height) }, frame)
	Make.new("UIStroke", {
		Thickness = weight,
		Color = color,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		BorderStrokePosition = Enum.BorderStrokePosition.Inner,
	}, frame)
end

local function solid(scope: Scope, cx: number, cy: number, width: number, height: number, radius: number, rotation: number, color: Color3)
	local position, size = place(scope, cx, cy, width, height)
	local frame = Make.new("Frame", {
		AnchorPoint = Vector2.new(HALF, HALF),
		Position = position,
		Size = size,
		Rotation = rotation,
		BackgroundColor3 = color,
		BorderSizePixel = 0,
	}, scope.Parent)
	Make.new("UICorner", { CornerRadius = round(radius, width, height) }, frame)
end

local function draw(root: Scope, prim: Prim, unit: number, weight: number, color: Color3)
	local kind = prim[1]
	if kind == "L" then
		line(root, prim[2] * unit, prim[3] * unit, prim[4] * unit, prim[5] * unit, weight, color)
	elseif kind == "P" then
		local points: { number } = prim[2]
		local count = #points / 2
		local last = if prim[3] then count else count - 1
		for index = 1, last do
			local nextIndex = index % count + 1
			line(
				root,
				points[index * 2 - 1] * unit,
				points[index * 2] * unit,
				points[nextIndex * 2 - 1] * unit,
				points[nextIndex * 2] * unit,
				weight,
				color
			)
		end
	elseif kind == "C" then
		local scope = holder(root, prim[5], unit)
		local diameter = prim[4] * 2 * unit + weight
		outline(scope, prim[2] * unit, prim[3] * unit, diameter, diameter, diameter, 0, weight, color)
	elseif kind == "D" then
		local scope = holder(root, prim[5], unit)
		local diameter = prim[4] * 2 * unit
		solid(scope, prim[2] * unit, prim[3] * unit, diameter, diameter, diameter, 0, color)
	elseif kind == "R" then
		local scope = holder(root, prim[8], unit)
		local width, height = prim[4] * unit + weight, prim[5] * unit + weight
		local cx, cy = (prim[2] + prim[4] / 2) * unit, (prim[3] + prim[5] / 2) * unit
		outline(scope, cx, cy, width, height, prim[6] * unit + weight / 2, prim[7], weight, color)
	elseif kind == "F" then
		local cx, cy = (prim[2] + prim[4] / 2) * unit, (prim[3] + prim[5] / 2) * unit
		solid(root, cx, cy, prim[4] * unit, prim[5] * unit, prim[6] * unit, prim[7], color)
	elseif kind == "T" then
		local size = prim[5] * unit
		local position, box = place(root, prim[3] * unit, prim[4] * unit, size, size)
		Make.new("TextLabel", {
			AnchorPoint = Vector2.new(HALF, HALF),
			Position = position,
			Size = box,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Text = prim[2],
			TextSize = math.floor(size + HALF),
			FontFace = Theme.font("Display"),
			TextColor3 = color,
		}, root.Parent)
	end
end

function Glyph.has(name: string): boolean
	return GLYPHS[name] ~= nil
end

function Glyph.names(): { string }
	local names = {}
	for name in GLYPHS do
		table.insert(names, name)
	end
	table.sort(names)
	return names
end

function Glyph.new(name: string, size: number, color: Color3): Frame
	local prims = GLYPHS[name]
	if not prims then
		error("Glyph: no glyph named " .. tostring(name), 2)
	end
	local unit = size / GRID
	local root = Make.frame({ Name = "Glyph_" .. name, Size = UDim2.fromOffset(size, size) })
	-- A small glyph gets a heavier stroke for its size, or its lines thin out at phone scale.
	local share = math.clamp((FULL_SIZE - size) / (FULL_SIZE - SMALL_SIZE), 0, 1)
	local weight = math.max((WEIGHT + (SMALL_WEIGHT - WEIGHT) * share) * unit, MIN_STROKE)
	local scope: Scope = { Parent = root, X = 0, Y = 0, Width = size, Height = size }
	for _, prim in prims do
		draw(scope, prim, unit, weight, color)
	end
	return root
end

function Glyph.recolor(glyph: Frame, color: Color3)
	for _, item in glyph:GetDescendants() do
		if item:IsA("UIStroke") then
			item.Color = color
		elseif item:IsA("TextLabel") then
			item.TextColor3 = color
		elseif item:IsA("Frame") and item.BackgroundTransparency < 1 then
			item.BackgroundColor3 = color
		end
	end
end

return Glyph

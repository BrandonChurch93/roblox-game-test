--!strict
local Shared = script.Parent.Parent
local Config = Shared.Config
local Formulas = require(Shared.Formulas)
local Runner = require(script.Parent.Runner)
local Theme = require(Config.Theme) :: any
local Rarities = require(Config.Rarities) :: any
local Roles = require(Config.Roles) :: any

local DARK_FILLS = { "Ink", "Shade" }
local STRIP_FILL = "Shade"
local STRIP_UNDER = "Paper"
local PURE_BLACK = "#000000"
local PURE_WHITE = "#FFFFFF"
local RATE_SUFFIX = "Hz$"
-- Steps, flaps and tick rates also end in Hz; only a change of light or color counts as a flash.
local LIGHT_WORDS = { "Flash", "Flicker", "Pulse", "Blink" }
local BEAT_KEYS = { BeatSeconds = true, ScanSeconds = true }

local function isLightRate(key: string): boolean
	if not string.find(key, RATE_SUFFIX) then
		return false
	end
	for _, word in LIGHT_WORDS do
		if string.find(key, word, 1, true) then
			return true
		end
	end
	return false
end

local function flashRates(): { { where: string, hz: number } }
	local found: { { where: string, hz: number } } = {}
	local seen: { [any]: boolean } = {}
	local function walk(value: any, where: string)
		if type(value) ~= "table" or seen[value] then
			return
		end
		seen[value] = true
		for key, inner in value do
			local name = tostring(key)
			local path = where .. "." .. name
			if type(key) == "string" and isLightRate(key) then
				for _, hz in (if type(inner) == "table" then inner else { inner }) :: { any } do
					if type(hz) == "number" then
						table.insert(found, { where = path, hz = hz })
					end
				end
			elseif BEAT_KEYS[name] and type(inner) == "number" and inner > 0 then
				table.insert(found, { where = path, hz = 1 / (2 * inner) })
			else
				walk(inner, path)
			end
		end
	end
	for _, item in Config:GetChildren() do
		if item:IsA("ModuleScript") then
			walk(require(item) :: any, item.Name)
		end
	end
	return found
end

local function color(name: string): string
	local hex = Theme.Color[name]
	if type(hex) ~= "string" then
		error("Theme.Color has no " .. tostring(name), 0)
	end
	return hex
end

local function expectContrast(textHex: string, onHex: string, minimum: number, where: string)
	local ratio = Formulas.contrastRatio(textHex, onHex)
	if ratio < minimum then
		error(string.format("%s: %.3f is under %s", where, ratio, tostring(minimum)), 0)
	end
end

return function(t: Runner.Context)
	t.describe("Theme contrast", function()
		t.test("every pair in TextPairs meets its minimum", function()
			t.expect(#Theme.TextPairs > 0).truthy()
			for _, pair in Theme.TextPairs do
				local minimum = if pair.Small then Theme.ContrastMinSmall else Theme.ContrastMinLarge
				expectContrast(color(pair.Text), color(pair.On), minimum, pair.Text .. " on " .. pair.On)
			end
		end)

		t.test("every TextOn entry is a listed pair", function()
			for fill, text in Theme.TextOn do
				local found = false
				for _, pair in Theme.TextPairs do
					if pair.Text == text and pair.On == fill then
						found = true
						break
					end
				end
				if not found then
					error(text .. " on " .. fill .. " is not in TextPairs", 0)
				end
			end
		end)

		t.test("every rarity's TextOn meets the small minimum on its color", function()
			for _, rarity in Rarities.Order do
				local row = Rarities.ById[rarity]
				expectContrast(color(row.TextOn), row.Color, Theme.ContrastMinSmall, rarity .. " TextOn")
			end
		end)

		t.test("every rarity's NameOnDark meets the small minimum on Ink and on Shade", function()
			for _, rarity in Rarities.Order do
				local row = Rarities.ById[rarity]
				for _, fill in DARK_FILLS do
					expectContrast(row.NameOnDark, color(fill), Theme.ContrastMinSmall, rarity .. " NameOnDark on " .. fill)
				end
			end
		end)

		t.test("every text color allowed on Shade holds on the see-through strip over Paper", function()
			local strip = Formulas.blend(color(STRIP_FILL), color(STRIP_UNDER), Theme.TextStripTransparency)
			local checked = 0
			for _, pair in Theme.TextPairs do
				if pair.On == STRIP_FILL then
					expectContrast(color(pair.Text), strip, Theme.ContrastMinSmall, pair.Text .. " on the strip " .. strip)
					checked += 1
				end
			end
			t.expect(checked > 0).truthy()
		end)

		t.test("the role ink meets the large minimum on every role color, and every role has a known glyph", function()
			local known: { [string]: boolean } = {}
			for _, name in Theme.Glyphs do
				known[name] = true
			end
			for _, roleId in Roles.Order do
				expectContrast(color(Theme.RoleTag.Glyph), Roles.ById[roleId].TagColor, Theme.ContrastMinLarge, roleId .. " tag")
				local glyph = Theme.Component.RoleGlyphs[roleId]
				if not known[glyph] then
					error(roleId .. " has no known glyph: " .. tostring(glyph), 0)
				end
				local upper = string.upper(Roles.ById[roleId].TagColor)
				t.expect(upper ~= PURE_BLACK and upper ~= PURE_WHITE).truthy()
			end
		end)

		t.test("nothing in Config pulses or flashes faster than the flash limit", function()
			local rates = flashRates()
			t.expect(#rates > 0).truthy()
			for _, rate in rates do
				if rate.hz > Theme.Motion.MaxFlashHz then
					error(string.format("%s: %.2f per second is over %s", rate.where, rate.hz, tostring(Theme.Motion.MaxFlashHz)), 0)
				end
			end
		end)

		t.test("no pure black and no pure white in the theme or the rarities", function()
			for name, hex in Theme.Color do
				local upper = string.upper(hex)
				if upper == PURE_BLACK or upper == PURE_WHITE then
					error("Theme.Color." .. name .. " is " .. hex, 0)
				end
			end
			for _, rarity in Rarities.Order do
				local row = Rarities.ById[rarity]
				for _, hex in { row.Color, row.NameOnDark } do
					local upper = string.upper(hex)
					t.expect(upper ~= PURE_BLACK and upper ~= PURE_WHITE).truthy()
				end
			end
		end)
	end)
end

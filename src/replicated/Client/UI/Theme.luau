--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Config = require(Shared.Config.Theme) :: any
local Rarities = require(Shared.Config.Rarities) :: any
local Roles = require(Shared.Config.Roles) :: any

local Theme = {}

export type FontRole = "Display" | "Heading" | "Body" | "Numbers"

-- A size token is the em size the boards are drawn at. TextSize is the whole line box,
-- so the same number renders smaller; LineScale closes that gap.
local sizes: { [string]: number } = {}
for name, size in Config.TextSize do
	sizes[name] = math.floor(size * Config.Font.LineScale + 0.5)
end
Theme.Size = sizes
Theme.Space = Config.Space :: { [string]: number }
Theme.Stroke = Config.Stroke :: { [string]: number }
Theme.Motion = Config.Motion :: { [string]: number }
Theme.Layout = Config.Layout :: { [string]: number }
Theme.Shadow = Config.Shadow :: { [string]: number }
Theme.Component = Config.Component :: { [string]: any }
Theme.Hud = Config.Hud :: { [string]: any }
Theme.Map = Config.Map :: { [string]: any }
Theme.Showcase = Config.Showcase :: { [string]: any }
Theme.ScrimTransparency = Config.ScrimTransparency :: number
Theme.TextStripTransparency = Config.TextStripTransparency :: number
Theme.ToastSeconds = Config.ToastSeconds :: number
Theme.ToastMaxVisible = Config.ToastMaxVisible :: number
Theme.RequestTimeoutSeconds = Config.RequestTimeoutSeconds :: number
Theme.Reactions = Config.Reactions :: { string }
Theme.Glyphs = Config.Glyphs :: { string }
Theme.GlyphSheetSizes = Config.GlyphSheetSizes :: { number }
Theme.ReactionSeconds = Config.ReactionSeconds :: number

local DARK_FILLS = { Ink = true, Shade = true }
local DEEP_SUFFIX = "Deep"

local colors: { [string]: Color3 } = {}
local fonts: { [string]: Font } = {}
local pairs_: { [string]: boolean } = {}

for _, pair in Config.TextPairs do
	pairs_[pair.Text .. ">" .. pair.On] = true
end

local function hex(value: string): Color3
	local found = colors[value]
	if not found then
		found = Color3.fromHex(value)
		colors[value] = found
	end
	return found
end

-- A UIGradient multiplies the color under it, so a gradient fill starts from an
-- unlit base. The base is never seen: the gradient's own two colors are.
function Theme.gradientBase(): Color3
	return Color3.new(1, 1, 1)
end

function Theme.color(role: string): Color3
	local value = Config.Color[role]
	if not value then
		error("Theme: no color role named " .. tostring(role), 2)
	end
	return hex(value)
end

function Theme.hasPair(textRole: string, fillRole: string): boolean
	return pairs_[textRole .. ">" .. fillRole] == true
end

function Theme.text(textRole: string, fillRole: string): Color3
	if not pairs_[textRole .. ">" .. fillRole] then
		error("Theme: text " .. tostring(textRole) .. " on " .. tostring(fillRole) .. " is not a checked pair", 2)
	end
	return Theme.color(textRole)
end

function Theme.textOnRole(fillRole: string): string
	local role = Config.TextOn[fillRole]
	if not role then
		error("Theme: no label color is named for the fill " .. tostring(fillRole), 2)
	end
	return role
end

function Theme.textOn(fillRole: string): Color3
	return Theme.color(Theme.textOnRole(fillRole))
end

function Theme.deepRole(fillRole: string): string
	local deep = fillRole .. DEEP_SUFFIX
	return if Config.Color[deep] then deep else fillRole
end

local function rarity(id: string): any
	local row = Rarities.ById[id]
	if not row then
		error("Theme: no rarity named " .. tostring(id), 3)
	end
	return row
end

function Theme.rarityFill(id: string): Color3
	return hex(rarity(id).Color)
end

function Theme.rarityTextOn(id: string): Color3
	return Theme.color(rarity(id).TextOn)
end

local ROLE_TEXT: string = Config.RoleTag.Glyph

-- Role colors are data like rarities: Ink on every TagColor is held to the large-text minimum by a test, so role names on them stay at Title size or above.
function Theme.roleFill(id: string): Color3
	local row = Roles.ById[id]
	if not row then
		error("Theme: no role named " .. tostring(id), 2)
	end
	return hex(row.TagColor)
end

function Theme.roleText(): Color3
	return Theme.color(ROLE_TEXT)
end

function Theme.rarityNameOnDark(id: string, fillRole: string): Color3
	if not DARK_FILLS[fillRole] then
		error("Theme: a rarity name in its own color sits only on Ink or Shade, not on " .. tostring(fillRole), 2)
	end
	return hex(rarity(id).NameOnDark)
end

function Theme.font(role: FontRole): Font
	local found = fonts[role]
	if not found then
		local weight = (Enum.FontWeight :: any)[Config.Font[role]]
		found = Font.fromName(Config.Font.Family, weight)
		fonts[role] = found
	end
	return found
end

function Theme.radius(name: string): UDim
	local value = Config.Radius[name]
	if not value then
		error("Theme: no radius named " .. tostring(name), 2)
	end
	return UDim.new(0, value)
end

return Theme

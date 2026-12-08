--!strict
local Format = {}

local SUFFIX = { [0] = "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc" }
local LAST_SUFFIX = #SUFFIX
local GUARD = 1e-9

local function trim(text: string): string
	if string.find(text, ".", 1, true) then
		text = string.gsub(text, "0+$", "")
		text = string.gsub(text, "%.$", "")
	end
	return text
end

local function threeDigits(value: number): string
	if value >= 100 then
		return string.format("%.0f", math.floor(value + GUARD))
	elseif value >= 10 then
		return trim(string.format("%.1f", math.floor(value * 10 + GUARD) / 10))
	end
	return trim(string.format("%.2f", math.floor(value * 100 + GUARD) / 100))
end

function Format.number(n: number): string
	n = math.max(n, 0)
	if n < 1000 then
		return string.format("%.0f", math.floor(n))
	end
	local exp = math.min(math.floor(math.log10(n) / 3), LAST_SUFFIX)
	local value = n / 1000 ^ exp
	if value >= 1000 then
		exp = math.min(exp + 1, LAST_SUFFIX)
		value = n / 1000 ^ exp
	end
	return threeDigits(value) .. SUFFIX[exp]
end

-- A shortfall rounds up: "Need 199M more" when 199.95M is missing told the player they were closer than they are.
function Format.numberUp(n: number): string
	n = math.max(n, 0)
	if n < 1000 then
		return string.format("%.0f", math.max(0, math.ceil(n - GUARD)))
	end
	local exp = math.min(math.floor(math.log10(n) / 3), LAST_SUFFIX)
	local value = n / 1000 ^ exp
	if value >= 1000 and exp < LAST_SUFFIX then
		exp += 1
		value = n / 1000 ^ exp
	end
	local step = if value >= 100 then 1 elseif value >= 10 then 0.1 else 0.01
	local up = math.ceil(value / step - GUARD) * step
	if up >= 1000 and exp < LAST_SUFFIX then
		exp += 1
		up = 1
	end
	return threeDigits(up) .. SUFFIX[exp]
end

function Format.rate(n: number): string
	n = math.max(n, 0)
	if n >= 1000 then
		return Format.number(n)
	end
	return threeDigits(n)
end

function Format.cash(n: number): string
	return "$" .. Format.number(n)
end

function Format.cashRate(n: number): string
	return "$" .. Format.rate(n) .. "/s"
end

function Format.percent(value: number): string
	if value <= 0 then
		return "0"
	end
	local digits = math.max(0, 3 - math.floor(math.log10(value)))
	return trim(string.format("%." .. math.min(digits, 6) .. "f", value))
end

function Format.clock(seconds: number): string
	seconds = math.max(0, math.ceil(seconds))
	local hours = seconds // 3600
	local minutes = (seconds % 3600) // 60
	local rest = seconds % 60
	if hours > 0 then
		return string.format("%d:%02d:%02d", hours, minutes, rest)
	end
	return string.format("%d:%02d", minutes, rest)
end

-- A race time to the hundredth, cut down rather than rounded so a shown time is never better than the real one.
function Format.raceTime(seconds: number): string
	local hundredths = math.floor(math.max(0, seconds) * 100 + 1e-6)
	local minutes = hundredths // 6000
	local rest = hundredths % 6000
	return string.format("%d:%02d.%02d", minutes, rest // 100, rest % 100)
end

return Format

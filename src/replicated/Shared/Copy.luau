--!strict
local Copy = {}

local ConfigFolder = script.Parent:WaitForChild("Config")

export type FillEntry = { From: string, As: string? }
export type FillTable = { [string]: FillEntry }

local SELF = "Self"
local HUNDRED = 100
local SECONDS_PER_MINUTE = 60
local SECONDS_PER_HOUR = 3600

local function configModule(name: string): any
	local module = ConfigFolder:FindFirstChild(name)
	if not module or not module:IsA("ModuleScript") then
		error("Copy: no Config module named " .. name, 0)
	end
	return require(module) :: any
end

function Copy.resolve(path: string, row: any): any
	local parts = string.split(path, ".")
	local current: any
	if parts[1] == SELF then
		current = row
	else
		current = configModule(parts[1])
	end
	for index = 2, #parts do
		if type(current) ~= "table" then
			error("Copy: path " .. path .. " does not resolve", 0)
		end
		current = current[parts[index]]
	end
	if current == nil then
		error("Copy: path " .. path .. " does not resolve", 0)
	end
	return current
end

function Copy.convert(value: number, kind: string?): number
	if kind == nil or kind == "number" then
		return value
	elseif kind == "percent" then
		return value * HUNDRED
	elseif kind == "inverse" then
		return 1 / value
	elseif kind == "div60" then
		return value / SECONDS_PER_MINUTE
	elseif kind == "div3600" then
		return value / SECONDS_PER_HOUR
	end
	error("Copy: unknown kind " .. kind, 0)
end

function Copy.fillNumber(value: number): string
	local rounded = math.floor(value * HUNDRED + 0.5) / HUNDRED
	local text = string.format("%.2f", rounded)
	text = string.gsub(text, "0+$", "")
	text = string.gsub(text, "%.$", "")
	return text
end

function Copy.placeholders(text: string): { string }
	local names = {}
	for name in string.gmatch(text, "{(%w+)}") do
		table.insert(names, name)
	end
	return names
end

function Copy.fill(text: string, fill: FillTable?, row: any): string
	if not fill then
		return text
	end
	local result = string.gsub(text, "{(%w+)}", function(name: string): string?
		local entry = fill[name]
		if not entry then
			return nil
		end
		local value = Copy.resolve(entry.From, row)
		return Copy.fillNumber(Copy.convert(value, entry.As))
	end)
	return result
end

function Copy.row(row: any, field: string, index: number?): string
	local value = row[field]
	if type(value) == "table" then
		value = value[index or 1]
	end
	return Copy.fill(value, row.Fill, row)
end

function Copy.quest(text: string, target: number, one: string?): string
	if target == 1 and one then
		return one
	end
	local result = string.gsub(text, "{n}", Copy.fillNumber(target))
	return result
end

function Copy.named(text: string, values: { [string]: string }): string
	local result = string.gsub(text, "{(%w+)}", function(name: string): string?
		return values[name]
	end)
	return result
end

return Copy

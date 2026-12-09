--!strict
-- The values of `Game.LiveKeys`, read only through here. Each key's default is its Config value; a live value from
-- the server's ConfigService (or, on a client, the server's copy in world state) is used when it has the right shape.
local Config = script.Parent:WaitForChild("Config")
local Signal = require(script.Parent.Signal)
local Game = require(Config.Game) :: any

local LiveConfig = {}

export type Row = { Key: string, From: string, Field: string? }

local rows: { [string]: Row } = {}
local order: { string } = {}
for _, row in Game.LiveKeys do
	rows[row.Key] = row
	table.insert(order, row.Key)
end

local source: ((key: string) -> any)? = nil

LiveConfig.Changed = Signal.new() :: Signal.Signal<string>

local function rowOf(key: string): Row
	local row = rows[key]
	if not row then
		error("not a live key: " .. key, 2)
	end
	return row
end

local function resolve(path: string): any
	local parts = string.split(path, ".")
	local module = Config:FindFirstChild(parts[1])
	if not module then
		error("no Config module " .. parts[1], 0)
	end
	local node: any = require(module :: ModuleScript)
	for index = 2, #parts do
		node = if type(node) == "table" then node[parts[index]] else nil
	end
	return node
end

-- A row's identity in a list the live value adds to: the city event's Id or the code's text.
local function identity(item: any): string?
	if type(item) ~= "table" then
		return nil
	end
	local id = item.Id or item.Code
	return if type(id) == "string" then id else nil
end

function LiveConfig.keys(): { string }
	return table.clone(order)
end

function LiveConfig.default(key: string): any
	local row = rowOf(key)
	local value = resolve(row.From)
	if row.Field then
		local map: { [string]: any } = {}
		for _, item in value do
			local id = identity(item)
			if id then
				map[id] = item[row.Field]
			end
		end
		return map
	end
	return value
end

-- Whether `value` may stand for `key`: the default's type, and for a table every entry shaped like the default's.
function LiveConfig.accepts(key: string, value: any): boolean
	local row = rowOf(key)
	local default = LiveConfig.default(key)
	if type(value) ~= type(default) then
		return false
	end
	if type(value) ~= "table" then
		return true
	end
	if row.Field then
		for id, entry in value do
			if default[id] == nil or type(entry) ~= type(default[id]) then
				return false
			end
		end
		return true
	end
	local sample = default[1]
	for _, item in value do
		local id = identity(item)
		if not id or (sample ~= nil and type(item) ~= type(sample)) then
			return false
		end
		if type(item.Reward) == "table" and (type(item.Reward.Kind) ~= "string" or type(item.Reward.Value) ~= "number") then
			return false
		end
	end
	return true
end

-- A live table adds to its default: a Field map overrides the ids it names, a list adds rows or replaces one with the same identity.
local function merged(key: string, default: any, live: any): any
	local row = rowOf(key)
	if row.Field then
		local map = table.clone(default)
		for id, entry in live do
			map[id] = entry
		end
		return map
	end
	local list = table.clone(default)
	for _, item in live do
		local id = identity(item)
		local replaced = false
		for index, existing in list do
			if identity(existing) == id then
				list[index] = item
				replaced = true
				break
			end
		end
		if not replaced then
			table.insert(list, item)
		end
	end
	return list
end

function LiveConfig.get(key: string): any
	local default = LiveConfig.default(key)
	local live = if source then source(key) else nil
	if live == nil or not LiveConfig.accepts(key, live) then
		return default
	end
	if type(default) == "table" then
		return merged(key, default, live)
	end
	return live
end

function LiveConfig.setSource(read: ((key: string) -> any)?)
	source = read
end

function LiveConfig.source(): ((key: string) -> any)?
	return source
end

return LiveConfig

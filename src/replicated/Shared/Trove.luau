--!strict
local Trove = {}
Trove.__index = Trove

export type Trove = {
	add: <T>(self: Trove, item: T) -> T,
	connect: (self: Trove, signal: any, handler: (...any) -> ()) -> any,
	extend: (self: Trove) -> Trove,
	clean: (self: Trove) -> (),
	Destroy: (self: Trove) -> (),
}

local function release(item: any)
	local kind = typeof(item)
	if kind == "function" then
		item()
	elseif kind == "RBXScriptConnection" then
		item:Disconnect()
	elseif kind == "Instance" then
		item:Destroy()
	elseif kind == "thread" then
		if coroutine.status(item) ~= "dead" and item ~= coroutine.running() then
			task.cancel(item)
		end
	elseif kind == "table" then
		if type(item.Destroy) == "function" then
			item:Destroy()
		elseif type(item.Disconnect) == "function" then
			item:Disconnect()
		elseif type(item.clean) == "function" then
			item:clean()
		end
	end
end

function Trove.new(): Trove
	return setmetatable({ _items = {} }, Trove) :: any
end

function Trove.add(self: any, item: any): any
	table.insert(self._items, item)
	return item
end

function Trove.connect(self: any, signal: any, handler: (...any) -> ()): any
	return self:add(signal:Connect(handler))
end

function Trove.extend(self: any): Trove
	return self:add(Trove.new())
end

function Trove.clean(self: any)
	local items = self._items
	self._items = {}
	for index = #items, 1, -1 do
		release(items[index])
	end
end

function Trove.Destroy(self: any)
	self:clean()
end

return Trove

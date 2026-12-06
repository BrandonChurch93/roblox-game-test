--!strict
local Log = {}

local errorHook: ((tag: string, message: string) -> ())? = nil
local errorCounts: { [string]: number } = {}

local function compose(tag: string, message: string, ...: any): string
	if select("#", ...) > 0 then
		local ok, formatted = pcall(string.format, message, ...)
		message = if ok then formatted else message
	end
	return "[" .. tag .. "] " .. message
end

function Log.info(tag: string, message: string, ...: any)
	print(compose(tag, message, ...))
end

function Log.warn(tag: string, message: string, ...: any)
	warn(compose(tag, message, ...))
end

function Log.error(tag: string, message: string, ...: any)
	local text = compose(tag, message, ...)
	errorCounts[tag] = (errorCounts[tag] or 0) + 1
	task.spawn(error, text, 0)
	if errorHook then
		task.spawn(errorHook, tag, text)
	end
end

function Log.setErrorHook(hook: (tag: string, message: string) -> ())
	errorHook = hook
end

function Log.errorCounts(): { [string]: number }
	return table.clone(errorCounts)
end

return Log

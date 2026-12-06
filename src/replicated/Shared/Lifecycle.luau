--!strict
local RunService = game:GetService("RunService")

local Log = require(script.Parent.Log)

local Lifecycle = {}

export type Module = { init: (() -> ())?, start: (() -> ())? }

local PHASES = { "init", "start" }

local function call(tag: string, name: string, phase: string, callback: () -> any): (boolean, any)
	local ok, result = xpcall(callback, debug.traceback)
	if not ok then
		Log.error(tag, "%s failed in %s: %s", name, phase, tostring(result))
	end
	return ok, result
end

function Lifecycle.run(tag: string, folder: Instance, order: { string }): (boolean, { [string]: Module })
	local stopOnFailure = RunService:IsStudio()
	local loaded: { [string]: Module } = {}
	local clean = true

	for _, name in order do
		local ok, result = call(tag, name, "require", function()
			return require(folder:WaitForChild(name) :: any)
		end)
		if ok then
			loaded[name] = result
		else
			clean = false
			if stopOnFailure then
				Log.error(tag, "Boot stopped at %s", name)
				return false, loaded
			end
		end
	end

	for _, phase in PHASES do
		for _, name in order do
			local module = loaded[name]
			local callback = module and (module :: any)[phase]
			if module and callback then
				local ok = call(tag, name, phase, callback)
				if ok then
					Log.info(tag, "%s %s", name, phase)
				else
					clean = false
					loaded[name] = nil
					if stopOnFailure then
						Log.error(tag, "Boot stopped at %s", name)
						return false, loaded
					end
				end
			end
		end
	end

	return clean, loaded
end

return Lifecycle

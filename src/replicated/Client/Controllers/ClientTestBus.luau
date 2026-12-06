--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local StateController = require(script.Parent.StateController)

local ClientTestBus = {}

export type Arguments = { [string]: any }
export type Command = (arguments: Arguments) -> any

local BUS_NAME = "ClientTestBus"

local commands: { [string]: Command } = {}
local bus: BindableFunction? = nil

local function deepCopy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, child in value do
		copy[key] = deepCopy(child)
	end
	return copy
end

function ClientTestBus.register(name: string, run: Command)
	if commands[name] then
		error("ClientTestBus: command " .. name .. " is registered twice", 2)
	end
	commands[name] = run
end

function ClientTestBus.run(name: string, arguments: Arguments?): (boolean, any)
	local run = commands[name]
	if not run then
		return false, "no command named " .. tostring(name)
	end
	local results = table.pack(xpcall(run, debug.traceback, arguments or {}))
	if not results[1] then
		return false, tostring(results[2])
	end
	return true, results[2]
end

function ClientTestBus.init()
	ClientTestBus.register("ping", function()
		return { Pong = true, Ready = StateController.isReady(), Time = StateController.serverNow() }
	end)
	ClientTestBus.register("getState", function(arguments: Arguments)
		return deepCopy(StateController.get(arguments.Path or {}))
	end)
	ClientTestBus.register("getWorld", function(arguments: Arguments)
		return deepCopy(StateController.getWorld(arguments.Path or {}))
	end)
	ClientTestBus.register("getPublic", function(arguments: Arguments)
		if arguments.UserId == nil then
			return deepCopy(StateController.allPublic())
		end
		return deepCopy(StateController.getPublic(arguments.UserId))
	end)
end

function ClientTestBus.start()
	if not RunService:IsStudio() then
		return
	end
	local created = Instance.new("BindableFunction")
	created.Name = BUS_NAME
	created.OnInvoke = function(name: string, arguments: Arguments?)
		local ok, result = ClientTestBus.run(name, arguments)
		if ok then
			return { ok = true, result = result }
		end
		return { ok = false, error = result }
	end
	created.Parent = Players.LocalPlayer:WaitForChild("PlayerScripts")
	bus = created
end

function ClientTestBus.stop()
	if bus then
		bus:Destroy()
		bus = nil
	end
end

return ClientTestBus

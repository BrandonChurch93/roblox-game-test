--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Net = require(Shared.Net)
local Signal = require(Shared.Signal)
local Types = require(Shared.Types)
local Settings = require(Shared.Config.Settings) :: any
local ActorService = require(script.Parent.ActorService)
local StateService = require(script.Parent.StateService)

local SettingsService = {}

type Actor = Types.Actor

SettingsService.Changed = Signal.new() :: Signal.Signal<Actor, string, any>

local REMOTE = "SetSetting"
local TRADE_REQUESTS = "TradeRequests"

function SettingsService.isValid(name: any, value: any): boolean
	if type(name) ~= "string" then
		return false
	end
	local default = Settings.Defaults[name]
	if default == nil or type(value) ~= type(default) then
		return false
	end
	if type(value) == "number" then
		return value == value and value >= Settings.VolumeMin and value <= Settings.VolumeMax
	end
	if name == TRADE_REQUESTS then
		return table.find(Settings.TradeRequestModes, value) ~= nil
	end
	return type(value) == "boolean"
end

function SettingsService.set(actor: Actor, name: string, value: any): boolean
	if not SettingsService.isValid(name, value) then
		return false
	end
	StateService.set(actor, { "Settings", name }, value)
	SettingsService.Changed:Fire(actor, name, value)
	return true
end

function SettingsService.get(actor: Actor, name: string): any
	return StateService.get(actor, { "Settings", name })
end

function SettingsService.init() end

function SettingsService.start()
	Net.on(REMOTE, function(player: Player, name: string, value: any)
		local actor = ActorService.get(player)
		if not actor or not SettingsService.set(actor, name, value) then
			Net.reject(player, REMOTE)
		end
	end)
end

return SettingsService

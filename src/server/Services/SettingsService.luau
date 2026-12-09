--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Net = require(Shared.Net)
local Signal = require(Shared.Signal)
local Types = require(Shared.Types)
local News = require(Shared.Config.News) :: any
local Settings = require(Shared.Config.Settings) :: any
local ActorService = require(script.Parent.ActorService)
local AdminService = require(script.Parent.AdminService)
local StateService = require(script.Parent.StateService)

local SettingsService = {}

type Actor = Types.Actor

SettingsService.Changed = Signal.new() :: Signal.Signal<Actor, string, any>

local REMOTE = "SetSetting"
local TRADE_REQUESTS = "TradeRequests"
local SEEN_NEWS = "SeenNews"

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

function SettingsService.newestNews(): string?
	local newest = News.Entries[#News.Entries]
	return if newest then newest.Version else nil
end

function SettingsService.init()
	AdminService.register("setNews", function(arguments, caller)
		local actor = AdminService.target(arguments, caller)
		StateService.set(actor, { "NewsSeen" }, tostring(arguments.Version or ""))
		return StateService.get(actor, { "NewsSeen" })
	end)
end

function SettingsService.start()
	Net.on(REMOTE, function(player: Player, name: string, value: any)
		local actor = ActorService.get(player)
		if not actor or not SettingsService.set(actor, name, value) then
			Net.reject(player, REMOTE)
		end
	end)
	Net.on(SEEN_NEWS, function(player: Player)
		local actor = ActorService.get(player)
		local version = SettingsService.newestNews()
		if not actor or not version then
			Net.reject(player, SEEN_NEWS)
			return
		end
		StateService.set(actor, { "NewsSeen" }, version)
	end)
end

return SettingsService

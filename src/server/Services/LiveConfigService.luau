--!strict
local ConfigService = game:GetService("ConfigService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local LiveConfig = require(Shared.LiveConfig)
local Log = require(Shared.Log)
local AdminService = require(script.Parent.AdminService)
local StateService = require(script.Parent.StateService)

local LiveConfigService = {}

local TAG = "LiveConfig"
local WORLD_PATH = "Live"
-- Never sent to clients: a code is secret until it is announced.
local PRIVATE: { [string]: boolean } = { Codes = true }

local snapshot: any = nil
local values: { [string]: any } = {}
local overrides: { [string]: any } = {}

local function read(key: string): any
	if overrides[key] ~= nil then
		return overrides[key]
	end
	return values[key]
end

local function encoded(value: any): string
	local ok, text = pcall(HttpService.JSONEncode, HttpService, value)
	return if ok then text else tostring(value)
end

local function publish()
	local shared: { [string]: any } = {}
	for _, key in LiveConfig.keys() do
		local value = read(key)
		if not PRIVATE[key] and value ~= nil and LiveConfig.accepts(key, value) then
			shared[key] = value
		end
	end
	StateService.setWorld({ WORLD_PATH }, shared)
end

-- Reads every key again and tells listeners which effective values moved.
local function reload(change: () -> ())
	local before: { [string]: string } = {}
	for _, key in LiveConfig.keys() do
		before[key] = encoded(LiveConfig.get(key))
	end
	change()
	publish()
	for _, key in LiveConfig.keys() do
		if encoded(LiveConfig.get(key)) ~= before[key] then
			Log.info(TAG, "%s is now %s", key, encoded(LiveConfig.get(key)))
			LiveConfig.Changed:Fire(key)
		end
	end
end

local function readSnapshot()
	for _, key in LiveConfig.keys() do
		local ok, value = pcall(function()
			return snapshot:GetValue(key)
		end)
		values[key] = if ok then value else nil
		if ok and value ~= nil and not LiveConfig.accepts(key, value) then
			Log.warn(TAG, "%s has a live value of the wrong shape; the Config value stays", key)
		end
	end
end

function LiveConfigService.init()
	LiveConfig.setSource(read)
	AdminService.register("liveSet", function(arguments)
		local key = tostring(arguments.Key)
		LiveConfig.default(key)
		reload(function()
			overrides[key] = arguments.Value
		end)
		return { Value = LiveConfig.get(key), Accepted = LiveConfig.accepts(key, arguments.Value) }
	end)
	AdminService.register("liveClear", function()
		reload(function()
			table.clear(overrides)
		end)
		return true
	end)
	AdminService.register("liveGet", function()
		local list: { [string]: any } = {}
		for _, key in LiveConfig.keys() do
			list[key] = if PRIVATE[key] then #LiveConfig.get(key) else LiveConfig.get(key)
		end
		return { Values = list, Snapshot = snapshot ~= nil }
	end)
end

function LiveConfigService.start()
	publish()
	task.spawn(function()
		local ok, result = pcall(function()
			return ConfigService:GetConfigAsync()
		end)
		if not ok then
			Log.info(TAG, "ConfigService gave no snapshot (%s); the Config values stand", tostring(result))
			return
		end
		snapshot = result
		reload(readSnapshot)
		snapshot.UpdateAvailable:Connect(function()
			snapshot:Refresh()
			reload(readSnapshot)
		end)
	end)
end

return LiveConfigService

--!strict
-- The client's side of LiveConfig, and the two standing banners: the maintenance message and a scheduled restart.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Format = require(Shared.Format)
local LiveConfig = require(Shared.LiveConfig)
local Text = require(Shared.Config.Text) :: any
local UI = script.Parent.Parent:WaitForChild("UI")
local Banner = require(UI.Components.Banner)
local NotificationController = require(script.Parent.NotificationController)
local StateController = require(script.Parent.StateController)

local ServerNoticeController = {}

local T = Text.Server
local LIVE_PATH = { "Live" }
local RESTART_PATH = { "Restart" }
-- Above the passing banner and the trade card in the banner column.
local MAINTENANCE_ORDER = -2
local RESTART_ORDER = -1

local releases: { () -> () } = {}
local maintenance: Banner.Banner? = nil
local restart: Banner.Banner? = nil
local restartThread: thread? = nil
local lastLive: { [string]: any } = {}

local function show(current: Banner.Banner?, text: string, tone: Banner.Tone, glyph: string, order: number): Banner.Banner
	if current then
		current:setText(text)
		return current
	end
	local made = Banner.new({ Text = text, Tone = tone, Glyph = glyph })
	NotificationController.attachTop(made.Instance, order)
	return made
end

local function refreshMaintenance()
	local message = LiveConfig.get("MaintenanceMessage")
	if type(message) == "string" and message ~= "" then
		maintenance = show(maintenance, message, "info", "info", MAINTENANCE_ORDER)
	elseif maintenance then
		maintenance:dismiss()
		maintenance = nil
	end
end

local function restartLine(at: number): string
	local left = at - workspace:GetServerTimeNow()
	if left <= 0 then
		return T.RestartNow
	end
	return Copy.named(T.Restart, { time = Format.clock(left) })
end

local function refreshRestart(value: any)
	if restartThread then
		task.cancel(restartThread)
		restartThread = nil
	end
	local at = if type(value) == "table" then value.At else nil
	if type(at) ~= "number" then
		if restart then
			restart:dismiss()
			restart = nil
		end
		return
	end
	restart = show(restart, restartLine(at), "event", "clock", RESTART_ORDER)
	restartThread = task.spawn(function()
		while restart do
			task.wait(1)
			if restart then
				restart:setText(restartLine(at))
			end
		end
	end)
end

local function onLive(value: any)
	local now = if type(value) == "table" then value else {}
	for _, key in LiveConfig.keys() do
		if now[key] ~= lastLive[key] then
			LiveConfig.Changed:Fire(key)
		end
	end
	lastLive = table.clone(now)
	refreshMaintenance()
end

function ServerNoticeController.init()
	LiveConfig.setSource(function(key: string): any
		return StateController.getWorld({ "Live", key })
	end)
end

function ServerNoticeController.start()
	table.insert(releases, StateController.observeWorld(LIVE_PATH, onLive))
	table.insert(releases, StateController.observeWorld(RESTART_PATH, refreshRestart))
	onLive(StateController.getWorld(LIVE_PATH))
	refreshRestart(StateController.getWorld(RESTART_PATH))
end

function ServerNoticeController.stop()
	for _, release in releases do
		release()
	end
	table.clear(releases)
	if restartThread then
		task.cancel(restartThread)
		restartThread = nil
	end
end

return ServerNoticeController

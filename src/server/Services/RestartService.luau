--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Log = require(Shared.Log)
local ActorService = require(script.Parent.ActorService)
local AdminService = require(script.Parent.AdminService)
local DataService = require(script.Parent.DataService)
local StateService = require(script.Parent.StateService)

local RestartService = {}

local TAG = "RestartService"
local WORLD_PATH = "Restart"

-- Roblox moves the players when the time comes; the game shows the time left and saves everyone now.
local function scheduled(at: number, reason: string)
	StateService.setWorld({ WORLD_PATH }, { At = at, Reason = reason })
	local saved = 0
	for _, actor in ActorService.all() do
		if actor.Player and DataService.save(actor) then
			saved += 1
		end
	end
	Log.info(TAG, "restart at %d (%s): saved %d players", math.floor(at), reason, saved)
	return saved
end

function RestartService.init()
	AdminService.register("restartScheduled", function(arguments)
		local seconds = tonumber(arguments.Seconds) or 0
		if seconds <= 0 then
			StateService.setWorld({ WORLD_PATH }, nil)
			return { Saved = 0 }
		end
		return { Saved = scheduled(workspace:GetServerTimeNow() + seconds, "Test") }
	end)
end

function RestartService.start()
	(game :: any).ServerRestartScheduled:Connect(function(restartTime: DateTime, source: Enum.CloseReason)
		scheduled(restartTime.UnixTimestampMillis / 1000, source.Name)
	end)
end

return RestartService

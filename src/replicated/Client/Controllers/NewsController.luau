--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local TutorialFlow = require(Shared.TutorialFlow)
local News = require(Shared.Config.News) :: any
local ClientTestBus = require(script.Parent.ClientTestBus)
local PhotoController = require(script.Parent.PhotoController)
local StateController = require(script.Parent.StateController)
local UIController = require(script.Parent.UIController)

local NewsController = {}

local SCREEN = "News"

local due = false
local connection: RBXScriptConnection? = nil

local function newest(): string?
	local entry = News.Entries[#News.Entries]
	return if entry then entry.Version else nil
end

-- Decided once at join: a player who finishes the tutorial mid session sees it next time, not stacked on the tutorial's last card.
local function decide(): boolean
	local version = newest()
	return version ~= nil
		and StateController.get("NewsSeen") ~= version
		and TutorialFlow.normalize(StateController.get("Tutorial")).Done == true
end

local function tryOpen()
	if not due or UIController.isBlocking() or PhotoController.isActive() then
		return
	end
	due = false
	if connection then
		connection:Disconnect()
		connection = nil
	end
	UIController.open(SCREEN)
end

function NewsController.init()
	ClientTestBus.register("newsState", function()
		return { Due = due, Seen = StateController.get("NewsSeen"), Newest = newest() }
	end)
	ClientTestBus.register("newsCheck", function()
		due = decide()
		tryOpen()
		return UIController.current() == SCREEN
	end)
end

function NewsController.start()
	due = decide()
	if not due then
		return
	end
	connection = UIController.Changed:Connect(function()
		task.defer(tryOpen)
	end)
	task.defer(tryOpen)
end

return NewsController

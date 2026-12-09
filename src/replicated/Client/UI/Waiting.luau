--!strict
-- What each screen has waiting for the player, for the Menu tiles and the HUD badges.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local DailyRules = require(Shared.DailyRules)
local IndexBook = require(Shared.IndexBook)
local QuestRules = require(Shared.QuestRules)
local SeasonRules = require(Shared.SeasonRules)
local Rewards = require(Shared.Config.Rewards) :: any
local Season = require(Shared.Config.Season) :: any
local RewardView = require(script.Parent.RewardView)

local Waiting = {}

local SECONDS_PER_MINUTE = 60
local KINDS = { "Daily", "Weekly" }
local TRACKS = { "Free", "Premium" }

Waiting.Paths = {
	{ "Index" },
	{ "IndexClaimed" },
	{ "Quests" },
	{ "Seasons", Season.Id },
	{ "Daily" },
	{ "Session", "GiftsClaimed" },
	{ "Session", "PlaySeconds" },
	{ "Session", "Passes" },
	{ "Purchases", "GiftedPasses" },
	{ "Session", "TradeAsks" },
}

function Waiting.trade(StateController: any): number
	local count = 0
	for _ in StateController.get({ "Session", "TradeAsks" }) or {} do
		count += 1
	end
	return count
end

function Waiting.index(StateController: any): number
	return #IndexBook.claimable(StateController.get("Index") or {}, StateController.get("IndexClaimed") or {})
end

function Waiting.quests(StateController: any): number
	local quests = StateController.get("Quests") or {}
	local ready = 0
	for _, kind in KINDS do
		for _, entry in quests[kind] or {} do
			if not entry.Claimed and entry.Progress >= QuestRules.target(kind :: any, entry.Id, entry.Tier) then
				ready += 1
			end
		end
	end
	return ready
end

function Waiting.pass(StateController: any): number
	local entry = StateController.get({ "Seasons", Season.Id })
	if not entry then
		return 0
	end
	local ready = 0
	local _, current = SeasonRules.position(entry)
	for tier = 1, current do
		for _, track in TRACKS do
			if SeasonRules.state(entry, track :: any, tier) == "claimable" then
				ready += 1
			end
		end
	end
	return ready
end

function Waiting.rewards(StateController: any): number
	local ready = 0
	local daily = StateController.get("Daily")
	if daily then
		local state = DailyRules.state(daily, StateController.serverNow(), RewardView.isVip(StateController))
		if state.CanClaim then
			ready += 1
		end
		if state.CanVip then
			ready += 1
		end
	end
	local played = StateController.get({ "Session", "PlaySeconds" }) or 0
	for index, row in Rewards.Playtime do
		if StateController.get({ "Session", "GiftsClaimed", tostring(index) }) ~= true and played >= row.Minutes * SECONDS_PER_MINUTE then
			ready += 1
		end
	end
	return ready
end

Waiting.ByScreen = {
	Index = Waiting.index,
	Quests = Waiting.quests,
	BayPass = Waiting.pass,
	Rewards = Waiting.rewards,
	Trade = Waiting.trade,
}

function Waiting.total(StateController: any): number
	local sum = 0
	for _, count in Waiting.ByScreen do
		sum += count(StateController)
	end
	return sum
end

return Waiting

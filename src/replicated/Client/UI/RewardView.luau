--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local RewardText = require(Shared.RewardText)

local RewardView = {}

local VIP_PASS = "vip"

RewardView.Paths = { { "Session", "Income" }, { "Reach" }, { "Index" }, { "Session", "Policy" } }

function RewardView.get(StateController: any): RewardText.View
	return {
		Income = StateController.get({ "Session", "Income" }) or 0,
		Reach = StateController.get("Reach") or 1,
		Restricted = StateController.get({ "Session", "Policy", "PaidRandomRestricted" }) == true,
		Index = StateController.get("Index") or {},
	}
end

function RewardView.isVip(StateController: any): boolean
	return StateController.get({ "Session", "Passes", VIP_PASS }) == true or StateController.get({ "Purchases", "GiftedPasses", VIP_PASS }) == true
end

return RewardView

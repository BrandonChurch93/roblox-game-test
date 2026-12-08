--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Net = require(Shared.Net)
local Theme = require(Shared.Config.Theme) :: any

local ReactionService = {}

function ReactionService.react(player: Player, id: string): boolean
	if type(id) ~= "string" or not table.find(Theme.Reactions, id) then
		return false
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return false
	end
	Net.fireAll("Reacted", player.UserId, id)
	return true
end

function ReactionService.init() end

function ReactionService.start()
	Net.on("React", function(player: Player, id: string)
		ReactionService.react(player, id)
	end)
end

return ReactionService

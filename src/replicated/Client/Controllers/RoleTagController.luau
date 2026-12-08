--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UI = script.Parent.Parent:WaitForChild("UI")
local Glyph = require(UI.Glyph)
local Make = require(UI.Make)
local Theme = require(UI.Theme)
local ClientTestBus = require(script.Parent.ClientTestBus)
local StateController = require(script.Parent.StateController)
local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Game = require(Config.Game) :: any
local Roles = require(Config.Roles) :: any
local ThemeConfig = require(Config.Theme) :: any

local RoleTagController = {}

local LOOK = ThemeConfig.RoleTag
local DEFAULT_ROLE: string = Roles.Order[1]
local GLYPHS: { [string]: string } = Theme.Component.RoleGlyphs

type Tag = { Board: BillboardGui, Role: string, Head: BasePart }

local tags: { [string]: Tag } = {}
local connections: { RBXScriptConnection } = {}
local watched: { [Instance]: RBXScriptConnection } = {}
local folder: Folder? = nil
local pending = false

local function characterOf(key: string): Model?
	local userId = tonumber(key)
	local player = userId and Players:GetPlayerByUserId(userId)
	if player then
		return player.Character
	end
	local bodies = workspace:FindFirstChild(Game.Testing.SimBodies)
	local body = bodies and bodies:FindFirstChild(key)
	return if body and body:IsA("Model") then body else nil
end

local function drop(key: string)
	local tag = tags[key]
	if tag then
		tag.Board:Destroy()
		tags[key] = nil
	end
end

local function make(head: BasePart, roleId: string): BillboardGui
	local size: number = LOOK.Px
	local board = Make.new("BillboardGui", {
		Name = "RoleTag",
		Adornee = head,
		Size = UDim2.fromOffset(size, size),
		SizeOffset = Vector2.new(0, 0.5),
		StudsOffsetWorldSpace = Vector3.new(0, LOOK.LiftStuds, 0),
		MaxDistance = LOOK.MaxDistanceStuds,
		LightInfluence = 0,
		ResetOnSpawn = false,
	}, folder) :: BillboardGui
	local disc = Make.frame({
		Name = "Disc",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -LOOK.RingPx * 2, 1, -LOOK.RingPx * 2),
		BackgroundTransparency = 0,
		BackgroundColor3 = Theme.roleFill(roleId),
	}, board)
	Make.corner(disc, "Full")
	local ring = Make.stroke(disc, LOOK.RingPx, LOOK.Ring)
	ring.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local glyph = Glyph.new(GLYPHS[roleId], LOOK.GlyphPx, Theme.roleText())
	glyph.AnchorPoint = Vector2.new(0.5, 0.5)
	glyph.Position = UDim2.fromScale(0.5, 0.5)
	glyph.Parent = disc
	return board
end

local refresh: () -> ()

local function schedule()
	if pending then
		return
	end
	pending = true
	task.defer(function()
		pending = false
		refresh()
	end)
end

local function watch(character: Model)
	if watched[character] then
		return
	end
	-- An avatar's look can arrive after the body and swap the head part; the tag follows the new one.
	watched[character] = character.ChildAdded:Connect(function(child: Instance)
		if child.Name == "Head" then
			schedule()
		end
	end)
end

function refresh()
	local seen: { [string]: boolean } = {}
	for key, entry in StateController.allPublic() do
		local roleId = entry.Role
		local character = characterOf(key)
		local head = character and character:FindFirstChild("Head")
		if character then
			watch(character)
		end
		if type(roleId) == "string" and roleId ~= DEFAULT_ROLE and Roles.ById[roleId] and head and head:IsA("BasePart") then
			seen[key] = true
			local tag = tags[key]
			if not (tag and tag.Role == roleId and tag.Head == head and tag.Board.Parent) then
				drop(key)
				tags[key] = { Board = make(head, roleId), Role = roleId, Head = head }
			end
		end
	end
	for key in tags do
		if not seen[key] then
			drop(key)
		end
	end
	for character, connection in watched do
		if not character.Parent then
			connection:Disconnect()
			watched[character] = nil
		end
	end
end

function RoleTagController.tags(): { [string]: string }
	local list = {}
	for key, tag in tags do
		list[key] = tag.Role
	end
	return list
end

function RoleTagController.init()
	ClientTestBus.register("roleTags", function()
		refresh()
		return RoleTagController.tags()
	end)
end

function RoleTagController.start()
	local made = Instance.new("Folder")
	made.Name = "RoleTags"
	made.Parent = workspace
	folder = made
	local function onPlayer(player: Player)
		table.insert(connections, player.CharacterAdded:Connect(schedule))
	end
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	table.insert(connections, Players.PlayerAdded:Connect(onPlayer))
	table.insert(connections, Players.PlayerRemoving:Connect(schedule))
	table.insert(connections, StateController.PublicChanged:Connect(function(_key: string, path: { string | number }?)
		if path == nil or #path == 0 or path[1] == "Role" then
			schedule()
		end
	end))
	table.insert(connections, workspace.ChildAdded:Connect(function(child: Instance)
		if child.Name == Game.Testing.SimBodies then
			table.insert(connections, child.ChildAdded:Connect(schedule))
			schedule()
		end
	end))
	local bodies = workspace:FindFirstChild(Game.Testing.SimBodies)
	if bodies then
		table.insert(connections, bodies.ChildAdded:Connect(schedule))
	end
	refresh()
end

function RoleTagController.stop()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	for _, connection in watched do
		connection:Disconnect()
	end
	table.clear(watched)
	for key in tags do
		drop(key)
	end
	if folder then
		folder:Destroy()
		folder = nil
	end
end

return RoleTagController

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
local TitleRules = require(Shared.TitleRules)
local Config = Shared:WaitForChild("Config")
local Game = require(Config.Game) :: any
local Roles = require(Config.Roles) :: any
local ThemeConfig = require(Config.Theme) :: any

local RoleTagController = {}

local LOOK = ThemeConfig.Nameplate
local DEFAULT_ROLE: string = Roles.Order[1]
local GLYPHS: { [string]: string } = Theme.Component.RoleGlyphs
local CROWN = "crown"
local KEY = "key"
local WATCHED: { [string]: boolean } = { Role = true, Title = true, Vip = true, Member = true, Carrying = true }

type Plate = { Name: string, Role: string, Title: string?, Vip: boolean, Member: boolean }
type Tag = { Board: BillboardGui, Plate: Plate, Head: BasePart }

local tags: { [string]: Tag } = {}
local connections: { RBXScriptConnection } = {}
local watched: { [Instance]: RBXScriptConnection } = {}
local folder: Folder? = nil
local pending = false

local function characterOf(key: string): (Model?, Player?)
	local userId = tonumber(key)
	local player = userId and Players:GetPlayerByUserId(userId)
	if player then
		return player.Character, player
	end
	local bodies = workspace:FindFirstChild(Game.Testing.SimBodies)
	local body = bodies and bodies:FindFirstChild(key)
	return if body and body:IsA("Model") then body else nil, nil
end

local function displayName(key: string, entry: any, character: Model, player: Player?): string
	if player then
		return player.DisplayName
	end
	if type(entry.Name) == "string" and entry.Name ~= "" then
		return entry.Name
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	return if humanoid and humanoid.DisplayName ~= "" then humanoid.DisplayName else key
end

local function same(a: Plate, b: Plate): boolean
	return a.Name == b.Name and a.Role == b.Role and a.Title == b.Title and a.Vip == b.Vip and a.Member == b.Member
end

local function drop(key: string)
	local tag = tags[key]
	if tag then
		tag.Board:Destroy()
		tags[key] = nil
	end
end

local function mark(name: string, order: number, parent: Instance)
	local glyph = Glyph.new(name, LOOK.MarkPx, Theme.text(LOOK.Mark, LOOK.Fill))
	glyph.LayoutOrder = order
	glyph.Parent = parent
end

local function make(head: BasePart, plate: Plate): BillboardGui
	local nameRow = math.max(LOOK.NamePx, LOOK.RoleDiscPx)
	local height = nameRow + (if plate.Title then LOOK.TitlePx + LOOK.GapPx else 0) + 2 * LOOK.PadPx
	local board = Make.new("BillboardGui", {
		Name = "Nameplate",
		Adornee = head,
		Size = UDim2.fromOffset(LOOK.WidthPx, height),
		SizeOffset = Vector2.new(0, 0.5),
		StudsOffsetWorldSpace = Vector3.new(0, LOOK.LiftStuds, 0),
		MaxDistance = LOOK.MaxDistanceStuds,
		LightInfluence = 0,
		ResetOnSpawn = false,
	}, folder) :: BillboardGui
	local strip = Make.fill(LOOK.Fill, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0, 1),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = LOOK.FillTransparency,
	}, board)
	Make.corner(strip, "Full")
	Make.padding(strip, LOOK.PadPx * 2, LOOK.PadPx, LOOK.PadPx * 2, LOOK.PadPx)
	Make.list(strip, "V", LOOK.GapPx, { HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center })
	local row = Make.frame({ Name = "NameRow", AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = 1 }, strip)
	Make.list(row, "H", LOOK.RowGapPx, { VerticalAlignment = Enum.VerticalAlignment.Center })
	local disc = Make.frame({
		Name = "Role",
		Size = UDim2.fromOffset(LOOK.RoleDiscPx, LOOK.RoleDiscPx),
		BackgroundTransparency = 0,
		BackgroundColor3 = Theme.roleFill(plate.Role),
		LayoutOrder = 1,
	}, row)
	Make.corner(disc, "Full")
	local glyph = Glyph.new(GLYPHS[plate.Role], LOOK.RoleGlyphPx, Theme.roleText())
	glyph.AnchorPoint = Vector2.new(0.5, 0.5)
	glyph.Position = UDim2.fromScale(0.5, 0.5)
	glyph.Parent = disc
	local name = Make.label(plate.Name, { Font = "Heading", Text = LOOK.Name, On = LOOK.Fill }, { TextSize = LOOK.NamePx, LayoutOrder = 2 }, row)
	name.Name = "Name"
	if plate.Vip then
		mark(CROWN, 3, row)
	end
	if plate.Member then
		mark(KEY, 4, row)
	end
	if plate.Title then
		local title = Make.label(plate.Title, { Font = "Body", Text = LOOK.Title, On = LOOK.Fill }, { TextSize = LOOK.TitlePx, LayoutOrder = 2 }, strip)
		title.Name = "Title"
	end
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
	-- An avatar's look can arrive after the body and swap the head part; the plate follows the new one.
	watched[character] = character.ChildAdded:Connect(function(child: Instance)
		if child.Name == "Head" or child:IsA("Humanoid") then
			schedule()
		end
	end)
end

local function plateOf(key: string, entry: any, character: Model, player: Player?): Plate
	local roleId = if type(entry.Role) == "string" and Roles.ById[entry.Role] then entry.Role else DEFAULT_ROLE
	local row = if type(entry.Title) == "string" then TitleRules.row(entry.Title) else nil
	return {
		Name = displayName(key, entry, character, player),
		Role = roleId,
		Title = if row then row.Name else nil,
		Vip = entry.Vip == true,
		Member = entry.Member == true,
	}
end

function refresh()
	local seen: { [string]: boolean } = {}
	local own = tostring(Players.LocalPlayer.UserId)
	for key, entry in StateController.allPublic() do
		local character, player = characterOf(key)
		if character and key ~= own then
			watch(character)
			local head = character:FindFirstChild("Head")
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			if humanoid then
				humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			end
			if head and head:IsA("BasePart") then
				seen[key] = true
				local plate = plateOf(key, entry, character, player)
				local tag = tags[key]
				if not (tag and same(tag.Plate, plate) and tag.Head == head and tag.Board.Parent) then
					drop(key)
					tags[key] = { Board = make(head, plate), Plate = plate, Head = head }
				end
				-- A pet held overhead covered the plate (loop pass 1, snatch alert 5); while it is carried its marker names it, so the plate steps aside.
				tags[key].Board.Enabled = entry.Carrying == nil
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
		list[key] = tag.Plate.Role
	end
	return list
end

function RoleTagController.plates(): { [string]: Plate }
	local list = {}
	for key, tag in tags do
		list[key] = table.clone(tag.Plate)
	end
	return list
end

function RoleTagController.init()
	ClientTestBus.register("roleTags", function()
		refresh()
		return RoleTagController.tags()
	end)
	ClientTestBus.register("nameplates", function()
		refresh()
		return RoleTagController.plates()
	end)
end

function RoleTagController.start()
	local made = Instance.new("Folder")
	made.Name = "Nameplates"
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
		if path == nil or #path == 0 or WATCHED[tostring(path[1])] then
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

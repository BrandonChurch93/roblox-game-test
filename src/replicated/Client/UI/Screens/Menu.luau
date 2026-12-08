--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local IndexBook = require(Shared.IndexBook)
local Text = require(Shared.Config.Text) :: any
local UI = script.Parent.Parent
local Focus = require(UI.Focus)
local Glyph = require(UI.Glyph)
local Layers = require(UI.Layers)
local Make = require(UI.Make)
local Motion = require(UI.Motion)
local Theme = require(UI.Theme)
local UiSound = require(UI.UiSound)
local Badge = require(UI.Components.Badge)
local Panel = require(UI.Components.Panel)
local Controllers = UI.Parent.Controllers

local T = Text.Menu
local COMPONENT = Theme.Component
local LIVE_FILL = "Paper"
local IDLE_FILL = "Sand"
local TILES = {
	{ Id = "Pets", Glyph = "paw" },
	{ Id = "Eggs", Glyph = "egg" },
	{ Id = "Garage", Glyph = "car" },
	{ Id = "Home", Glyph = "home" },
	{ Id = "Index", Glyph = "book" },
	{ Id = "Quests", Glyph = "scroll" },
	{ Id = "BayPass", Glyph = "flag" },
	{ Id = "Shop", Glyph = "cart" },
	{ Id = "Roles", Glyph = "badge" },
	{ Id = "Jobs", Glyph = "parcel" },
	{ Id = "Map", Glyph = "pin" },
	{ Id = "Trade", Glyph = "swap" },
	{ Id = "Leaderboards", Glyph = "trophy" },
	{ Id = "Rewards", Glyph = "gift" },
	{ Id = "Settings", Glyph = "gear" },
	{ Id = "Photo", Glyph = "camera" },
}

local function build(context: { close: () -> (), args: any })
	local UIController = require(Controllers.UIController) :: any
	local StateController = require(Controllers.StateController) :: any
	-- A tile's badge mirrors what its screen has waiting.
	local BADGES: { [string]: () -> number } = {
		Index = function()
			return #IndexBook.claimable(StateController.get("Index") or {}, StateController.get("IndexClaimed") or {})
		end,
	}
	local size: number = COMPONENT.MenuTileSize
	local columns: number = COMPONENT.MenuColumns
	local gap = Theme.Space.M
	local edge = Theme.Stroke.Regular
	local width = columns * size + (columns - 1) * gap + 2 * Theme.Space.XL + 2 * edge
	local panel = Panel.new({ Title = T.Title, Glyph = "grid", Name = "Menu", Width = width, OnClose = context.close })
	local grid = Make.frame({ Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y }, panel.Body)
	Make.new("UIGridLayout", {
		CellSize = UDim2.fromOffset(size, size),
		CellPadding = UDim2.fromOffset(gap, gap),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, grid)

	local connections: { RBXScriptConnection } = {}
	local badges: { Badge.Badge } = {}
	local first: GuiObject? = nil
	for order, tile in TILES do
		local live = UIController.has(tile.Id) and tile.Id ~= "Menu"
		local fill = if live then LIVE_FILL else IDLE_FILL
		local holder = Make.frame({ Name = tile.Id, LayoutOrder = order }, grid)
		local face = Make.fill(fill, { Name = "Face", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1) }, holder)
		Make.corner(face, "Medium")
		Make.stroke(face, if live then "Regular" else "Thin", if live then "Ink" else "TextMuted")
		if live then
			Make.shadow(face)
		end
		local scale = Make.scale(face)
		local column = Make.frame({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y }, face)
		Make.list(column, "V", Theme.Space.S, { HorizontalAlignment = Enum.HorizontalAlignment.Center })
		local glyph = Glyph.new(tile.Glyph, COMPONENT.GlyphSize.Huge, Theme.text(if live then "Ink" else "TextMuted", fill))
		glyph.LayoutOrder = 1
		glyph.Parent = column
		local name = Make.label(T.Tiles[tile.Id], { Size = "Label", Font = "Heading", Text = if live then "Ink" else "TextMuted", On = fill }, {
			LayoutOrder = 2,
			AutomaticSize = Enum.AutomaticSize.None,
			Size = UDim2.new(1, -2 * Theme.Space.S, 0, Theme.Size.Label),
			TextXAlignment = Enum.TextXAlignment.Center,
			TextScaled = true,
		}, column)
		Layers.fitText(name, Theme.Size.Caption, Theme.Size.Label)
		if not live then
			Make.label(Text.Common.ComingSoon, { Size = "Caption", Font = "Body", Text = "TextMuted", On = fill }, { LayoutOrder = 3 }, column)
		end
		local count = if live then (BADGES[tile.Id] and BADGES[tile.Id]() or 0) else 0
		if count > 0 then
			local badge = Badge.new({ Parent = face })
			badge:set(count)
			table.insert(badges, badge)
		end
		local hit = Make.hit({ Name = "Hit", Size = UDim2.fromScale(1, 1), ZIndex = 2, Selectable = live }, holder)
		if live then
			Focus.attach(hit, "Medium")
			first = first or hit
			for _, connection in Motion.pressable(hit, scale) do
				table.insert(connections, connection)
			end
			table.insert(connections, hit.Activated:Connect(function()
				UiSound.play("click")
				UIController.open(tile.Id)
			end))
		end
	end

	return {
		Panel = panel,
		FirstFocus = first,
		Destroy = function()
			for _, connection in connections do
				connection:Disconnect()
			end
			for _, badge in badges do
				badge:Destroy()
			end
		end,
	}
end

return {
	Name = "Menu",
	build = build,
}

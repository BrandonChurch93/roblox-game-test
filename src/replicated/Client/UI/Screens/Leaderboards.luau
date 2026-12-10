--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Format = require(Shared.Format)
local Net = require(Shared.Net)
local Races = require(Shared.Config.Races) :: any
local Stats = require(Shared.Config.Stats) :: any
local Text = require(Shared.Config.Text) :: any
local UI = script.Parent.Parent
local Glyph = require(UI.Glyph)
local Layers = require(UI.Layers)
local Make = require(UI.Make)
local Theme = require(UI.Theme)
local Components = UI.Components
local Button = require(Components.Button)
local Chip = require(Components.Chip)
local Panel = require(Components.Panel)
local Segmented = require(Components.Segmented)

local T = Text.Leaderboards
local COMPONENT = Theme.Component
local FILL = "Paper"
local ROW_FILL = "Sand"
local LINE = "Ink"
local SOFT = "InkSoft"
local MINE = "Teal"
local TAB_SERVER = "Server"
local TAB_GLOBAL = "Global"
local MEDALS = { "Sun", "Mist", "Warn" }
-- Paper with a thin edge, not Sand: the header's beige reused for a lesser card flattened the hierarchy (UI, loop pass 2).
local ALONE_FILL = "Paper"

type Owned = { Destroy: (any) -> () }

local function boardRow(id: string): any
	for _, row in Stats.Leaderboards do
		if row.Id == id then
			return row
		end
	end
	return Stats.Leaderboards[1]
end

local function routeRow(id: string): any
	for _, row in Races.Routes do
		if row.Id == id then
			return row
		end
	end
	return Races.Routes[1]
end

local function valueText(kind: string, value: number): string
	if kind == "cash" then
		return Format.cash(value)
	elseif kind == "time" then
		return Format.raceTime(value)
	end
	return Format.number(value)
end

local function build(context: { close: () -> (), args: any })
	local owned: { Owned } = {}
	local running = true
	local tab = TAB_SERVER
	local board: string = Stats.Leaderboards[1].Id
	local route: string = Races.Routes[1].Id
	local asked = 0
	local result: any? = nil

	local function keep<X>(object: X): X
		table.insert(owned, object :: any)
		return object
	end

	local load: () -> ()

	local panel = Panel.new({
		Title = T.Title,
		Glyph = "trophy",
		Name = "Leaderboards",
		Width = COMPONENT.BoardsPanelWidth,
		Height = COMPONENT.BoardsPanelHeight,
		Tabs = { { Id = TAB_SERVER, Text = T.Server }, { Id = TAB_GLOBAL, Text = T.Global } },
		SelectedTab = tab,
		OnTab = function(id: string)
			tab = id
			load()
		end,
		OnClose = context.close,
	})
	local body = panel.Body
	local layout = Make.list(body, "V", Theme.Space.M)
	-- Measured, not fixed: a short board left the panel a field of nothing under its rows (UI, loop pass 2).
	local fitting = layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		if not Layers.isSheet() and layout.AbsoluteContentSize.Y > 0 then
			panel:fit(math.ceil(layout.AbsoluteContentSize.Y / Layers.scale()))
		end
	end)

	local items = {}
	for _, row in Stats.Leaderboards do
		table.insert(items, { Id = row.Id, Text = row.Name })
	end
	local picker = Segmented.new({
		Items = items,
		Selected = board,
		Fill = not Layers.isSheet(),
		Parent = body,
		LayoutOrder = 1,
		OnChanged = function(id: string)
			board = id
			load()
		end,
	})
	local routes = Make.frame({ Name = "Routes", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2 }, body)
	Make.list(routes, "H", Theme.Space.S, { Wraps = true })
	local heading = Make.label("", { Size = "Title", Font = "Heading", Text = LINE, On = FILL }, { Name = "Heading", LayoutOrder = 3 }, body)
	local list = Make.frame({ Name = "Rows", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 4 }, body)
	Make.list(list, "V", Theme.Space.XS)
	local routeButtons: { Owned } = {}

	local function key(): string
		return if boardRow(board).PerRoute then route else board
	end

	local function drawRoutes()
		for _, object in routeButtons do
			object:Destroy()
		end
		table.clear(routeButtons)
		local perRoute = boardRow(board).PerRoute == true
		routes.Visible = perRoute
		if not perRoute then
			return
		end
		for index, row in Races.Routes do
			local chosen = row.Id == route
			table.insert(routeButtons, Button.new({
				Text = row.Name,
				Variant = if chosen then "primary" else "ghost",
				Size = "Small",
				Parent = routes,
				LayoutOrder = index,
				Name = row.Id,
				OnActivated = function()
					route = row.Id
					load()
				end,
			}))
		end
	end

	local function line(row: any, kind: string, order: number)
		local mine = row.Mine == true
		local face = Make.fill(if mine then FILL else ROW_FILL, {
			Name = "Row" .. tostring(order),
			Size = UDim2.new(1, 0, 0, COMPONENT.BoardRowHeight),
			LayoutOrder = order,
		}, list)
		Make.corner(face, "Medium")
		Make.stroke(face, if mine then "Heavy" else "Thin", if mine then MINE else LINE)
		Make.padding(face, Theme.Space.L, 0)
		Make.list(face, "H", Theme.Space.M, { VerticalAlignment = Enum.VerticalAlignment.Center })
		local on = if mine then FILL else ROW_FILL
		local medal = MEDALS[row.Rank]
		if medal then
			local slot = Make.frame({ Name = "Rank", Size = UDim2.fromOffset(COMPONENT.BoardRankWidth, COMPONENT.BoardRowHeight), LayoutOrder = 1 }, face)
			local disc = Make.fill(medal, {
				Name = "Medal",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(COMPONENT.BoardMedalSize, COMPONENT.BoardMedalSize),
			}, slot)
			Make.corner(disc, "Pill")
			Make.stroke(disc, "Regular", LINE)
			Make.label(Format.number(row.Rank), { Size = "Label", Font = "Numbers", Text = Theme.textOnRole(medal), On = medal }, {
				AutomaticSize = Enum.AutomaticSize.None,
				Size = UDim2.fromScale(1, 1),
				TextXAlignment = Enum.TextXAlignment.Center,
			}, disc)
		else
			Make.label(if row.Rank > 0 then Format.number(row.Rank) else "", { Size = "Label", Font = "Numbers", Text = SOFT, On = on }, {
				Name = "Rank",
				AutomaticSize = Enum.AutomaticSize.None,
				Size = UDim2.fromOffset(COMPONENT.BoardRankWidth, COMPONENT.BoardRowHeight),
				TextXAlignment = Enum.TextXAlignment.Center,
				LayoutOrder = 1,
			}, face)
		end
		local name = Make.label(row.Name, { Size = "Label", Font = "Heading", Text = LINE, On = on }, {
			Name = "Name",
			TextTruncate = Enum.TextTruncate.AtEnd,
			AutomaticSize = Enum.AutomaticSize.None,
			Size = UDim2.new(0, 0, 0, COMPONENT.BoardRowHeight),
			LayoutOrder = 2,
		}, face)
		Make.flex(name)
		if mine then
			keep(Chip.new({ Text = T.You, Fill = MINE, Size = "Medium", Parent = face, LayoutOrder = 3, Name = "You" }))
		end
		Make.label(valueText(kind, row.Value), { Size = "Title", Font = "Numbers", Text = LINE, On = on }, { Name = "Value", LayoutOrder = 4 }, face)
	end

	-- With one name on the board the panel was one row and a field of nothing; it says who else will show.
	-- One card that leads to the global board: two empty ranked rows read as rows that failed to load (UI, loop pass 3).
	local function alone(order: number)
		local card = Make.fill(ALONE_FILL, {
			Name = "Alone",
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = order,
		}, list)
		Make.new("UISizeConstraint", { MinSize = Vector2.new(0, COMPONENT.BoardRowHeight) }, card)
		Make.corner(card, "Medium")
		Make.stroke(card, "Thin", SOFT, COMPONENT.BoardGhostEdge)
		Make.padding(card, Theme.Space.L, Theme.Space.S)
		Make.list(card, "H", Theme.Space.M, { VerticalAlignment = Enum.VerticalAlignment.Center })
		local holder = Make.frame({ Name = "Rank", Size = UDim2.fromOffset(COMPONENT.BoardRankWidth, COMPONENT.BoardMedalSize), LayoutOrder = 1 }, card)
		local glyph = Glyph.new("people", COMPONENT.GlyphSize.Medium, Theme.text(SOFT, ALONE_FILL))
		glyph.AnchorPoint = Vector2.new(0.5, 0.5)
		glyph.Position = UDim2.fromScale(0.5, 0.5)
		glyph.Parent = holder
		local words = Make.label(T.Alone, { Size = "Body", Font = "Body", Text = SOFT, On = ALONE_FILL }, {
			Name = "Line",
			Size = UDim2.fromScale(0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = 2,
			TextWrapped = true,
		}, card)
		Make.flex(words)
		keep(Button.new({
			Text = T.SeeEveryone,
			Variant = "ghost",
			Size = "Small",
			Parent = card,
			LayoutOrder = 3,
			Name = "SeeEveryone",
			OnActivated = function()
				tab = TAB_GLOBAL
				if panel.Tabs then
					panel.Tabs:select(TAB_GLOBAL)
				end
				load()
			end,
		}))
	end

	local function note(text: string)
		Make.label(text, { Size = "Body", Font = "Body", Text = SOFT, On = FILL }, { Name = "Note", LayoutOrder = 1 }, list)
	end

	local function drawRows()
		for _, object in owned do
			object:Destroy()
		end
		table.clear(owned)
		for _, child in list:GetChildren() do
			if not child:IsA("UIListLayout") then
				child:Destroy()
			end
		end
		local row = boardRow(board)
		-- Only a race board needs a heading, for its route: elsewhere it repeated the chosen chip word for word.
		heading.Visible = row.PerRoute == true
		heading.Text = if row.PerRoute then Copy.named(T.Racers, { route = routeRow(route).Name }) else ""
		local current = result
		if not current or current.Key ~= key() then
			note(T.Loading)
			return
		end
		if #current.Rows == 0 then
			-- "Nobody is on this board" read wrong above the player's own row.
			note(if not current.Loaded then T.Loading elseif current.Mine then T.Unranked else T.Empty)
		end
		local shownMine = false
		for index, entry in current.Rows do
			line(entry, current.Kind, index)
			shownMine = shownMine or entry.Mine == true
		end
		if current.Mine and not shownMine then
			line(current.Mine, current.Kind, #current.Rows + 1)
		end
		if tab == TAB_SERVER and #current.Rows == 1 and current.Rows[1].Mine == true then
			alone(#current.Rows + 2)
		end
	end

	load = function()
		asked += 1
		local ticket = asked
		result = nil
		drawRoutes()
		drawRows()
		local wanted = key()
		local global = tab == TAB_GLOBAL
		task.spawn(function()
			local ok, value = Net.request("Leaderboard", wanted, global)
			if not running or ticket ~= asked then
				return
			end
			result = if ok and type(value) == "table" then value else { Key = wanted, Kind = "count", Rows = {}, Loaded = true }
			drawRows()
		end)
	end

	load()

	return {
		Panel = panel,
		FirstFocus = picker:hits()[1],
		Destroy = function()
			running = false
			fitting:Disconnect()
			for _, object in owned do
				object:Destroy()
			end
			for _, object in routeButtons do
				object:Destroy()
			end
			picker:Destroy()
		end,
	}
end

return {
	Name = "Leaderboards",
	build = build,
}

--!strict
-- The admin panel (10-LIVE-OPS.md section 4): a tab per Config/Admin group and a card per action. The server checks
-- every action again (AdminPanelService); this screen only exists for admins.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Format = require(Shared.Format)
local Net = require(Shared.Net)
local Admin = require(Shared.Config.Admin) :: any
local Callouts = require(Shared.Config.Callouts) :: any
local Districts = require(Shared.Config.Districts) :: any
local Eggs = require(Shared.Config.Eggs) :: any
local Events = require(Shared.Config.Events) :: any
local Finishes = require(Shared.Config.Finishes) :: any
local Homes = require(Shared.Config.Homes) :: any
local Monetization = require(Shared.Config.Monetization) :: any
local Pets = require(Shared.Config.Pets) :: any
local Rank = require(Shared.Config.Rank) :: any
local Text = require(Shared.Config.Text) :: any
local Vehicles = require(Shared.Config.Vehicles) :: any
local UI = script.Parent.Parent
local Layers = require(UI.Layers)
local Make = require(UI.Make)
local Preview = require(UI.Preview)
local Theme = require(UI.Theme)
local Components = UI.Components
local Button = require(Components.Button)
local Panel = require(Components.Panel)
local Segmented = require(Components.Segmented)
local Toggle = require(Components.Toggle)
local Controllers = UI.Parent.Controllers

local T = Text.AdminScreen
local COMPONENT = Theme.Component
local FILL = "Paper"
local LINE = "Ink"
local MUTED = "TextMuted"
local SERVER_BOOST_KINDS = { server_luck = true, server_cash = true }

type Choice = { Id: string, Text: string }
type Owned = { Destroy: (any) -> () }

local function rows(list: { any }): { Choice }
	local out: { Choice } = {}
	for _, row in list do
		table.insert(out, { Id = row.Id, Text = row.Name })
	end
	return out
end

local function byName(map: { [string]: any }, name: (id: string) -> string): { Choice }
	local out: { Choice } = {}
	for id in map do
		table.insert(out, { Id = id, Text = name(id) })
	end
	table.sort(out, function(a, b)
		return a.Text < b.Text
	end)
	return out
end

local function staticLists(): { [string]: { Choice } }
	local lists: { [string]: { Choice } } = {}
	lists.clock_marks = {}
	for _, id in Admin.ClockMarks do
		table.insert(lists.clock_marks, { Id = id, Text = T.Marks[id] })
	end
	lists.weathers = rows(Events.Weather)
	lists.events = rows(Events.CityEvents)
	lists.districts = {}
	for _, id in Districts.Order do
		table.insert(lists.districts, { Id = id, Text = Districts.ById[id].Name })
	end
	lists.server_boosts = {}
	for _, row in Monetization.Products do
		if SERVER_BOOST_KINDS[row.Kind] then
			table.insert(lists.server_boosts, { Id = row.Id, Text = row.Name })
		end
	end
	lists.token_kinds = {}
	for _, id in Admin.TokenKinds do
		table.insert(lists.token_kinds, { Id = id, Text = T.Tokens[id] })
	end
	lists.eggs = byName(Eggs.ById, function(id)
		return Eggs.ById[id].Name
	end)
	lists.pets = byName(Pets.ById, Preview.petName)
	lists.cars = {}
	for _, order in { Vehicles.CashOrder, Vehicles.RoleOrder, Vehicles.PremiumOrder } do
		for _, id in order do
			table.insert(lists.cars, { Id = id, Text = Vehicles.ById[id].Name })
		end
	end
	lists.ranks = {}
	for rank = 0, #Rank.Costs do
		table.insert(lists.ranks, { Id = tostring(rank), Text = Copy.named(T.Rank, { rank = Copy.fillNumber(rank) }) })
	end
	lists.home_tiers = {}
	for tier, row in Homes.Tiers do
		table.insert(lists.home_tiers, { Id = tostring(tier), Text = row.Name })
	end
	lists.announcements = {}
	for _, id in Admin.Announcements do
		table.insert(lists.announcements, { Id = id, Text = Text.Announce[id] })
	end
	lists.call_kinds = {}
	for _, id in Callouts.Order do
		table.insert(lists.call_kinds, { Id = id, Text = Callouts.Kinds[id].Name })
	end
	lists.bots = {}
	return lists
end

local function amountText(actionId: string, amount: number): string
	if actionId == "set_clock" then
		return Copy.named(T.Hour, { hour = tostring(amount) })
	elseif actionId == "server_boost" then
		return Copy.named(T.Minutes, { minutes = Copy.fillNumber(amount) })
	elseif actionId == "give_cash" then
		return Format.cash(amount)
	elseif actionId == "give_sprint" then
		return Copy.named(T.Levels, { levels = Copy.fillNumber(amount) })
	end
	return Format.number(amount)
end

local function sizeItems(list: { any }): { Segmented.Item }
	local items: { Segmented.Item } = {}
	for _, row in list do
		table.insert(items, { Id = row.Id, Text = row.Id })
	end
	return items
end

local function openChoices(title: string, choices: { Choice }, picked: string?, onPick: (choice: Choice) -> ())
	local UIController = require(Controllers.UIController) :: any
	local sheet = Panel.new({
		Title = title,
		Glyph = "grid",
		Name = "Choices",
		Back = true,
		Width = if Layers.isSheet() then COMPONENT.AdminPanelWidth else COMPONENT.SheetWidth,
		Height = COMPONENT.AdminPanelHeight,
		OnClose = UIController.closeSheet,
	})
	local gap: number = Theme.Space.S
	local columns: number = COMPONENT.AdminChoiceColumns
	Make.new("UIGridLayout", {
		CellSize = UDim2.new(1 / columns, -gap * (columns - 1) / columns, 0, COMPONENT.AdminChoiceTileHeight),
		CellPadding = UDim2.fromOffset(gap, gap),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, sheet.Body)
	local lines = math.ceil(#choices / columns)
	local tall = lines * COMPONENT.AdminChoiceTileHeight + math.max(lines - 1, 0) * gap
	if tall < sheet:contentHeight() then
		sheet:fit(tall)
	end
	local tiles: { Owned } = {}
	for index, choice in choices do
		table.insert(tiles, Button.new({
			Text = choice.Text,
			Variant = if choice.Id == picked then "primary" else "ghost",
			Size = "Small",
			Width = COMPONENT.AdminChoiceWidth,
			Name = choice.Id,
			LayoutOrder = index,
			Parent = sheet.Body,
			OnActivated = function()
				onPick(choice)
				UIController.closeSheet()
			end,
		}))
	end
	UIController.openSheet(sheet, function()
		task.delay(Theme.Motion.Slow, function()
			for _, tile in tiles do
				tile:Destroy()
			end
		end)
	end)
end

local function build(context: { close: () -> (), args: any })
	local NotificationController = require(Controllers.NotificationController) :: any
	local AdminTools = require(Controllers.AdminTools) :: any

	local lists = staticLists()
	local owned: { Owned } = {}
	local picked: { [string]: Choice } = {}
	local amountPicked: { [string]: number } = {}
	local finishPicked = Finishes.Finishes[1].Id
	local sizePicked = Finishes.Sizes[1].Id
	local group = if context.args and context.args.Tab then context.args.Tab else Admin.Groups[1].Id
	local first: GuiObject? = nil
	local render: () -> ()

	local tabs = {}
	for _, row in Admin.Groups do
		table.insert(tabs, { Id = row.Id, Text = T.Tabs[row.Id] })
	end
	local panel
	panel = Panel.new({
		Title = T.Title,
		Glyph = "wrench",
		Name = "Admin",
		Width = COMPONENT.AdminPanelWidth,
		Height = COMPONENT.AdminPanelHeight,
		Tabs = tabs,
		SelectedTab = group,
		OnTab = function(id: string)
			group = id
			panel.Body.CanvasPosition = Vector2.zero
			render()
		end,
		OnClose = context.close,
	})
	Make.list(panel.Body, "V", Theme.Space.M)

	local function choiceOf(action: any): Choice?
		local list = lists[action.List]
		return picked[action.Id] or (list and list[1])
	end

	local function run(action: any, button: Button.Button)
		local name = T.Actions[action.Id].Name
		local arguments: { [string]: any } = {}
		if action.List then
			local choice = choiceOf(action)
			if not choice then
				NotificationController.toast(Copy.named(T.Refused, { action = name, reason = Preview.reason(Net.Reason.NotFound) }), "bad")
				return
			end
			arguments.Id = choice.Id
		end
		if action.Amounts then
			arguments.Amount = action.Amounts[amountPicked[action.Id] or 1]
		end
		if action.Pet then
			arguments.Finish = finishPicked
			arguments.Size = sizePicked
		end
		button:setBusy(true)
		local ok, result = Net.request("AdminAction", "panel_" .. action.Id, arguments)
		button:setBusy(false)
		if not ok then
			NotificationController.toast(Copy.named(T.Refused, { action = name, reason = Preview.reason(result) }), "bad")
		elseif action.Id == "run_tests" then
			NotificationController.toast(T.TestsStarted, "info")
		else
			NotificationController.toast(Copy.named(T.Done, { action = name }), "good")
		end
	end

	local function flagRow(action: any, card: Frame, words: any)
		local toggle = Toggle.new({
			Text = words.Name,
			Hint = words.Hint,
			On = if action.Client then AdminTools.overlay(action.Id) else false,
			Name = "Flag",
			Parent = card,
			OnChanged = function(on: boolean)
				if action.Client then
					AdminTools.setOverlay(action.Id, on)
					return
				end
				local ok, result = Net.request("AdminAction", "panel_" .. action.Id, { Flag = on })
				if not ok then
					NotificationController.toast(Copy.named(T.Refused, { action = words.Name, reason = Preview.reason(result) }), "bad")
				end
			end,
		})
		table.insert(owned, toggle)
		first = first or toggle.Hit
	end

	local function actionCard(action: any, order: number)
		local words = T.Actions[action.Id]
		local card = Make.fill(FILL, {
			Name = action.Id,
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = order,
		}, panel.Body)
		Make.corner(card, "Medium")
		Make.stroke(card, "Thin", LINE)
		Make.padding(card, Theme.Space.L, Theme.Space.M)
		-- Run and the controls under it each grow to a touch target; at S apart their hits shared a band on a tablet.
		Make.list(card, "V", Theme.Space.XL)
		if action.Flag then
			flagRow(action, card, words)
			return
		end
		local head = Make.frame({ Name = "Head", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1 }, card)
		Make.list(head, "H", Theme.Space.M, { VerticalAlignment = Enum.VerticalAlignment.Center })
		local text = Make.frame({ Name = "Words", Size = UDim2.fromScale(0, 0), AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = 1 }, head)
		Make.flex(text)
		Make.list(text, "V", Theme.Space.XS)
		Make.label(words.Name, { Size = "Label", Font = "Heading", Text = "Ink", On = FILL }, { LayoutOrder = 1 }, text)
		Make.label(words.Hint, { Size = "Body", Font = "Body", Text = MUTED, On = FILL }, { LayoutOrder = 2 }, text)
		local studioOnly = action.StudioOnly == true and not RunService:IsStudio()
		local runButton: Button.Button
		runButton = Button.new({
			Text = T.Run,
			Variant = if action.Danger then "danger" else "primary",
			Size = "Small",
			Width = COMPONENT.AdminRunWidth,
			Disabled = studioOnly,
			HoldSeconds = if action.Danger then Admin.DangerHoldSeconds else nil,
			Name = "Run",
			LayoutOrder = 2,
			Parent = head,
			OnActivated = function()
				run(action, runButton)
			end,
		})
		table.insert(owned, runButton)
		first = first or runButton.Hit

		if not (action.List or action.Amounts or action.Pet) then
			return
		end
		local controls = Make.frame({ Name = "Controls", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2 }, card)
		Make.list(controls, "H", Theme.Space.M, { VerticalAlignment = Enum.VerticalAlignment.Center, Wraps = true })
		if action.List then
			local choice = choiceOf(action)
			local chooser: Button.Button
			chooser = Button.new({
				Text = if choice then choice.Text else T.Pick,
				Variant = "ghost",
				Size = "Small",
				Glyph = "arrow_down",
				Width = COMPONENT.AdminChoiceWidth,
				Name = "Choice",
				LayoutOrder = 1,
				Parent = controls,
				OnActivated = function()
					local current = choiceOf(action)
					openChoices(words.Name, lists[action.List], if current then current.Id else nil, function(next: Choice)
						picked[action.Id] = next
						chooser:setText(next.Text)
					end)
				end,
			})
			table.insert(owned, chooser)
		end
		if action.Amounts then
			local items: { Segmented.Item } = {}
			for index, amount in action.Amounts do
				table.insert(items, { Id = tostring(index), Text = amountText(action.Id, amount) })
			end
			table.insert(owned, Segmented.new({
				Items = items,
				Selected = tostring(amountPicked[action.Id] or 1),
				LayoutOrder = 2,
				Parent = controls,
				OnChanged = function(id: string)
					amountPicked[action.Id] = tonumber(id) or 1
				end,
			}))
		end
		if action.Pet then
			table.insert(owned, Segmented.new({
				Items = sizeItems(Finishes.Finishes),
				Selected = finishPicked,
				LayoutOrder = 3,
				Parent = controls,
				OnChanged = function(id: string)
					finishPicked = id
				end,
			}))
			table.insert(owned, Segmented.new({
				Items = sizeItems(Finishes.Sizes),
				Selected = sizePicked,
				LayoutOrder = 4,
				Parent = controls,
				OnChanged = function(id: string)
					sizePicked = id
				end,
			}))
		end
	end

	render = function()
		for _, object in owned do
			object:Destroy()
		end
		table.clear(owned)
		for _, child in panel.Body:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		first = nil
		for _, row in Admin.Groups do
			if row.Id == group then
				for order, action in row.Actions do
					actionCard(action, order)
				end
			end
		end
	end
	render()

	task.spawn(function()
		local ok, result = Net.request("AdminAction", "panel_lists")
		if ok and type(result) == "table" and type(result.Bots) == "table" then
			for _, name in result.Bots do
				table.insert(lists.bots, { Id = name, Text = name })
			end
			if group == "debug" then
				render()
			end
		end
	end)

	return {
		Panel = panel,
		FirstFocus = first,
		Destroy = function()
			for _, object in owned do
				object:Destroy()
			end
		end,
	}
end

return {
	Name = "Admin",
	AdminOnly = true,
	build = build,
}

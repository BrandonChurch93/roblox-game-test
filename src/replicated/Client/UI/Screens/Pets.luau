--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Format = require(Shared.Format)
local Formulas = require(Shared.Formulas)
local Net = require(Shared.Net)
local Balance = require(Shared.Config.Balance) :: any
local Homes = require(Shared.Config.Homes) :: any
local Text = require(Shared.Config.Text) :: any
local UI = script.Parent.Parent
local Make = require(UI.Make)
local Preview = require(UI.Preview)
local Theme = require(UI.Theme)
local Components = UI.Components
local Button = require(Components.Button)
local Card = require(Components.Card)
local Chip = require(Components.Chip)
local Panel = require(Components.Panel)
local Segmented = require(Components.Segmented)
local Viewport3D = require(Components.Viewport3D)
local Glyph = require(UI.Glyph)
local Controllers = UI.Parent.Controllers

local T = Text.PetsScreen
local COMPONENT = Theme.Component
local FILL = "Paper"
local SUMMARY_TEXT = "TextGood"
local FINISH_FILL: { [string]: string } = Theme.Component.FinishChipFill
local SIZE_FILL: string = Theme.Component.SizeChipFill
local RAINBOW = "Rainbow"
local SORTS = { "Income", "Rarity", "Newest" }
local GHOST_FILL = "Sand"

local function touchCopy(touchLine: string, clickLine: string): string
	return if UserInputService:GetLastInputType() == Enum.UserInputType.Touch then touchLine else clickLine
end

type Slot = { Kind: string, Index: number }
type Owned = { Destroy: (any) -> () }

local function tierRow(tier: number): any
	for _, row in Homes.Tiers do
		if row.Tier == tier then
			return row
		end
	end
	return Homes.Tiers[1]
end

local function build(context: { close: () -> (), args: any })
	local StateController = require(Controllers.StateController) :: any
	local UIController = require(Controllers.UIController) :: any
	local NotificationController = require(Controllers.NotificationController) :: any

	local pageOwned: { Owned } = {}
	local footerOwned: { Owned } = {}
	local unsubscribe: { () -> () } = {}
	local tab: string = if context.args and context.args.Tab then context.args.Tab else "Home"
	local picking: Slot? = nil
	local selectedSlot: (Slot & { Uid: string })? = nil
	local selected: { [string]: boolean } = {}
	local sortBy = SORTS[1]
	local busy = false
	local render: () -> ()

	local function keepPage<X>(object: X): X
		table.insert(pageOwned, object :: any)
		return object
	end

	local function keepFooter<X>(object: X): X
		table.insert(footerOwned, object :: any)
		return object
	end

	local function storageText(): string
		local pets = StateController.get("Pets") or {}
		local count = 0
		for _, record in pets do
			if record.Slot == nil then
				count += 1
			end
		end
		local capacity = Balance.PetStorageBase + (StateController.get("PetStorageExtra") or 0)
		return Copy.named(T.Tabs.Storage, { count = tostring(count), capacity = tostring(capacity) })
	end

	local panel
	panel = Panel.new({
		Title = T.Title,
		Glyph = "paw",
		Name = "Pets",
		Footer = true,
		Width = COMPONENT.PetsPanelWidth,
		Height = COMPONENT.PetsPanelHeight,
		Tabs = {
			{ Id = "Home", Text = T.Tabs.Home },
			{ Id = "Storage", Text = storageText() },
		},
		SelectedTab = tab,
		OnTab = function(id: string)
			tab = id
			if id == "Home" then
				picking = nil
			end
			selected = {}
			selectedSlot = nil
			panel.Body.CanvasPosition = Vector2.zero
			render()
		end,
		OnClose = context.close,
	})
	local body = panel.Body
	Make.list(body, "V", Theme.Space.M)

	local summary = Make.fill(FILL, { Name = "Summary", AutomaticSize = Enum.AutomaticSize.XY }, panel.Slot)
	Make.corner(summary, "Full")
	Make.stroke(summary, "Thin")
	Make.padding(summary, Theme.Space.M, Theme.Space.XS, Theme.Space.M, Theme.Space.XS)
	Make.list(summary, "H", Theme.Space.S, { VerticalAlignment = Enum.VerticalAlignment.Center })
	local summaryGlyph = Glyph.new("coin", COMPONENT.GlyphSize.Medium, Theme.text(SUMMARY_TEXT, FILL))
	summaryGlyph.LayoutOrder = 1
	summaryGlyph.Parent = summary
	local summaryRate = Make.label("", { Size = "Title", Font = "Numbers", Text = SUMMARY_TEXT, On = FILL }, { Name = "Rate", LayoutOrder = 2 }, summary)
	local summarySlots = Make.label("", { Size = "Body", Font = "Body", Text = "InkSoft", On = FILL }, { Name = "Slots", LayoutOrder = 3 }, summary)

	local hint = Make.label("", { Size = "Body", Font = "Body", Text = "InkSoft", On = FILL }, {
		Name = "Hint",
		AutomaticSize = Enum.AutomaticSize.None,
		Size = UDim2.fromScale(0, 1),
		TextTruncate = Enum.TextTruncate.AtEnd,
		LayoutOrder = 0,
	}, panel.Footer)
	Make.flex(hint)

	local function state(): (any, number, number, number)
		local pets = StateController.get("Pets") or {}
		local reach = StateController.get("Reach") or 1
		local multiplier = StateController.get({ "Session", "Multiplier" }) or 1
		local tier = (StateController.get("Home") or {}).Tier or 1
		return pets, reach, multiplier, tier
	end

	local function slotCount(kind: string): number
		local _, _, _, tier = state()
		local row = tierRow(tier)
		if kind == "interior" then
			return row.InteriorSlots
		end
		return row.ShowcaseSlots + ((StateController.get("Home") or {}).ExtraStands or 0)
	end

	local function occupants(): { [string]: string }
		local pets = state()
		local map: { [string]: string } = {}
		for uid, record in pets do
			if record.Slot then
				map[`{record.Slot.Kind}_{record.Slot.Index}`] = uid
			end
		end
		return map
	end

	local function request(name: string, ...: any): boolean
		if busy then
			return false
		end
		busy = true
		local ok, reason = Net.request(name, ...)
		busy = false
		if not ok and reason ~= Net.Reason.NotAllowed then
			NotificationController.toast(Preview.reason(reason), "bad")
		end
		return ok
	end

	local function preview(card: Card.Card, record: any)
		keepPage(Viewport3D.new({
			Model = Preview.pet(record.Id, record.Finish, record.Size),
			Fallback = "paw",
			Turning = false,
			Parent = card.Preview,
		}))
	end

	local function tagsFor(record: any): { Card.Tag }
		local tags: { Card.Tag } = {}
		if record.Finish and record.Finish ~= "Normal" then
			table.insert(tags, {
				Text = record.Finish,
				Fill = FINISH_FILL[record.Finish] or SIZE_FILL,
				Gradient = if record.Finish == RAINBOW then Theme.Component.FinishWell[RAINBOW] else nil,
			})
		end
		if record.Size and record.Size ~= "Regular" then
			table.insert(tags, { Text = record.Size, Fill = SIZE_FILL })
		end
		return tags
	end

	local function petCard(uid: string, record: any, props: { [string]: any }): Card.Card
		local _, reach, multiplier = state()
		local rarity = Preview.rarity(record.Id)
		local rate = Format.cashRate(Preview.income(record, reach, multiplier))
		local card = keepPage(Card.new({
			Tags = tagsFor(record),
			TagBand = props.TagBand ~= false,
			Finish = record.Finish,
			Name = Preview.petName(record.Id),
			Stat = rate,
			Rarity = rarity,
			Caption = rarity,
			State = if record.Favorite then "Favorite" else nil,
			Selected = props.Selected,
			Width = props.Width,
			Height = props.Height,
			PreviewHeight = props.PreviewHeight,
			Wide = props.Wide,
			Parent = props.Parent,
			LayoutOrder = props.LayoutOrder,
			OnActivated = props.OnActivated,
		}))
		card.Instance.Name = uid
		preview(card, record)
		return card
	end

	local function sectionHead(text: string, chip: { Text: string, Fill: string, Glyph: string? }, order: number)
		local row = Make.frame({ Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order }, body)
		Make.list(row, "H", Theme.Space.M, { VerticalAlignment = Enum.VerticalAlignment.Center })
		if order > 1 then
			Make.padding(row, 0, COMPONENT.SectionGap, 0, 0)
		end
		keepPage({ Destroy = function()
			row:Destroy()
		end })
		Make.label(text, { Size = "Title", Font = "Display", Text = "Ink", On = FILL }, { LayoutOrder = 1 }, row)
		keepPage(Chip.new({ Text = chip.Text, Fill = chip.Fill, Glyph = chip.Glyph, Size = "Small", Outline = true, Parent = row, LayoutOrder = 2 }))
	end

	local function slotRow(order: number, grid: boolean, cellWidth: number, cellHeight: number): (Frame, number)
		local holder = Make.frame({ Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order }, body)
		keepPage({ Destroy = function()
			holder:Destroy()
		end })
		if grid then
			local gap = Theme.Space.M
			local room = panel:contentWidth()
			local columns = math.max(1, math.floor((room + gap) / (cellWidth + gap)))
			Make.new("UIGridLayout", {
				CellSize = UDim2.fromOffset(math.floor((room - (columns - 1) * gap) / columns), cellHeight),
				CellPadding = UDim2.fromOffset(Theme.Space.M, Theme.Space.M),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}, holder)
			return holder, columns
		end
		Make.list(holder, "H", Theme.Space.M)
		return holder, 0
	end

	local function ghost(parent: Frame, order: number)
		local cell = Make.fill(GHOST_FILL, { Name = "Free", LayoutOrder = order, BackgroundTransparency = COMPONENT.GhostFillTransparency }, parent)
		Make.corner(cell, "Medium")
	end

	local function chooseSlot(kind: string, index: number, uid: string?)
		if uid then
			if selectedSlot and selectedSlot.Uid == uid then
				selectedSlot = nil
			else
				selectedSlot = { Kind = kind, Index = index, Uid = uid }
			end
			render()
			return
		end
		picking = { Kind = kind, Index = index }
		panel.Tabs:choose("Storage")
	end

	local function homePage()
		local pets, reach, multiplier = state()
		local taken = occupants()
		local boost = { Text = Copy.named(T.ShowcaseTag, { bonus = Copy.fillNumber(Balance.ShowcaseBonus) }), Fill = "Sun", Glyph = "arrow_up" }
		sectionHead(T.Showcase, boost, 1)
		local showcase = slotRow(2, false, 0, 0)
		local showcaseCount = slotCount("showcase")
		local gap = Theme.Space.M
		local showcaseWidth = math.clamp(
			math.floor((panel:contentWidth() - (showcaseCount - 1) * gap) / math.max(showcaseCount, 1)),
			COMPONENT.CardWidth,
			COMPONENT.ShowcaseCardMaxWidth
		)
		for index = 1, showcaseCount do
			local uid = taken[`showcase_{index}`]
			if uid then
				petCard(uid, pets[uid], {
					Width = showcaseWidth,
					Height = COMPONENT.ShowcaseCardHeight,
					Wide = true,
					TagBand = false,
					Selected = selectedSlot ~= nil and selectedSlot.Uid == uid,
					Parent = showcase,
					LayoutOrder = index,
					OnActivated = function()
						chooseSlot("showcase", index, uid)
					end,
				})
			else
				keepPage(Card.new({
					Name = T.EmptySlot,
					Empty = true,
					Width = showcaseWidth,
					Height = COMPONENT.ShowcaseCardHeight,
					Parent = showcase,
					LayoutOrder = index,
					OnActivated = function()
						chooseSlot("showcase", index, nil)
					end,
				}))
			end
		end
		sectionHead(T.Inside, { Text = Text.Common.Safe, Fill = "Teal", Glyph = "shield" }, 3)
		local inside = slotRow(4, true, COMPONENT.SlotCardWidth, COMPONENT.SlotCardHeight)
		for index = 1, slotCount("interior") do
			local uid = taken[`interior_{index}`]
			if uid then
				local record = pets[uid]
				local rarity = Preview.rarity(record.Id)
				local card = keepPage(Card.new({
					Name = Preview.petName(record.Id),
					Rarity = rarity,
					Caption = rarity,
					Stat = Format.cashRate(Preview.income(record, reach, multiplier)),
					Tags = tagsFor(record),
					TagBand = true,
					Finish = record.Finish,
					State = if record.Favorite then "Favorite" else nil,
					Selected = selectedSlot ~= nil and selectedSlot.Uid == uid,
					Width = COMPONENT.SlotCardWidth,
					Height = COMPONENT.SlotCardHeight,
					PreviewHeight = COMPONENT.SlotPreviewHeight,
					Parent = inside,
					LayoutOrder = index,
					OnActivated = function()
						chooseSlot("interior", index, uid)
					end,
				}))
				card.Instance.Name = uid
				preview(card, record)
			else
				keepPage(Card.new({
					Name = T.EmptySlot,
					Empty = true,
					Width = COMPONENT.SlotCardWidth,
					Height = COMPONENT.SlotCardHeight,
					Parent = inside,
					LayoutOrder = index,
					OnActivated = function()
						chooseSlot("interior", index, nil)
					end,
				}))
			end
		end
	end

	local function sorted(): { string }
		local pets, reach, multiplier = state()
		local list: { string } = {}
		for uid, record in pets do
			if record.Slot == nil then
				table.insert(list, uid)
			end
		end
		table.sort(list, function(a: string, b: string): boolean
			local left, right = pets[a], pets[b]
			if sortBy == "Rarity" then
				local leftOrder, rightOrder = Preview.rarityOrder(left.Id), Preview.rarityOrder(right.Id)
				if leftOrder ~= rightOrder then
					return leftOrder > rightOrder
				end
			elseif sortBy == "Newest" then
				local leftAt, rightAt = left.HatchedAt or 0, right.HatchedAt or 0
				if leftAt ~= rightAt then
					return leftAt > rightAt
				end
			end
			local leftIncome = Preview.income(left, reach, multiplier)
			local rightIncome = Preview.income(right, reach, multiplier)
			if leftIncome ~= rightIncome then
				return leftIncome > rightIncome
			end
			return a < b
		end)
		return list
	end

	local function placeInto(uid: string, slot: Slot)
		if request("PlacePet", uid, slot.Kind, slot.Index) then
			picking = nil
			selected = {}
			panel.Tabs:choose("Home")
		end
	end

	local function storagePage()
		local pets = state()
		local bar = Make.frame({ Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1 }, body)
		keepPage({ Destroy = function()
			bar:Destroy()
		end })
		local items = {}
		for _, id in SORTS do
			table.insert(items, { Id = id, Text = T.Sort[id] })
		end
		keepPage(Segmented.new({
			Items = items,
			Selected = sortBy,
			Parent = bar,
			OnChanged = function(id: string)
				sortBy = id
				render()
			end,
		}))
		local list = sorted()
		if #list == 0 then
			local any = next(pets) ~= nil
			local line = Make.label(if any then T.StorageEmpty else T.None, { Size = "Label", Font = "Body", Text = "InkSoft", On = FILL }, {
				LayoutOrder = 2,
			}, body)
			keepPage({ Destroy = function()
				line:Destroy()
			end })
		end
		local grid, columns = slotRow(3, true, COMPONENT.StorageCardWidth, COMPONENT.StorageCardHeight)
		local capacity = Balance.PetStorageBase + (StateController.get("PetStorageExtra") or 0)
		local rows = math.max(COMPONENT.StorageGhostRows, math.ceil((#list + 1) / columns))
		for order = #list + 1, math.min(capacity, rows * columns) do
			ghost(grid, order)
		end
		for order, uid in list do
			petCard(uid, pets[uid], {
				Width = COMPONENT.StorageCardWidth,
				Height = COMPONENT.StorageCardHeight,
				PreviewHeight = COMPONENT.StoragePreviewHeight,
				Selected = selected[uid] == true,
				Parent = grid,
				LayoutOrder = order,
				OnActivated = function()
					local slot = picking
					if slot then
						placeInto(uid, slot)
						return
					end
					selected[uid] = if selected[uid] then nil else true
					render()
				end,
			})
		end
	end

	local function selectedList(): { string }
		local pets = state()
		local list = {}
		for uid in selected do
			if pets[uid] and pets[uid].Slot == nil then
				table.insert(list, uid)
			end
		end
		table.sort(list)
		return list
	end

	local function freeSlot(): Slot?
		local taken = occupants()
		for _, kind in { "interior", "showcase" } do
			for index = 1, slotCount(kind) do
				if not taken[`{kind}_{index}`] then
					return { Kind = kind, Index = index }
				end
			end
		end
		return nil
	end

	local function sellPrice(list: { string }): number
		local pets, reach, multiplier = state()
		local total = 0
		for _, uid in list do
			local record = table.clone(pets[uid])
			record.Slot = nil
			total += Formulas.petSellPrice(Preview.income(record, reach, 1), multiplier)
		end
		return total
	end

	local function footer()
		for _, object in footerOwned do
			object:Destroy()
		end
		table.clear(footerOwned)
		local pets = state()
		local function button(props: { [string]: any })
			props.Parent = panel.Footer
			props.Size = "Medium"
			keepFooter(Button.new(props :: any))
		end
		if tab == "Home" then
			local slot = selectedSlot
			if slot then
				local record = pets[slot.Uid]
				hint.Text = Copy.named(T.SlotHint, { pet = Preview.petName(record.Id) })
				button({ Text = T.Store, Variant = "ghost", LayoutOrder = 1, Name = "Store", OnActivated = function()
					if request("StorePet", slot.Uid) then
						selectedSlot = nil
						render()
					end
				end })
				button({ Text = T.Swap, LayoutOrder = 2, Name = "Swap", OnActivated = function()
					picking = { Kind = slot.Kind, Index = slot.Index }
					selectedSlot = nil
					panel.Tabs:choose("Storage")
				end })
			else
				hint.Text = touchCopy(T.Hint, T.HintClick)
				button({ Text = T.OpenStorage, LayoutOrder = 2, Name = "OpenStorage", OnActivated = function()
					panel.Tabs:choose("Storage")
				end })
			end
			return
		end
		if picking then
			hint.Text = T.PickHint
			button({ Text = Text.Common.Cancel, Variant = "ghost", LayoutOrder = 1, Name = "Cancel", OnActivated = function()
				picking = nil
				panel.Tabs:choose("Home")
			end })
			return
		end
		local list = selectedList()
		hint.Text = touchCopy(T.StorageHint, T.StorageHintClick)
		if #list == 0 then
			button({ Text = T.Favorite, Variant = "ghost", Glyph = "heart", Disabled = true, LayoutOrder = 1, Name = "Favorite" })
			button({ Text = T.SellNone, Variant = "danger", Disabled = true, LayoutOrder = 2, Name = "Sell" })
			button({ Text = T.Place, Disabled = true, LayoutOrder = 3, Name = "Place" })
			return
		end
		local allFavorite = true
		local anyFavorite = false
		for _, uid in list do
			if pets[uid].Favorite then
				anyFavorite = true
			else
				allFavorite = false
			end
		end
		hint.Text = if anyFavorite then Text.Pets.Favorite else Copy.named(T.Selected, { count = tostring(#list) })
		button({ Text = if allFavorite then T.Unfavorite else T.Favorite, Variant = "ghost", Glyph = "heart", LayoutOrder = 1, Name = "Favorite", OnActivated = function()
			for _, uid in list do
				if not request("FavoritePet", uid, not allFavorite) then
					break
				end
			end
			render()
		end })
		button({ Text = Copy.named(T.Sell, { count = tostring(#list) }), Variant = "danger", Disabled = anyFavorite, LayoutOrder = 2, Name = "Sell", OnActivated = function()
			local price = Format.cash(sellPrice(list))
			local title = if #list == 1
				then Copy.named(T.SellTitleOne, { pet = Preview.petName(pets[list[1]].Id) })
				else Copy.named(T.SellTitle, { count = tostring(#list) })
			UIController.confirm({
				Title = title,
				Body = Copy.named(T.SellBody, { price = price }),
				Glyph = "coin",
				ConfirmText = Copy.named(T.Sell, { count = tostring(#list) }),
				Danger = true,
				OnConfirm = function()
					if request("SellPets", list) then
						selected = {}
						render()
					end
				end,
			})
		end })
		if #list == 1 then
			button({ Text = T.Place, LayoutOrder = 3, Name = "Place", OnActivated = function()
				local slot = freeSlot()
				if not slot then
					NotificationController.toast(T.NoSlot, "info")
					return
				end
				placeInto(list[1], slot)
			end })
		end
	end

	render = function()
		for _, object in pageOwned do
			object:Destroy()
		end
		table.clear(pageOwned)
		local pets, reach, multiplier = state()
		local rate = 0
		local used = 0
		for _, record in pets do
			if record.Slot then
				used += 1
				rate += Preview.income(record, reach, multiplier)
			end
		end
		summaryRate.Text = Format.cashRate(rate)
		summarySlots.Text = Copy.named(T.Summary, {
			used = tostring(used),
			total = tostring(slotCount("interior") + slotCount("showcase")),
		})
		panel.Tabs:setText("Storage", storageText())
		if tab == "Home" then
			homePage()
		else
			storagePage()
		end
		footer()
	end

	render()
	local pending = false
	local function later()
		if pending then
			return
		end
		pending = true
		task.defer(function()
			pending = false
			render()
		end)
	end
	for _, path in { { "Pets" }, { "Home" }, { "Reach" }, { "Session", "Multiplier" }, { "PetStorageExtra" } } do
		table.insert(unsubscribe, StateController.observe(path, later))
	end

	return {
		Panel = panel,
		Destroy = function()
			for _, release in unsubscribe do
				release()
			end
			for _, object in pageOwned do
				object:Destroy()
			end
			for _, object in footerOwned do
				object:Destroy()
			end
			summary:Destroy()
		end,
	}
end

return {
	Name = "Pets",
	build = build,
}

--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Format = require(Shared.Format)
local Formulas = require(Shared.Formulas)
local Fuse = require(Shared.Fuse)
local Net = require(Shared.Net)
local Balance = require(Shared.Config.Balance) :: any
local Districts = require(Shared.Config.Districts) :: any
local Finishes = require(Shared.Config.Finishes) :: any
local Homes = require(Shared.Config.Homes) :: any
local Pets = require(Shared.Config.Pets) :: any
local Text = require(Shared.Config.Text) :: any
local UI = script.Parent.Parent
local Layers = require(UI.Layers)
local Make = require(UI.Make)
local Preview = require(UI.Preview)
local ShopView = require(UI.ShopView)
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
local STAND_PRODUCT = "showcase_slot"
local STORAGE_PRODUCT = "pet_storage"
local FOLLOWER_PASS = "entourage"
local ORIGIN_GLYPH = { hatched = "egg", egg = "egg", fused = "sparkle", admin = "gift" }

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
	local RevealController = require(Controllers.RevealController) :: any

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

	local function followerCap(): number
		return StateController.get({ "Session", "FollowerCap" }) or Balance.FollowerSlotsBase
	end

	local function followerList(): { string }
		return StateController.get("Followers") or {}
	end

	local function followersText(): string
		return Copy.named(T.Tabs.Followers, { count = tostring(#followerList()), capacity = tostring(followerCap()) })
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
			{ Id = "Followers", Text = followersText() },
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

	local function request(name: string, ...: any): (boolean, any)
		if busy then
			return false, nil
		end
		busy = true
		local ok, result = Net.request(name, ...)
		busy = false
		if not ok and result ~= Net.Reason.NotAllowed then
			NotificationController.toast(Preview.reason(result), "bad")
		end
		return ok, result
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
			State = props.State or (if record.Favorite then "Favorite" else nil),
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

	local function sectionHead(text: string, chip: { Text: string, Fill: string, Glyph: string? }, order: number, extra: { Text: string, Fill: string, Glyph: string? }?)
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
		if extra then
			keepPage(Chip.new({ Text = extra.Text, Fill = extra.Fill, Glyph = extra.Glyph, Size = "Small", Outline = true, Parent = row, LayoutOrder = 3 }))
		end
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
		-- Both sides of the choice beside each other: the stand pays more and can be snatched (UI, loop pass 4, Pets 6).
		sectionHead(T.Showcase, boost, 1, { Text = T.ShowcaseRisk, Fill = "Coral", Glyph = "alert" })
		local showcase = slotRow(2, false, 0, 0)
		local showcaseCount = slotCount("showcase")
		local gap = Theme.Space.M
		-- The row always fits the panel: on a phone four cards at the usual minimum width ran the last one off the edge (loop pass 1).
		local fitted = math.floor((panel:contentWidth() - (showcaseCount - 1) * gap) / math.max(showcaseCount, 1))
		local showcaseWidth = math.clamp(fitted, math.min(COMPONENT.CardWidth, fitted), COMPONENT.ShowcaseCardMaxWidth)
		-- Side by side only when the card holds the preview and a text column: narrower, the preview spilled past the card (loop pass 1, phone and desktop).
		local wide = showcaseWidth >= COMPONENT.WidePreviewWidth + COMPONENT.WideTextMinWidth
		for index = 1, showcaseCount do
			local uid = taken[`showcase_{index}`]
			if uid then
				petCard(uid, pets[uid], {
					Width = showcaseWidth,
					Height = COMPONENT.ShowcaseCardHeight,
					Wide = wide,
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
					-- Open slots after the pets: four empty tiles leading the row pushed the player's own pets out of view (UI, loop pass 4, Pets 6).
					LayoutOrder = slotCount("interior") + index,
					OnActivated = function()
						chooseSlot("interior", index, nil)
					end,
				}))
			end
		end
	end

	local function sorted(everyPet: boolean?): { string }
		local pets, reach, multiplier = state()
		local list: { string } = {}
		for uid, record in pets do
			if everyPet or record.Slot == nil then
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

	local function setFollowers(list: { string })
		if request("SetFollowers", list) then
			render()
		end
	end

	local function toggleFollower(uid: string)
		local list = table.clone(followerList())
		local at = table.find(list, uid)
		if at then
			table.remove(list, at)
		elseif #list >= followerCap() then
			NotificationController.toast(Copy.named(touchCopy(T.FollowersFull, T.FollowersFullClick), { capacity = tostring(followerCap()) }), "info")
			return
		else
			table.insert(list, uid)
		end
		setFollowers(list)
	end

	local function followersPage()
		local pets = state()
		local following: { [string]: boolean } = {}
		for _, uid in followerList() do
			following[uid] = true
		end
		local everyPet = sorted(true)
		if #everyPet == 0 then
			local line = Make.label(T.None, { Size = "Label", Font = "Body", Text = "InkSoft", On = FILL }, { LayoutOrder = 1 }, body)
			keepPage({ Destroy = function()
				line:Destroy()
			end })
			return
		end
		-- The pets walking with you come first, so they are never below the fold.
		local list: { string } = {}
		for _, uid in everyPet do
			if following[uid] then
				table.insert(list, uid)
			end
		end
		for _, uid in everyPet do
			if not following[uid] then
				table.insert(list, uid)
			end
		end
		local grid = slotRow(1, true, COMPONENT.StorageCardWidth, COMPONENT.StorageCardHeight)
		for order, uid in list do
			petCard(uid, pets[uid], {
				Width = COMPONENT.StorageCardWidth,
				Height = COMPONENT.StorageCardHeight,
				PreviewHeight = COMPONENT.StoragePreviewHeight,
				State = if following[uid] then "Following" else nil,
				Selected = following[uid] == true,
				Parent = grid,
				LayoutOrder = order,
				OnActivated = function()
					toggleFollower(uid)
				end,
			})
		end
	end

	local function detailLine(parent: Instance, glyph: string?, text: string, order: number, textRole: string?): Frame
		local row = Make.frame({ Name = "Line", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order }, parent)
		Make.list(row, "H", Theme.Space.S, { VerticalAlignment = Enum.VerticalAlignment.Center })
		if glyph then
			local icon = Glyph.new(glyph, COMPONENT.GlyphSize.Small, Theme.text(textRole or "InkSoft", FILL))
			icon.LayoutOrder = 1
			icon.Parent = row
		end
		local label = Make.label(text, { Size = "Body", Font = "Body", Text = textRole or "InkSoft", On = FILL }, {
			LayoutOrder = 2,
			TextWrapped = true,
			AutomaticSize = Enum.AutomaticSize.Y,
			Size = UDim2.new(1, -COMPONENT.GlyphSize.Small - Theme.Space.S, 0, 0),
		}, row)
		label.TextXAlignment = Enum.TextXAlignment.Left
		return row
	end

	local function openDetail(uid: string)
		local pets, reach, multiplier = state()
		local record = pets[uid]
		if not record then
			return
		end
		local D = T.Detail
		local row = Pets.ById[record.Id]
		local owned: { Owned } = {}
		local sheet = Panel.new({
			Title = Preview.petName(record.Id),
			Glyph = "paw",
			Name = "PetDetail",
			Footer = true,
			Back = true,
			Width = if Layers.isSheet() then COMPONENT.PetsPanelWidth else COMPONENT.SheetWidth,
			Height = COMPONENT.PetsPanelHeight,
			OnClose = UIController.closeSheet,
		})
		local sheetBody = sheet.Body
		Make.list(sheetBody, "V", Theme.Space.M)

		local previewSize: number = COMPONENT.PetDetailPreview
		local lead = Make.frame({ Name = "Lead", Size = UDim2.new(1, 0, 0, previewSize), LayoutOrder = 1 }, sheetBody)
		Make.list(lead, "H", Theme.Space.L)
		local well = Make.fill(GHOST_FILL, { Name = "Well", Size = UDim2.fromOffset(previewSize, previewSize), LayoutOrder = 1 }, lead)
		Make.corner(well, "Medium")
		table.insert(owned, Viewport3D.new({
			Model = Preview.pet(record.Id, record.Finish, record.Size),
			Fallback = "paw",
			FallbackOn = GHOST_FILL,
			Turning = true,
			Parent = well,
		}))
		local side = Make.frame({
			Name = "Side",
			Size = UDim2.new(1, -previewSize - Theme.Space.L, 1, 0),
			LayoutOrder = 2,
		}, lead)
		Make.list(side, "V", Theme.Space.S)
		local rarity = Preview.rarity(record.Id)
		local chips = Make.frame({ Name = "Chips", AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = 1 }, side)
		Make.list(chips, "H", Theme.Space.S)
		local pill = Make.new("Frame", {
			Name = "Rarity",
			AutomaticSize = Enum.AutomaticSize.XY,
			BackgroundColor3 = Theme.rarityFill(rarity),
			BorderSizePixel = 0,
			LayoutOrder = 1,
		}, chips)
		Make.corner(pill, "Pill")
		Make.stroke(pill, "Thin", "Ink")
		Make.padding(pill, Theme.Space.M, Theme.Space.XS, Theme.Space.M, Theme.Space.XS)
		Make.label(string.upper(rarity), { Size = "Label", Font = "Heading", Color = Theme.rarityTextOn(rarity) }, {}, pill)
		for order, tag in tagsFor(record) do
			table.insert(owned, Chip.new({ Text = tag.Text, Fill = tag.Fill, Outline = true, Size = "Medium", Parent = chips, LayoutOrder = order + 1 }))
		end
		local earns = Make.frame({ Name = "Earns", AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = 2 }, side)
		Make.list(earns, "H", Theme.Space.S, { VerticalAlignment = Enum.VerticalAlignment.Center })
		local coin = Glyph.new("coin", COMPONENT.GlyphSize.Medium, Theme.text(SUMMARY_TEXT, FILL))
		coin.LayoutOrder = 1
		coin.Parent = earns
		Make.label(Format.cashRate(Preview.income(record, reach, multiplier)), { Size = "Headline", Font = "Numbers", Text = SUMMARY_TEXT, On = FILL }, { LayoutOrder = 2 }, earns)
		local district = row and not row.Scales and Districts.ById[row.District]
		if district and district.Order > reach then
			detailLine(side, "arrow_up", Copy.named(D.Capped, { district = district.Name }), 3, "Ink")
		end
		local place = if record.Slot == nil then D.Stored elseif record.Slot.Kind == "showcase" then D.Showcase else D.Inside
		local placeGlyph = if record.Slot == nil then "parcel" elseif record.Slot.Kind == "showcase" then "star" else "shield"
		detailLine(side, placeGlyph, place, 4)
		local origin = if D.Origin[record.Origin] then record.Origin else "hatched"
		detailLine(side, ORIGIN_GLYPH[origin] or "egg", D.Origin[origin], 5)

		local auraHead = Make.label(D.Auras, { Size = "Title", Font = "Display", Text = "Ink", On = FILL }, { LayoutOrder = 2 }, sheetBody)
		auraHead.TextXAlignment = Enum.TextXAlignment.Left
		if #record.Auras == 0 then
			detailLine(sheetBody, "sparkle", D.NoAuras, 3)
		else
			local auraRow = Make.frame({ Name = "Auras", AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = 3 }, sheetBody)
			Make.list(auraRow, "H", Theme.Space.S)
			for order, auraId in record.Auras do
				for _, aura in Finishes.Auras do
					if aura.Id == auraId then
						table.insert(owned, Chip.new({ Text = aura.Name, Fill = "Sun", Glyph = "sparkle", Outline = true, Size = "Medium", Parent = auraRow, LayoutOrder = order }))
					end
				end
			end
		end
		local flags = 4
		if table.find(followerList(), uid) then
			detailLine(sheetBody, "paw", D.Following, flags)
			flags += 1
		end
		if record.Bonded then
			detailLine(sheetBody, "heart", D.Bonded, flags)
			flags += 1
		end
		if record.Bonded or record.Paid == "egg" then
			detailLine(sheetBody, "shield", D.NoSnatch, flags)
			flags += 1
		end
		if record.Paid == "luck" then
			detailLine(sheetBody, "info", D.NoTrade, flags)
		end

		local following = table.find(followerList(), uid) ~= nil
		table.insert(owned, Button.new({
			Text = if record.Favorite then T.Unfavorite else T.Favorite,
			Variant = "ghost",
			Glyph = "heart",
			Size = "Medium",
			Parent = sheet.Footer,
			LayoutOrder = 1,
			Name = "Favorite",
			OnActivated = function()
				if request("FavoritePet", uid, not record.Favorite) then
					UIController.closeSheet()
				end
			end,
		}))
		table.insert(owned, Button.new({
			Text = if following then T.Unfollow else T.Follow,
			Variant = if following then "ghost" else "primary",
			Glyph = "paw",
			Size = "Medium",
			Parent = sheet.Footer,
			LayoutOrder = 2,
			Name = "Follow",
			OnActivated = function()
				toggleFollower(uid)
				UIController.closeSheet()
			end,
		}))
		UIController.openSheet(sheet, function()
			for _, object in owned do
				object:Destroy()
			end
		end)
	end

	local function fusePreview(list: { string }): (Fuse.Refusal?, string?)
		local pets = state()
		local records = {}
		for _, uid in list do
			table.insert(records, pets[uid])
		end
		local refusal = Fuse.check(records)
		if refusal == "count" and #records < Finishes.FuseCount then
			local probe = table.clone(records)
			while #probe < Finishes.FuseCount do
				table.insert(probe, records[1])
			end
			local other = Fuse.check(probe)
			if other ~= nil then
				refusal = other
			end
		end
		return refusal, if #records > 0 then Fuse.nextFinish(records[1].Finish) else nil
	end

	local function fuse(list: { string })
		local pets, reach, multiplier = state()
		local records = {}
		local anyAura = false
		for _, uid in list do
			table.insert(records, pets[uid])
			anyAura = anyAura or #pets[uid].Auras > 0
		end
		local result = Fuse.result(records, 0)
		local name = Preview.petName(result.Id)
		local body = Copy.named(T.FuseBody, {
			count = tostring(#list),
			finish = result.Finish,
			pet = name,
			rate = Format.cashRate(Preview.income(result, reach, multiplier)),
		})
		if anyAura then
			body ..= " " .. T.FuseAuras
		end
		UIController.confirm({
			Title = Copy.named(T.FuseTitle, { finish = result.Finish }),
			Body = body,
			Glyph = "sparkle",
			ConfirmText = Copy.named(T.FuseInto, { finish = result.Finish }),
			OnConfirm = function()
				local ok, fused = request("FusePets", list)
				if ok and type(fused) == "table" then
					selected = {}
					render()
					RevealController.show({
						Uid = fused.Uid,
						Pet = fused.Pet,
						Finish = fused.Finish,
						Size = fused.Size,
						New = false,
						Income = fused.Income,
						From = fused.From,
					})
				end
			end,
		})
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
		local function shopLink(item: string, text: string, name: string)
			local link = ShopView.contextButton(StateController, { Item = item, Text = text, Glyph = "plus", Parent = panel.Footer, LayoutOrder = -1, Name = name })
			if link then
				keepFooter(link)
			end
		end
		if tab == "Home" then
			local slot = selectedSlot
			if slot then
				local record = pets[slot.Uid]
				hint.Text = Copy.named(T.SlotHint, { pet = Preview.petName(record.Id) })
				button({ Text = T.Details, Variant = "ghost", Glyph = "info", LayoutOrder = 0, Name = "Details", OnActivated = function()
					openDetail(slot.Uid)
				end })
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
				shopLink(STAND_PRODUCT, Text.ShopScreen.Context.AddStand, "AddStand")
				button({ Text = T.OpenStorage, LayoutOrder = 2, Name = "OpenStorage", OnActivated = function()
					panel.Tabs:choose("Storage")
				end })
			end
			return
		end
		if tab == "Followers" then
			local count = #followerList()
			hint.Text = if count >= followerCap()
				then Copy.named(touchCopy(T.FollowersFull, T.FollowersFullClick), { capacity = tostring(followerCap()) })
				else touchCopy(T.FollowersHint, T.FollowersHintClick)
			shopLink(FOLLOWER_PASS, Text.ShopScreen.Context.MoreFollowers, "MoreFollowers")
			button({ Text = T.FollowersClear, Variant = "ghost", Disabled = count == 0, LayoutOrder = 1, Name = "Clear", OnActivated = function()
				setFollowers({})
			end })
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
			shopLink(STORAGE_PRODUCT, Text.ShopScreen.Context.MoreStorage, "MoreStorage")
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
		local refusal, nextFinish = fusePreview(list)
		local fuseHint: string? = nil
		if #list > 1 and not anyFavorite then
			if refusal == "mismatch" then
				fuseHint = Text.Pets.FuseMismatch
			elseif refusal == "top" then
				fuseHint = Text.Pets.FuseTop
			elseif refusal == "count" and #list < Finishes.FuseCount then
				fuseHint = Copy.named(T.FuseNeed, { count = tostring(Finishes.FuseCount) })
			end
		end
		hint.Text = if anyFavorite then Text.Pets.Favorite else fuseHint or Copy.named(T.Selected, { count = tostring(#list) })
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
		if #list > 1 then
			local ready = refusal == nil and nextFinish ~= nil
			button({
				Text = if ready then Copy.named(T.FuseInto, { finish = nextFinish }) else T.Fuse,
				Glyph = "sparkle",
				Disabled = not ready,
				LayoutOrder = 3,
				Name = "Fuse",
				OnActivated = function()
					fuse(list)
				end,
			})
		end
		if #list == 1 then
			button({ Text = T.Details, Variant = "ghost", Glyph = "info", LayoutOrder = 0, Name = "Details", OnActivated = function()
				openDetail(list[1])
			end })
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
		panel.Tabs:setText("Followers", followersText())
		if tab == "Home" then
			homePage()
		elseif tab == "Followers" then
			followersPage()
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
	for _, path in { { "Pets" }, { "Home" }, { "Reach" }, { "Session", "Multiplier" }, { "PetStorageExtra" }, { "Followers" }, { "Session", "FollowerCap" } } do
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

--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Format = require(Shared.Format)
local Net = require(Shared.Net)
local Outfits = require(Shared.Config.Outfits) :: any
local Text = require(Shared.Config.Text) :: any
local UI = script.Parent.Parent
local Focus = require(UI.Focus)
local Glyph = require(UI.Glyph)
local Layers = require(UI.Layers)
local Make = require(UI.Make)
local Motion = require(UI.Motion)
local Preview = require(UI.Preview)
local Theme = require(UI.Theme)
local UiSound = require(UI.UiSound)
local Components = UI.Components
local Button = require(Components.Button)
local Chip = require(Components.Chip)
local Panel = require(Components.Panel)
local Viewport3D = require(Components.Viewport3D)
local Controllers = UI.Parent.Controllers

local T = Text.OutfitsScreen
local COMPONENT = Theme.Component
local TOUCH: number = Theme.Layout.TouchTargetMin
local FILL = "Paper"
local WELL: string = COMPONENT.OutfitWell
local LINE = "Ink"
local SOFT = "InkSoft"
local MUTED = "TextMuted"
local MARK = "Mint"
local SELECTED: string = COMPONENT.DealerSelected
local CATALOG = "Catalog"
local SAVED = "Saved"
local WEARING_PATH = { "Wardrobe", "Wearing" }
local SAVED_PATH = { "Wardrobe", "Saved" }
local REFRESH_SECONDS: number = Outfits.ApplyDelaySeconds

type Owned = { Destroy: (any) -> () }
type Item = { Id: number, Name: string, Price: number, Type: string }
type Page = { Items: { Item }, More: boolean, Page: number, Buy: boolean }

-- Kept while the client runs: reopening Thread shows what was loaded at once.
local pages: { [string]: Page } = {}
local owned: { [number]: boolean } = {}

local function thumbnail(id: number): string
	return (string.gsub(Outfits.Thumbnail, "{id}", string.format("%d", id)))
end

local function categoryOf(item: Item): string?
	for _, categoryId in Outfits.Order do
		if table.find(Outfits.Categories[categoryId].AssetTypes, item.Type) then
			return categoryId
		end
	end
	return nil
end

local function sizes(): (number, number, number)
	if Layers.isSheet() then
		local sheet = COMPONENT.OutfitsSheet
		return sheet.StageWidth, sheet.StageHeight, sheet.Columns
	end
	return COMPONENT.OutfitStageWidth, COMPONENT.OutfitStageHeight, COMPONENT.OutfitColumns
end

-- The stage shows the player as others see them: a still copy of the character, rebuilt when what it wears changes.
local function snapshot(): Model?
	local character = Players.LocalPlayer.Character
	if not character then
		return nil
	end
	local was = character.Archivable
	character.Archivable = true
	local ok, copy = pcall(character.Clone, character)
	character.Archivable = was
	if not ok or not copy then
		return nil
	end
	local model = copy :: Model
	for _, item in model:GetDescendants() do
		if item:IsA("LuaSourceContainer") or item:IsA("Sound") or item:IsA("LayerCollector") or item:IsA("ParticleEmitter") or item:IsA("Trail") or item:IsA("Beam") then
			item:Destroy()
		elseif item:IsA("BasePart") then
			item.Anchored = true
		elseif item:IsA("Humanoid") then
			item.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		end
	end
	return model
end

local function build(context: { close: () -> (), args: any })
	local StateController = require(Controllers.StateController) :: any
	local NotificationController = require(Controllers.NotificationController) :: any

	local sheet = Layers.isSheet()
	local stageWidth, stageHeight, columns = sizes()
	local owners: { Owned } = {}
	local unsubscribe: { () -> () } = {}
	local connections: { RBXScriptConnection } = {}
	local characterConnections: { RBXScriptConnection } = {}
	local firstFocus: GuiObject? = nil
	local tab = CATALOG
	local category: string = Outfits.Order[1]
	local selected: Item? = nil
	local loading: { [string]: boolean } = {}
	local failed: { [string]: boolean } = {}
	local busy = false
	local running = true
	local shownScroll: ScrollingFrame? = nil
	local shownView: string? = nil
	local render: () -> ()
	local later: () -> ()

	local function keep<X>(object: X): X
		table.insert(owners, object :: any)
		return object
	end

	local function instanceOwned<X>(instance: X): X
		keep({ Destroy = function()
			(instance :: any):Destroy()
		end })
		return instance
	end

	local panel = Panel.new({
		Title = T.Title,
		Glyph = "hanger",
		Name = "Outfits",
		Footer = false,
		Width = COMPONENT.OutfitsPanelWidth,
		Height = COMPONENT.OutfitsPanelHeight,
		Tabs = { { Id = CATALOG, Text = T.Tabs.Catalog }, { Id = SAVED, Text = T.Tabs.Saved } },
		SelectedTab = tab,
		OnTab = function(id: string)
			tab = id
			render()
		end,
		OnClose = context.close,
	})
	local body = panel.Body
	body.ScrollingEnabled = false
	body.ScrollBarThickness = 0

	local gap = Theme.Space.L
	local height = panel:contentHeight()
	if sheet then
		-- A phone's short panel must keep the item's name, price and buttons under the stage.
		stageHeight = math.min(stageHeight, height - COMPONENT.OutfitsSheet.DetailHeight - Theme.Space.M)
	end
	local columnsFrame = Make.frame({ Name = "Columns", Size = UDim2.new(1, 0, 0, height) }, body)
	Make.list(columnsFrame, "H", gap)
	local left = Make.frame({ Name = "Look", Size = UDim2.new(0, stageWidth, 1, 0), LayoutOrder = 1 }, columnsFrame)
	Make.list(left, "V", Theme.Space.M)

	local stage = Make.fill(COMPONENT.OutfitStageFloor, {
		Name = "Stage",
		Size = UDim2.fromOffset(stageWidth, stageHeight),
		LayoutOrder = 1,
		ClipsDescendants = true,
	}, left)
	Make.corner(stage, "Medium")
	local wall, floor = Theme.color(COMPONENT.OutfitStageWall), Theme.color(COMPONENT.OutfitStageFloor)
	local horizon = COMPONENT.DealerStageHorizon
	stage.BackgroundColor3 = Theme.color(FILL)
	Make.new("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, wall),
			ColorSequenceKeypoint.new(horizon.From, wall),
			ColorSequenceKeypoint.new(horizon.To, floor),
			ColorSequenceKeypoint.new(1, floor),
		}),
	}, stage)
	local viewport = Viewport3D.new({ Model = snapshot(), Turning = true, Fill = COMPONENT.OutfitViewportFill, Fallback = "people", FallbackOn = COMPONENT.OutfitStageFloor, Parent = stage })
	viewport.Instance.Ambient = Theme.color(COMPONENT.DealerViewportAmbient)

	local detail = Make.frame({ Name = "Detail", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2 }, left)
	Make.list(detail, "V", Theme.Space.XS)
	-- The way back to the player's own avatar sits beside the tabs: it belongs to both of them, not to one item.
	local resetHolder = panel.Slot or left

	local rightWidth = panel:contentWidth() - stageWidth - gap
	local right = Make.frame({ Name = "Right", Size = UDim2.new(0, rightWidth, 1, 0), LayoutOrder = 2 }, columnsFrame)
	Make.list(right, "V", Theme.Space.M)

	local refreshPending = false
	local function refreshStage()
		if refreshPending then
			return
		end
		refreshPending = true
		task.delay(REFRESH_SECONDS, function()
			refreshPending = false
			if running then
				viewport:setModel(snapshot())
			end
		end)
	end

	local function watchCharacter(character: Model?)
		for _, connection in characterConnections do
			connection:Disconnect()
		end
		table.clear(characterConnections)
		if not character then
			return
		end
		table.insert(characterConnections, character.ChildAdded:Connect(refreshStage))
		table.insert(characterConnections, character.ChildRemoved:Connect(refreshStage))
		refreshStage()
	end
	watchCharacter(Players.LocalPlayer.Character)
	table.insert(connections, Players.LocalPlayer.CharacterAdded:Connect(watchCharacter))

	local function request(name: string, ...: any): (boolean, any)
		if busy then
			return false, nil
		end
		busy = true
		local ok, result = Net.request(name, ...)
		busy = false
		if not ok and result ~= nil and result ~= Net.Reason.Empty then
			NotificationController.toast(Preview.reason(result), "bad")
		end
		return ok, result
	end

	local function wearing(): { [string]: { Id: number, Type: string } }
		return StateController.get(WEARING_PATH) or {}
	end

	local function isWorn(item: Item): boolean
		for _, entry in wearing() do
			if entry.Id == item.Id then
				return true
			end
		end
		return false
	end

	local function fetch(categoryId: string, page: number)
		if loading[categoryId] then
			return
		end
		loading[categoryId] = true
		failed[categoryId] = nil
		task.spawn(function()
			local ok, result = Net.request("CatalogPage", categoryId, page)
			loading[categoryId] = nil
			if ok and type(result) == "table" then
				pages[categoryId] = result
			elseif not pages[categoryId] then
				failed[categoryId] = true
			end
			if running then
				later()
			end
		end)
	end

	local function wearItem(item: Item)
		local categoryId = category
		task.spawn(function()
			local ok, result = request("WearItem", categoryId, item.Id)
			if ok and type(result) == "table" and result.Owned ~= nil then
				owned[item.Id] = result.Owned == true
			end
			if running then
				later()
			end
		end)
	end

	local function pressable(hit: GuiButton, scale: UIScale?, onPick: () -> ())
		Focus.attach(hit, "Medium")
		if scale then
			for _, connection in Motion.pressable(hit, scale) do
				table.insert(connections, connection)
			end
		end
		table.insert(connections, hit.Activated:Connect(function()
			UiSound.play("click")
			onPick()
		end))
	end

	local function priceLine(parent: Instance, order: number, price: number, on: string, size: string): Frame
		local line = Make.frame({ Name = "Price", AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = order }, parent)
		Make.list(line, "H", Theme.Space.XS, { VerticalAlignment = Enum.VerticalAlignment.Center })
		if price > 0 then
			local mark = Glyph.new("robux", if size == "Caption" then COMPONENT.GlyphSize.Tiny else COMPONENT.GlyphSize.Small, Theme.text(LINE, on))
			mark.LayoutOrder = 1
			mark.Parent = line
		end
		-- "Free" steps back: in Ink it was the loudest word on every card while saying the least (UI, loop pass 2).
		Make.label(if price > 0 then Format.number(price) else T.Free, { Size = size, Font = if price > 0 then "Heading" else "Body", Text = if price > 0 then LINE else SOFT, On = on }, { LayoutOrder = 2 }, line)
		return line
	end

	local function well(parent: Instance, id: number, size: number, order: number, height: number?): Frame
		local frame = Make.fill(WELL, { Name = "Well", Size = UDim2.fromOffset(size, height or size), LayoutOrder = order }, parent)
		Make.corner(frame, "Small")
		-- A catalog picture carries its own margin, so at the well's size an item filled about half of it (UI, loop pass 4).
		frame.ClipsDescendants = true
		Make.new("ImageLabel", {
			Name = "Thumb",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(COMPONENT.OutfitThumbScale, COMPONENT.OutfitThumbScale),
			Image = thumbnail(id),
			ScaleType = Enum.ScaleType.Fit,
		}, frame)
		return frame
	end

	local function wellHeight(cell: number): number
		local thumb = cell - 2 * Theme.Space.S
		-- On a phone a square well filled the whole scroll window and hid the name and price.
		return if sheet then math.min(thumb, COMPONENT.OutfitsSheet.WellHeight) else thumb
	end

	local function card(grid: Instance, order: number, item: Item, cell: number)
		local worn = isWorn(item)
		local looked = selected ~= nil and (selected :: Item).Id == item.Id
		local fill = if looked then SELECTED else FILL
		local root = Make.frame({ Name = tostring(item.Id), LayoutOrder = order }, grid)
		local face = Make.fill(fill, { Name = "Face", Size = UDim2.fromScale(1, 1) }, root)
		Make.corner(face, "Medium")
		-- A quiet edge on a card at rest: eight dark outlines outweighed the avatar beside them (UI, loop pass 4).
		Make.stroke(face, if worn or looked then "Heavy" else "Thin", if worn or looked then LINE else COMPONENT.OutfitCardEdge)
		local scale = Make.scale(face)
		Make.padding(face, Theme.Space.S)
		Make.list(face, "V", Theme.Space.XS)
		local thumb = cell - 2 * Theme.Space.S
		local picture = well(face, item.Id, thumb, 1, wellHeight(cell))
		if worn then
			local chip = keep(Chip.new({ Text = if sheet then nil else T.Wearing, Glyph = "check", Fill = MARK, Size = "Small", Parent = picture, Name = "Wearing" }))
			chip.Instance.Position = UDim2.fromOffset(Theme.Space.XS, Theme.Space.XS)
			chip.Instance.ZIndex = 2
		end
		-- Two lines at Body: one Caption line cut most catalog names to a word and an ellipsis (UI, loop pass 2).
		Make.label(item.Name, { Size = "Body", Font = "Body", Text = LINE, On = fill }, {
			Name = "Name",
			Size = UDim2.new(1, 0, 0, Theme.Size.Body * COMPONENT.OutfitNameLines),
			AutomaticSize = Enum.AutomaticSize.None,
			TextWrapped = true,
			TextTruncate = Enum.TextTruncate.AtEnd,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			LayoutOrder = 2,
		}, face)
		priceLine(face, 3, item.Price, fill, "Body")
		local hit = Make.hit({ Name = "Hit", Size = UDim2.fromScale(1, 1), ZIndex = 4 }, root)
		pressable(hit, scale, function()
			selected = item
			if not isWorn(item) then
				wearItem(item)
			end
			render()
		end)
		if looked or firstFocus == nil then
			firstFocus = hit
		end
	end

	local function categoryRow(parent: Instance)
		local row = instanceOwned(Make.frame({ Name = "Categories", Size = UDim2.new(1, 0, 0, math.max(TOUCH, COMPONENT.ButtonHeight.Medium)), LayoutOrder = 1 }, parent))
		Make.list(row, "H", Theme.Space.S, { VerticalAlignment = Enum.VerticalAlignment.Center })
		-- The grid below sits inside its scroller's inset and bar: the row takes the same edges (UI, loop pass 4).
		Make.padding(row, Theme.Stroke.Heavy, 0, Theme.Stroke.Heavy + Theme.Space.S, 0)
		-- The chips share the row evenly, so every category shows at every width (a row of natural widths ran past the edge, round 1).
		for index, categoryId in Outfits.Order do
			local entry = Outfits.Categories[categoryId]
			local chosen = categoryId == category
			-- The holder is the touch target; the chip keeps its button height, centred in it.
			local holder = Make.frame({ Name = categoryId, Size = UDim2.fromOffset(math.max(TOUCH, COMPONENT.ButtonHeight.Medium), math.max(TOUCH, COMPONENT.ButtonHeight.Medium)), LayoutOrder = index }, row)
			Make.flex(holder, Enum.UIFlexMode.Fill)
			local chip = keep(Chip.new({
				Text = if sheet then nil else entry.Name,
				-- A word or a glyph, not both: with both, "Bottoms" ran into its chip's edges.
				Glyph = if sheet then entry.Glyph else nil,
				Fill = if chosen then LINE else FILL,
				Outline = not chosen,
				Size = "Medium",
				Parent = holder,
				Name = "Chip",
			}))
			chip.Instance.AutomaticSize = Enum.AutomaticSize.None
			chip.Instance.AnchorPoint = Vector2.new(0.5, 0.5)
			chip.Instance.Position = UDim2.fromScale(0.5, 0.5)
			chip.Instance.Size = UDim2.new(1, 0, 0, COMPONENT.ButtonHeight.Medium)
			for _, child in chip.Instance:GetChildren() do
				if child:IsA("UIPadding") then
					child.PaddingLeft = UDim.new(0, Theme.Space.XS)
					child.PaddingRight = UDim.new(0, Theme.Space.XS)
				end
			end
			local scale = Make.scale(chip.Instance)
			local hit = Make.hit({ Name = "Hit", Size = UDim2.fromScale(1, 1), ZIndex = 4 }, holder)
			pressable(hit, scale, function()
				if category ~= categoryId then
					category = categoryId
					if not pages[categoryId] then
						fetch(categoryId, 1)
					end
					render()
				end
			end)
			if chosen and tab == CATALOG and firstFocus == nil then
				firstFocus = hit
			end
		end
	end

	local function scroller(parent: Instance, order: number): ScrollingFrame
		local holder = instanceOwned(Make.frame({ Name = "List", Size = UDim2.fromScale(1, 0), LayoutOrder = order }, parent))
		Make.flex(holder)
		local list: ScrollingFrame = Make.new("ScrollingFrame", {
			Name = "Scroll",
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.fromScale(1, 1),
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			ScrollBarThickness = Theme.Space.S,
			ScrollBarImageColor3 = Theme.color(SOFT),
			ScrollBarImageTransparency = COMPONENT.ScrollBarTransparency,
			VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
			Selectable = false,
		}, holder)
		-- The inset keeps a worn card's heavy outline inside the scroll window's clip.
		Make.padding(list, Theme.Stroke.Heavy)
		Make.list(list, "V", Theme.Space.M)
		shownScroll = list
		return list
	end

	local function note(parent: Instance, words: string, order: number)
		instanceOwned(Make.label(words, { Size = "Body", Font = "Body", Text = SOFT, On = FILL }, {
			Name = "Note",
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			LayoutOrder = order,
		}, parent))
	end

	local function renderCatalog()
		categoryRow(right)
		local list = scroller(right, 2)
		local page = pages[category]
		if not page then
			if failed[category] then
				note(list, T.Failed, 1)
				local retry = keep(Button.new({ Text = T.Retry, Variant = "ghost", Parent = list, LayoutOrder = 2, Name = "Retry", OnActivated = function()
					fetch(category, 1)
					render()
				end }))
				firstFocus = firstFocus or retry.Instance
			else
				note(list, T.Loading, 1)
				fetch(category, 1)
			end
			return
		end
		local innerWidth = rightWidth - 2 * Theme.Stroke.Heavy - Theme.Space.S
		local cellGap = Theme.Space.M
		local cell = math.floor((innerWidth - (columns - 1) * cellGap) / columns)
		local cardHeight = wellHeight(cell) + 2 * Theme.Space.S + Theme.Size.Body * (COMPONENT.OutfitNameLines + 1) + Theme.Space.XS * 2 + Theme.Space.S
		local rows = math.ceil(#page.Items / columns)
		local grid = Make.frame({ Name = "Grid", Size = UDim2.fromOffset(innerWidth, rows * cardHeight + math.max(0, rows - 1) * cellGap), LayoutOrder = 1 }, list)
		Make.new("UIGridLayout", {
			CellSize = UDim2.fromOffset(cell, cardHeight),
			CellPadding = UDim2.fromOffset(cellGap, cellGap),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}, grid)
		for index, item in page.Items do
			card(grid, index, item, cell)
		end
		if page.More and page.Page < Outfits.MaxPages then
			local more = keep(Button.new({
				Text = if loading[category] then T.Loading else T.More,
				Glyph = "arrow_down",
				Variant = "ghost",
				Busy = loading[category] == true,
				Parent = list,
				LayoutOrder = 2,
				Name = "More",
				OnActivated = function()
					fetch(category, page.Page + 1)
					render()
				end,
			}))
			more.Instance.AnchorPoint = Vector2.new(0.5, 0)
		end
	end

	local function slotRow(list: Instance, slot: number, saved: any)
		local filled = type(saved) == "table" and next(saved) ~= nil
		local rowHeight: number = COMPONENT.OutfitSlotHeight
		local thumbSize: number = COMPONENT.OutfitSlotThumb
		local frame = Make.fill(FILL, { Name = "Slot" .. slot, Size = UDim2.new(1, -Theme.Space.S, 0, rowHeight), LayoutOrder = slot }, list)
		Make.corner(frame, "Medium")
		Make.stroke(frame, "Thin", LINE)
		local content = Make.frame({ Name = "Content", Size = UDim2.fromScale(1, 1) }, frame)
		Make.padding(content, Theme.Space.M)
		Make.list(content, "H", Theme.Space.M, { VerticalAlignment = Enum.VerticalAlignment.Center })
		local labels = Make.frame({ Name = "Labels", AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = 1 }, content)
		Make.list(labels, "V", Theme.Space.XS)
		Make.label(Copy.named(T.Slot, { slot = slot }), { Size = "Label", Font = "Heading", Text = LINE, On = FILL }, { LayoutOrder = 1 }, labels)
		local count = 0
		if filled then
			for _ in saved do
				count += 1
			end
		end
		local countText = if not filled then T.Empty elseif count == 1 then T.OneItem else Copy.named(T.Items, { count = count })
		Make.label(countText, { Size = "Body", Font = "Body", Text = MUTED, On = FILL }, { LayoutOrder = 2 }, labels)
		local strip = Make.frame({ Name = "Items", Size = UDim2.fromOffset(0, thumbSize), LayoutOrder = 2 }, content)
		Make.flex(strip)
		Make.list(strip, "H", Theme.Space.XS, { VerticalAlignment = Enum.VerticalAlignment.Center })
		strip.ClipsDescendants = true
		if filled then
			local shown = 0
			local limit: number = if sheet then COMPONENT.OutfitsSheet.SlotThumbs else COMPONENT.OutfitSlotThumbs
			for _, categoryId in Outfits.Order do
				local worn = saved[categoryId]
				if worn and shown < limit then
					shown += 1
					well(strip, worn.Id, thumbSize, shown)
				end
			end
		end
		local actions = Make.frame({ Name = "Actions", AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = 3 }, content)
		Make.list(actions, "H", Theme.Space.S, { VerticalAlignment = Enum.VerticalAlignment.Center })
		local wear = keep(Button.new({
			Text = T.Wear,
			Variant = "primary",
			Disabled = not filled,
			Parent = actions,
			LayoutOrder = 1,
			Name = "Wear",
			OnActivated = function()
				request("WearOutfit", slot)
			end,
		}))
		keep(Button.new({
			Text = T.Save,
			Variant = "ghost",
			Parent = actions,
			LayoutOrder = 2,
			Name = "Save",
			OnActivated = function()
				request("SaveOutfit", slot)
			end,
		}))
		if filled and firstFocus == nil then
			firstFocus = wear.Instance
		end
	end

	local function renderSaved()
		note(right, T.SavedHint, 1)
		local list = scroller(right, 2)
		local saved = StateController.get(SAVED_PATH) or {}
		for slot = 1, Outfits.Slots do
			slotRow(list, slot, saved[slot])
		end
	end

	local function renderDetail()
		local shown = selected
		local page = pages[category]
		local buyOn = page ~= nil and page.Buy == true
		if not shown then
			local touch = UserInputService:GetLastInputType() == Enum.UserInputType.Touch
			instanceOwned(Make.label(if touch then T.Pick else T.PickClick, { Size = "Body", Font = "Body", Text = SOFT, On = FILL }, {
				Name = "Pick",
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				LayoutOrder = 1,
			}, detail))
			return
		end
		local item = shown :: Item
		instanceOwned(Make.label(item.Name, { Size = if sheet then "Label" else "Title", Font = "Heading", Text = LINE, On = FILL }, {
			Name = "Item",
			Size = if sheet then UDim2.new(1, 0, 0, Theme.Size.Label) else UDim2.fromScale(1, 0),
			AutomaticSize = if sheet then Enum.AutomaticSize.None else Enum.AutomaticSize.Y,
			TextWrapped = not sheet,
			TextTruncate = if sheet then Enum.TextTruncate.AtEnd else Enum.TextTruncate.None,
			TextXAlignment = Enum.TextXAlignment.Left,
			LayoutOrder = 1,
		}, detail))
		instanceOwned(priceLine(detail, 2, item.Price, FILL, "Body"))
		local line = instanceOwned(Make.frame({ Name = "Action", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 3 }, detail))
		Make.list(line, "H", Theme.Space.S, { VerticalAlignment = Enum.VerticalAlignment.Center, Wraps = true })
		Make.padding(line, 0, Theme.Space.S, 0, 0)
		if isWorn(item) then
			local categoryId = categoryOf(item) or category
			keep(Button.new({
				Text = T.TakeOff,
				Glyph = "close",
				Variant = "ghost",
				Parent = line,
				LayoutOrder = 1,
				Name = "TakeOff",
				OnActivated = function()
					request("WearItem", categoryId, 0)
				end,
			}))
		end
		if owned[item.Id] then
			keep(Chip.new({ Text = T.Owned, Glyph = "check", Fill = MARK, Size = "Action", Parent = line, LayoutOrder = 2, Name = "Owned" }))
		elseif buyOn then
			local buy = keep(Button.new({
				Text = if item.Price > 0 then Format.number(item.Price) else T.Free,
				Glyph = if item.Price > 0 then "robux" else nil,
				Variant = "premium",
				Parent = line,
				LayoutOrder = 2,
				Name = "Buy",
				OnActivated = function()
					request("BuyItem", item.Id)
				end,
			}))
			firstFocus = firstFocus or buy.Instance
		end
	end

	local function renderReset()
		local anything = next(wearing()) ~= nil
		keep(Button.new({
			Text = T.Reset,
			Glyph = "people",
			Variant = "ghost",
			Size = "Small",
			Disabled = not anything,
			Parent = resetHolder,
			LayoutOrder = 4,
			Name = "Reset",
			OnActivated = function()
				request("ClearOutfit")
			end,
		}))
	end

	-- A pick or a new page redraws the list where it was; only a new tab or category starts at the top.
	function render()
		local view = tab .. "|" .. category
		local keepY = if shownScroll and shownView == view then (shownScroll :: ScrollingFrame).CanvasPosition.Y else 0
		for _, object in owners do
			object:Destroy()
		end
		table.clear(owners)
		firstFocus = nil
		shownScroll = nil
		if tab == CATALOG then
			renderCatalog()
		else
			renderSaved()
		end
		renderDetail()
		renderReset()
		shownView = view
		local list = shownScroll
		if list and keepY > 0 then
			list.CanvasPosition = Vector2.new(0, keepY)
			task.defer(function()
				if list.Parent then
					list.CanvasPosition = Vector2.new(0, keepY)
				end
			end)
		end
	end

	local pending = false
	function later()
		if pending then
			return
		end
		pending = true
		task.defer(function()
			pending = false
			if running then
				render()
			end
		end)
	end

	render()
	for _, path in { WEARING_PATH, SAVED_PATH } do
		table.insert(unsubscribe, StateController.observe(path, later))
	end
	table.insert(connections, Net.listen("ItemOwned", function(assetId: number)
		owned[assetId] = true
		later()
	end))

	return {
		Panel = panel,
		FirstFocus = firstFocus,
		Destroy = function()
			running = false
			for _, release in unsubscribe do
				release()
			end
			for _, connection in connections do
				connection:Disconnect()
			end
			for _, connection in characterConnections do
				connection:Disconnect()
			end
			for _, object in owners do
				object:Destroy()
			end
			viewport:Destroy()
		end,
	}
end

return {
	Name = "Outfits",
	build = build,
}

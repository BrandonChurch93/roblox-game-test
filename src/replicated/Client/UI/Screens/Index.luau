--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local IndexBook = require(Shared.IndexBook)
local Net = require(Shared.Net)
local Districts = require(Shared.Config.Districts) :: any
local Pets = require(Shared.Config.Pets) :: any
local Rewards = require(Shared.Config.Rewards) :: any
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
local Card = require(Components.Card)
local Panel = require(Components.Panel)
local ProgressBar = require(Components.ProgressBar)
local Viewport3D = require(Components.Viewport3D)
local Controllers = UI.Parent.Controllers

local T = Text.IndexScreen
local COMPONENT = Theme.Component
local FILL = "Paper"
local WELL = "Sand"
local LINE = "Ink"
local MUTED = "TextMuted"
local BAR = "Mint"
local PAGE_FILL = COMPONENT.IndexPageFill
local MILESTONE_FILL = COMPONENT.IndexMilestoneFill

type Owned = { Destroy: (any) -> () }

local function pageName(id: string): string
	if id == IndexBook.SPECIALS then
		return T.Specials
	end
	return Districts.ById[id].Name
end

local function rewardLine(reward: any): string
	if reward.Kind == "pet" then
		return Preview.petName(reward.Value)
	end
	return Copy.named(T.Rewards[reward.Kind], { value = Copy.fillNumber(reward.Value) })
end

-- Tinting the rendered image lets bright paint show through, so an unfound pet is repainted one tone instead.
local function silhouette(model: Model?): Model?
	if not model then
		return nil
	end
	local tone = Theme.color(COMPONENT.IndexSilhouette)
	for _, item in model:GetDescendants() do
		if item:IsA("Decal") or item:IsA("Texture") or item:IsA("SurfaceAppearance") then
			item:Destroy()
		elseif item:IsA("SpecialMesh") then
			item.TextureId = ""
		elseif item:IsA("BasePart") then
			if item:IsA("MeshPart") then
				item.TextureID = ""
			end
			item.Color = tone
			item.Material = Enum.Material.SmoothPlastic
		end
	end
	return model
end

local function build(context: { close: () -> (), args: any })
	local StateController = require(Controllers.StateController) :: any
	local NotificationController = require(Controllers.NotificationController) :: any

	local owned: { Owned } = {}
	local connections: { RBXScriptConnection } = {}
	local unsubscribe: { () -> () } = {}
	local firstFocus: GuiObject? = nil
	local busy = false
	local running = true
	local page: string = if context.args and IndexBook.page(context.args.Page) then context.args.Page else Districts.Order[1]
	local render: () -> ()

	local function keep<X>(object: X): X
		table.insert(owned, object :: any)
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
		Glyph = "book",
		Name = "Index",
		Footer = true,
		Width = COMPONENT.IndexPanelWidth,
		Height = COMPONENT.IndexPanelHeight,
		OnClose = context.close,
	})
	local body = panel.Body
	Make.list(body, "V", Theme.Space.M)
	local hint = Make.label("", { Size = "Body", Font = "Body", Text = "InkSoft", On = FILL }, {
		Name = "Hint",
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = 1,
	}, panel.Footer)
	Make.flex(hint)

	local function claim(count: number)
		if busy then
			return
		end
		busy = true
		local ok, result = Net.request("ClaimIndex", count)
		busy = false
		if not ok then
			NotificationController.toast(Preview.reason(result), "bad")
		end
	end

	local function summary(seen: { [string]: boolean })
		local found = IndexBook.districtFound(seen)
		local column = instanceOwned(Make.frame({ Name = "Summary", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1 }, body))
		Make.list(column, "V", Theme.Space.S)
		Make.label(Copy.named(T.Found, { found = Copy.fillNumber(found), total = Copy.fillNumber(Pets.DistrictPetCount) }), {
			Size = "Label",
			Font = "Heading",
			Text = "Ink",
			On = FILL,
		}, { LayoutOrder = 1 }, column)
		keep(ProgressBar.new({ Value = found / Pets.DistrictPetCount, Color = BAR, Parent = column, LayoutOrder = 2 }))
	end

	local function milestoneTile(parent: Instance, width: number, order: number, row: any, found: number, claimed: { [string]: boolean })
		local done = claimed[IndexBook.key(row.Count)] == true
		local ready = not done and found >= row.Count
		local fill = if done then MILESTONE_FILL.Claimed elseif ready then MILESTONE_FILL.Ready else MILESTONE_FILL.Locked
		local tile = Make.fill(fill, { Name = "Milestone" .. row.Count, Size = UDim2.fromOffset(width, COMPONENT.IndexMilestoneHeight), LayoutOrder = order }, parent)
		Make.corner(tile, "Medium")
		Make.stroke(tile, if ready then "Regular" else "Thin", if ready or done then LINE else MUTED)
		if ready then
			Make.shadow(tile)
		end
		Make.padding(tile, Theme.Space.S)
		Make.list(tile, "V", Theme.Space.XS, { HorizontalAlignment = Enum.HorizontalAlignment.Center })
		Make.label(Copy.fillNumber(row.Count), { Size = "Title", Font = "Display", Text = if ready or done then "Ink" else MUTED, On = fill }, { LayoutOrder = 1 }, tile)
		local well = Make.fill(if done then FILL else WELL, {
			Size = UDim2.fromOffset(COMPONENT.IndexMilestoneWell, COMPONENT.IndexMilestoneWell),
			LayoutOrder = 2,
		}, tile)
		Make.corner(well, "Pill")
		local glyph = Glyph.new(COMPONENT.IndexRewardGlyphs[row.Reward.Kind], COMPONENT.GlyphSize.Medium, Theme.text("Ink", if done then FILL else WELL))
		glyph.AnchorPoint = Vector2.new(0.5, 0.5)
		glyph.Position = UDim2.fromScale(0.5, 0.5)
		glyph.Parent = well
		Make.label(rewardLine(row.Reward), { Size = "Caption", Font = "Heading", Text = "Ink", On = fill }, {
			AutomaticSize = Enum.AutomaticSize.None,
			Size = UDim2.new(1, 0, 0, Theme.Size.Caption + Theme.Space.XS),
			TextXAlignment = Enum.TextXAlignment.Center,
			TextTruncate = Enum.TextTruncate.AtEnd,
			LayoutOrder = 3,
		}, tile)
		if ready then
			local button = keep(Button.new({
				Text = T.Claim,
				Variant = "primary",
				Size = "Small",
				Parent = tile,
				LayoutOrder = 4,
				Name = "Claim",
				OnActivated = function()
					claim(row.Count)
				end,
			}))
			firstFocus = firstFocus or button.Instance
			return
		end
		local state = Make.frame({ Size = UDim2.fromScale(0, 0), AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = 4 }, tile)
		Make.list(state, "H", Theme.Space.XS, { VerticalAlignment = Enum.VerticalAlignment.Center })
		if done then
			local check = Glyph.new("check", COMPONENT.GlyphSize.Small, Theme.text("Ink", fill))
			check.LayoutOrder = 1
			check.Parent = state
		end
		Make.label(if done then T.Claimed else Copy.named(T.ToGo, { count = Copy.fillNumber(row.Count - found) }), {
			Size = "Caption",
			Font = "Body",
			Text = if done then "Ink" else MUTED,
			On = fill,
		}, { LayoutOrder = 2 }, state)
	end

	local function milestones(seen: { [string]: boolean }, claimed: { [string]: boolean })
		local found = IndexBook.districtFound(seen)
		local list = Rewards.IndexMilestones
		local gap = Theme.Space.S
		local width = math.floor((panel:contentWidth() - gap * (#list - 1)) / #list)
		local row = instanceOwned(Make.frame({ Name = "Milestones", Size = UDim2.new(1, 0, 0, COMPONENT.IndexMilestoneHeight), LayoutOrder = 2 }, body))
		Make.list(row, "H", gap)
		for order, milestone in list do
			milestoneTile(row, width, order, milestone, found, claimed)
		end
	end

	local function pageChip(parent: Instance, order: number, id: string, found: number, total: number)
		local live = id == page
		local fill = if live then PAGE_FILL.Live else PAGE_FILL.Idle
		-- Fixed cells: a focus ring inside an automatically sized parent grows it without end.
		local chip = Make.fill(fill, { Name = id, LayoutOrder = order }, parent)
		Make.corner(chip, "Medium")
		Make.stroke(chip, if live then "Regular" else "Thin", if live then LINE else MUTED)
		local scale = Make.scale(chip)
		local content = Make.frame({ Name = "Content", Size = UDim2.fromScale(1, 1) }, chip)
		Make.padding(content, Theme.Space.S, Theme.Space.XS)
		Make.list(content, "V", 0, { HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center })
		local name = Make.label(pageName(id), { Size = "Label", Font = if live then "Heading" else "Body", Text = "Ink", On = fill }, {
			AutomaticSize = Enum.AutomaticSize.None,
			Size = UDim2.new(1, 0, 0, Theme.Size.Label + Theme.Space.XS),
			TextXAlignment = Enum.TextXAlignment.Center,
			TextScaled = true,
			LayoutOrder = 1,
		}, content)
		Layers.fitText(name, Theme.Size.Caption, Theme.Size.Label)
		Make.label(Copy.named(T.Count, { found = Copy.fillNumber(found), total = Copy.fillNumber(total) }), {
			Size = "Caption",
			Font = "Numbers",
			Text = if found > 0 or live then "Ink" else MUTED,
			On = fill,
		}, { LayoutOrder = 2 }, content)
		local hit = Make.hit({ Name = "Hit", Size = UDim2.fromScale(1, 1), ZIndex = 2 }, chip)
		Focus.attach(hit, "Medium")
		for _, connection in Motion.pressable(hit, scale) do
			table.insert(connections, connection)
		end
		table.insert(connections, hit.Activated:Connect(function()
			if page == id then
				return
			end
			UiSound.play("tab")
			page = id
			render()
		end))
		if live then
			firstFocus = firstFocus or hit
		end
	end

	local function pages(seen: { [string]: boolean })
		local list = IndexBook.pages()
		local rows: number = COMPONENT.IndexPageRows
		local columns = math.ceil(#list / rows)
		local gap = Theme.Space.S
		local width = math.floor((panel:contentWidth() - gap * (columns - 1)) / columns)
		local height: number = COMPONENT.IndexPageHeight
		local frame = instanceOwned(Make.frame({ Name = "Pages", Size = UDim2.new(1, 0, 0, rows * height + (rows - 1) * gap), LayoutOrder = 3 }, body))
		Make.new("UIGridLayout", {
			CellSize = UDim2.fromOffset(width, height),
			CellPadding = UDim2.fromOffset(gap, gap),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}, frame)
		for order, book in list do
			pageChip(frame, order, book.Id, IndexBook.found(seen, book.Pets), #book.Pets)
		end
	end

	local function grid(seen: { [string]: boolean })
		local book = IndexBook.page(page) :: IndexBook.Page
		local width = panel:contentWidth()
		local cardWidth: number = COMPONENT.IndexCardWidth
		local cardHeight: number = COMPONENT.IndexCardHeight
		local minGap = Theme.Space.M
		local columns = math.max(1, math.floor((width + minGap) / (cardWidth + minGap)))
		local gapX = if columns > 1 then math.floor((width - columns * cardWidth) / (columns - 1)) else 0
		local rows = math.ceil(#book.Pets / columns)
		local frame = instanceOwned(Make.frame({
			Name = "Grid",
			Size = UDim2.new(1, 0, 0, rows * cardHeight + math.max(0, rows - 1) * minGap),
			LayoutOrder = 4,
		}, body))
		Make.new("UIGridLayout", {
			CellSize = UDim2.fromOffset(cardWidth, cardHeight),
			CellPadding = UDim2.fromOffset(gapX, minGap),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}, frame)
		for order, id in book.Pets do
			local found = seen[id] == true
			local rarity = Preview.rarity(id)
			local card = keep(Card.new({
				Name = if found then Preview.petName(id) else T.Unknown,
				Caption = rarity,
				Rarity = rarity,
				Width = cardWidth,
				Height = cardHeight,
				PreviewHeight = COMPONENT.IndexPreviewHeight,
				TagBand = false,
				Parent = frame,
				LayoutOrder = order,
			}))
			card.Instance.Name = id
			keep(Viewport3D.new({
				Model = if found then Preview.pet(id) else silhouette(Preview.pet(id)),
				Fallback = if found then "paw" else "question",
				Turning = false,
				Parent = card.Preview,
			}))
		end
	end

	function render()
		for _, object in owned do
			object:Destroy()
		end
		table.clear(owned)
		for _, connection in connections do
			connection:Disconnect()
		end
		table.clear(connections)
		firstFocus = nil
		local seen: { [string]: boolean } = StateController.get("Index") or {}
		local claimed: { [string]: boolean } = StateController.get("IndexClaimed") or {}
		hint.Text = if page == IndexBook.SPECIALS then T.SpecialsHint else T.Hint
		summary(seen)
		milestones(seen, claimed)
		pages(seen)
		grid(seen)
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
			if running then
				render()
			end
		end)
	end
	for _, path in { { "Index" }, { "IndexClaimed" } } do
		table.insert(unsubscribe, StateController.observe(path, later))
	end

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
			for _, object in owned do
				object:Destroy()
			end
		end,
	}
end

return {
	Name = "Index",
	build = build,
}

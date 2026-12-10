--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Format = require(Shared.Format)
local Formulas = require(Shared.Formulas)
local Net = require(Shared.Net)
local ShopRules = require(Shared.ShopRules)
local Districts = require(Shared.Config.Districts) :: any
local Eggs = require(Shared.Config.Eggs) :: any
local Text = require(Shared.Config.Text) :: any
local UI = script.Parent.Parent
local EggOddsSheet = require(UI.EggOddsSheet)
local Glyph = require(UI.Glyph)
local Layers = require(UI.Layers)
local Make = require(UI.Make)
local Preview = require(UI.Preview)
local ShopView = require(UI.ShopView)
local Theme = require(UI.Theme)
local Components = UI.Components
local Button = require(Components.Button)
local Chip = require(Components.Chip)
local Panel = require(Components.Panel)
local Ring = require(Components.Ring)
local Toggle = require(Components.Toggle)
local Viewport3D = require(Components.Viewport3D)
local Controllers = UI.Parent.Controllers

local T = Text.EggsScreen
local COMPONENT = Theme.Component
local FILL = "Paper"
local WELL = "Sand"
local RING = "Teal"
local READY = "Mint"
local READY_TEXT = "TextGood"
local STATUS_TEXT = "InkSoft"
local SELECTED = "Teal"
local LINE = "Ink"
-- A cool track: the warm Sand one barely showed on Paper, so a short arc did not read as a share of the whole.
local TRACK = "Mist"
local TICK_SECONDS: number = COMPONENT.CountdownTickSeconds
local INCUBATOR_PASS = "incubators"

type Owned = { Destroy: (any) -> () }
type Tile = { Ring: Ring.Ring, Index: number, Hatch: Button.Button?, Status: TextLabel, Time: TextLabel, Stroke: UIStroke? }

local function block(parent: Instance, order: number, width: number, height: number, fill: string): Frame
	local frame = Make.fill(fill, { Size = UDim2.fromOffset(width, height), LayoutOrder = order }, parent)
	Make.corner(frame, "Medium")
	-- Inner cards take the thin line: with the panel's own heavy edge, every card outlined at Regular read as busy.
	Make.stroke(frame, "Thin", if fill == FILL then LINE else "TextMuted")
	return frame
end

local function build(context: { close: () -> (), args: any })
	local StateController = require(Controllers.StateController) :: any
	local UIController = require(Controllers.UIController) :: any
	local NotificationController = require(Controllers.NotificationController) :: any

	local owned: { Owned } = {}
	local unsubscribe: { () -> () } = {}
	local tiles: { Tile } = {}
	local busyNote: TextLabel? = nil
	local selected: string? = nil
	local later: () -> ()
	local busy = false
	local running = true

	local function keep<X>(object: X): X
		table.insert(owned, object :: any)
		return object
	end

	local function instanceOwned(instance: Instance)
		keep({ Destroy = function()
			instance:Destroy()
		end })
	end

	local panel = Panel.new({
		Title = T.Title,
		Glyph = "egg",
		Name = "Eggs",
		Footer = true,
		Width = COMPONENT.EggsPanelWidth,
		Height = COMPONENT.EggsPanelHeight,
		OnClose = context.close,
	})
	local body = panel.Body
	-- One step tighter on a phone, so incubators and the first egg row fit without scrolling.
	Make.list(body, "V", if Layers.isSheet() then Theme.Space.S else Theme.Space.M)

	local settings = StateController.get("Settings") or {}
	local toggles = {
		Toggle.new({
			Text = T.AutoIncubate,
			On = settings.AutoIncubate ~= false,
			Parent = panel.Footer,
			LayoutOrder = 1,
			Name = "AutoIncubate",
			OnChanged = function(on: boolean)
				Net.send("SetSetting", "AutoIncubate", on)
			end,
		}),
		Toggle.new({
			Text = T.AutoHatch,
			On = settings.AutoHatch ~= false,
			Parent = panel.Footer,
			LayoutOrder = 2,
			Name = "AutoHatch",
			OnChanged = function(on: boolean)
				Net.send("SetSetting", "AutoHatch", on)
			end,
		}),
	}
	local footerList = panel.Footer and panel.Footer:FindFirstChildOfClass("UIListLayout")
	if footerList then
		footerList.HorizontalAlignment = Enum.HorizontalAlignment.Left
		footerList.Padding = UDim.new(0, Theme.Space.XXL)
	end

	local function request(name: string, ...: any): (boolean, any)
		if busy then
			return false, nil
		end
		busy = true
		local ok, result = Net.request(name, ...)
		busy = false
		return ok, result
	end

	local function grid(order: number, width: number, height: number, count: number?): (Frame, number)
		local frame = Make.frame({ Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order }, body)
		instanceOwned(frame)
		local gap = Theme.Space.M
		local room = panel:contentWidth()
		local columns = math.max(1, math.floor((room + gap) / (width + gap)))
		-- A short list widens its tiles to fill the row: an empty column read as a gap, and long egg names fit.
		if count then
			columns = math.min(columns, math.max(count, COMPONENT.EggGridMinColumns))
		end
		local cell = math.floor((room - (columns - 1) * gap) / columns)
		Make.new("UIGridLayout", {
			CellSize = UDim2.fromOffset(cell, height),
			CellPadding = UDim2.fromOffset(gap, gap),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}, frame)
		return frame, cell
	end

	local function eggPreview(parent: Instance, eggId: string, height: number, turning: boolean): Frame
		local well = Make.fill(WELL, { Name = "Preview", Size = UDim2.new(1, 0, 0, height), LayoutOrder = 1 }, parent)
		Make.corner(well, "Small")
		Preview.eggStage(well, eggId, "Small")
		keep(Viewport3D.new({ Model = Preview.egg(eggId), Fallback = "egg", FallbackOn = WELL, Turning = turning, Fill = COMPONENT.EggViewportFill, Parent = well }))
		return well
	end

	local function sellPrice(eggId: string): number
		local district = Districts.ById[Eggs.ById[eggId].District]
		local order = if district then district.Order else (StateController.get("Reach") or 1)
		return Formulas.eggSellPrice(order, StateController.get({ "Session", "Multiplier" }) or 1)
	end

	local function sellOne(eggId: string)
		UIController.confirm({
			Title = Eggs.ById[eggId].Name,
			Body = Copy.named(T.SellFor, { price = Format.cash(sellPrice(eggId)) }),
			Glyph = "coin",
			ConfirmText = T.Sell,
			OnConfirm = function()
				local ok, reason = request("SellEggs", eggId, 1)
				if ok then
					UIController.closeSheet()
				else
					NotificationController.toast(Preview.reason(reason), "bad")
				end
			end,
		})
	end

	local function openDetails(eggId: string, canSell: boolean, total: number)
		local ok, details = request("EggDetails", eggId)
		if not ok or type(details) ~= "table" then
			NotificationController.toast(Preview.reason(details), "bad")
			return
		end
		EggOddsSheet.open({
			EggId = eggId,
			Details = details,
			Footer = if canSell
				then function(footer: Frame)
					-- Sell alone at the right left two thirds of the footer empty; the count says what selling draws from.
					local have = Make.label(Copy.named(T.Have, { count = tostring(total) }), { Size = "Body", Font = "Body", Text = "InkSoft", On = FILL }, {
						Name = "Have",
						LayoutOrder = 0,
						TextXAlignment = Enum.TextXAlignment.Left,
					}, footer)
					Make.flex(have)
					return {
						Button.new({
							Text = Copy.named(T.SellFor, { price = Format.cash(sellPrice(eggId)) }),
							Variant = "ghost",
							Glyph = "coin",
							Size = "Medium",
							Parent = footer,
							LayoutOrder = 1,
							Name = "Sell",
							OnActivated = function()
								sellOne(eggId)
							end,
						}) :: any,
					}
				end
				else nil,
			OnClosed = function()
				if selected == eggId then
					selected = nil
					later()
				end
			end,
		})
		selected = eggId
		later()
	end

	local function incubatorTile(parent: Instance, index: number, entry: any)
		local tile = block(parent, index, COMPONENT.IncubatorTileWidth, COMPONENT.IncubatorTileHeight, if entry then FILL else WELL)
		tile.Name = `Incubator{index}`
		Make.padding(tile, Theme.Space.M)
		Make.list(tile, "H", Theme.Space.M, {
			HorizontalAlignment = if entry then Enum.HorizontalAlignment.Left else Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
		})
		if not entry then
			local glyph = Glyph.new("egg", COMPONENT.GlyphSize.Large, Theme.text("TextMuted", WELL))
			glyph.LayoutOrder = 1
			glyph.Parent = tile
			Make.label(T.EmptyIncubator, { Size = "Label", Font = "Heading", Text = "TextMuted", On = WELL }, { LayoutOrder = 2 }, tile)
			return
		end
		-- A Sand track on a Paper disc shows the whole ring, so a short arc still reads as progress round it.
		-- A heavy ring: at the default weight a few minutes of progress was a sliver beside the egg (UI, loop pass 4).
		local ring = keep(Ring.new({ Size = COMPONENT.RingSize.Large, Weight = COMPONENT.IncubatorRingWeight, Color = RING, Track = TRACK, Fill = FILL, Text = "", Parent = tile, LayoutOrder = 1 }))
		local inner = Make.frame({
			Name = "Egg",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(COMPONENT.IncubatorEggShare, COMPONENT.IncubatorEggShare),
			ZIndex = 2,
		}, ring.Instance)
		-- The egg's own stage tint inside the ring, as on its card below.
		Preview.eggStage(inner, entry.EggId, "Full")
		keep(Viewport3D.new({ Model = Preview.egg(entry.EggId), Fallback = "egg", FallbackOn = FILL, Turning = true, Fill = COMPONENT.EggRingFill, Parent = inner }))
		local column = Make.frame({ Size = UDim2.fromScale(0, 1), LayoutOrder = 2 }, tile)
		Make.flex(column)
		Make.list(column, "V", Theme.Space.XS, { VerticalAlignment = Enum.VerticalAlignment.Center })
		Make.label(Eggs.ById[entry.EggId].Name, { Size = "Label", Font = "Heading", Text = "Ink", On = FILL }, {
			AutomaticSize = Enum.AutomaticSize.Y,
			Size = UDim2.fromScale(1, 0),
			TextTruncate = Enum.TextTruncate.AtEnd,
			LayoutOrder = 1,
		}, column)
		local status = Make.label("", { Size = "Label", Font = "Heading", Text = STATUS_TEXT, On = FILL }, { Name = "Status", LayoutOrder = 2 }, column)
		-- The time left takes the Hatch button's place while the egg is still hatching, so the two cards keep the same shape.
		local time = Make.label("", { Size = "Title", Font = "Display", Text = "Ink", On = FILL }, { Name = "Time", LayoutOrder = 4 }, tile)
		local record: Tile = { Ring = ring, Index = index, Hatch = nil, Status = status, Time = time, Stroke = tile:FindFirstChildOfClass("UIStroke") }
		if StateController.get({ "Settings", "AutoHatch" }) == false then
			record.Hatch = keep(Button.new({
				Text = T.Hatch,
				Size = "Small",
				Parent = tile,
				LayoutOrder = 3,
				Name = "Hatch",
				OnActivated = function()
					local ok, reason = request("HatchEgg", index)
					if not ok and reason ~= Net.Reason.TooFar and reason ~= Net.Reason.Full then
						NotificationController.toast(Preview.reason(reason), "bad")
					end
				end,
			}))
		end
		table.insert(tiles, record)
	end

	local function eggTile(parent: Instance, width: number, order: number, eggId: string, count: any, freeIncubator: boolean, restricted: boolean)
		local total = count.Free + count.Paid
		local locked = restricted and count.Free <= 0
		local tile = block(parent, order, width, COMPONENT.EggTileHeight, FILL)
		tile.Name = eggId
		if eggId == selected then
			local stroke = tile:FindFirstChildOfClass("UIStroke")
			if stroke then
				stroke.Color = Theme.color(SELECTED)
				stroke.Thickness = Theme.Stroke.Heavy
			end
		end
		Make.padding(tile, Theme.Space.M)
		Make.list(tile, "V", Theme.Space.S)
		local small: number = COMPONENT.ButtonHeight.Small
		-- With no incubator free, a row of dead Incubate pills read as broken: the tile offers Details, and the line by the heading says why.
		local waiting = not locked and not freeIncubator
		local hasRow = locked or not waiting
		-- No row to show, the egg takes its height: eight Details pills were the loudest thing in the grid (UI, loop pass 3).
		local well = eggPreview(tile, eggId, COMPONENT.EggPreviewHeight + (if hasRow then 0 else small + Theme.Space.S), false)
		if total > 1 then
			local badge = keep(Chip.new({ Text = Copy.named(T.Count, { count = tostring(total) }), Fill = FILL, Outline = true, Parent = well, Name = "Count" }))
			badge.Instance.AnchorPoint = Vector2.new(1, 0)
			badge.Instance.Position = UDim2.new(1, -Theme.Space.XS, 0, Theme.Space.XS)
			badge.Instance.ZIndex = 2
		end
		-- The name with Details at its end: on the picture the info button sat on the egg (UI, loop pass 4).
		local nameRow = Make.frame({ Name = "NameRow", Size = UDim2.new(1, 0, 0, math.max(small, Theme.Size.Body * COMPONENT.EggNameLines + Theme.Space.XS)), LayoutOrder = 2 }, tile)
		Make.list(nameRow, "H", Theme.Space.XS, { VerticalAlignment = Enum.VerticalAlignment.Top })
		-- Two lines, so "Moonlit Harbor Egg" is never cut to an ellipsis.
		local name = Make.label(Eggs.ById[eggId].Name, { Size = "Body", Font = "Heading", Text = "Ink", On = FILL }, {
			AutomaticSize = Enum.AutomaticSize.None,
			Size = UDim2.fromScale(0, 1),
			TextWrapped = true,
			TextTruncate = Enum.TextTruncate.AtEnd,
			TextYAlignment = Enum.TextYAlignment.Top,
			LayoutOrder = 1,
		}, nameRow)
		Make.flex(name)
		keep(Button.new({
			Variant = "ghost",
			Size = "Small",
			Width = small,
			Glyph = "info",
			Parent = nameRow,
			LayoutOrder = 2,
			Name = "Details",
			OnActivated = function()
				openDetails(eggId, count.Free > 0, total)
			end,
		}))
		if not hasRow then
			return
		end
		local buttons = Make.frame({ Size = UDim2.new(1, 0, 0, small), LayoutOrder = 3 }, tile)
		Make.list(buttons, "H", Theme.Space.S)
		local rest = width - 2 * Theme.Space.M
		if locked then
			local line = Make.frame({ Size = UDim2.new(0, rest, 1, 0), LayoutOrder = 2 }, buttons)
			Make.list(line, "H", Theme.Space.XS)
			local glyph = Glyph.new("lock", COMPONENT.GlyphSize.Small, Theme.text("InkSoft", FILL))
			glyph.LayoutOrder = 1
			glyph.Parent = line
			Make.label(T.Locked, { Size = "Caption", Font = "Body", Text = "InkSoft", On = FILL }, {
				AutomaticSize = Enum.AutomaticSize.None,
				Size = UDim2.new(1, -COMPONENT.GlyphSize.Small - Theme.Space.XS, 1, 0),
				TextWrapped = true,
				LayoutOrder = 2,
			}, line)
		elseif not waiting then
			keep(Button.new({ Text = T.Incubate, Size = "Small", Width = rest, Parent = buttons, LayoutOrder = 2, Name = "Incubate", OnActivated = function()
				local ok, reason = request("IncubateEgg", eggId)
				if not ok then
					NotificationController.toast(Preview.reason(reason), "bad")
				end
			end }))
		end
	end

	local function refreshRings()
		local list = StateController.get("Incubators") or {}
		local now = StateController.serverNow()
		local anyReady = false
		-- The egg closest to hatching leads: two cards in the same thin line gave the screen no first thing to look at (UI, loop pass 4).
		local soonest, soonestLeft = nil, math.huge
		for _, tile in tiles do
			local entry = list[tile.Index]
			if type(entry) == "table" then
				local left = entry.StartedAt + entry.Duration - now
				if left > 0 and left < soonestLeft then
					soonest, soonestLeft = tile.Index, left
				end
			end
		end
		for _, tile in tiles do
			local entry = list[tile.Index]
			if type(entry) == "table" then
				local left = math.max(0, entry.StartedAt + entry.Duration - now)
				local ready = left <= 0
				local leads = tile.Index == soonest
				anyReady = anyReady or ready
				tile.Ring:set(if entry.Duration > 0 then 1 - left / entry.Duration else 1)
				tile.Ring:setColor(if ready then READY else RING)
				-- While it runs, the ring and the clock say "hatching"; the line speaks only when the egg is ready.
				tile.Status.Text = if ready then Text.Hatch.ReadyHint else ""
				tile.Status.Visible = ready
				tile.Time.Text = Format.clock(left)
				tile.Time.Visible = not ready
				tile.Status.TextColor3 = Theme.text(if ready then READY_TEXT else STATUS_TEXT, FILL)
				if tile.Stroke then
					tile.Stroke.Color = Theme.color(if ready then READY elseif leads then RING else LINE)
					tile.Stroke.Thickness = if ready or leads then Theme.Stroke.Heavy else Theme.Stroke.Thin
				end
				if tile.Hatch then
					-- A disabled pill on a running incubator read as an empty shape: the countdown says enough.
					tile.Hatch.Instance.Visible = ready
				end
			end
		end
		-- An incubator turns ready on its own clock with no state change, so the note follows the ring tick.
		if busyNote then
			busyNote.Text = if anyReady then Text.Hatch.FreeOne else Text.Hatch.AllBusy
		end
	end

	local function render()
		for _, object in owned do
			object:Destroy()
		end
		table.clear(owned)
		table.clear(tiles)
		busyNote = nil
		local incubators = StateController.get("Incubators") or {}
		local head = Make.frame({ Name = "IncubatorHead", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1 }, body)
		instanceOwned(head)
		Make.list(head, "H", Theme.Space.M, { VerticalAlignment = Enum.VerticalAlignment.Center })
		Make.label(T.Incubators, { Size = "Title", Font = "Display", Text = "Ink", On = FILL }, { LayoutOrder = 1 }, head)
		Make.flex(Make.frame({ Name = "Spacer", LayoutOrder = 2 }, head))
		local hatchNow = ShopRules.hatchNowFor(ShopView.longestHatch(StateController))
		if hatchNow then
			local button = ShopView.contextButton(StateController, { Item = hatchNow, Text = Text.ShopScreen.Context.HatchNow, Glyph = "hourglass", Parent = head, LayoutOrder = 3, Name = "HatchNow" })
			if button then
				keep(button)
			end
		end
		local more = ShopView.contextButton(StateController, { Item = INCUBATOR_PASS, Text = Text.ShopScreen.Context.MoreIncubators, Glyph = "plus", Parent = head, LayoutOrder = 4, Name = "MoreIncubators" })
		if more then
			keep(more)
		end
		local incubatorRow = grid(2, COMPONENT.IncubatorTileWidth, COMPONENT.IncubatorTileHeight)
		local freeIncubator = false
		for index = 1, #incubators do
			local entry = incubators[index]
			if type(entry) ~= "table" then
				freeIncubator = true
			end
			incubatorTile(incubatorRow, index, if type(entry) == "table" then entry else nil)
		end
		-- The helper line shares the heading's row: on a phone its own line pushed the first egg row under the fade.
		local inventoryRow = Make.frame({ Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 3 }, body)
		instanceOwned(inventoryRow)
		Make.list(inventoryRow, "H", Theme.Space.L)
		-- A second step of air sets the two sections apart; a phone has no height to spare for it.
		if not Layers.isSheet() then
			Make.padding(inventoryRow, 0, Theme.Space.M, 0, 0)
		end
		Make.label(T.Inventory, { Size = "Title", Font = "Display", Text = "Ink", On = FILL }, { LayoutOrder = 1 }, inventoryRow)
		local eggs = StateController.get("Eggs") or {}
		local ids: { string } = {}
		for eggId, count in eggs do
			if Eggs.ById[eggId] and count.Free + count.Paid > 0 then
				table.insert(ids, eggId)
			end
		end
		table.sort(ids)
		if #ids == 0 then
			local line = Make.label(T.Empty, { Size = "Label", Font = "Body", Text = "InkSoft", On = FILL }, { LayoutOrder = 4 }, body)
			instanceOwned(line)
		else
			if not freeIncubator then
				busyNote = Make.label("", { Size = "Body", Font = "Body", Text = "InkSoft", On = FILL }, { Name = "AllBusy", LayoutOrder = 2 }, inventoryRow)
			end
			local restricted = StateController.get({ "Session", "Policy", "PaidRandomRestricted" }) == true
			local eggGrid, cell = grid(5, COMPONENT.EggTileWidth, COMPONENT.EggTileHeight, #ids)
			for order, eggId in ids do
				eggTile(eggGrid, cell, order, eggId, eggs[eggId], freeIncubator, restricted)
			end
		end
		refreshRings()
	end

	render()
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
	for _, path in { { "Incubators" }, { "Eggs" }, { "Settings", "AutoHatch" }, { "Session", "Policy" }, { "Session", "Passes" } } do
		table.insert(unsubscribe, StateController.observe(path, later))
	end
	table.insert(unsubscribe, StateController.observe({ "Settings" }, function(value: any)
		if type(value) == "table" then
			toggles[1]:set(value.AutoIncubate ~= false)
			toggles[2]:set(value.AutoHatch ~= false)
		end
	end))
	task.spawn(function()
		while running do
			refreshRings()
			task.wait(TICK_SECONDS)
		end
	end)

	return {
		Panel = panel,
		FirstFocus = toggles[1].Hit,
		Destroy = function()
			running = false
			for _, release in unsubscribe do
				release()
			end
			for _, object in owned do
				object:Destroy()
			end
			for _, toggle in toggles do
				toggle:Destroy()
			end
		end,
	}
end

return {
	Name = "Eggs",
	build = build,
}

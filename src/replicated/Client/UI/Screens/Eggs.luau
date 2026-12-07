--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Format = require(Shared.Format)
local Formulas = require(Shared.Formulas)
local Net = require(Shared.Net)
local Districts = require(Shared.Config.Districts) :: any
local Eggs = require(Shared.Config.Eggs) :: any
local Text = require(Shared.Config.Text) :: any
local UI = script.Parent.Parent
local Glyph = require(UI.Glyph)
local Layers = require(UI.Layers)
local Make = require(UI.Make)
local Preview = require(UI.Preview)
local Theme = require(UI.Theme)
local Components = UI.Components
local Button = require(Components.Button)
local Chip = require(Components.Chip)
local OddsTable = require(Components.OddsTable)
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

type Owned = { Destroy: (any) -> () }
type Tile = { Ring: Ring.Ring, Index: number, Hatch: Button.Button?, Status: TextLabel, Time: TextLabel, Stroke: UIStroke? }

local function percent(value: number): string
	return Format.percent(value) .. "%"
end

local function block(parent: Instance, order: number, width: number, height: number, fill: string): Frame
	local frame = Make.fill(fill, { Size = UDim2.fromOffset(width, height), LayoutOrder = order }, parent)
	Make.corner(frame, "Medium")
	-- Inner cards take the thin line: with the panel's own heavy edge, every card outlined at Regular read as busy.
	Make.stroke(frame, "Thin", if fill == FILL then LINE else "TextMuted")
	return frame
end

-- One Sand stage under every kind looked generic and lost the pale Pond Egg: a light wash of the kind's color sets each apart.
local function stage(well: Frame, eggId: string, corner: string)
	local tint = COMPONENT.EggStage[Eggs.ById[eggId].Kind]
	if tint then
		local wash = Make.fill(tint, { Name = "Stage", Size = UDim2.fromScale(1, 1), BackgroundTransparency = COMPONENT.EggStageTint, ZIndex = 0 }, well)
		Make.corner(wash, corner)
	end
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

	local function heading(text: string, order: number)
		local label = Make.label(text, { Size = "Title", Font = "Display", Text = "Ink", On = FILL }, { LayoutOrder = order }, body)
		instanceOwned(label)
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
		stage(well, eggId, "Small")
		keep(Viewport3D.new({ Model = Preview.egg(eggId), Fallback = "egg", FallbackOn = WELL, Turning = turning, Parent = well }))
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
		local sheet = Panel.new({
			Title = Copy.named(T.DetailsTitle, { egg = Eggs.ById[eggId].Name }),
			Glyph = "info",
			Name = "Details",
			Footer = canSell,
			Back = true,
			-- Over the screen (phones) the sheet covers it whole: a narrower one let clipped Eggs text show at both sides.
			Width = if Layers.isSheet() then COMPONENT.EggsPanelWidth else COMPONENT.SheetWidth,
			Height = COMPONENT.EggsPanelHeight,
			OnClose = UIController.closeSheet,
		})
		Make.list(sheet.Body, "V", Theme.Space.M)
		-- A taller well left the desktop list ending exactly on a row edge, so it read as complete with pets still below.
		local previewSize: number = COMPONENT.RingSize.Medium
		local lead = Make.frame({ Name = "Lead", Size = UDim2.new(1, 0, 0, previewSize), LayoutOrder = -1 }, sheet.Body)
		Make.list(lead, "H", Theme.Space.L)
		local leadWell = Make.fill(WELL, { Size = UDim2.fromOffset(previewSize, previewSize), LayoutOrder = 1 }, lead)
		Make.corner(leadWell, "Medium")
		stage(leadWell, eggId, "Medium")
		local leadEgg = Viewport3D.new({ Model = Preview.egg(eggId), Fallback = "egg", FallbackOn = WELL, Turning = true, Parent = leadWell })
		local leadLine = Make.label(T.DetailsLead, { Size = "Label", Font = "Heading", Text = "Ink", On = FILL }, {
			AutomaticSize = Enum.AutomaticSize.None,
			Size = UDim2.new(1, -previewSize - Theme.Space.L, 1, 0),
			TextWrapped = true,
			LayoutOrder = 2,
		}, lead)
		leadLine.TextXAlignment = Enum.TextXAlignment.Left
		local rows = {}
		for _, entry in details.Rows do
			table.insert(rows, {
				Name = Preview.petName(entry.Pet),
				Rarity = Preview.rarity(entry.Pet),
				Chance = percent(entry.Percent),
				Model = Preview.pet(entry.Pet, "Normal", "Regular"),
			})
		end
		local finishes, sizes = {}, {}
		for _, entry in details.Finish do
			table.insert(finishes, { Name = entry.Id, Chance = percent(entry.Percent) })
		end
		for _, entry in details.Size do
			table.insert(sizes, { Name = entry.Id, Chance = percent(entry.Percent) })
		end
		local odds = OddsTable.new({
			Rows = rows,
			Finish = finishes,
			Size = sizes,
			Luck = if details.Luck > 1 then Copy.fillNumber(details.Luck) else nil,
			Note = if details.PetOddsFixed then T.NoteFixed else nil,
			Parent = sheet.Body,
		})
		local footerButtons: { Button.Button } = {}
		if canSell then
			-- Sell alone at the right left two thirds of the footer empty; the count says what selling draws from.
			local have = Make.label(Copy.named(T.Have, { count = tostring(total) }), { Size = "Body", Font = "Body", Text = "InkSoft", On = FILL }, {
				Name = "Have",
				LayoutOrder = 0,
				TextXAlignment = Enum.TextXAlignment.Left,
			}, sheet.Footer)
			Make.flex(have)
			table.insert(footerButtons, Button.new({
				Text = Copy.named(T.SellFor, { price = Format.cash(sellPrice(eggId)) }),
				Variant = "ghost",
				Glyph = "coin",
				Size = "Medium",
				Parent = sheet.Footer,
				LayoutOrder = 1,
				Name = "Sell",
				OnActivated = function()
					sellOne(eggId)
				end,
			}))
		end
		UIController.openSheet(sheet, function()
			if selected == eggId then
				selected = nil
				later()
			end
			task.delay(Theme.Motion.Slow, function()
				odds:Destroy()
				leadEgg:Destroy()
				for _, button in footerButtons do
					button:Destroy()
				end
			end)
		end)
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
		local ring = keep(Ring.new({ Size = COMPONENT.RingSize.Large, Color = RING, Track = TRACK, Fill = FILL, Text = "", Parent = tile, LayoutOrder = 1 }))
		local inner = Make.frame({
			Name = "Egg",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(COMPONENT.IncubatorEggShare, COMPONENT.IncubatorEggShare),
			ZIndex = 2,
		}, ring.Instance)
		keep(Viewport3D.new({ Model = Preview.egg(entry.EggId), Fallback = "egg", FallbackOn = FILL, Turning = true, Parent = inner }))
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
		local well = eggPreview(tile, eggId, COMPONENT.EggPreviewHeight, false)
		if total > 1 then
			local badge = keep(Chip.new({ Text = Copy.named(T.Count, { count = tostring(total) }), Fill = FILL, Outline = true, Parent = well, Name = "Count" }))
			badge.Instance.AnchorPoint = Vector2.new(1, 0)
			badge.Instance.Position = UDim2.new(1, -Theme.Space.XS, 0, Theme.Space.XS)
			badge.Instance.ZIndex = 2
		end
		local name = Make.label(Eggs.ById[eggId].Name, { Size = "Label", Font = "Heading", Text = "Ink", On = FILL }, {
			AutomaticSize = Enum.AutomaticSize.None,
			Size = UDim2.new(1, 0, 0, Theme.Size.Label + Theme.Space.XS),
			TextTruncate = Enum.TextTruncate.AtEnd,
			LayoutOrder = 2,
		}, tile)
		local small: number = COMPONENT.ButtonHeight.Small
		local buttons = Make.frame({ Size = UDim2.new(1, 0, 0, small), LayoutOrder = 3 }, tile)
		Make.list(buttons, "H", Theme.Space.S)
		local rest = width - 2 * Theme.Space.M - small - Theme.Space.S
		-- With no incubator free, a row of dead Incubate pills read as broken: the tile offers Details, and the line by the heading says why.
		-- It fits its words, so three of them stay quieter than the one Hatch.
		local waiting = not locked and not freeIncubator
		keep(Button.new({
			Variant = "ghost",
			Size = "Small",
			Width = if waiting then nil else small,
			Glyph = "info",
			Text = if waiting then T.Details else nil,
			Parent = buttons,
			LayoutOrder = 1,
			Name = "Details",
			OnActivated = function()
				openDetails(eggId, count.Free > 0, total)
			end,
		}))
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
		for _, tile in tiles do
			local entry = list[tile.Index]
			if type(entry) == "table" then
				local left = math.max(0, entry.StartedAt + entry.Duration - now)
				local ready = left <= 0
				anyReady = anyReady or ready
				tile.Ring:set(if entry.Duration > 0 then 1 - left / entry.Duration else 1)
				tile.Ring:setColor(if ready then READY else RING)
				tile.Status.Text = if ready then Text.Hatch.ReadyHint else Text.Hatch.Hatching
				tile.Time.Text = Format.clock(left)
				tile.Time.Visible = not ready
				tile.Status.TextColor3 = Theme.text(if ready then READY_TEXT else STATUS_TEXT, FILL)
				if tile.Stroke then
					tile.Stroke.Color = Theme.color(if ready then READY else LINE)
					tile.Stroke.Thickness = if ready then Theme.Stroke.Heavy else Theme.Stroke.Thin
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
		heading(T.Incubators, 1)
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
	for _, path in { { "Incubators" }, { "Eggs" }, { "Settings", "AutoHatch" }, { "Session", "Policy" } } do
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

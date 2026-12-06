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
local Make = require(UI.Make)
local Preview = require(UI.Preview)
local Theme = require(UI.Theme)
local Components = UI.Components
local Button = require(Components.Button)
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
local TICK_SECONDS = 0.25

type Owned = { Destroy: (any) -> () }
type Tile = { Ring: Ring.Ring, Index: number, Hatch: Button.Button? }

local function percent(value: number): string
	return Format.percent(value) .. "%"
end

local function block(parent: Instance, order: number, width: number, height: number, fill: string): Frame
	local frame = Make.fill(fill, { Size = UDim2.fromOffset(width, height), LayoutOrder = order }, parent)
	Make.corner(frame, "Medium")
	Make.stroke(frame, if fill == FILL then "Regular" else "Thin", if fill == FILL then "Ink" else "TextMuted")
	return frame
end

local function build(context: { close: () -> (), args: any })
	local StateController = require(Controllers.StateController) :: any
	local UIController = require(Controllers.UIController) :: any
	local NotificationController = require(Controllers.NotificationController) :: any

	local owned: { Owned } = {}
	local unsubscribe: { () -> () } = {}
	local tiles: { Tile } = {}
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
		OnClose = context.close,
	})
	local body = panel.Body
	Make.list(body, "V", Theme.Space.L)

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

	local function row(order: number, grid: boolean, width: number, height: number): Frame
		local frame = Make.frame({ Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order }, body)
		instanceOwned(frame)
		if grid then
			Make.new("UIGridLayout", {
				CellSize = UDim2.fromOffset(width, height),
				CellPadding = UDim2.fromOffset(Theme.Space.M, Theme.Space.M),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}, frame)
		else
			Make.list(frame, "H", Theme.Space.M)
		end
		return frame
	end

	local function eggPreview(parent: Instance, eggId: string, height: number, turning: boolean)
		local well = Make.fill(WELL, { Name = "Preview", Size = UDim2.new(1, 0, 0, height), LayoutOrder = 1 }, parent)
		Make.corner(well, "Small")
		local model = Preview.egg(eggId)
		if model then
			keep(Viewport3D.new({ Model = model, Turning = turning, Parent = well }))
		end
	end

	local function openDetails(eggId: string)
		local ok, details = request("EggDetails", eggId)
		if not ok or type(details) ~= "table" then
			NotificationController.toast(Preview.reason(details), "bad")
			return
		end
		local sheet = Panel.new({
			Title = Copy.named(T.DetailsTitle, { egg = Eggs.ById[eggId].Name }),
			Glyph = "info",
			Name = "Details",
			Footer = true,
			Width = COMPONENT.SheetWidth,
			OnClose = UIController.closeSheet,
		})
		Make.list(sheet.Body, "V", Theme.Space.M)
		local rows = {}
		for _, entry in details.Rows do
			table.insert(rows, { Name = Preview.petName(entry.Pet), Rarity = Preview.rarity(entry.Pet), Chance = percent(entry.Percent) })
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
		local close = Button.new({ Text = Text.Common.Close, Variant = "ghost", Size = "Medium", Parent = sheet.Footer, Name = "CloseDetails", OnActivated = UIController.closeSheet })
		UIController.openSheet(sheet, function()
			task.delay(Theme.Motion.Slow, function()
				odds:Destroy()
				close:Destroy()
			end)
		end)
	end

	local function sellOne(eggId: string)
		local egg = Eggs.ById[eggId]
		local district = Districts.ById[egg.District]
		local order = if district then district.Order else (StateController.get("Reach") or 1)
		local price = Formulas.eggSellPrice(order, StateController.get({ "Session", "Multiplier" }) or 1)
		UIController.confirm({
			Title = egg.Name,
			Body = Copy.named(T.SellFor, { price = Format.cash(price) }),
			Glyph = "coin",
			ConfirmText = T.Sell,
			OnConfirm = function()
				local ok, reason = request("SellEggs", eggId, 1)
				if not ok then
					NotificationController.toast(Preview.reason(reason), "bad")
				end
			end,
		})
	end

	local function incubatorTile(parent: Instance, index: number, entry: any)
		local tile = block(parent, index, COMPONENT.IncubatorTileWidth, COMPONENT.IncubatorTileHeight, if entry then FILL else WELL)
		tile.Name = `Incubator{index}`
		Make.padding(tile, Theme.Space.M)
		Make.list(tile, "V", Theme.Space.S, { HorizontalAlignment = Enum.HorizontalAlignment.Center })
		if not entry then
			local column = Make.frame({ Size = UDim2.fromScale(1, 1) }, tile)
			Make.list(column, "V", Theme.Space.S, {
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				VerticalAlignment = Enum.VerticalAlignment.Center,
			})
			local glyph = Glyph.new("egg", COMPONENT.GlyphSize.Huge, Theme.text("TextMuted", WELL))
			glyph.LayoutOrder = 1
			glyph.Parent = column
			Make.label(T.EmptyIncubator, { Size = "Body", Font = "Heading", Text = "TextMuted", On = WELL }, { LayoutOrder = 2 }, column)
			return
		end
		eggPreview(tile, entry.EggId, COMPONENT.IncubatorPreviewHeight, true)
		local lower = Make.frame({ Size = UDim2.new(1, 0, 0, COMPONENT.RingSize.Small), LayoutOrder = 2 }, tile)
		Make.list(lower, "H", Theme.Space.S, { HorizontalAlignment = Enum.HorizontalAlignment.Center })
		local ring = keep(Ring.new({ Size = COMPONENT.RingSize.Small, Color = "Teal", Track = WELL, Fill = FILL, Text = "", Parent = lower, LayoutOrder = 1 }))
		local record: Tile = { Ring = ring, Index = index, Hatch = nil }
		if StateController.get({ "Settings", "AutoHatch" }) == false then
			record.Hatch = keep(Button.new({
				Text = T.Hatch,
				Size = "Small",
				Parent = lower,
				LayoutOrder = 2,
				Name = "Hatch",
				OnActivated = function()
					local ok, reason = request("HatchEgg", index)
					if not ok and reason ~= Net.Reason.TooFar then
						NotificationController.toast(Preview.reason(reason), "bad")
					end
				end,
			}))
		end
		table.insert(tiles, record)
	end

	local function eggTile(parent: Instance, order: number, eggId: string, count: any, freeIncubator: boolean, restricted: boolean)
		local total = count.Free + count.Paid
		local locked = restricted and count.Free <= 0
		local tile = block(parent, order, COMPONENT.EggTileWidth, COMPONENT.EggTileHeight, FILL)
		tile.Name = eggId
		Make.padding(tile, Theme.Space.M)
		Make.list(tile, "V", Theme.Space.S)
		eggPreview(tile, eggId, COMPONENT.EggPreviewHeight, false)
		local top = Make.frame({ Size = UDim2.new(1, 0, 0, Theme.Size.Label + Theme.Space.XS), LayoutOrder = 2 }, tile)
		Make.list(top, "H", Theme.Space.S)
		local name = Make.label(Eggs.ById[eggId].Name, { Size = "Label", Font = "Heading", Text = "Ink", On = FILL }, {
			AutomaticSize = Enum.AutomaticSize.None,
			Size = UDim2.fromScale(0, 1),
			TextTruncate = Enum.TextTruncate.AtEnd,
			LayoutOrder = 1,
		}, top)
		Make.flex(name)
		Make.label(Copy.named(T.Count, { count = tostring(total) }), { Size = "Label", Font = "Numbers", Text = "InkSoft", On = FILL }, { LayoutOrder = 2 }, top)
		local buttons = Make.frame({ Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 3 }, tile)
		Make.list(buttons, "V", Theme.Space.S)
		local width = COMPONENT.EggTileWidth - 2 * Theme.Space.M
		keep(Button.new({ Text = T.Details, Variant = "ghost", Size = "Small", Width = width, Glyph = "info", Parent = buttons, LayoutOrder = 1, Name = "Details", OnActivated = function()
			openDetails(eggId)
		end }))
		if locked then
			local line = Make.frame({ Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2 }, buttons)
			Make.list(line, "H", Theme.Space.S)
			local glyph = Glyph.new("lock", COMPONENT.GlyphSize.Small, Theme.text("InkSoft", FILL))
			glyph.LayoutOrder = 1
			glyph.Parent = line
			Make.label(T.Locked, { Size = "Caption", Font = "Body", Text = "InkSoft", On = FILL }, {
				AutomaticSize = Enum.AutomaticSize.Y,
				Size = UDim2.new(1, -COMPONENT.GlyphSize.Small - Theme.Space.S, 0, 0),
				TextWrapped = true,
				LayoutOrder = 2,
			}, line)
		else
			keep(Button.new({ Text = T.Incubate, Size = "Small", Width = width, Disabled = not freeIncubator, Parent = buttons, LayoutOrder = 2, Name = "Incubate", OnActivated = function()
				local ok, reason = request("IncubateEgg", eggId)
				if not ok then
					NotificationController.toast(Preview.reason(reason), "bad")
				end
			end }))
		end
		if count.Free > 0 then
			keep(Button.new({ Text = T.Sell, Variant = "ghost", Size = "Small", Width = width, Glyph = "coin", Parent = buttons, LayoutOrder = 3, Name = "Sell", OnActivated = function()
				sellOne(eggId)
			end }))
		end
	end

	local function refreshRings()
		local list = StateController.get("Incubators") or {}
		local now = StateController.serverNow()
		for _, tile in tiles do
			local entry = list[tile.Index]
			if type(entry) == "table" then
				local left = math.max(0, entry.StartedAt + entry.Duration - now)
				local ready = left <= 0
				tile.Ring:set(if entry.Duration > 0 then 1 - left / entry.Duration else 1)
				tile.Ring:setColor(if ready then "Mint" else "Teal")
				tile.Ring:setText(if ready then Text.Hatch.Ready else Format.clock(left))
				if tile.Hatch then
					tile.Hatch:setDisabled(not ready)
				end
			end
		end
	end

	local function render()
		for _, object in owned do
			object:Destroy()
		end
		table.clear(owned)
		table.clear(tiles)
		local incubators = StateController.get("Incubators") or {}
		heading(T.Incubators, 1)
		local incubatorRow = row(2, false, 0, 0)
		local freeIncubator = false
		for index = 1, #incubators do
			local entry = incubators[index]
			if type(entry) ~= "table" then
				freeIncubator = true
			end
			incubatorTile(incubatorRow, index, if type(entry) == "table" then entry else nil)
		end
		heading(T.Inventory, 3)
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
			local restricted = StateController.get({ "Session", "Policy", "PaidRandomRestricted" }) == true
			local grid = row(4, true, COMPONENT.EggTileWidth, COMPONENT.EggTileHeight)
			for order, eggId in ids do
				eggTile(grid, order, eggId, eggs[eggId], freeIncubator, restricted)
			end
		end
		refreshRings()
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

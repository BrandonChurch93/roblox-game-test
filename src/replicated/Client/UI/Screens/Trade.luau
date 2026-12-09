--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Format = require(Shared.Format)
local Net = require(Shared.Net)
local Balance = require(Shared.Config.Balance) :: any
local Text = require(Shared.Config.Text) :: any
local UI = script.Parent.Parent
local GiftSheet = require(UI.GiftSheet)
local Glyph = require(UI.Glyph)
local Layers = require(UI.Layers)
local Make = require(UI.Make)
local Preview = require(UI.Preview)
local ShopView = require(UI.ShopView)
local Theme = require(UI.Theme)
local Components = UI.Components
local Button = require(Components.Button)
local Card = require(Components.Card)
local Chip = require(Components.Chip)
local Countdown = require(Components.Countdown)
local Panel = require(Components.Panel)
local Viewport3D = require(Components.Viewport3D)
local Controllers = UI.Parent.Controllers

local T = Text.TradeScreen
local COMPONENT = Theme.Component
local FILL = "Paper"
local CARD = "Sand"
local LINE = "Ink"
local SOFT = "InkSoft"
local MUTED = "TextMuted"
local NOT_PAID = "none"
local SECONDS_PER_MINUTE = 60
local TRADE_PATH = { "Session", "Trade" }
local ASKS_PATH = { "Session", "TradeAsks" }
local WATCHED = { TRADE_PATH, ASKS_PATH, { "Pets" }, { "Followers" }, { "Trades" }, { "PlaytimeSeconds" }, { "Session", "Policy" } }

type Owned = { Destroy: (any) -> () }

local function names(ids: { string }): string
	if #ids == 0 then
		return T.PastNothing
	end
	local list = {}
	for _, id in ids do
		table.insert(list, Preview.petName(id))
	end
	return table.concat(list, ", ")
end

local function build(context: { close: () -> (), args: any })
	local StateController = require(Controllers.StateController) :: any
	local NotificationController = require(Controllers.NotificationController) :: any

	local owned: { Owned } = {}
	local unsubscribe: { () -> () } = {}
	local asked: { [string]: boolean } = {}
	local running = true
	local busy = false
	local firstFocus: GuiObject? = nil

	local function keep<X>(object: X): X
		table.insert(owned, object :: any)
		return object
	end

	local panel = Panel.new({
		Title = T.Title,
		Glyph = "swap",
		Name = "Trade",
		Footer = true,
		Width = COMPONENT.TradePanelWidth,
		Height = COMPONENT.TradePanelHeight,
		OnClose = context.close,
	})
	local body = panel.Body
	local layout = Make.list(body, "V", Theme.Space.L)
	local room = panel:contentWidth()
	local tallest = panel:contentHeight()
	-- Measured: the sheet is often two short rows, and a trade window grows with storage up to the full panel.
	local fitting = layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		if not Layers.isSheet() and layout.AbsoluteContentSize.Y > 0 then
			panel:fit(math.min(tallest, math.ceil(layout.AbsoluteContentSize.Y / Layers.scale())))
		end
	end)

	local function request(name: string, ...: any): boolean
		if busy then
			return false
		end
		busy = true
		local ok, reason = Net.request(name, ...)
		busy = false
		if not ok and running and reason ~= Net.Reason.NotAllowed then
			NotificationController.toast(Preview.reason(reason), "bad")
		end
		return ok
	end

	local function heading(text: string, glyphName: string, order: number, parent: Instance?): Frame
		local row = Make.frame({ Name = text, Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order }, parent or body)
		Make.list(row, "H", Theme.Space.S, { VerticalAlignment = Enum.VerticalAlignment.Center })
		local mark = Glyph.new(glyphName, COMPONENT.GlyphSize.Medium, Theme.text(LINE, FILL))
		mark.LayoutOrder = 1
		mark.Parent = row
		Make.label(text, { Size = "Title", Font = "Display", Text = LINE, On = FILL }, { LayoutOrder = 2 }, row)
		return row
	end

	local function line(text: string, role: string, on: string, order: number, parent: Instance): TextLabel
		return Make.label(text, { Size = "Body", Font = "Body", Text = role, On = on }, {
			LayoutOrder = order,
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			TextWrapped = true,
		}, parent)
	end

	local function row(order: number, parent: Instance?): Frame
		local face = Make.fill(CARD, { Name = `Row{order}`, Size = UDim2.new(1, 0, 0, COMPONENT.TradeRowHeight), LayoutOrder = order }, parent or body)
		Make.corner(face, "Medium")
		Make.padding(face, Theme.Space.L, 0)
		Make.list(face, "H", Theme.Space.M, { VerticalAlignment = Enum.VerticalAlignment.Center })
		return face
	end

	local function flexLabel(text: string, size: string, role: string, order: number, parent: Instance): TextLabel
		local label = Make.label(text, { Size = size, Font = if size == "Label" then "Heading" else "Body", Text = role, On = CARD }, {
			LayoutOrder = order,
			Size = UDim2.fromScale(0, 1),
			AutomaticSize = Enum.AutomaticSize.None,
			TextTruncate = Enum.TextTruncate.AtEnd,
		}, parent)
		Make.flex(label)
		return label
	end

	-- Why a pet cannot go on the table, as far as this client can tell. The server checks again on every offer.
	local function blocked(uid: string, record: any): string?
		if record.Bonded then
			return "Bonded"
		end
		if record.Favorite then
			return "Favorite"
		end
		if table.find(StateController.get("Followers") or {}, uid) then
			return "Following"
		end
		if record.Paid ~= nil and record.Paid ~= NOT_PAID and StateController.get({ "Session", "Policy", "TradingAllowed" }) ~= true then
			return "Paid"
		end
		return nil
	end

	local function tile(record: any, order: number, parent: Instance)
		local face = Make.fill(FILL, { Name = record.Uid or `Pet{order}`, Size = UDim2.fromOffset(COMPONENT.TradeTileWidth, COMPONENT.TradeTileHeight), LayoutOrder = order }, parent)
		Make.corner(face, "Medium")
		Make.stroke(face, "Thin", LINE)
		Make.padding(face, Theme.Space.XS, Theme.Space.XS)
		Make.list(face, "V", Theme.Space.XS, { HorizontalAlignment = Enum.HorizontalAlignment.Center })
		local well = COMPONENT.TradeTileWidth - 2 * Theme.Space.XS
		keep(Viewport3D.new({
			Model = Preview.pet(record.Id, record.Finish, record.Size),
			Fallback = "paw",
			Turning = false,
			Size = UDim2.fromOffset(well, well),
			Parent = face,
		})).Instance.LayoutOrder = 1
		Make.label(Preview.petName(record.Id), { Size = "Caption", Font = "Heading", Text = LINE, On = FILL }, {
			LayoutOrder = 2,
			Size = UDim2.new(1, 0, 0, Theme.Size.Caption + Theme.Space.XS),
			AutomaticSize = Enum.AutomaticSize.None,
			TextTruncate = Enum.TextTruncate.AtEnd,
			TextXAlignment = Enum.TextXAlignment.Center,
		}, face)
	end

	local function side(trade: any, mine: boolean, order: number, width: number, parent: Instance)
		local face = Make.fill(CARD, { Name = if mine then "Mine" else "Theirs", Size = UDim2.fromOffset(width, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order }, parent)
		Make.corner(face, "Medium")
		Make.padding(face, Theme.Space.L, Theme.Space.M)
		Make.list(face, "V", Theme.Space.M)
		local head = Make.frame({ Name = "Head", Size = UDim2.new(1, 0, 0, COMPONENT.ChipHeight.Medium), LayoutOrder = 1 }, face)
		Make.list(head, "H", Theme.Space.S, { VerticalAlignment = Enum.VerticalAlignment.Center })
		flexLabel(if mine then T.You else Copy.named(T.Them, { name = trade.WithName }), "Label", LINE, 1, head)
		local ready = if mine then trade.MineReady else trade.TheirsReady
		keep(Chip.new({
			Text = if ready then T.Ready else T.NotReady,
			Glyph = if ready then "check" else "hourglass",
			Fill = if ready then "Mint" else FILL,
			Outline = not ready,
			Size = "Medium",
			Parent = head,
			LayoutOrder = 2,
			Name = "Status",
		}))
		local pets = StateController.get("Pets") or {}
		local list: { any } = {}
		if mine then
			for _, uid in trade.Mine or {} do
				local record = pets[uid]
				if record then
					table.insert(list, { Uid = uid, Id = record.Id, Finish = record.Finish, Size = record.Size })
				end
			end
		else
			list = trade.Theirs or {}
		end
		if #list == 0 then
			local empty = Make.frame({ Name = "Empty", Size = UDim2.new(1, 0, 0, COMPONENT.TradeTileHeight), LayoutOrder = 2 }, face)
			Make.label(if mine then T.EmptyMine else T.EmptyTheirs, { Size = "Body", Font = "Body", Text = MUTED, On = CARD }, {
				Size = UDim2.fromScale(1, 1),
				AutomaticSize = Enum.AutomaticSize.None,
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Center,
			}, empty)
			return
		end
		local grid = Make.frame({ Name = "Pets", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2 }, face)
		Make.list(grid, "H", Theme.Space.S, { Wraps = true })
		for index, record in list do
			tile(record, index, grid)
		end
	end

	local function offer(uids: { string })
		task.spawn(request, "TradeOffer", uids)
	end

	local function tradeWindow(trade: any)
		local gap = Theme.Space.M
		local half = math.floor((room - gap) / 2)
		local table_ = Make.frame({ Name = "Table", Size = UDim2.fromOffset(room, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1 }, body)
		Make.list(table_, "H", gap, { VerticalAlignment = Enum.VerticalAlignment.Top, ItemLineAlignment = Enum.ItemLineAlignment.Stretch })
		side(trade, true, 1, half, table_)
		side(trade, false, 2, half, table_)

		if trade.EndsAt then
			local strip = Make.fill("Mint", { Name = "Countdown", Size = UDim2.new(1, 0, 0, COMPONENT.ChipHeight.Large), LayoutOrder = 2 }, body)
			Make.corner(strip, "Pill")
			local label = Make.label("", { Size = "Label", Font = "Heading", Text = LINE, On = "Mint" }, {
				Size = UDim2.fromScale(1, 1),
				AutomaticSize = Enum.AutomaticSize.None,
				TextXAlignment = Enum.TextXAlignment.Center,
			}, strip)
			keep(Countdown.new({
				Label = label,
				EndsAt = trade.EndsAt,
				Now = StateController.serverNow,
				Write = function(clock: string)
					return Copy.named(T.Countdown, { time = clock })
				end,
			}))
		end

		heading(T.Storage, "backpack", 3)
		local pets = StateController.get("Pets") or {}
		local stored = {}
		for uid, record in pets do
			if record.Slot == nil then
				table.insert(stored, uid)
			end
		end
		table.sort(stored, function(a: string, b: string): boolean
			local ra, rb = Preview.rarityOrder(pets[a].Id), Preview.rarityOrder(pets[b].Id)
			if ra ~= rb then
				return ra > rb
			end
			return a < b
		end)
		if #stored == 0 then
			line(T.StorageEmpty, MUTED, FILL, 4, body)
			return
		end
		local grid = Make.frame({ Name = "Storage", Size = UDim2.fromOffset(room, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 4 }, body)
		local cellGap = Theme.Space.M
		local columns = math.max(1, math.floor((room + cellGap) / (COMPONENT.StorageCardWidth + cellGap)))
		Make.new("UIGridLayout", {
			CellSize = UDim2.fromOffset(math.floor((room - (columns - 1) * cellGap) / columns), COMPONENT.StorageCardHeight),
			CellPadding = UDim2.fromOffset(cellGap, cellGap),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}, grid)
		local mine: { string } = trade.Mine or {}
		for order, uid in stored do
			local record = pets[uid]
			local reason = blocked(uid, record)
			local chosen = table.find(mine, uid) ~= nil
			local rarity = Preview.rarity(record.Id)
			local card = keep(Card.new({
				Name = Preview.petName(record.Id),
				Rarity = rarity,
				Caption = rarity,
				Finish = record.Finish,
				Selected = chosen,
				Note = if reason then { Text = T.Blocked[reason], Fill = "Sand", Glyph = "lock" } else nil,
				Parent = grid,
				LayoutOrder = order,
				OnActivated = function()
					if reason then
						local key = if reason == "Paid" then "Trade.Pet.Paid" else `Trade.Pet.{reason}`
						NotificationController.toast(NotificationController.text(key, { name = trade.WithName }) or T.Blocked[reason], "bad")
						return
					end
					local next_ = table.clone(mine)
					local at = table.find(next_, uid)
					if at then
						table.remove(next_, at)
					elseif #next_ >= Balance.TradeMaxPetsPerSide then
						NotificationController.toast(Copy.named(T.Full, { count = Format.number(Balance.TradeMaxPetsPerSide) }), "bad")
						return
					else
						table.insert(next_, uid)
					end
					offer(next_)
				end,
			}))
			card.Instance.Name = uid
			keep(Viewport3D.new({ Model = Preview.pet(record.Id, record.Finish, record.Size), Fallback = "paw", Turning = false, Parent = card.Preview }))
			firstFocus = firstFocus or (card :: any).Hit
		end
	end

	local function asksSection(order: number): number
		local asks = StateController.get(ASKS_PATH) or {}
		local list = {}
		for fromId, entry in asks do
			table.insert(list, { Id = tonumber(fromId) :: number, Name = entry.Name, ExpiresAt = entry.ExpiresAt })
		end
		if #list == 0 then
			return order
		end
		table.sort(list, function(a, b)
			return a.ExpiresAt < b.ExpiresAt
		end)
		heading(T.Asking, "bell", order)
		for index, ask in list do
			local face = row(order + index)
			face.Name = `Ask{ask.Id}`
			flexLabel(Copy.named(T.AskLine, { name = ask.Name }), "Label", LINE, 1, face)
			local left = Make.label("", { Size = "Body", Font = "Numbers", Text = SOFT, On = CARD }, { LayoutOrder = 2 }, face)
			keep(Countdown.new({
				Label = left,
				EndsAt = ask.ExpiresAt,
				Now = StateController.serverNow,
				Write = function(clock: string)
					return Copy.named(T.AskLeft, { time = clock })
				end,
			}))
			keep(Button.new({
				Text = T.Decline,
				Variant = "ghost",
				Size = "Small",
				Parent = face,
				LayoutOrder = 3,
				Name = "Decline",
				OnActivated = function()
					task.spawn(request, "TradeAnswer", ask.Id, false)
				end,
			}))
			local accept = keep(Button.new({
				Text = T.Accept,
				Variant = "primary",
				Glyph = "swap",
				Size = "Small",
				Parent = face,
				LayoutOrder = 4,
				Name = "Accept",
				OnActivated = function()
					task.spawn(request, "TradeAnswer", ask.Id, true)
				end,
			}))
			firstFocus = firstFocus or (accept :: any).Hit
		end
		return order + #list + 1
	end

	local function playersSection(order: number): number
		heading(T.Players, "people", order)
		local me = StateController.localKey()
		local others = {}
		for key, entry in StateController.allPublic() do
			if key ~= me and type(entry) == "table" and entry.Name then
				table.insert(others, { Key = key, Name = entry.Name })
			end
		end
		table.sort(others, function(a, b)
			return a.Name < b.Name
		end)
		local played = StateController.get("PlaytimeSeconds") or 0
		local need = Balance.TradeMinPlaytimeMinutes * SECONDS_PER_MINUTE
		if played < need then
			line(Copy.named(T.Playtime, {
				minutes = Format.number(Balance.TradeMinPlaytimeMinutes),
				time = Format.clock(need - played),
			}), SOFT, FILL, order + 1, body)
		end
		if #others == 0 then
			line(T.Nobody, MUTED, FILL, order + 2, body)
			return order + 3
		end
		local giftable = ShopView.canGift(StateController)
		for index, other in others do
			local face = row(order + 2 + index)
			face.Name = `Player{other.Key}`
			local mark = Glyph.new("people", COMPONENT.GlyphSize.Medium, Theme.text(SOFT, CARD))
			mark.LayoutOrder = 0
			mark.Parent = face
			flexLabel(other.Name, "Label", LINE, 1, face)
			if asked[other.Key] then
				keep(Chip.new({ Text = T.Asked, Glyph = "check", Fill = FILL, Outline = true, Size = "Medium", Parent = face, LayoutOrder = 2, Name = "Asked" }))
			else
				local ask = keep(Button.new({
					Text = T.Ask,
					Variant = "primary",
					Glyph = "swap",
					Size = "Small",
					Disabled = played < need,
					Parent = face,
					LayoutOrder = 2,
					Name = "Ask",
					OnActivated = function()
						task.spawn(function()
							if request("TradeAsk", tonumber(other.Key)) and running then
								asked[other.Key] = true
								task.delay(Balance.TradeAskSeconds, function()
									asked[other.Key] = nil
								end)
							end
						end)
					end,
				}))
				firstFocus = firstFocus or (ask :: any).Hit
			end
			if giftable then
				keep(Button.new({
					Text = Text.ShopScreen.Gift,
					Variant = "ghost",
					Glyph = "gift",
					Size = "Small",
					Parent = face,
					LayoutOrder = 3,
					Name = "Gift",
					OnActivated = function()
						GiftSheet.open({ UserId = tonumber(other.Key) })
					end,
				}))
			end
		end
		return order + 3 + #others
	end

	local function pastSection(order: number)
		local log = StateController.get("Trades") or {}
		if #log == 0 then
			return
		end
		heading(T.Past, "scroll", order)
		local shown = math.min(#log, COMPONENT.TradeLogRows)
		for index = 1, shown do
			local entry = log[#log - index + 1]
			local face = row(order + index)
			face.Name = `Past{index}`
			flexLabel(entry.WithName, "Label", LINE, 1, face)
			local detail = Make.label(Copy.named(T.PastLine, { gave = names(entry.Gave or {}), got = names(entry.Got or {}) }), { Size = "Body", Font = "Body", Text = SOFT, On = CARD }, {
				LayoutOrder = 2,
				Size = UDim2.fromScale(0, 1),
				AutomaticSize = Enum.AutomaticSize.None,
				TextTruncate = Enum.TextTruncate.AtEnd,
				TextXAlignment = Enum.TextXAlignment.Right,
			}, face)
			Make.flex(detail)
		end
	end

	local hint = Make.label(Copy.named(T.Hint, { count = Format.number(Balance.TradeMaxPetsPerSide) }), { Size = "Body", Font = "Body", Text = SOFT, On = FILL }, {
		Name = "Hint",
		AutomaticSize = Enum.AutomaticSize.None,
		Size = UDim2.fromScale(0, 1),
		TextTruncate = Enum.TextTruncate.AtEnd,
		LayoutOrder = 0,
	}, panel.Footer)
	Make.flex(hint)
	local footerOwned: { Owned } = {}

	local function footer(trade: any?)
		for _, object in footerOwned do
			object:Destroy()
		end
		table.clear(footerOwned)
		if not trade then
			return
		end
		table.insert(footerOwned, Button.new({
			Text = T.Cancel,
			Variant = "ghost",
			Glyph = "close",
			Parent = panel.Footer,
			LayoutOrder = 1,
			Name = "Cancel",
			OnActivated = function()
				task.spawn(request, "TradeCancel")
			end,
		}))
		local empty = #(trade.Mine or {}) + #(trade.Theirs or {}) == 0
		table.insert(footerOwned, Button.new({
			Text = if trade.MineReady then T.Wait else T.Ready,
			Variant = if trade.MineReady then "ghost" else "cash",
			Glyph = if trade.MineReady then "hourglass" else "check",
			Disabled = empty and not trade.MineReady,
			Parent = panel.Footer,
			LayoutOrder = 2,
			Name = "Ready",
			OnActivated = function()
				task.spawn(request, "TradeReady", not trade.MineReady)
			end,
		}))
	end

	local function render()
		local scroll = body.CanvasPosition
		for _, object in owned do
			object:Destroy()
		end
		table.clear(owned)
		for _, child in body:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		firstFocus = nil
		local trade = StateController.get(TRADE_PATH)
		panel:setTitle(if trade then Copy.named(T.With, { name = trade.WithName }) else T.Title)
		if trade then
			tradeWindow(trade)
		else
			local order = asksSection(1)
			order = playersSection(order)
			pastSection(order)
		end
		footer(trade)
		body.CanvasPosition = scroll
	end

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

	render()
	for _, path in WATCHED do
		table.insert(unsubscribe, StateController.observe(path, later))
	end
	local publicChanged = StateController.PublicChanged:Connect(function(_key: string, parts: { string }?)
		if parts == nil or parts[1] == "Name" then
			later()
		end
	end)

	return {
		Panel = panel,
		FirstFocus = firstFocus,
		Destroy = function()
			running = false
			fitting:Disconnect()
			publicChanged:Disconnect()
			for _, release in unsubscribe do
				release()
			end
			for _, object in owned do
				object:Destroy()
			end
			for _, object in footerOwned do
				object:Destroy()
			end
		end,
	}
end

return {
	Name = "Trade",
	build = build,
}

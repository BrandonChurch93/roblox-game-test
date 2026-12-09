--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Net = require(Shared.Net)
local Text = require(Shared.Config.Text) :: any
local UI = script.Parent.Parent:WaitForChild("UI")
local Glyph = require(UI.Glyph)
local Make = require(UI.Make)
local Preview = require(UI.Preview)
local Theme = require(UI.Theme)
local Button = require(UI.Components.Button)
local Countdown = require(UI.Components.Countdown)
local ClientTestBus = require(script.Parent.ClientTestBus)
local NotificationController = require(script.Parent.NotificationController)
local StateController = require(script.Parent.StateController)
local UIController = require(script.Parent.UIController)

local TradeController = {}

local T = Text.TradeScreen
local COMPONENT = Theme.Component
local FILL = "Paper"
local BADGE = "Teal"
local SCREEN = "Trade"
local ASKS_PATH = { "Session", "TradeAsks" }
local TRADE_PATH = { "Session", "Trade" }

type Part = { Destroy: (any) -> () }

local card: Frame? = nil
local parts: { Part } = {}
local showing: number? = nil
local trading = false
local busy = false

local function clear()
	for _, part in parts do
		part:Destroy()
	end
	table.clear(parts)
	if card then
		card:Destroy()
		card = nil
	end
	showing = nil
end

local function answer(fromId: number, accept: boolean)
	if busy then
		return
	end
	busy = true
	local ok, reason = Net.request("TradeAnswer", fromId, accept)
	busy = false
	if not ok and reason ~= Net.Reason.NotAllowed then
		NotificationController.toast(Preview.reason(reason), "bad")
	end
end

-- The newest ask only: one card at a time, and the Trade screen lists every ask.
local function newest(): (number?, any)
	local bestId, best = nil, nil
	for key, entry in StateController.get(ASKS_PATH) or {} do
		if not best or entry.ExpiresAt > best.ExpiresAt then
			bestId, best = tonumber(key), entry
		end
	end
	return bestId, best
end

local function refresh()
	local fromId, ask = newest()
	if not fromId or UIController.current() == SCREEN then
		clear()
		return
	end
	if showing == fromId then
		return
	end
	clear()
	showing = fromId
	local wrapper = Make.frame({ Name = "TradeAsk", Size = UDim2.fromOffset(COMPONENT.TradeAskWidth, 0), AutomaticSize = Enum.AutomaticSize.Y })
	Make.padding(wrapper, 0, Theme.Space.S, 0, 0)
	local face = Make.fill(FILL, { Name = "Face", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y }, wrapper)
	Make.corner(face, "Large")
	Make.stroke(face, "Regular", "Ink")
	Make.shadow(face)
	Make.padding(face, Theme.Space.L, Theme.Space.M)
	Make.list(face, "H", Theme.Space.M, { VerticalAlignment = Enum.VerticalAlignment.Center })
	local size: number = COMPONENT.GlyphSize.Large
	local badge = Make.fill(BADGE, { Name = "Badge", Size = UDim2.fromOffset(size, size), LayoutOrder = 1 }, face)
	Make.corner(badge, "Full")
	local mark = Glyph.new("swap", COMPONENT.GlyphSize.Small, Theme.text("Ink", BADGE))
	mark.AnchorPoint = Vector2.new(0.5, 0.5)
	mark.Position = UDim2.fromScale(0.5, 0.5)
	mark.Parent = badge
	local words = Make.frame({ Name = "Words", Size = UDim2.fromScale(0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2 }, face)
	Make.flex(words)
	Make.list(words, "V", Theme.Space.XS)
	Make.label(Copy.named(T.AskLine, { name = ask.Name }), { Size = "Label", Font = "Heading", Text = "Ink", On = FILL }, {
		LayoutOrder = 1,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, words)
	local left = Make.label("", { Size = "Body", Font = "Numbers", Text = "TextMuted", On = FILL }, { LayoutOrder = 2 }, words)
	table.insert(parts, Countdown.new({
		Label = left,
		EndsAt = ask.ExpiresAt,
		Now = StateController.serverNow,
		Write = function(clock: string)
			return Copy.named(T.AskLeft, { time = clock })
		end,
	}) :: any)
	local id = fromId :: number
	table.insert(parts, Button.new({
		Text = T.Decline,
		Variant = "ghost",
		Size = "Small",
		Parent = face,
		LayoutOrder = 3,
		Name = "Decline",
		OnActivated = function()
			task.spawn(answer, id, false)
		end,
	}) :: any)
	table.insert(parts, Button.new({
		Text = T.Accept,
		Variant = "primary",
		Glyph = "swap",
		Size = "Small",
		Parent = face,
		LayoutOrder = 4,
		Name = "Accept",
		OnActivated = function()
			task.spawn(answer, id, true)
		end,
	}) :: any)
	card = wrapper
	NotificationController.attachTop(wrapper, 1)
end

local function onTrade()
	local now = StateController.get(TRADE_PATH) ~= nil
	-- Both sides land in the trade window the moment it opens, whatever screen they had open.
	if now and not trading and UIController.current() ~= SCREEN then
		UIController.open(SCREEN)
	end
	trading = now
end

function TradeController.init()
	ClientTestBus.register("tradeAskCard", function()
		return { Showing = showing, Visible = card ~= nil and card.Parent ~= nil }
	end)
end

function TradeController.start()
	trading = StateController.get(TRADE_PATH) ~= nil
	refresh()
	StateController.observe(ASKS_PATH, function()
		task.defer(refresh)
	end)
	StateController.observe(TRADE_PATH, function()
		task.defer(onTrade)
	end)
	UIController.Changed:Connect(function()
		task.defer(refresh)
	end)
	Net.listen("TradeDone", function(info: any)
		local line = NotificationController.text("Trade.Done", { name = info.With })
		if line then
			NotificationController.toast(line, "good", "swap")
		end
	end)
end

return TradeController

--!strict
-- The gift flow: a pass for another player in this server. Opened for one gift (pick the player) from a Shop card,
-- or for one player (pick the gift) from the Trade player list. The server says per player and gift what is possible.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Net = require(Shared.Net)
local ShopRules = require(Shared.ShopRules)
local Monetization = require(Shared.Config.Monetization) :: any
local Text = require(Shared.Config.Text) :: any
local UI = script.Parent
local Glyph = require(UI.Glyph)
local Layers = require(UI.Layers)
local Make = require(UI.Make)
local ShopView = require(UI.ShopView)
local Theme = require(UI.Theme)
local Components = UI.Components
local Button = require(Components.Button)
local Chip = require(Components.Chip)
local Panel = require(Components.Panel)
local Controllers = UI.Parent.Controllers

local GiftSheet = {}

export type Props = { GiftId: string?, UserId: number? }

local T = Text.ShopScreen
local COMPONENT = Theme.Component
local FILL = "Paper"
local ROW_FILL = "Sand"
local LINE = "Ink"
local SOFT = "InkSoft"
local GIFT_KIND = "gift_pass"

type Owned = { Destroy: (any) -> () }

local function gifts(): { string }
	local ids = {}
	for _, row in Monetization.Products do
		if row.Kind == GIFT_KIND and row.Giftable then
			table.insert(ids, row.Id)
		end
	end
	return ids
end

function GiftSheet.open(props: Props)
	local UIController = require(Controllers.UIController) :: any
	local StateController = require(Controllers.StateController) :: any
	local owned: { Owned } = {}
	local open = true
	local busy = false
	local passName = ""
	if props.GiftId then
		local item = ShopRules.item(props.GiftId)
		local pass = if item then ShopRules.item(item.Row.Payload) else nil
		passName = if pass then ShopView.name(pass) else ""
	end
	local panel = Panel.new({
		Title = if props.GiftId then Copy.named(T.GiftTitle, { pass = passName }) else T.Gift,
		Glyph = "gift",
		Name = "Gift",
		Back = true,
		Width = if Layers.isSheet() then COMPONENT.ShopPanelWidth else COMPONENT.GiftPanelWidth,
		Height = COMPONENT.GiftPanelHeight,
		OnClose = UIController.closeSheet,
	})
	local body = panel.Body
	Make.list(body, "V", Theme.Space.S)
	Make.label(if props.GiftId then T.GiftLine else T.GiftLinePass, { Size = "Body", Font = "Body", Text = SOFT, On = FILL }, {
		Name = "Line",
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		TextWrapped = true,
		LayoutOrder = 0,
	}, body)

	local function keep<X>(object: X): X
		table.insert(owned, object :: any)
		return object
	end

	local function send(giftId: string, userId: number)
		if busy then
			return
		end
		busy = true
		ShopView.step("tap", giftId)
		ShopView.buy(giftId, userId)
		busy = false
	end

	-- One row: who or what, then the gift's button, "Has it", or why not.
	local function row(order: number, title: string, glyph: string, giftId: string, userId: number, status: string)
		local face = Make.fill(ROW_FILL, { Name = `{giftId}_{userId}`, Size = UDim2.new(1, 0, 0, COMPONENT.GiftRowHeight), LayoutOrder = order }, body)
		Make.corner(face, "Medium")
		Make.padding(face, Theme.Space.M, 0)
		Make.list(face, "H", Theme.Space.M, { VerticalAlignment = Enum.VerticalAlignment.Center })
		local mark = Glyph.new(glyph, COMPONENT.GlyphSize.Medium, Theme.text(LINE, ROW_FILL))
		mark.LayoutOrder = 1
		mark.Parent = face
		local name = Make.label(title, { Size = "Label", Font = "Heading", Text = LINE, On = ROW_FILL }, {
			Name = "Name",
			TextTruncate = Enum.TextTruncate.AtEnd,
			LayoutOrder = 2,
		}, face)
		Make.flex(name)
		local item = ShopRules.item(giftId) :: ShopRules.Item
		if status == ShopRules.Reason.RecipientOwns then
			keep(Chip.new({ Text = T.GiftHas, Glyph = "check", Fill = "Mint", Size = "Small", Parent = face, LayoutOrder = 3, Name = "Has" }))
			return
		end
		local offer = ShopView.offer(item, ShopView.context(StateController))
		local ok = status == Net.Reason.Ok
		local label = if status == ShopRules.Reason.Off then T.ComingSoon elseif ok then offer.Label else ShopView.reasonText(status)
		keep(Button.new({
			Text = label,
			Glyph = if ok and offer.Label ~= T.View then "robux" else nil,
			Variant = "premium",
			Size = "Small",
			Disabled = not ok,
			Parent = face,
			LayoutOrder = 3,
			Name = "Send",
			OnActivated = function()
				task.spawn(send, giftId, userId)
			end,
		}))
	end

	local loading = Make.label("", { Size = "Label", Font = "Heading", Text = SOFT, On = FILL }, { Name = "Status", LayoutOrder = 1 }, body)
	task.spawn(function()
		local ok, list = Net.request("GiftTargets")
		if not open then
			return
		end
		loading.Text = ""
		local order = 1
		if ok and type(list) == "table" then
			for _, target in list do
				if props.UserId and target.UserId ~= props.UserId then
					continue
				end
				if props.GiftId then
					local status = target.Gifts[props.GiftId]
					if status then
						order += 1
						row(order, target.Name, "people", props.GiftId, target.UserId, status)
					end
				else
					for _, giftId in gifts() do
						local status = target.Gifts[giftId]
						local item = ShopRules.item(giftId)
						local pass = if item then ShopRules.item(item.Row.Payload) else nil
						if status and pass and not ShopRules.isHidden(item :: any, ShopView.context(StateController)) then
							order += 1
							row(order, ShopView.name(pass), ShopView.glyph(pass), giftId, target.UserId, status)
						end
					end
					panel:setTitle(Copy.named(T.GiftFor, { player = target.Name }))
				end
			end
		end
		if order == 1 then
			loading.Text = T.GiftNobody
		end
	end)

	UIController.openSheet(panel, function()
		open = false
		task.delay(Theme.Motion.Slow, function()
			for _, object in owned do
				object:Destroy()
			end
		end)
	end)
end

return GiftSheet

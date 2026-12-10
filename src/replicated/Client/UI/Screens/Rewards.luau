--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local DailyRules = require(Shared.DailyRules)
local Format = require(Shared.Format)
local Net = require(Shared.Net)
local RewardText = require(Shared.RewardText)
local Monetization = require(Shared.Config.Monetization) :: any
local Rewards = require(Shared.Config.Rewards) :: any
local Text = require(Shared.Config.Text) :: any
local UI = script.Parent.Parent
local CodeEntry = require(UI.CodeEntry)
local Glyph = require(UI.Glyph)
local Layers = require(UI.Layers)
local Make = require(UI.Make)
local Preview = require(UI.Preview)
local RewardView = require(UI.RewardView)
local ShopView = require(UI.ShopView)
local Theme = require(UI.Theme)
local Components = UI.Components
local Button = require(Components.Button)
local Chip = require(Components.Chip)
local Countdown = require(Components.Countdown)
local Panel = require(Components.Panel)
local PriceTag = require(Components.PriceTag)
local Controllers = UI.Parent.Controllers

local T = Text.RewardsScreen
local COMPONENT = Theme.Component
local FILL = "Paper"
local LINE = "Ink"
local SOFT = "InkSoft"
local MUTED = "TextMuted"
local SECONDS_PER_MINUTE = 60
local POTION_BOOST = "potion_luck"
local DAILY_PATH = { "Daily" }
local PLAY_PATH = { "Session", "PlaySeconds" }
local GIFTS_PATH = { "Session", "GiftsClaimed" }
local POTIONS_PATH = { "Potions", "luck" }
local BOOST_PATH = { "Boosts", POTION_BOOST }
local MEMBER_PATH = { "Session", "Member" }
local CHEST_PATH = { "MemberChestDayKey" }
local MEMBERSHIP = Monetization.Subscription.Id
-- The server's day key (`ClockService.dayKey`): the chest turns over at UTC midnight.
local DAY_KEY = "!%Y-%m-%d"
local SECONDS_PER_DAY = 86400

type Owned = { Destroy: (any) -> () }
type TileState = "done" | "ready" | "later"

local function playSeconds(StateController: any): number
	return StateController.get(PLAY_PATH) or 0
end

local function giftReady(StateController: any, index: number): boolean
	return StateController.get({ "Session", "GiftsClaimed", tostring(index) }) ~= true
		and playSeconds(StateController) >= Rewards.Playtime[index].Minutes * SECONDS_PER_MINUTE
end

local function build(context: { close: () -> (), args: any })
	local StateController = require(Controllers.StateController) :: any
	local NotificationController = require(Controllers.NotificationController) :: any

	local owned: { Owned } = {}
	local unsubscribe: { () -> () } = {}
	local running = true
	local busy = false
	local firstFocus: GuiObject? = nil
	local readySignature = ""
	local potionLeft: TextLabel? = nil
	local codeEntry: CodeEntry.CodeEntry? = nil
	local later: () -> ()

	local function keep<X>(object: X): X
		table.insert(owned, object :: any)
		return object
	end

	local panel = Panel.new({
		Title = T.Title,
		Glyph = "gift",
		Name = "Rewards",
		Width = COMPONENT.RewardsPanelWidth,
		Height = COMPONENT.RewardsPanelHeight,
		OnClose = context.close,
	})
	local body = panel.Body
	local layout = Make.list(body, "V", Theme.Space.L)
	-- Measured, not summed: the VIP row and the potion card come and go, and a fixed height left a band of empty panel.
	local fitting = layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		if not Layers.isSheet() and layout.AbsoluteContentSize.Y > 0 then
			panel:fit(math.ceil(layout.AbsoluteContentSize.Y / Layers.scale()))
		end
	end)

	local function request(name: string, ...: any)
		if busy then
			return
		end
		busy = true
		local ok, reason = Net.request(name, ...)
		busy = false
		if not ok and running and reason ~= Net.Reason.NotFound and reason ~= Net.Reason.NotReady and reason ~= Net.Reason.Empty and reason ~= Net.Reason.CannotAfford then
			NotificationController.toast(Preview.reason(reason), "bad")
		end
		return ok
	end

	local function section(order: number, title: string, glyphName: string, line: string?): Frame
		local block = Make.frame({ Name = title, Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order }, body)
		Make.list(block, "V", Theme.Space.S)
		local head = Make.frame({ Name = "Head", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1 }, block)
		Make.list(head, "H", Theme.Space.S, { VerticalAlignment = Enum.VerticalAlignment.Center })
		local mark = Glyph.new(glyphName, COMPONENT.GlyphSize.Medium, Theme.text(LINE, FILL))
		mark.LayoutOrder = 1
		mark.Parent = head
		Make.label(title, { Size = "Title", Font = "Display", Text = LINE, On = FILL }, { Name = "Title", LayoutOrder = 2 }, head)
		if line then
			Make.label(line, { Size = "Body", Font = "Body", Text = SOFT, On = FILL }, {
				Name = "Line",
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				TextWrapped = true,
				LayoutOrder = 2,
			}, block)
		end
		return block
	end

	local function tileRow(parent: Instance, order: number): Frame
		local row = Make.frame({ Name = "Tiles", Size = UDim2.new(1, 0, 0, COMPONENT.RewardTileHeight), LayoutOrder = order }, parent)
		Make.list(row, "H", Theme.Space.S, { VerticalAlignment = Enum.VerticalAlignment.Top })
		return row
	end

	local function tile(parent: Instance, order: number, top: string, reward: any, state: TileState, onClaim: (() -> ())?, below: string?, prize: boolean?): TextLabel?
		local fill = if state == "done" then COMPONENT.RewardDoneFill elseif state == "ready" then COMPONENT.RewardTodayFill else COMPONENT.RewardLaterFill
		local text = if state == "later" and prize ~= true then MUTED else LINE
		local face = Make.fill(fill, { Name = tostring(order), Size = UDim2.fromScale(0, 1), LayoutOrder = order }, parent)
		local flex = Make.flex(face)
		Make.corner(face, "Medium")
		-- The streak's last day is its payoff: wider, gold edged and a larger glyph, so the row leads somewhere (UI, loop pass 2).
		local final = prize == true and state ~= "done"
		local ready = state == "ready"
		if final or ready then
			flex.FlexMode = Enum.UIFlexMode.Custom
			flex.GrowRatio = COMPONENT.RewardPrizeGrow
			flex.ShrinkRatio = 1
		end
		Make.stroke(face, if state == "ready" or final then "Heavy" else "Regular", if state == "ready" then COMPONENT.RewardReadyStroke elseif final then COMPONENT.RewardPrizeStroke else LINE)
		Make.padding(face, Theme.Space.S, Theme.Space.M)
		Make.list(face, "V", Theme.Space.XS, { HorizontalAlignment = Enum.HorizontalAlignment.Center })
		Make.label(top, { Size = "Label", Font = "Display", Text = text, On = fill }, { Name = "Top", LayoutOrder = 1 }, face)
		-- Each kind of gift on its own colored well, as on the Bay Pass: twelve grey outline glyphs read as one (UI, loop pass 3).
		local glyphName = RewardText.glyph(reward)
		local wellFill: string = COMPONENT.PassGlyphWells[glyphName] or COMPONENT.PassGlyphWellDefault
		local wellSize: number = if final then COMPONENT.RewardPrizeWell else COMPONENT.RewardGlyphWell
		local mark = Make.fill(wellFill, { Name = "Well", Size = UDim2.fromOffset(wellSize, wellSize), LayoutOrder = 2 }, nil)
		Make.corner(mark, "Full")
		Make.stroke(mark, "Regular", LINE)
		local glyph = Glyph.new(glyphName, if final then COMPONENT.GlyphSize.Large else COMPONENT.GlyphSize.Medium, Theme.text(LINE, wellFill))
		glyph.AnchorPoint = Vector2.new(0.5, 0.5)
		glyph.Position = UDim2.fromScale(0.5, 0.5)
		glyph.Parent = mark
		if ready then
			-- Today's gift on one line, glyph beside value, so its Claim button has room under it (UI, loop pass 2).
			local line = Make.frame({ Name = "Line", AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = 2 }, face)
			Make.list(line, "H", Theme.Space.S, { VerticalAlignment = Enum.VerticalAlignment.Center })
			mark.LayoutOrder = 1
			mark.Parent = line
			Make.label(RewardText.label(reward), { Size = "Label", Font = "Heading", Text = text, On = fill }, { Name = "Reward", LayoutOrder = 2 }, line)
		else
			mark.Parent = face
			local words = Make.label(RewardText.label(reward), { Size = "Body", Font = "Heading", Text = text, On = fill }, {
				Name = "Reward",
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Center,
				LayoutOrder = 3,
			}, face)
			Make.flex(words)
		end
		if ready and onClaim then
			local button = keep(Button.new({ Text = T.Claim, Variant = "cash", Size = "Small", Parent = face, LayoutOrder = 4, Name = "Claim", OnActivated = onClaim }))
			if firstFocus == nil then
				firstFocus = button.Instance
			end
		elseif state == "done" then
			keep(Chip.new({ Text = T.Claimed, Glyph = "check", Fill = "Paper", Size = "Small", Parent = face, LayoutOrder = 4, Name = "Claimed" }))
		elseif below then
			return Make.label(below, { Size = "Body", Font = "Heading", Text = SOFT, On = fill }, { Name = "Below", LayoutOrder = 4 }, face)
		end
		return nil
	end

	local function daily(order: number)
		local look = RewardView.get(StateController)
		local vip = RewardView.isVip(StateController)
		local record = StateController.get(DAILY_PATH) or { Streak = 0, LastClaimAt = 0, VipLastClaimAt = 0 }
		local now = StateController.serverNow()
		local state = DailyRules.state(record, now, vip)
		local days = DailyRules.length()
		local line = if state.Restarts then T.Restarts else Copy.named(T.Streak, { day = Format.number(state.Day), days = Format.number(days) })
		local block = section(order, T.Daily, "calendar", line)
		local tiles = tileRow(block, 3)
		for day = 1, days do
			local tileState: TileState = if day < state.Day or (day == state.Day and state.ClaimedToday) then "done" elseif day == state.Day then "ready" else "later"
			tile(tiles, day, Copy.named(T.Day, { day = Format.number(day) }), RewardText.describe(DailyRules.reward(day), look), tileState, function()
				task.spawn(request, "ClaimDaily", false)
			end, nil, day == days)
		end
		local foot = Make.frame({ Name = "Foot", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 4 }, block)
		Make.list(foot, "H", Theme.Space.M, { VerticalAlignment = Enum.VerticalAlignment.Center })
		if state.ClaimedToday then
			local clock = Glyph.new("clock", COMPONENT.GlyphSize.Small, Theme.text(SOFT, FILL))
			clock.LayoutOrder = 1
			clock.Parent = foot
			local next = Make.label("", { Size = "Label", Font = "Heading", Text = LINE, On = FILL }, { Name = "Next", LayoutOrder = 2 }, foot)
			keep(Countdown.new({
				Label = next,
				EndsAt = state.NextAt,
				Now = StateController.serverNow,
				Write = function(time: string): string
					return Copy.named(T.Next, { time = time })
				end,
				OnDone = function()
					later()
				end,
			}))
		end
		if vip and state.ClaimedToday then
			local spacer = Make.frame({ Name = "Spacer", LayoutOrder = 3 }, foot)
			Make.flex(spacer)
			local gift = RewardText.describe(DailyRules.vipReward(state.Day), look)
			Make.label(Copy.named(T.Vip, { reward = RewardText.label(gift) }), { Size = "Label", Font = "Heading", Text = LINE, On = FILL }, { Name = "VipLine", LayoutOrder = 4 }, foot)
			if state.CanVip then
				local button = keep(Button.new({
					Text = T.Claim,
					Glyph = "crown",
					Variant = "premium",
					Size = "Small",
					Parent = foot,
					LayoutOrder = 5,
					Name = "Vip",
					OnActivated = function()
						task.spawn(request, "ClaimDaily", true)
					end,
				}))
				if firstFocus == nil then
					firstFocus = button.Instance
				end
			else
				keep(Chip.new({ Text = T.Claimed, Glyph = "check", Fill = "Sand", Size = "Small", Parent = foot, LayoutOrder = 5, Name = "VipClaimed" }))
			end
		end
	end

	local function playtime(order: number)
		local look = RewardView.get(StateController)
		local block = section(order, T.Playtime, "clock", T.PlaytimeLine)
		local tiles = tileRow(block, 3)
		local played = playSeconds(StateController)
		for index, row in Rewards.Playtime do
			local claimed = StateController.get({ "Session", "GiftsClaimed", tostring(index) }) == true
			local wait = row.Minutes * SECONDS_PER_MINUTE - played
			local tileState: TileState = if claimed then "done" elseif wait <= 0 then "ready" else "later"
			local below = tile(tiles, index, Copy.named(T.Minutes, { minutes = Format.number(row.Minutes) }), RewardText.describe(row.Reward, look), tileState, function()
				task.spawn(request, "ClaimPlaytime", index)
			end, "")
			if below and tileState == "later" then
				keep(Countdown.new({
					Label = below,
					EndsAt = StateController.serverNow() + wait,
					Now = StateController.serverNow,
					Write = function(time: string): string
						return Copy.named(T.In, { time = time })
					end,
				}))
			end
		end
	end

	local function potionCard(parent: Instance, order: number)
		local potion = Rewards.PotionLuck
		local count = StateController.get(POTIONS_PATH) or 0
		local face = Make.fill("Sand", { Name = "Potion", Size = UDim2.new(0, 0, 0, COMPONENT.RewardCardHeight), LayoutOrder = order }, parent)
		Make.flex(face)
		Make.corner(face, "Medium")
		Make.padding(face, Theme.Space.L, Theme.Space.M)
		Make.list(face, "V", Theme.Space.S)
		local top = Make.frame({ Name = "Top", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1 }, face)
		Make.list(top, "H", Theme.Space.M, { VerticalAlignment = Enum.VerticalAlignment.Center })
		-- Filled like the Key Chest's well: an outlined Paper disc beside a filled one read as two styles (UI, loop pass 3).
		local wellFill: string = COMPONENT.RewardPotionWell
		local well = Make.fill(wellFill, { Name = "Well", Size = UDim2.fromOffset(COMPONENT.QuestBadge, COMPONENT.QuestBadge), LayoutOrder = 1 }, top)
		Make.corner(well, "Full")
		Make.stroke(well, "Regular", LINE)
		local mark = Glyph.new("potion", COMPONENT.GlyphSize.Medium, Theme.text(LINE, wellFill))
		mark.AnchorPoint = Vector2.new(0.5, 0.5)
		mark.Position = UDim2.fromScale(0.5, 0.5)
		mark.Parent = well
		local words = Make.frame({ Name = "Words", Size = UDim2.fromScale(0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2 }, top)
		Make.flex(words)
		Make.list(words, "V", Theme.Space.XS)
		Make.label(T.Potion, { Size = "Title", Font = "Display", Text = LINE, On = "Sand" }, { LayoutOrder = 1 }, words)
		Make.label(Copy.named(T.PotionLine, { luck = Format.number(potion.LuckBonus * 100), minutes = Format.number(potion.Minutes) }), { Size = "Body", Font = "Body", Text = SOFT, On = "Sand" }, {
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			TextWrapped = true,
			LayoutOrder = 2,
		}, words)
		-- Under the description, on the text column: at the card's edge it sat under the well (UI, loop pass 3).
		local status = Make.frame({ Name = "Status", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 3 }, words)
		Make.list(status, "H", Theme.Space.M, { VerticalAlignment = Enum.VerticalAlignment.Center })
		Make.label(Copy.named(T.PotionCount, { count = Format.number(count) }), { Size = "Label", Font = "Heading", Text = LINE, On = "Sand" }, { Name = "Count", LayoutOrder = 1 }, status)
		local left = StateController.get(BOOST_PATH)
		potionLeft = Make.label(if left then Copy.named(T.PotionLeft, { time = Format.clock(left) }) else "", { Size = "Label", Font = "Heading", Text = "TextGood", On = "Sand" }, {
			Name = "Left",
			Visible = left ~= nil,
			LayoutOrder = 2,
		}, status)
		local actions = Make.frame({ Name = "Actions", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 3 }, face)
		Make.list(actions, "H", Theme.Space.S, { VerticalAlignment = Enum.VerticalAlignment.Center })
		keep(Button.new({
			Text = T.Use,
			Glyph = "sparkle",
			Variant = "primary",
			Size = "Small",
			Disabled = count <= 0,
			Parent = actions,
			LayoutOrder = 1,
			Name = "Use",
			OnActivated = function()
				task.spawn(request, "UsePotion")
			end,
		}))
		Make.flex(Make.frame({ Name = "Spacer", LayoutOrder = 2 }, actions))
		local tag = keep(PriceTag.new({ Currency = "Gems", Amount = potion.GemPrice, Balance = StateController.get("Gems") or 0, Parent = actions, LayoutOrder = 3 }))
		keep(Button.new({
			Text = T.Buy,
			Variant = "gems",
			Size = "Small",
			Parent = actions,
			LayoutOrder = 4,
			Name = "BuyPotion",
			OnActivated = function()
				if tag:isShort() then
					tag:refuse()
					return
				end
				task.spawn(request, "BuyPotion")
			end,
		}))
	end

	-- Members open it once a UTC day; anyone else sees what it holds and a way to the membership card.
	local function keyChest(order: number)
		local member = StateController.get(MEMBER_PATH) == true
		if not member and not ShopView.offered(StateController, MEMBERSHIP) then
			return
		end
		local chest = Monetization.Subscription.DailyChest
		local fill = "Sand"
		local wellFill = COMPONENT.KeyChestFill
		local face = Make.fill(fill, { Name = "KeyChest", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order }, body)
		Make.corner(face, "Medium")
		Make.padding(face, Theme.Space.L, Theme.Space.M)
		Make.list(face, "H", Theme.Space.M, { VerticalAlignment = Enum.VerticalAlignment.Center })
		local well = Make.fill(wellFill, { Name = "Well", Size = UDim2.fromOffset(COMPONENT.QuestBadge, COMPONENT.QuestBadge), LayoutOrder = 1 }, face)
		Make.corner(well, "Full")
		Make.stroke(well, "Regular", LINE)
		local mark = Glyph.new("key", COMPONENT.GlyphSize.Medium, Theme.text(LINE, wellFill))
		mark.AnchorPoint = Vector2.new(0.5, 0.5)
		mark.Position = UDim2.fromScale(0.5, 0.5)
		mark.Parent = well
		local words = Make.frame({ Name = "Words", Size = UDim2.fromScale(0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2 }, face)
		Make.flex(words)
		Make.list(words, "V", Theme.Space.XS)
		Make.label(T.KeyChest, { Size = "Title", Font = "Display", Text = LINE, On = fill }, { LayoutOrder = 1 }, words)
		local cash = ShopView.cashMinutes(StateController, chest.CashMinutes)
		Make.label(Copy.named(T.KeyChestLine, { cash = Format.cash(cash), gems = Format.number(chest.Gems) }), { Size = "Body", Font = "Body", Text = SOFT, On = fill }, {
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			TextWrapped = true,
			LayoutOrder = 2,
		}, words)
		if not member then
			keep(ShopView.contextButton(StateController, { Item = MEMBERSHIP, Text = T.KeyChestJoin, Glyph = "key", Parent = face, LayoutOrder = 3, Name = "Join" }))
			return
		end
		local now = StateController.serverNow()
		if StateController.get(CHEST_PATH) ~= os.date(DAY_KEY, math.floor(now)) then
			local button = keep(Button.new({
				Text = T.KeyChestOpen,
				Glyph = "key",
				Variant = "cash",
				Size = "Small",
				Parent = face,
				LayoutOrder = 3,
				Name = "Open",
				OnActivated = function()
					task.spawn(request, "ClaimKeyChest")
				end,
			}))
			firstFocus = firstFocus or button.Instance
			return
		end
		local next = Make.label("", { Size = "Label", Font = "Heading", Text = LINE, On = fill }, { Name = "Next", LayoutOrder = 3 }, face)
		keep(Countdown.new({
			Label = next,
			EndsAt = now + SECONDS_PER_DAY - now % SECONDS_PER_DAY,
			Now = StateController.serverNow,
			Write = function(time: string): string
				return Copy.named(T.KeyChestNext, { time = time })
			end,
			OnDone = function()
				later()
			end,
		}))
	end

	local function codesCard(parent: Instance, order: number, typed: string)
		local face = Make.fill("Sand", { Name = "Codes", Size = UDim2.new(0, 0, 0, COMPONENT.RewardCardHeight), LayoutOrder = order }, parent)
		Make.flex(face)
		Make.corner(face, "Medium")
		Make.padding(face, Theme.Space.L, Theme.Space.M)
		Make.list(face, "V", Theme.Space.S)
		local top = Make.frame({ Name = "Top", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1 }, face)
		Make.list(top, "H", Theme.Space.M, { VerticalAlignment = Enum.VerticalAlignment.Center })
		local wellFill: string = COMPONENT.RewardCodesWell
		local well = Make.fill(wellFill, { Name = "Well", Size = UDim2.fromOffset(COMPONENT.QuestBadge, COMPONENT.QuestBadge), LayoutOrder = 1 }, top)
		Make.corner(well, "Full")
		Make.stroke(well, "Regular", LINE)
		local mark = Glyph.new("gift", COMPONENT.GlyphSize.Medium, Theme.text(LINE, wellFill))
		mark.AnchorPoint = Vector2.new(0.5, 0.5)
		mark.Position = UDim2.fromScale(0.5, 0.5)
		mark.Parent = well
		local words = Make.frame({ Name = "Words", Size = UDim2.fromScale(0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2 }, top)
		Make.flex(words)
		Make.list(words, "V", Theme.Space.XS)
		Make.label(T.Codes, { Size = "Title", Font = "Display", Text = LINE, On = "Sand" }, { LayoutOrder = 1 }, words)
		Make.label(T.CodesLine, { Size = "Body", Font = "Body", Text = SOFT, On = "Sand" }, { LayoutOrder = 2 }, words)
		Make.flex(Make.frame({ Name = "Spacer", LayoutOrder = 3 }, face))
		codeEntry = keep(CodeEntry.new({ Parent = face, LayoutOrder = 4, Text = typed }))
	end

	local function render()
		local typed = if codeEntry then codeEntry:text() else ""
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
		potionLeft = nil
		daily(1)
		playtime(2)
		keyChest(3)
		local cards = Make.frame({ Name = "Cards", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 4 }, body)
		Make.list(cards, "H", Theme.Space.M, { VerticalAlignment = Enum.VerticalAlignment.Top })
		if StateController.get({ "Session", "Policy", "PaidRandomRestricted" }) ~= true then
			potionCard(cards, 1)
		end
		codesCard(cards, 2, typed)
	end

	local function signature(): string
		local parts = {}
		for index in Rewards.Playtime do
			table.insert(parts, if giftReady(StateController, index) then "1" else "0")
		end
		return table.concat(parts)
	end

	local pending = false
	later = function()
		if pending then
			return
		end
		pending = true
		task.defer(function()
			pending = false
			if running then
				readySignature = signature()
				render()
			end
		end)
	end

	readySignature = signature()
	render()
	for _, path in { DAILY_PATH, GIFTS_PATH, POTIONS_PATH, MEMBER_PATH, CHEST_PATH, { "Gems" }, { "Session", "Passes" }, { "Session", "Policy" } } do
		table.insert(unsubscribe, StateController.observe(path, later))
	end
	for _, path in RewardView.Paths do
		table.insert(unsubscribe, StateController.observe(path, later))
	end
	table.insert(unsubscribe, StateController.observe(PLAY_PATH, function()
		if signature() ~= readySignature then
			later()
		end
	end))
	table.insert(unsubscribe, StateController.observe(BOOST_PATH, function()
		local left = StateController.get(BOOST_PATH)
		if potionLeft then
			potionLeft.Visible = left ~= nil
			potionLeft.Text = if left then Copy.named(T.PotionLeft, { time = Format.clock(left) }) else ""
		end
	end))

	return {
		Panel = panel,
		FirstFocus = firstFocus,
		Destroy = function()
			running = false
			fitting:Disconnect()
			for _, release in unsubscribe do
				release()
			end
			for _, object in owned do
				object:Destroy()
			end
		end,
	}
end

return {
	Name = "Rewards",
	build = build,
}

--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Format = require(Shared.Format)
local Net = require(Shared.Net)
local RewardText = require(Shared.RewardText)
local SeasonRules = require(Shared.SeasonRules)
local ShopRules = require(Shared.ShopRules)
local Season = require(Shared.Config.Season) :: any
local Text = require(Shared.Config.Text) :: any
local UI = script.Parent.Parent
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
local ProgressBar = require(Components.ProgressBar)
local Controllers = UI.Parent.Controllers

local T = Text.PassScreen
local COMPONENT = Theme.Component
local FILL = "Paper"
local LINE = "Ink"
local SOFT = "InkSoft"
local MUTED = "TextMuted"
local ENTRY_PATH = { "Seasons", Season.Id }
local SKIP = "bay_pass_tiers"
local PREMIUM = "bay_pass"
local DAY_SECONDS = 86400
local HOUR_SECONDS = 3600
local TRACKS = { "Free", "Premium" }

type Owned = { Destroy: (any) -> () }

local EMPTY = { Xp = 0, BoughtTiers = 0, Premium = false, ClaimedFree = {}, ClaimedPremium = {} }

local function skipTiers(): number
	local Monetization = require(Shared.Config.Monetization) :: any
	for _, row in Monetization.Products do
		if row.Id == SKIP then
			return row.Payload
		end
	end
	return 0
end

local function build(context: { close: () -> (), args: any })
	local StateController = require(Controllers.StateController) :: any
	local NotificationController = require(Controllers.NotificationController) :: any

	local owned: { Owned } = {}
	local unsubscribe: { () -> () } = {}
	local running = true
	local busy = false
	local firstFocus: GuiObject? = nil
	local scrolled = false
	local ends: Countdown.Countdown? = nil
	local columnWidth: number = COMPONENT.PassColumnWidth
	local cardHeight: number = COMPONENT.PassCardHeight
	local disc: number = COMPONENT.PassDisc
	local gap: number = COMPONENT.PassTrackGap

	local function keep<X>(object: X): X
		table.insert(owned, object :: any)
		return object
	end

	local panel = Panel.new({
		Title = T.Title,
		Glyph = "flag",
		Name = "BayPass",
		Footer = true,
		Width = COMPONENT.PassPanelWidth,
		Height = COMPONENT.PassPanelHeight,
		OnClose = context.close,
	})
	local body = panel.Body
	Make.list(body, "V", Theme.Space.L)

	Make.flex(Make.label(Copy.named(T.Hint, { cap = Format.number(Season.PlaytimeXpDailyCap) }), { Size = "Body", Font = "Body", Text = SOFT, On = FILL }, {
		Name = "Hint",
		TextTruncate = Enum.TextTruncate.AtEnd,
		LayoutOrder = 1,
	}, panel.Footer))
	local reasons: { [string]: string? } = {}
	local function refuse(itemId: string)
		local reason = reasons[itemId]
		if reason == ShopRules.Reason.Off or reason == nil then
			NotificationController.toast(Text.Common.ComingSoon, "info")
		else
			NotificationController.toast(ShopView.reasonText(reason), "bad")
		end
	end
	local function buy(itemId: string)
		ShopView.step("tap", itemId)
		task.spawn(ShopView.buy, itemId)
	end
	local skipButton = Button.new({
		Text = Copy.named(T.Skip, { tiers = Format.number(skipTiers()) }),
		Glyph = "robux",
		Variant = "ghost",
		Size = "Small",
		Disabled = true,
		Parent = panel.Footer,
		LayoutOrder = 2,
		Name = "Skip",
		OnActivated = function()
			buy(SKIP)
		end,
		OnRefused = function()
			refuse(SKIP)
		end,
	})
	local premiumButton = Button.new({
		Text = T.Unlock,
		Glyph = "robux",
		Variant = "premium",
		Size = "Small",
		Disabled = true,
		Parent = panel.Footer,
		LayoutOrder = 3,
		Name = "Premium",
		OnActivated = function()
			buy(PREMIUM)
		end,
		OnRefused = function()
			refuse(PREMIUM)
		end,
	})
	-- The same answers the Shop's cards give: hidden goes away, a blocker or a missing id refuses with its reason.
	local function offerButton(button: Button.Button, itemId: string, shown: boolean)
		local item = ShopRules.item(itemId)
		local offer = if item then ShopView.offer(item, ShopView.context(StateController)) else nil
		reasons[itemId] = if offer then offer.Reason else nil
		button.Instance.Visible = shown and offer ~= nil and not offer.Hidden and not offer.Owned
		button:setDisabled(offer == nil or not offer.Enabled)
	end

	local function view(): RewardText.View
		return RewardView.get(StateController)
	end

	local function claim(tier: number, premium: boolean)
		if busy then
			return
		end
		busy = true
		local ok, reason = Net.request("ClaimSeason", tier, premium)
		busy = false
		if not ok and running then
			NotificationController.toast(Preview.reason(reason), "bad")
		end
	end

	local function header(entry: any, order: number)
		local earned, current = SeasonRules.position(entry)
		local strip = Make.fill("Sand", { Name = "Header", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order }, body)
		Make.corner(strip, "Medium")
		Make.padding(strip, Theme.Space.L, Theme.Space.M)
		Make.list(strip, "H", Theme.Space.L, { VerticalAlignment = Enum.VerticalAlignment.Center })
		local words = Make.frame({ Name = "Words", AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = 1 }, strip)
		Make.list(words, "V", Theme.Space.XS)
		Make.label(Season.Name, { Size = "Title", Font = "Display", Text = LINE, On = "Sand" }, { Name = "Season", LayoutOrder = 1 }, words)
		Make.label(Copy.named(T.Tier, { tier = Format.number(current), tiers = Format.number(Season.Tiers) }), { Size = "Label", Font = "Heading", Text = SOFT, On = "Sand" }, { Name = "Tier", LayoutOrder = 2 }, words)
		local done = earned >= Season.Tiers
		local into = entry.Xp - earned * Season.XpPerTier
		local barHolder = Make.frame({ Name = "Xp", Size = UDim2.fromOffset(COMPONENT.PassBarWidth, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2 }, strip)
		Make.flex(barHolder)
		Make.list(barHolder, "V", Theme.Space.XS)
		keep(ProgressBar.new({
			Value = if done then 1 else into / Season.XpPerTier,
			Color = "Teal",
			Parent = barHolder,
			LayoutOrder = 1,
		}))
		Make.label(if done then T.AllTiers else Copy.named(T.Xp, { have = Format.number(into), need = Format.number(Season.XpPerTier) }), { Size = "Body", Font = "Heading", Text = SOFT, On = "Sand" }, { Name = "XpLine", LayoutOrder = 2 }, barHolder)
		local right = Make.frame({ Name = "Right", AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = 3 }, strip)
		Make.list(right, "V", Theme.Space.XS, { HorizontalAlignment = Enum.HorizontalAlignment.Right })
		if entry.Premium then
			keep(Chip.new({ Text = T.PremiumOn, Glyph = "crown", Fill = COMPONENT.PassPremiumFill, Size = "Medium", Parent = right, LayoutOrder = 1, Name = "PremiumOn" }))
		end
		if ends then
			ends:Destroy()
			ends = nil
		end
		local endUtc = SeasonRules.endUtc()
		if endUtc ~= 0 then
			local line = Make.label("", { Size = "Body", Font = "Heading", Text = SOFT, On = "Sand" }, { Name = "Ends", LayoutOrder = 2 }, right)
			ends = Countdown.new({
				Label = line,
				EndsAt = endUtc,
				Now = StateController.serverNow,
				Write = function(time: string, seconds: number): string
					if seconds >= DAY_SECONDS then
						return Copy.named(T.EndsDays, {
							days = Copy.fillNumber(seconds // DAY_SECONDS),
							hours = Copy.fillNumber((seconds % DAY_SECONDS) // HOUR_SECONDS),
						})
					end
					return Copy.named(T.Ends, { time = time })
				end,
			})
		end
	end

	local function card(parent: Instance, order: number, entry: any, track: string, tier: number, look: RewardText.View, current: number)
		local state = SeasonRules.state(entry, track :: any, tier)
		local premium = track == "Premium"
		local reward = (SeasonRules.row(tier) :: any)[track]
		local shown = RewardText.describe(reward, look)
		-- A premium tier already reached shows as earned and waiting on the pass, not as one far ahead (UI, loop pass 2).
		local waitsOnPass = state == "locked" and premium and tier <= current
		local locked = state == "locked" and not waitsOnPass
		local fill = if state == "claimed" then COMPONENT.PassClaimedFill elseif locked then COMPONENT.PassLockedFill else FILL
		local face = Make.fill(fill, { Name = track, Size = UDim2.new(1, 0, 0, cardHeight), LayoutOrder = order }, parent)
		Make.corner(face, "Medium")
		if state == "claimable" then
			Make.stroke(face, "Heavy", COMPONENT.PassReadyStroke)
		elseif tier == current + 1 then
			-- The tier being earned, edged like its Teal disc, so "you are here" reads on the track itself (UI, loop pass 3).
			Make.stroke(face, "Heavy", COMPONENT.PassNextFill)
		else
			-- Violet edged even while locked: in Ink the premium row read as a copy of the free one (UI, loop pass 2).
			Make.stroke(face, "Regular", if premium then COMPONENT.PassPremiumFill else LINE)
		end
		Make.padding(face, Theme.Space.S, Theme.Space.M)
		Make.list(face, "V", Theme.Space.S, { HorizontalAlignment = Enum.HorizontalAlignment.Center })
		-- Each kind of reward on its own colored well, so the track reads at a glance instead of as twelve grey cards.
		local glyphName = RewardText.glyph(shown)
		local wellFill: string = COMPONENT.PassGlyphWells[glyphName] or COMPONENT.PassGlyphWellDefault
		local wellSize: number = COMPONENT.PassGlyphWell
		local well = Make.fill(wellFill, { Name = "Well", Size = UDim2.fromOffset(wellSize, wellSize), LayoutOrder = 1 }, face)
		Make.corner(well, "Full")
		Make.stroke(well, "Regular", LINE)
		local mark = Glyph.new(glyphName, COMPONENT.GlyphSize.Large, Theme.text(LINE, wellFill))
		mark.AnchorPoint = Vector2.new(0.5, 0.5)
		mark.Position = UDim2.fromScale(0.5, 0.5)
		mark.Parent = well
		-- A fixed two-line box, so one-line and two-line names leave glyph and lock on the same line across a row (UI, loop pass 3).
		local words = Make.label(RewardText.label(shown), { Size = "Body", Font = "Heading", Text = if locked then MUTED else LINE, On = fill }, {
			Name = "Reward",
			Size = UDim2.new(1, 0, 0, Theme.Size.Body * COMPONENT.PassNameLines + Theme.Space.XS),
			AutomaticSize = Enum.AutomaticSize.None,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Top,
			LayoutOrder = 2,
		}, face)
		Make.flex(words)
		if state == "claimable" then
			local button = keep(Button.new({
				Text = T.Claim,
				Variant = "cash",
				Size = "Small",
				Parent = face,
				LayoutOrder = 3,
				Name = "Claim",
				OnActivated = function()
					task.spawn(claim, tier, premium)
				end,
			}))
			if firstFocus == nil then
				firstFocus = button.Instance
			end
		elseif state == "claimed" then
			keep(Chip.new({ Text = T.Claimed, Glyph = "check", Fill = "Paper", Size = "Small", Parent = face, LayoutOrder = 3, Name = "Claimed" }))
		elseif state == "waiting" then
			Make.label(Copy.named(T.Waiting, { xp = Format.number(SeasonRules.xpToReach(entry, tier)) }), { Size = "Caption", Font = "Body", Text = SOFT, On = fill }, {
				Name = "Waiting",
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Center,
				LayoutOrder = 3,
			}, face)
		else
			local lock = Glyph.new("lock", COMPONENT.GlyphSize.Medium, if waitsOnPass then Theme.color(COMPONENT.PassPremiumFill) else Theme.text(MUTED, fill))
			lock.LayoutOrder = 3
			lock.Parent = face
		end
	end

	local function track(entry: any, order: number)
		local _, current = SeasonRules.position(entry)
		local look = view()
		local height = disc + 2 * cardHeight + 2 * gap
		local row = Make.frame({ Name = "Track", Size = UDim2.new(1, 0, 0, height + Theme.Space.M), LayoutOrder = order }, body)
		Make.list(row, "H", Theme.Space.M, { VerticalAlignment = Enum.VerticalAlignment.Top })
		local labels = Make.frame({ Name = "Labels", Size = UDim2.new(0, COMPONENT.PassRowLabelWidth, 0, height), LayoutOrder = 1 }, row)
		Make.list(labels, "V", gap, { HorizontalAlignment = Enum.HorizontalAlignment.Left })
		Make.frame({ Name = "Gap", Size = UDim2.fromOffset(0, disc), LayoutOrder = 0 }, labels)
		for index, name in TRACKS do
			local slot = Make.frame({ Name = name, Size = UDim2.new(1, 0, 0, cardHeight), LayoutOrder = index }, labels)
			Make.list(slot, "V", Theme.Space.S, { VerticalAlignment = Enum.VerticalAlignment.Center })
			local premium = name == "Premium"
			keep(Chip.new({
				Text = if premium then T.Premium else T.Free,
				Glyph = if premium then (if entry.Premium then "crown" else "lock") else "flag",
				Fill = if premium then COMPONENT.PassPremiumFill else COMPONENT.PassFreeFill,
				Size = "Medium",
				Parent = slot,
				LayoutOrder = 1,
				Name = "Chip",
			}))
		end
		local scroller = Make.new("ScrollingFrame", {
			Name = "Tiers",
			Size = UDim2.new(0, 0, 0, height + Theme.Space.M),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollingDirection = Enum.ScrollingDirection.X,
			AutomaticCanvasSize = Enum.AutomaticSize.X,
			CanvasSize = UDim2.fromOffset(0, 0),
			ScrollBarThickness = Theme.Space.XS,
			ScrollBarImageColor3 = Theme.color(SOFT),
			ElasticBehavior = Enum.ElasticBehavior.Never,
			LayoutOrder = 2,
		}, row)
		Make.flex(scroller)
		Make.list(scroller, "H", gap, { VerticalAlignment = Enum.VerticalAlignment.Top })
		for tier = 1, Season.Tiers do
			local column = Make.frame({ Name = tostring(tier), Size = UDim2.fromOffset(columnWidth, height), LayoutOrder = tier }, scroller)
			Make.list(column, "V", gap, { HorizontalAlignment = Enum.HorizontalAlignment.Center })
			local reached = tier <= current
			-- The tier being earned now is marked, so the eye knows where the player stands on a long track.
			local next = tier == current + 1
			local discFill = if reached then COMPONENT.PassReachedFill elseif next then COMPONENT.PassNextFill else "Sand"
			local badge = Make.fill(discFill, { Name = "Disc", Size = UDim2.fromOffset(disc, disc), LayoutOrder = 0 }, column)
			Make.corner(badge, "Full")
			Make.stroke(badge, if tier == current or next then "Heavy" else "Regular", LINE)
			Make.label(Format.number(tier), { Size = "Label", Font = "Display", Text = LINE, On = discFill }, {
				Size = UDim2.fromScale(1, 1),
				AutomaticSize = Enum.AutomaticSize.None,
				TextXAlignment = Enum.TextXAlignment.Center,
			}, badge)
			for index, name in TRACKS do
				card(column, index, entry, name, tier, look, current)
			end
		end
		if not scrolled then
			scrolled = true
			local focus = current
			for tier = 1, current do
				if SeasonRules.state(entry, "Free", tier) == "claimable" or SeasonRules.state(entry, "Premium", tier) == "claimable" then
					focus = tier
					break
				end
			end
			scroller.CanvasPosition = Vector2.new(math.max(0, focus - 1) * (columnWidth + gap), 0)
		end
		return scroller
	end

	local scroller: ScrollingFrame? = nil
	local function render()
		for _, object in owned do
			object:Destroy()
		end
		table.clear(owned)
		local keepX = if scroller then scroller.CanvasPosition.X else nil
		for _, child in body:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		firstFocus = nil
		local entry = StateController.get(ENTRY_PATH) or EMPTY
		offerButton(premiumButton, PREMIUM, not entry.Premium)
		offerButton(skipButton, SKIP, SeasonRules.canSkip(entry, skipTiers()))
		header(entry, 1)
		scroller = track(entry, 2)
		if keepX and scroller then
			scroller.CanvasPosition = Vector2.new(keepX, 0)
		end
		if not Layers.isSheet() then
			panel:fit(disc + 2 * cardHeight + 2 * gap + Theme.Space.M + Theme.Space.L + COMPONENT.PassHeaderHeight)
		end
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
	table.insert(unsubscribe, StateController.observe(ENTRY_PATH, later))
	for _, path in ShopView.Paths do
		table.insert(unsubscribe, StateController.observe(path, later))
	end
	for _, path in RewardView.Paths do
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
			for _, object in owned do
				object:Destroy()
			end
			if ends then
				ends:Destroy()
			end
			skipButton:Destroy()
			premiumButton:Destroy()
		end,
	}
end

return {
	Name = "BayPass",
	build = build,
}

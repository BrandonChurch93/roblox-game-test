--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Format = require(Shared.Format)
local Net = require(Shared.Net)
local Text = require(Shared.Config.Text) :: any
local UI = script.Parent.Parent
local Glyph = require(UI.Glyph)
local Layers = require(UI.Layers)
local Make = require(UI.Make)
local Motion = require(UI.Motion)
local Preview = require(UI.Preview)
local Theme = require(UI.Theme)
local Components = UI.Components
local Button = require(Components.Button)
local Panel = require(Components.Panel)
local Controllers = UI.Parent.Controllers

local T = Text.WelcomeScreen
local COMPONENT = Theme.Component
local FILL = "Paper"
local HERO = COMPONENT.WelcomeHeroFill
local COIN = COMPONENT.WelcomeCoinFill
local STAT = COMPONENT.WelcomeStatFill
local CAPPED = COMPONENT.WelcomeCappedFill
local SECONDS_PER_HOUR = 3600
local SECONDS_PER_MINUTE = 60

local function duration(seconds: number): string
	local hours = seconds // SECONDS_PER_HOUR
	local minutes = (seconds % SECONDS_PER_HOUR) // SECONDS_PER_MINUTE
	if hours > 0 and minutes > 0 then
		return Copy.named(T.HoursMinutes, { hours = Copy.fillNumber(hours), minutes = Copy.fillNumber(minutes) })
	elseif hours > 0 then
		return Copy.named(T.Hours, { hours = Copy.fillNumber(hours) })
	end
	return Copy.named(T.Minutes, { minutes = Copy.fillNumber(minutes) })
end

local function build(context: { close: () -> (), args: any })
	local StateController = require(Controllers.StateController) :: any
	local NotificationController = require(Controllers.NotificationController) :: any

	local offer: any = StateController.get({ "Session", "WelcomeBack" })
	local buttons: { Button.Button } = {}
	local connections: { RBXScriptConnection } = {}
	local busy = false
	local done = false

	local function claim()
		if busy or done then
			return
		end
		busy = true
		for _, button in buttons do
			button:setBusy(true)
		end
		local ok, reason = Net.request("ClaimWelcome")
		busy = false
		for _, button in buttons do
			button:setBusy(false)
		end
		-- Empty means it was already paid: closing is still right.
		if ok or reason == Net.Reason.Empty then
			done = true
			context.close()
			return
		end
		NotificationController.toast(Preview.reason(reason), "bad")
	end

	local panel = Panel.new({
		Title = T.Title,
		Glyph = "sun",
		Name = "WelcomeBack",
		Width = COMPONENT.WelcomePanelWidth,
		Height = COMPONENT.WelcomePanelHeight,
		-- Closing claims too, so the cash is never one tap away from being missed.
		OnClose = claim,
	})
	-- The card takes its content's height; a phone sheet keeps the screen's height and a spacer centers the content.
	local spacer = Make.frame({ Name = "Spacer", Size = UDim2.fromScale(1, 0), LayoutOrder = 0 }, panel.Body)
	local body = Make.frame({ Name = "Stack", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1 }, panel.Body)
	Make.list(panel.Body, "V", 0)
	Make.list(body, "V", Theme.Space.L)
	local function center()
		local scale = Layers.scale()
		local content = body.AbsoluteSize.Y / scale
		panel:fit(content)
		local padding = panel.Body:FindFirstChildOfClass("UIPadding")
		local inset = if padding then padding.PaddingTop.Offset + padding.PaddingBottom.Offset else 0
		local window = panel.Body.AbsoluteWindowSize.Y / scale - inset
		spacer.Size = UDim2.new(1, 0, 0, math.max(0, math.floor((window - content) / 2)))
	end
	table.insert(connections, panel.Body:GetPropertyChangedSignal("AbsoluteWindowSize"):Connect(center))
	table.insert(connections, body:GetPropertyChangedSignal("AbsoluteSize"):Connect(center))
	task.defer(center)

	local cash: number = if offer then offer.Cash else 0
	local sheet = Layers.isSheet()
	local heroHeight: number = if sheet then COMPONENT.WelcomeHeroHeightSheet else COMPONENT.WelcomeHeroHeight
	local statHeight: number = if sheet then COMPONENT.WelcomeStatHeightSheet else COMPONENT.WelcomeStatHeight
	local hero = Make.fill(HERO, { Name = "Hero", Size = UDim2.new(1, 0, 0, heroHeight), LayoutOrder = 1 }, body)
	Make.gradient(hero, HERO, COMPONENT.WelcomeHeroFillLow)
	Make.corner(hero, "Large")
	Make.stroke(hero, "Regular", "Ink")
	Make.shadow(hero)
	Make.padding(hero, Theme.Space.XL, Theme.Space.L)
	Make.list(hero, "H", Theme.Space.L, {
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
	})
	local wellSize: number = if sheet then COMPONENT.WelcomeCoinWellSheet else COMPONENT.WelcomeCoinWell
	local well = Make.fill(COIN, { Name = "Coin", Size = UDim2.fromOffset(wellSize, wellSize), LayoutOrder = 1 }, hero)
	Make.corner(well, "Pill")
	Make.stroke(well, "Regular", "Ink")
	local coin = Glyph.new("coin", COMPONENT.GlyphSize.Huge, Theme.text("Ink", COIN))
	coin.AnchorPoint = Vector2.new(0.5, 0.5)
	coin.Position = UDim2.fromScale(0.5, 0.5)
	coin.Parent = well
	local column = Make.frame({ Size = UDim2.fromScale(0, 0), AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = 2 }, hero)
	Make.list(column, "V", Theme.Space.XS)
	local total = Make.label(Format.cash(cash), { Size = "Mega", Font = "Numbers", Text = "Ink", On = HERO }, {
		Name = "Total",
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = 1,
	}, column)
	Make.label(T.Earned, { Size = "Label", Font = "Heading", Text = "Ink", On = HERO }, {
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = 2,
	}, column)

	local stats = Make.frame({ Name = "Stats", Size = UDim2.new(1, 0, 0, statHeight), LayoutOrder = 2 }, body)
	Make.list(stats, "H", Theme.Space.M)
	local rows = {
		{ Id = "Away", Label = T.Away, Value = duration(if offer then offer.Seconds else 0) },
		{ Id = "Rate", Label = T.Rate, Value = Copy.named(T.RateValue, { rate = Copy.fillNumber((if offer then offer.Rate else 0) * 100) }) },
		{ Id = "Limit", Label = T.Limit, Value = duration(if offer then offer.CapSeconds else 0) },
	}
	for order, row in rows do
		local capped = row.Id == "Limit" and offer ~= nil and offer.Capped
		local fill = STAT
		local soft = "InkSoft"
		local tile = Make.fill(fill, { Name = row.Id, Size = UDim2.fromScale(0, 1), LayoutOrder = order }, stats)
		Make.flex(tile)
		Make.corner(tile, "Medium")
		Make.stroke(tile, if capped then "Heavy" else "Thin", if capped then CAPPED else "TextMuted")
		Make.padding(tile, Theme.Space.M, Theme.Space.S)
		Make.list(tile, "V", Theme.Space.XS, { VerticalAlignment = Enum.VerticalAlignment.Center })
		local top = Make.frame({ Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1 }, tile)
		Make.list(top, "H", Theme.Space.S, { VerticalAlignment = Enum.VerticalAlignment.Center })
		local glyph = Glyph.new(COMPONENT.WelcomeStatGlyphs[row.Id], COMPONENT.GlyphSize.Small, Theme.text(soft, fill))
		glyph.LayoutOrder = 1
		glyph.Parent = top
		Make.label(row.Label, { Size = "Body", Font = "Body", Text = soft, On = fill }, { LayoutOrder = 2 }, top)
		Make.label(row.Value, { Size = "Title", Font = "Numbers", Text = "Ink", On = fill }, {
			AutomaticSize = Enum.AutomaticSize.None,
			Size = UDim2.new(1, 0, 0, Theme.Size.Title + Theme.Space.XS),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			LayoutOrder = 2,
		}, tile)
	end

	if offer and offer.Capped then
		local note = Make.frame({ Name = "Capped", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 3 }, body)
		Make.list(note, "H", Theme.Space.M, { VerticalAlignment = Enum.VerticalAlignment.Center })
		local badgeSize: number = COMPONENT.WelcomeNoteBadge
		local badge = Make.fill(CAPPED, { Size = UDim2.fromOffset(badgeSize, badgeSize), LayoutOrder = 1 }, note)
		Make.corner(badge, "Pill")
		Make.stroke(badge, "Thin", "Ink")
		local info = Glyph.new("clock", COMPONENT.GlyphSize.Small, Theme.text("Ink", CAPPED))
		info.AnchorPoint = Vector2.new(0.5, 0.5)
		info.Position = UDim2.fromScale(0.5, 0.5)
		info.Parent = badge
		local copy = Copy.named(T.Capped, { over = duration(math.max(0, offer.Seconds - offer.CapSeconds)) })
		local line = Make.label(copy, { Size = "Label", Font = "Heading", Text = "Ink", On = FILL }, {
			AutomaticSize = Enum.AutomaticSize.Y,
			Size = UDim2.fromScale(0, 0),
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			LayoutOrder = 2,
		}, note)
		Make.flex(line)
	end

	local claimButton = Button.new({
		Text = if cash > 0 then Copy.named(T.ClaimAmount, { cash = Format.cash(cash) }) else T.Claim,
		Variant = "primary",
		Size = "Large",
		Glyph = "coin",
		Width = panel:contentWidth(),
		Parent = body,
		LayoutOrder = 4,
		Name = "Claim",
		OnActivated = claim,
	})
	table.insert(buttons, claimButton)

	local doubleButton: Button.Button? = nil
	local function watch()
		if busy or done then
			return
		end
		busy = true
		for _, button in buttons do
			button:setBusy(true)
		end
		local ok, reason = Net.request("WatchAd")
		busy = false
		for _, button in buttons do
			button:setBusy(false)
		end
		if not ok then
			NotificationController.toast(Preview.reason(reason), "bad")
		end
	end
	if offer and offer.CanDouble then
		doubleButton = Button.new({
			Text = T.Double,
			Variant = "ghost",
			Size = "Large",
			Glyph = "play",
			Width = panel:contentWidth(),
			Parent = body,
			LayoutOrder = 5,
			Name = "Double",
			OnActivated = watch,
		})
		table.insert(buttons, doubleButton :: Button.Button)
	end

	-- The ad's grant lands as a new offer with twice the cash: the total and the claim follow it.
	local stopObserving = StateController.observe({ "Session", "WelcomeBack" }, function(next: any)
		if not next or done then
			return
		end
		cash = next.Cash
		total.Text = Format.cash(cash)
		claimButton:setText(if cash > 0 then Copy.named(T.ClaimAmount, { cash = Format.cash(cash) }) else T.Claim)
		if doubleButton and not next.CanDouble then
			doubleButton.Instance.Visible = false
		end
	end)

	if cash > 0 and not Motion.isReduced() then
		local started = os.clock()
		local seconds: number = COMPONENT.WelcomeCountSeconds
		total.Text = Format.cash(0)
		local connection: RBXScriptConnection
		connection = RunService.RenderStepped:Connect(function()
			local share = math.clamp((os.clock() - started) / seconds, 0, 1)
			local eased = 1 - (1 - share) ^ 3
			total.Text = Format.cash(math.floor(cash * eased))
			if share >= 1 then
				connection:Disconnect()
			end
		end)
		table.insert(connections, connection)
	end

	return {
		Panel = panel,
		FirstFocus = claimButton.Instance,
		Destroy = function()
			stopObserving()
			for _, connection in connections do
				connection:Disconnect()
			end
			for _, button in buttons do
				button:Destroy()
			end
		end,
	}
end

return {
	Name = "WelcomeBack",
	build = build,
}

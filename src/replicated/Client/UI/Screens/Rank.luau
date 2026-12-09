--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Format = require(Shared.Format)
local Net = require(Shared.Net)
local RankRules = require(Shared.RankRules)
local Balance = require(Shared.Config.Balance) :: any
local Rank = require(Shared.Config.Rank) :: any
local Text = require(Shared.Config.Text) :: any
local Titles = require(Shared.Config.Titles) :: any
local UI = script.Parent.Parent
local Glyph = require(UI.Glyph)
local Layers = require(UI.Layers)
local Make = require(UI.Make)
local Preview = require(UI.Preview)
local Theme = require(UI.Theme)
local Components = UI.Components
local Button = require(Components.Button)
local Panel = require(Components.Panel)
local PriceTag = require(Components.PriceTag)
local Controllers = UI.Parent.Controllers

local T = Text.RankScreen
local COMPONENT = Theme.Component
local FILL = "Paper"
local WELL = "Sand"
local LINE = "Ink"
local SOFT = "InkSoft"
local RESTRICTED_PATH = { "Session", "Policy", "PaidRandomRestricted" }
local WATCHED = { { "Rank" }, { "Cash" }, { "Pets" }, { "Eggs" }, { "Incubators" }, { "Trunk" }, { "Cosmetics", "ActiveTitle" }, RESTRICTED_PATH }

type Owned = { Destroy: (any) -> () }

local function titleName(id: string?): string
	for _, row in Titles.List do
		if row.Id == id then
			return row.Name
		end
	end
	return ""
end

local function rankTitle(rank: number): string?
	for _, row in Titles.List do
		if row.Unlock.Kind == "rank" and row.Unlock.Value == rank then
			return row.Name
		end
	end
	return nil
end

local function count(n: number): string
	return Copy.fillNumber(n)
end

local function build(context: { close: () -> (), args: any })
	local StateController = require(Controllers.StateController) :: any
	local NotificationController = require(Controllers.NotificationController) :: any
	local UIController = require(Controllers.UIController) :: any

	local owned: { Owned } = {}
	local unsubscribe: { () -> () } = {}
	local running = true
	local busy = false
	local firstFocus: GuiObject? = nil

	local function keep<X>(object: X): X
		table.insert(owned, object :: any)
		return object
	end

	local panel = Panel.new({
		Title = T.Title,
		Glyph = "crown",
		Name = "Rank",
		Footer = true,
		Width = COMPONENT.RankPanelWidth,
		Height = COMPONENT.RankPanelHeight,
		OnClose = context.close,
	})
	local body = panel.Body
	Make.list(body, "V", Theme.Space.M)
	local hint = Make.label(T.Hint, { Size = "Body", Font = "Body", Text = SOFT, On = FILL }, {
		Name = "Hint",
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		LayoutOrder = 1,
	}, panel.Footer)
	Make.flex(hint)
	local shopButton = Button.new({
		Text = Text.CityHallScreen.Title,
		Glyph = "token",
		Variant = "ghost",
		Size = "Small",
		Parent = panel.Footer,
		LayoutOrder = 2,
		Name = "TokenEggs",
		OnActivated = function()
			UIController.open("CityHall")
		end,
	})

	local function data(): any
		return {
			Rank = StateController.get("Rank") or 0,
			Cash = StateController.get("Cash") or 0,
			Pets = StateController.get("Pets") or {},
			Eggs = StateController.get("Eggs") or {},
			Incubators = StateController.get("Incubators") or {},
			Trunk = StateController.get("Trunk") or {},
		}
	end

	local function rankUp()
		if busy then
			return
		end
		busy = true
		local ok, reason = Net.request("RankUp")
		busy = false
		if not ok and running then
			NotificationController.toast(if reason == Net.Reason.Busy then T.Busy else Preview.reason(reason), "bad")
		end
	end

	local function line(parent: Instance, order: number, glyphName: string, glyphRole: string, words: string, on: string, textRole: string?)
		local row = Make.frame({ Name = "Line" .. order, Size = UDim2.new(1, 0, 0, COMPONENT.RankLineHeight), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order }, parent)
		Make.list(row, "H", Theme.Space.S, { VerticalAlignment = Enum.VerticalAlignment.Center })
		local mark = Glyph.new(glyphName, COMPONENT.GlyphSize.Small, Theme.color(glyphRole))
		mark.LayoutOrder = 1
		mark.Parent = row
		local label = Make.label(words, { Size = "Body", Font = "Body", Text = textRole or LINE, On = on }, {
			Size = UDim2.fromScale(0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			TextWrapped = true,
			LayoutOrder = 2,
		}, row)
		Make.flex(label)
	end

	local function card(parent: Instance, order: number, fill: string, title: string, glyphName: string, badgeFill: string): Frame
		local face = Make.fill(fill, { Name = title, Size = UDim2.fromScale(0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order }, parent)
		Make.corner(face, "Medium")
		Make.stroke(face, "Regular", LINE)
		Make.padding(face, Theme.Space.L, Theme.Space.M)
		Make.list(face, "V", Theme.Space.XS)
		local head = Make.frame({ Name = "Head", AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = 0 }, face)
		Make.list(head, "H", Theme.Space.S, { VerticalAlignment = Enum.VerticalAlignment.Center })
		local size: number = COMPONENT.GlyphSize.Large
		local badge = Make.fill(badgeFill, { Name = "Badge", Size = UDim2.fromOffset(size, size), LayoutOrder = 1 }, head)
		Make.corner(badge, "Full")
		Make.stroke(badge, "Thin", LINE)
		local mark = Glyph.new(glyphName, COMPONENT.GlyphSize.Small, Theme.text(LINE, badgeFill))
		mark.AnchorPoint = Vector2.new(0.5, 0.5)
		mark.Position = UDim2.fromScale(0.5, 0.5)
		mark.Parent = badge
		Make.label(title, { Size = "Title", Font = "Heading", Text = LINE, On = fill }, { LayoutOrder = 2 }, head)
		return face
	end

	local function render()
		for _, object in owned do
			object:Destroy()
		end
		table.clear(owned)
		for _, child in body:GetChildren() do
			if not child:IsA("UIListLayout") then
				child:Destroy()
			end
		end
		firstFocus = nil
		local plan = RankRules.plan(data())
		local restricted = StateController.get(RESTRICTED_PATH) == true

		local head = Make.frame({ Name = "Head", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1 }, body)
		Make.list(head, "H", Theme.Space.L, { VerticalAlignment = Enum.VerticalAlignment.Center })
		local size: number = COMPONENT.RankLineHeight * 2
		local crest = Make.fill("Sun", { Name = "Crest", Size = UDim2.fromOffset(size, size), LayoutOrder = 1 }, head)
		Make.corner(crest, "Full")
		Make.stroke(crest, "Regular", LINE)
		local crown = Glyph.new("crown", COMPONENT.GlyphSize.Large, Theme.text(LINE, "Sun"))
		crown.AnchorPoint = Vector2.new(0.5, 0.5)
		crown.Position = UDim2.fromScale(0.5, 0.5)
		crown.Parent = crest
		local who = Make.frame({ Name = "Who", Size = UDim2.fromScale(0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2 }, head)
		Make.list(who, "V", Theme.Space.XS)
		Make.flex(who)
		Make.label(Copy.named(T.Current, { rank = count(plan.Rank) }), { Size = "Headline", Font = "Display", Text = LINE, On = FILL }, { LayoutOrder = 1 }, who)
		Make.label(Copy.named(T.YourTitle, { title = titleName(StateController.get({ "Cosmetics", "ActiveTitle" })) }), { Size = "Body", Font = "Body", Text = SOFT, On = FILL }, { LayoutOrder = 2 }, who)

		if not plan.Next or not plan.Cost then
			local top = card(body, 2, WELL, T.Top, "star", "Sun")
			top.Size = UDim2.fromScale(1, 0)
			line(top, 1, "check", "MintDeep", T.TopLine, WELL, SOFT)
			hint.Text = ""
			return
		end
		hint.Text = T.Hint

		local price = Make.frame({ Name = "Price", AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = 3 }, head)
		Make.list(price, "V", Theme.Space.XS, { HorizontalAlignment = Enum.HorizontalAlignment.Right })
		Make.label(T.Cost, { Size = "Caption", Font = "Body", Text = SOFT, On = FILL }, { LayoutOrder = 1 }, price)
		local tag = keep(PriceTag.new({ Currency = "Cash", Amount = plan.Cost, Balance = plan.Cash, Parent = price, LayoutOrder = 2 }))

		local gains = card(body, 2, WELL, Copy.named(T.Gains, { rank = count(plan.Next) }), "arrow_up", "Teal")
		gains.Size = UDim2.fromScale(1, 0)
		local glyphs = COMPONENT.RankGainGlyphs
		local order = 1
		line(gains, order, glyphs.Cash, "SunDeep", Copy.named(T.Gain.Cash, { value = Copy.fillNumber(1 + Balance.RankCashBonusPerRank * plan.Next) }), WELL)
		if not (restricted and Rank.LuckIsPaidRandomModifier) then
			order += 1
			line(gains, order, glyphs.Luck, "VioletDeep", Copy.named(T.Gain.Luck, { value = Copy.fillNumber(Copy.convert(Balance.RankLuckBonusPerRank * plan.Next, "percent")) }), WELL)
		end
		order += 1
		line(gains, order, glyphs.Favorites, "CoralDeep", Copy.named(T.Gain.Favorites, { count = count(RankRules.favoriteSlots(plan.Next)) }), WELL)
		local title = rankTitle(plan.Next)
		if title then
			order += 1
			line(gains, order, glyphs.Title, "SunDeep", Copy.named(T.Gain.Title, { title = title }), WELL)
		end

		local columns = Make.frame({ Name = "Columns", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 3 }, body)
		local stacked = Layers.isSheet()
		Make.list(columns, if stacked then "V" else "H", COMPONENT.RankColumnGap, { VerticalAlignment = Enum.VerticalAlignment.Top, ItemLineAlignment = Enum.ItemLineAlignment.Stretch })
		local keepCard = card(columns, 1, FILL, T.Keep, "check", COMPONENT.RankKeepFill)
		local releaseCard = card(columns, 2, FILL, T.Release, "arrow_right", COMPONENT.RankReleaseFill)
		for _, column in { keepCard, releaseCard } do
			if stacked then
				column.Size = UDim2.fromScale(1, 0)
			else
				Make.flex(column)
			end
		end
		line(keepCard, 1, "paw", "MintDeep", Copy.named(T.KeepPets, { count = count(#plan.Keep) }), FILL)
		local eggsKept = plan.PaidEggCount
		local keptOrder = 2
		if eggsKept > 0 then
			line(keepCard, keptOrder, "egg", "MintDeep", Copy.named(T.KeepPaidEggs, { count = count(eggsKept) }), FILL)
			keptOrder += 1
		end
		if plan.KeptIncubators > 0 then
			line(keepCard, keptOrder, "hourglass", "MintDeep", Copy.named(T.KeepIncubators, { count = count(plan.KeptIncubators) }), FILL)
			keptOrder += 1
		end
		line(keepCard, keptOrder, "home", "MintDeep", T.KeepRest, FILL, SOFT)

		line(releaseCard, 1, "coin", "SunDeep", Copy.named(T.ReleaseCash, { price = Format.cash(plan.Cash) }), FILL)
		local releaseOrder = 2
		local function released(n: number, glyphName: string, text: string)
			if n > 0 then
				line(releaseCard, releaseOrder, glyphName, "CoralDeep", Copy.named(text, { count = count(n) }), FILL)
				releaseOrder += 1
			end
		end
		released(#plan.Release, "paw", T.ReleasePets)
		released(plan.FreeEggCount, "egg", T.ReleaseEggs)
		released(#plan.Incubators, "hourglass", T.ReleaseIncubators)
		released(plan.TrunkCount, "trunk", T.ReleaseTrunk)
		if releaseOrder == 2 then
			line(releaseCard, releaseOrder, "check", "MintDeep", T.ReleaseNone, FILL, SOFT)
			releaseOrder += 1
		end
		if plan.Gems > 0 then
			line(releaseCard, releaseOrder, "gem", "VioletDeep", Copy.named(T.Gems, { gems = Format.number(plan.Gems) }), FILL, "TextGood")
		end

		local action = Make.frame({ Name = "Action", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 4 }, body)
		Make.list(action, "H", Theme.Space.M, { HorizontalAlignment = Enum.HorizontalAlignment.Center })
		local button = keep(Button.new({
			Text = T.Hold,
			Glyph = "crown",
			Variant = "premium",
			Size = "Large",
			HoldSeconds = COMPONENT.HoldSeconds,
			Disabled = tag:isShort(),
			Parent = action,
			LayoutOrder = 1,
			Name = "RankUp",
			OnActivated = function()
				task.spawn(rankUp)
			end,
			OnRefused = function()
				tag:refuse()
			end,
		}))
		firstFocus = button.Instance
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
	for _, path in WATCHED do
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
			shopButton:Destroy()
		end,
	}
end

return {
	Name = "Rank",
	build = build,
}

--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Format = require(Shared.Format)
local Net = require(Shared.Net)
local QuestRules = require(Shared.QuestRules)
local Text = require(Shared.Config.Text) :: any
local QuestConfig = require(Shared.Config.Quests) :: any
local UI = script.Parent.Parent
local Glyph = require(UI.Glyph)
local Layers = require(UI.Layers)
local Make = require(UI.Make)
local Preview = require(UI.Preview)
local Theme = require(UI.Theme)
local Components = UI.Components
local Button = require(Components.Button)
local Chip = require(Components.Chip)
local Countdown = require(Components.Countdown)
local Panel = require(Components.Panel)
local ProgressBar = require(Components.ProgressBar)
local Controllers = UI.Parent.Controllers

local T = Text.QuestsScreen
local COMPONENT = Theme.Component
local FILL = "Paper"
local LINE = "Ink"
local SOFT = "InkSoft"
local QUESTS_PATH = { "Quests" }
local DAY_SECONDS = 86400
local HOUR_SECONDS = 3600

type Owned = { Destroy: (any) -> () }

local function build(context: { close: () -> (), args: any })
	local StateController = require(Controllers.StateController) :: any
	local NotificationController = require(Controllers.NotificationController) :: any

	local owned: { Owned } = {}
	local unsubscribe: { () -> () } = {}
	local running = true
	local busy = false
	local tab: string = if context.args and context.args.Tab == "Weekly" then "Weekly" else "Daily"
	local firstFocus: GuiObject? = nil
	local timer: Countdown.Countdown? = nil

	local function keep<X>(object: X): X
		table.insert(owned, object :: any)
		return object
	end

	local render: () -> ()

	local panel
	panel = Panel.new({
		Title = T.Title,
		Glyph = "scroll",
		Name = "Quests",
		Footer = true,
		Width = COMPONENT.QuestsPanelWidth,
		Height = COMPONENT.QuestsPanelHeight,
		Tabs = { { Id = "Daily", Text = T.Daily }, { Id = "Weekly", Text = T.Weekly } },
		SelectedTab = tab,
		OnTab = function(id: string)
			tab = id
			render()
			panel.Body.CanvasPosition = Vector2.zero
		end,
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
	local clock = Glyph.new("clock", COMPONENT.GlyphSize.Small, Theme.text(SOFT, FILL))
	clock.LayoutOrder = 2
	clock.Parent = panel.Footer
	local resetLine = Make.label("", { Size = "Label", Font = "Heading", Text = LINE, On = FILL }, { Name = "Reset", LayoutOrder = 3 }, panel.Footer)

	local function claim(kind: string, index: number)
		if busy then
			return
		end
		busy = true
		local ok, reason = Net.request("ClaimQuest", kind, index)
		busy = false
		if not ok and running then
			NotificationController.toast(Preview.reason(reason), "bad")
		end
	end

	local function row(kind: string, index: number, entry: any, count: number, lead: boolean)
		local quest = QuestRules.row(kind :: any, entry.Id)
		if not quest then
			return
		end
		local need = QuestRules.target(kind :: any, entry.Id, entry.Tier)
		local have = math.min(entry.Progress, need)
		local done = have >= need
		local ready = done and not entry.Claimed
		-- Ready quests first, claimed last; the claim still names the quest by its own index.
		local band = if ready then 0 elseif entry.Claimed then 2 else 1
		local face = Make.fill(if ready then COMPONENT.QuestDoneFill else FILL, {
			Name = entry.Id,
			Size = UDim2.new(1, 0, 0, COMPONENT.QuestRowHeight),
			BackgroundTransparency = if ready then COMPONENT.QuestReadyWash else 0,
			LayoutOrder = band * count + index,
		}, body)
		Make.corner(face, "Medium")
		-- The open quest closest to done leads with a Teal edge: three rows of equal weight gave the eye nowhere to start (UI, loop pass 4, tablet).
		Make.stroke(face, if ready or lead then "Heavy" else "Regular", if ready then "MintDeep" elseif lead then COMPONENT.QuestLeadEdge else LINE)
		Make.padding(face, Theme.Space.L, Theme.Space.M)
		Make.list(face, "H", Theme.Space.L, { VerticalAlignment = Enum.VerticalAlignment.Center })
		local badgeFill = if entry.Claimed then COMPONENT.QuestClaimedFill elseif done then COMPONENT.QuestDoneFill else COMPONENT.QuestOpenFill
		local size: number = COMPONENT.QuestBadge
		local badge = Make.fill(badgeFill, { Name = "Badge", Size = UDim2.fromOffset(size, size), LayoutOrder = 1 }, face)
		Make.corner(badge, "Full")
		Make.stroke(badge, "Regular", LINE)
		local mark = Glyph.new(QuestConfig.MetricGlyphs[quest.Metric] or "scroll", COMPONENT.GlyphSize.Medium, Theme.text(LINE, badgeFill))
		mark.AnchorPoint = Vector2.new(0.5, 0.5)
		mark.Position = UDim2.fromScale(0.5, 0.5)
		mark.Parent = badge
		if done then
			-- A check beside the quest's own glyph: swapping the glyph for a check lost which quest it was (UI, loop pass 2).
			local tick: number = COMPONENT.QuestTick
			local seal = Make.fill(COMPONENT.QuestDoneFill, { Name = "Done", Size = UDim2.fromOffset(tick, tick), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.88, 0.88), ZIndex = 2 }, badge)
			Make.corner(seal, "Full")
			Make.stroke(seal, "Regular", LINE)
			local check = Glyph.new("check", COMPONENT.GlyphSize.Tiny, Theme.text(LINE, COMPONENT.QuestDoneFill))
			check.AnchorPoint = Vector2.new(0.5, 0.5)
			check.Position = UDim2.fromScale(0.5, 0.5)
			check.ZIndex = 3
			check.Parent = seal
		end
		local middle = Make.frame({ Name = "Words", Size = UDim2.fromScale(0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2 }, face)
		-- A step between the title and its bar: at S the title sat on the bar (UI, loop pass 4, tablet).
		Make.list(middle, "V", Theme.Space.M)
		Make.flex(middle)
		Make.label(Copy.quest(quest.Text, need, quest.TextOne), { Size = "Title", Font = "Heading", Text = if entry.Claimed then SOFT else LINE, On = FILL }, {
			Name = "Text",
			TextTruncate = Enum.TextTruncate.AtEnd,
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = 1,
		}, middle)
		-- The count in the title's own number format: "Drive 8000 studs" beside "0 of 8K" read as two numbers (UI, loop pass 4, tablet).
		local count = Copy.named(T.Progress, { have = Copy.fillNumber(have), need = Copy.fillNumber(need) })
		keep(ProgressBar.new({
			Value = have / need,
			Color = if done then "Mint" else "Teal",
			Height = COMPONENT.QuestBarHeight,
			Parent = middle,
			LayoutOrder = 2,
			Size = UDim2.fromScale(1, 0),
		}))
		-- Every row ends in the same action slot: Claim when ready, the count while open, so no row stops short of the others (UI, loop pass 2).
		local sheet = Layers.isSheet()
		local side = Make.frame({ Name = "Side", AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = 3 }, face)
		Make.list(side, "H", Theme.Space.M, { VerticalAlignment = Enum.VerticalAlignment.Center })
		local rewards = Make.frame({ Name = "Rewards", AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = 1 }, side)
		Make.list(rewards, "H", Theme.Space.S)
		-- Each reward in its own color, so the payoff reads before the bar (UI, loop pass 3).
		keep(Chip.new({ Text = Format.number(quest.Gems), Glyph = "gem", Fill = COMPONENT.QuestGemFill, Size = "Medium", Parent = rewards, LayoutOrder = 1, Name = "Gems" }))
		keep(Chip.new({ Text = Copy.named(T.Xp, { xp = Format.number(quest.SeasonXp) }), Glyph = "star", Fill = COMPONENT.QuestXpFill, Size = "Medium", Parent = rewards, LayoutOrder = 2, Name = "Xp" }))
		local slot = Make.frame({ Name = "Action", Size = UDim2.fromOffset(if sheet then 0 else COMPONENT.QuestActionWidth, 0), AutomaticSize = if sheet then Enum.AutomaticSize.XY else Enum.AutomaticSize.Y, LayoutOrder = 2 }, side)
		Make.list(slot, "H", 0, { HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center })
		if entry.Claimed then
			keep(Chip.new({ Text = T.Claimed, Glyph = "check", Fill = COMPONENT.QuestClaimedFill, Size = "Large", Parent = slot, LayoutOrder = 1, Name = "Claimed" }))
		elseif not done then
			-- The count as plain text in Claim's place and height: as a pill the size of Claim it read as a button to tap (UI, loop pass 3, tablet).
			Make.label(count, { Size = "Label", Font = "Numbers", Text = "InkSoft", On = FILL }, {
				Name = "Count",
				AutomaticSize = if sheet then Enum.AutomaticSize.XY else Enum.AutomaticSize.None,
				Size = if sheet then UDim2.new() else UDim2.new(1, 0, 0, COMPONENT.ButtonHeight.Medium),
				TextXAlignment = Enum.TextXAlignment.Right,
				LayoutOrder = 1,
			}, slot)
		else
			local button = keep(Button.new({
				Text = T.Claim,
				Variant = "cash",
				Size = "Medium",
				Parent = slot,
				LayoutOrder = 1,
				Name = "Claim",
				OnActivated = function()
					task.spawn(claim, kind, index)
				end,
			}))
			if firstFocus == nil then
				firstFocus = button.Instance
			end
		end
	end

	render = function()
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
		local quests = StateController.get(QUESTS_PATH) or {}
		local list = quests[tab] or {}
		local open = 0
		local lead, leadShare = 0, -1
		for index, entry in list do
			local need = if QuestRules.row(tab :: any, entry.Id) then QuestRules.target(tab :: any, entry.Id, entry.Tier) else 0
			local share = if need > 0 then math.min(entry.Progress, need) / need else 0
			if not entry.Claimed and share < 1 and share > leadShare then
				lead, leadShare = index, share
			end
		end
		for index, entry in list do
			-- A lead only once a quest has moved: with every bar at zero the edge read as a selection nobody made (UI, loop pass 4, tablet).
			row(tab, index, entry, #list, index == lead and leadShare > 0)
			if not entry.Claimed then
				open += 1
			end
		end
		local tall = #list * COMPONENT.QuestRowHeight + math.max(0, #list - 1) * Theme.Space.M
		if open == 0 then
			Make.label(T.AllDone, { Size = "Label", Font = "Heading", Text = SOFT, On = FILL }, { Name = "AllDone", LayoutOrder = 3 * #list + 1 }, body)
			tall += Theme.Space.M + Theme.Size.Label
		end
		if not Layers.isSheet() then
			panel:fit(tall)
		end
		if timer then
			timer:Destroy()
		end
		timer = Countdown.new({
			Label = resetLine,
			EndsAt = QuestRules.nextReset(tab :: any, StateController.serverNow()),
			Now = StateController.serverNow,
			Write = function(time: string, seconds: number): string
				if seconds >= DAY_SECONDS then
					return Copy.named(T.ResetsDays, {
						days = Copy.fillNumber(seconds // DAY_SECONDS),
						hours = Copy.fillNumber((seconds % DAY_SECONDS) // HOUR_SECONDS),
					})
				end
				return Copy.named(T.Resets, { time = time })
			end,
		})
	end

	render()
	local pending = false
	table.insert(unsubscribe, StateController.observe(QUESTS_PATH, function()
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
	end))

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
			if timer then
				timer:Destroy()
			end
		end,
	}
end

return {
	Name = "Quests",
	build = build,
}

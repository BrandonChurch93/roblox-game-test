--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Format = require(Shared.Format)
local Net = require(Shared.Net)
local QuestRules = require(Shared.QuestRules)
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
local Countdown = require(Components.Countdown)
local Panel = require(Components.Panel)
local ProgressBar = require(Components.ProgressBar)
local Controllers = UI.Parent.Controllers

local T = Text.QuestsScreen
local COMPONENT = Theme.Component
local FILL = "Paper"
local LINE = "Ink"
local SOFT = "InkSoft"
local KINDS = { "Daily", "Weekly" }
local QUESTS_PATH = { "Quests" }
local DAY_SECONDS = 86400
local HOUR_SECONDS = 3600

type Owned = { Destroy: (any) -> () }

local function claimable(quests: any): number
	local ready = 0
	for _, kind in KINDS do
		for _, entry in (quests and quests[kind]) or {} do
			if not entry.Claimed and entry.Progress >= QuestRules.target(kind :: any, entry.Id, entry.Tier) then
				ready += 1
			end
		end
	end
	return ready
end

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

	local function row(kind: string, index: number, entry: any)
		local quest = QuestRules.row(kind :: any, entry.Id)
		if not quest then
			return
		end
		local need = QuestRules.target(kind :: any, entry.Id, entry.Tier)
		local have = math.min(entry.Progress, need)
		local done = have >= need
		local face = Make.fill(FILL, {
			Name = entry.Id,
			Size = UDim2.new(1, 0, 0, COMPONENT.QuestRowHeight),
			LayoutOrder = index,
		}, body)
		Make.corner(face, "Medium")
		Make.stroke(face, if done and not entry.Claimed then "Heavy" else "Regular", if done and not entry.Claimed then "MintDeep" else LINE)
		Make.padding(face, Theme.Space.L, Theme.Space.M)
		Make.list(face, "H", Theme.Space.L, { VerticalAlignment = Enum.VerticalAlignment.Center })
		local badgeFill = if entry.Claimed then COMPONENT.QuestClaimedFill elseif done then COMPONENT.QuestDoneFill else COMPONENT.QuestOpenFill
		local size: number = COMPONENT.QuestBadge
		local badge = Make.fill(badgeFill, { Name = "Badge", Size = UDim2.fromOffset(size, size), LayoutOrder = 1 }, face)
		Make.corner(badge, "Full")
		Make.stroke(badge, "Regular", LINE)
		local mark = Glyph.new(if done then "check" else "scroll", COMPONENT.GlyphSize.Medium, Theme.text(LINE, badgeFill))
		mark.AnchorPoint = Vector2.new(0.5, 0.5)
		mark.Position = UDim2.fromScale(0.5, 0.5)
		mark.Parent = badge
		local middle = Make.frame({ Name = "Words", Size = UDim2.fromScale(0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2 }, face)
		Make.list(middle, "V", Theme.Space.S)
		Make.flex(middle)
		Make.label(Copy.quest(quest.Text, need, quest.TextOne), { Size = "Title", Font = "Heading", Text = if entry.Claimed then SOFT else LINE, On = FILL }, {
			Name = "Text",
			TextTruncate = Enum.TextTruncate.AtEnd,
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = 1,
		}, middle)
		keep(ProgressBar.new({
			Value = have / need,
			Color = if done then "Mint" else "Teal",
			Height = COMPONENT.QuestBarHeight,
			LabelWidth = COMPONENT.QuestLabelWidth,
			Label = Copy.named(T.Progress, { have = Format.number(have), need = Format.number(need) }),
			Parent = middle,
			LayoutOrder = 2,
			Size = UDim2.fromScale(1, 0),
		}))
		local side = Make.frame({ Name = "Side", AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = 3 }, face)
		Make.list(side, "V", Theme.Space.S, { HorizontalAlignment = Enum.HorizontalAlignment.Right })
		local rewards = Make.frame({ Name = "Rewards", AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = 1 }, side)
		Make.list(rewards, "H", Theme.Space.S)
		keep(Chip.new({ Text = Format.number(quest.Gems), Glyph = "gem", Fill = "Sand", Size = "Small", Parent = rewards, LayoutOrder = 1, Name = "Gems" }))
		keep(Chip.new({ Text = Copy.named(T.Xp, { xp = Format.number(quest.SeasonXp) }), Glyph = "flag", Fill = "Sand", Size = "Small", Parent = rewards, LayoutOrder = 2, Name = "Xp" }))
		if entry.Claimed then
			keep(Chip.new({ Text = T.Claimed, Glyph = "check", Fill = COMPONENT.QuestClaimedFill, Size = "Medium", Parent = side, LayoutOrder = 2, Name = "Claimed" }))
		else
			local button = keep(Button.new({
				Text = T.Claim,
				Variant = "cash",
				Size = "Small",
				Disabled = not done,
				Parent = side,
				LayoutOrder = 2,
				Name = "Claim",
				OnActivated = function()
					task.spawn(claim, kind, index)
				end,
			}))
			if done and firstFocus == nil then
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
		for index, entry in list do
			row(tab, index, entry)
			if not entry.Claimed then
				open += 1
			end
		end
		local tall = #list * COMPONENT.QuestRowHeight + math.max(0, #list - 1) * Theme.Space.M
		if open == 0 then
			Make.label(T.AllDone, { Size = "Label", Font = "Heading", Text = SOFT, On = FILL }, { Name = "AllDone", LayoutOrder = #list + 1 }, body)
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
	claimable = claimable,
}

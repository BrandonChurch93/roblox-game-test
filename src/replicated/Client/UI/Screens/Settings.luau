--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Net = require(Shared.Net)
local TitleRules = require(Shared.TitleRules)
local Game = require(Shared.Config.Game) :: any
local Input = require(Shared.Config.Input) :: any
local Settings = require(Shared.Config.Settings) :: any
local Text = require(Shared.Config.Text) :: any
local UI = script.Parent.Parent
local CodeEntry = require(UI.CodeEntry)
local Glyph = require(UI.Glyph)
local Make = require(UI.Make)
local Preview = require(UI.Preview)
local RewardView = require(UI.RewardView)
local Theme = require(UI.Theme)
local Button = require(UI.Components.Button)
local Chip = require(UI.Components.Chip)
local Panel = require(UI.Components.Panel)
local Segmented = require(UI.Components.Segmented)
local Slider = require(UI.Components.Slider)
local Toggle = require(UI.Components.Toggle)
local Controllers = UI.Parent.Controllers

local T = Text.SettingsScreen
local FILL = "Paper"
local VOLUMES = { "Master", "Music", "Effects" }
local COMFORT = { "ReduceMotion", "CameraShake", "LeftHanded" }
local PLAY = { "TutorialGuide", "AutoIncubate", "AutoHatch" }
local PLAYERS = { "SnatchAlerts", "ShowFollowers" }
local TOGGLE_TEXT: { [string]: string } = {
	ReduceMotion = T.ReduceMotion,
	CameraShake = T.CameraShake,
	LeftHanded = T.LeftHanded,
	TutorialGuide = T.TutorialGuide,
	AutoIncubate = Text.EggsScreen.AutoIncubate,
	AutoHatch = Text.EggsScreen.AutoHatch,
	SnatchAlerts = T.SnatchAlerts,
	ShowFollowers = T.ShowFollowers,
}
local TOGGLE_HINT: { [string]: string } = {
	ReduceMotion = T.ReduceMotionHint,
	CameraShake = T.CameraShakeHint,
	LeftHanded = T.LeftHandedHint,
	TutorialGuide = T.TutorialGuideHint,
	AutoIncubate = T.AutoIncubateHint,
	AutoHatch = T.AutoHatchHint,
	SnatchAlerts = T.SnatchAlertsHint,
	ShowFollowers = T.ShowFollowersHint,
}
local CARD = "Sand"
local KEY_FILL = "Paper"
local CONTROLS_PER_ROW = 2
local TITLE_PATHS = { { "Cosmetics" }, { "Rank" }, { "Stats" }, { "Session", "Passes" } }

type Part = { Destroy: (any) -> () }

local function showVolume(value: number): string
	return Copy.named(T.Volume, { value = tostring(math.round(value * 100)) })
end

-- Each section's badge has its own fill, so like headings tell apart at a glance.
local function section(parent: Instance, title: string, glyph: string, badgeFill: string, order: number): Frame
	local group = Make.frame({
		Name = title,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = order,
	}, parent)
	-- Each row is already a full touch target with air round its control, so rows sit close: a wider gap pushed the last toggle under the fade on a phone.
	Make.list(group, "V", Theme.Space.XS)
	local head = Make.frame({ Name = "Head", Size = UDim2.fromOffset(0, 0), AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = 0 }, group)
	Make.list(head, "H", Theme.Space.M)
	local size: number = Theme.Component.GlyphSize.Large
	local badge = Make.fill(badgeFill, { Name = "Badge", Size = UDim2.fromOffset(size, size), LayoutOrder = 1 }, head)
	Make.corner(badge, "Full")
	local mark = Glyph.new(glyph, Theme.Component.GlyphSize.Small, Theme.text("Ink", badgeFill))
	mark.AnchorPoint = Vector2.new(0.5, 0.5)
	mark.Position = UDim2.fromScale(0.5, 0.5)
	mark.Parent = badge
	Make.label(title, { Size = "Title", Font = "Display", Text = "Ink", On = FILL }, { Name = "Heading", LayoutOrder = 2 }, head)
	return group
end

local function card(parent: Instance, name: string, order: number, centered: boolean?): Frame
	local face = Make.fill(CARD, { Name = name, Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order }, parent)
	Make.corner(face, "Medium")
	Make.padding(face, Theme.Space.L, Theme.Space.M)
	Make.list(face, "V", Theme.Space.S, if centered then { VerticalAlignment = Enum.VerticalAlignment.Center } else nil)
	return face
end

local function line(text: string, role: string, on: string, order: number, parent: Instance): TextLabel
	return Make.label(text, { Size = "Body", Font = "Body", Text = role, On = on }, {
		LayoutOrder = order,
		AutomaticSize = Enum.AutomaticSize.Y,
		Size = UDim2.fromScale(1, 0),
		TextWrapped = true,
	}, parent)
end

local function keyName(key: string): string
	return Input.KeyLabels[key] or key
end

-- The keys a player presses for one action on this device, in the order they read best.
local function keysFor(row: any, device: string): { string }
	local list: { string } = {}
	local function axis(pair: any?)
		if pair then
			for _, side in { "Up", "Down", "Left", "Right" } do
				if pair[side] then
					table.insert(list, keyName(pair[side]))
				end
			end
		end
	end
	if device == "Gamepad" then
		for _, key in row.Pad or {} do
			table.insert(list, keyName(key))
		end
		axis(row.Axes and row.Axes[2])
		if row.PadTap then
			table.insert(list, keyName(row.PadTap))
		end
		if row.PadHold then
			table.insert(list, Copy.named(T.Hold, { key = keyName(row.PadHold) }))
		end
	else
		for _, key in row.Keys or {} do
			table.insert(list, keyName(key))
		end
		axis(row.Axes and row.Axes[1])
	end
	return list
end

local function build(context: { close: () -> (), args: any })
	local StateController = require(Controllers.StateController) :: any
	local InputController = require(Controllers.InputController) :: any
	local NotificationController = require(Controllers.NotificationController) :: any
	local panel = Panel.new({
		Title = T.Title,
		Glyph = "gear",
		Name = "Settings",
		Width = Theme.Component.SettingsPanelWidth,
		Height = Theme.Component.SettingsPanelHeight,
		OnClose = context.close,
	})
	-- Two columns where they fit: in one, the screen scrolled almost twice its height for nine controls.
	local gap: number = Theme.Component.SettingsGutter
	local room = panel:contentWidth()
	local twoColumns = room >= 2 * Theme.Component.SettingsColumnMin + gap
	local columnWidth = if twoColumns then math.floor((room - gap) / 2) else room
	-- Offsets from the content width: a scale width inside the scrolling body ignores its padding and ran past the right edge.
	local columns = Make.frame({ Name = "Columns", Size = UDim2.fromOffset(room, 0), AutomaticSize = Enum.AutomaticSize.Y }, panel.Body)
	-- Stretch: the columns share one height, so the right one ends level with the left instead of leaving a hole under Credits.
	Make.list(columns, "H", gap, { VerticalAlignment = Enum.VerticalAlignment.Top, ItemLineAlignment = Enum.ItemLineAlignment.Stretch })
	local function column(order: number): Frame
		local frame = Make.frame({
			Name = `Column{order}`,
			Size = UDim2.fromOffset(columnWidth, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = order,
		}, columns)
		Make.list(frame, "V", Theme.Component.SectionGap)
		return frame
	end
	local left = column(1)
	local right = if twoColumns then column(2) else left
	local saved = StateController.get("Settings") or {}
	local function value(name: string): any
		local current = saved[name]
		return if current == nil then Settings.Defaults[name] else current
	end

	local parts: { Part } = {}
	local unsubscribe: { () -> () } = {}
	local first: GuiObject? = nil

	local sound = section(left, T.Sections.Sound, "speaker", "Sky", 1)
	for order, name in VOLUMES do
		local slider = Slider.new({
			Text = T[name],
			Value = value(name),
			Min = Settings.VolumeMin,
			Max = Settings.VolumeMax,
			Step = Settings.VolumeStep,
			Show = showVolume,
			Inline = true,
			Name = name,
			LayoutOrder = order,
			Parent = sound,
			OnChanged = function(level: number)
				Net.send("SetSetting", name, level)
			end,
		})
		first = first or slider.Hit
		table.insert(parts, slider :: any)
	end

	local function toggles(group: Frame, names: { string }, from: number)
		for index, name in names do
			local toggle = Toggle.new({
				Text = TOGGLE_TEXT[name],
				Hint = TOGGLE_HINT[name],
				On = value(name) == true,
				Name = name,
				Wrap = true,
				LayoutOrder = from + index,
				Parent = group,
				OnChanged = function(on: boolean)
					Net.send("SetSetting", name, on)
				end,
			})
			table.insert(parts, toggle :: any)
		end
	end
	-- Mint, not Coral: Coral is the close button, the one red on this screen.
	local comfort = section(left, T.Sections.Comfort, "heart", "Mint", 2)
	toggles(comfort, COMFORT, 0)
	-- The Graphics Quality note closes the column: inside Comfort it broke the toggle rows' rhythm (UI, loop pass 2).
	line(T.GraphicsHint, "TextMuted", FILL, if twoColumns then 4 else 10, left)

	local controls = section(left, T.Sections.Controls, "grid", "SunDeep", 3)
	local device = InputController.device()
	local keysCard = card(controls, "Keys", 1)
	if device == "Touch" then
		line(T.ControlsTouch, "InkSoft", CARD, 1, keysCard)
	else
		local pad: number = Theme.Space.L
		local split: number = Theme.Space.XL
		local inner = columnWidth - 2 * pad
		local cell = math.floor((inner - (CONTROLS_PER_ROW - 1) * split) / CONTROLS_PER_ROW)
		local shown = {}
		for _, row in Input.Actions do
			local name = T.Controls[row.Name]
			local keys = if name then keysFor(row, device) else {}
			if #keys > 0 then
				table.insert(shown, { Row = row, Name = name, Keys = keys })
			end
		end
		-- Columns read top to bottom: wrapped in rows, two actions side by side ran together into one line.
		local grid = Make.frame({ Name = "Grid", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1 }, keysCard)
		Make.list(grid, "H", split, { VerticalAlignment = Enum.VerticalAlignment.Top })
		local perColumn = math.ceil(#shown / CONTROLS_PER_ROW)
		local stacks: { Frame } = {}
		for index = 1, CONTROLS_PER_ROW do
			local stack = Make.frame({ Name = `Keys{index}`, Size = UDim2.fromOffset(cell, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = index }, grid)
			Make.list(stack, "V", Theme.Space.S)
			stacks[index] = stack
		end
		for order, item in shown do
			local entry = Make.frame({ Name = item.Row.Name, Size = UDim2.new(1, 0, 0, Theme.Component.ChipHeight.Small), LayoutOrder = order }, stacks[math.ceil(order / perColumn)])
			Make.list(entry, "H", Theme.Space.XS, { VerticalAlignment = Enum.VerticalAlignment.Center })
			local label = Make.label(item.Name, { Size = "Body", Font = "Body", Text = "Ink", On = CARD }, {
				LayoutOrder = 1,
				Size = UDim2.fromScale(0, 1),
				AutomaticSize = Enum.AutomaticSize.None,
				TextTruncate = Enum.TextTruncate.AtEnd,
			}, entry)
			Make.flex(label)
			for index, key in item.Keys do
				table.insert(parts, Chip.new({ Text = key, Fill = KEY_FILL, Outline = true, Parent = entry, LayoutOrder = 1 + index }) :: any)
			end
		end
	end

	toggles(section(right, T.Sections.Play, "play", "Teal", 4), PLAY, 0)

	local players = section(right, T.Sections.Players, "people", "Warn", 5)
	local trade = Make.frame({ Name = "TradeRequests", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1 }, players)
	Make.list(trade, "V", Theme.Space.XS)
	-- Set in to the toggle rows' text line, with their air above it: flush left it read as a second heading (UI, loop pass 2).
	Make.padding(trade, Theme.Component.ToggleWidth + Theme.Space.M, Theme.Space.S, 0, 0)
	Make.label(T.TradeRequests, { Size = "Label", Font = "Heading", Text = "Ink", On = FILL }, { LayoutOrder = 1 }, trade)
	line(T.TradeRequestsHint, "TextMuted", FILL, 2, trade)
	local modes = {}
	for _, mode in Settings.TradeRequestModes do
		table.insert(modes, { Id = mode, Text = T.TradeModes[mode] })
	end
	table.insert(parts, Segmented.new({
		Items = modes,
		Selected = value("TradeRequests"),
		Parent = trade,
		LayoutOrder = 3,
		OnChanged = function(id: string)
			Net.send("SetSetting", "TradeRequests", id)
		end,
	}) :: any)
	toggles(players, PLAYERS, 1)

	local titles = section(right, T.Sections.Title, "badge", "MintDeep", 6)
	local titleCard = card(titles, "Titles", 1)
	line(T.TitleLine, "InkSoft", CARD, 1, titleCard)
	local choices = Make.frame({ Name = "Choices", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2 }, titleCard)
	Make.list(choices, "H", Theme.Space.S, { Wraps = true })
	local titleButtons: { Part } = {}
	local busy = false
	local function drawTitles()
		for _, button in titleButtons do
			button:Destroy()
		end
		table.clear(titleButtons)
		local active = StateController.get({ "Cosmetics", "ActiveTitle" })
		for order, id in TitleRules.held(StateController.get(""), { Passes = { vip = RewardView.isVip(StateController) } }) do
			local row = TitleRules.row(id) :: any
			local chosen = id == active
			table.insert(titleButtons, Button.new({
				Text = row.Name,
				Variant = if chosen then "primary" else "ghost",
				Glyph = if chosen then "check" else nil,
				Size = "Small",
				Name = id,
				LayoutOrder = order,
				Parent = choices,
				OnActivated = function()
					if chosen or busy then
						return
					end
					busy = true
					local ok, reason = Net.request("SetTitle", id)
					busy = false
					if not ok then
						NotificationController.toast(Preview.reason(reason), "bad")
					end
				end,
			}) :: any)
		end
	end
	drawTitles()
	local pending = false
	for _, path in TITLE_PATHS do
		table.insert(unsubscribe, StateController.observe(path, function()
			if pending then
				return
			end
			pending = true
			task.defer(function()
				pending = false
				if choices.Parent then
					drawTitles()
				end
			end)
		end))
	end

	local codes = section(right, T.Sections.Codes, "key", "Sky", 7)
	local codeCard = card(codes, "Entry", 1)
	line(Text.RewardsScreen.CodesLine, "InkSoft", CARD, 1, codeCard)
	table.insert(parts, CodeEntry.new({ Parent = codeCard, LayoutOrder = 2 }) :: any)

	local credits = section(right, T.Sections.Credits, "star", "Sun", 8)
	-- On a Sand card: as loose muted lines the credits read as a footnote stuck to the panel.
	local creditCard = card(credits, "Lines", 1, true)
	-- Grow only: when the right column is the taller one, a shrinking card slid under the Admin button.
	if twoColumns then
		Make.flex(credits, Enum.UIFlexMode.Grow)
		Make.flex(creditCard, Enum.UIFlexMode.Grow)
	end
	for index, text in Game.Credits do
		line(text, "InkSoft", CARD, index, creditCard)
	end

	local UIController = require(Controllers.UIController) :: any
	if UIController.has("Admin") then
		table.insert(parts, Button.new({
			Text = T.Admin,
			Variant = "ghost",
			Glyph = "wrench",
			Name = "Admin",
			LayoutOrder = 9,
			Parent = right,
			OnActivated = function()
				UIController.open("Admin")
			end,
		}) :: any)
	end

	return {
		Panel = panel,
		FirstFocus = first,
		Destroy = function()
			for _, release in unsubscribe do
				release()
			end
			for _, button in titleButtons do
				button:Destroy()
			end
			for _, part in parts do
				part:Destroy()
			end
		end,
	}
end

return {
	Name = "Settings",
	build = build,
}

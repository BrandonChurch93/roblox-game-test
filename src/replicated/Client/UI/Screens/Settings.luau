--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Net = require(Shared.Net)
local Game = require(Shared.Config.Game) :: any
local Settings = require(Shared.Config.Settings) :: any
local Text = require(Shared.Config.Text) :: any
local UI = script.Parent.Parent
local Glyph = require(UI.Glyph)
local Make = require(UI.Make)
local Theme = require(UI.Theme)
local Button = require(UI.Components.Button)
local Panel = require(UI.Components.Panel)
local Slider = require(UI.Components.Slider)
local Toggle = require(UI.Components.Toggle)
local Controllers = UI.Parent.Controllers

local T = Text.SettingsScreen
local FILL = "Paper"
local VOLUMES = { "Master", "Music", "Effects" }
local COMFORT = { "ReduceMotion", "CameraShake" }
local PLAY = { "TutorialGuide", "AutoIncubate", "AutoHatch" }
local TOGGLE_TEXT: { [string]: string } = {
	ReduceMotion = T.ReduceMotion,
	CameraShake = T.CameraShake,
	TutorialGuide = T.TutorialGuide,
	AutoIncubate = Text.EggsScreen.AutoIncubate,
	AutoHatch = Text.EggsScreen.AutoHatch,
}
local TOGGLE_HINT: { [string]: string } = {
	ReduceMotion = T.ReduceMotionHint,
	CameraShake = T.CameraShakeHint,
	TutorialGuide = T.TutorialGuideHint,
	AutoIncubate = T.AutoIncubateHint,
	AutoHatch = T.AutoHatchHint,
}
local CARD = "Sand"

local function showVolume(value: number): string
	return Copy.named(T.Volume, { value = tostring(math.round(value * 100)) })
end

-- Each section's badge has its own fill, so four like headings tell apart at a glance.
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

local function build(context: { close: () -> (), args: any })
	local StateController = require(Controllers.StateController) :: any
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
	-- Offsets from the content width: a scale width inside the scrolling body ignores its padding and ran past the right edge.
	local columns = Make.frame({ Name = "Columns", Size = UDim2.fromOffset(room, 0), AutomaticSize = Enum.AutomaticSize.Y }, panel.Body)
	-- Stretch: the columns share one height, so the right one ends level with the left instead of leaving a hole under Credits.
	Make.list(columns, "H", gap, { VerticalAlignment = Enum.VerticalAlignment.Top, ItemLineAlignment = Enum.ItemLineAlignment.Stretch })
	local function column(order: number): Frame
		local frame = Make.frame({
			Name = `Column{order}`,
			Size = UDim2.fromOffset(if twoColumns then math.floor((room - gap) / 2) else room, 0),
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

	local parts: { { Destroy: (any) -> () } } = {}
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

	local function toggles(parent: Frame, title: string, glyph: string, badgeFill: string, names: { string }, order: number): Frame
		local group = section(parent, title, glyph, badgeFill, order)
		for index, name in names do
			local toggle = Toggle.new({
				Text = TOGGLE_TEXT[name],
				Hint = TOGGLE_HINT[name],
				On = value(name) == true,
				Name = name,
				LayoutOrder = index * 2,
				Parent = group,
				OnChanged = function(on: boolean)
					Net.send("SetSetting", name, on)
				end,
			})
			table.insert(parts, toggle :: any)
		end
		return group
	end
	-- Mint, not Coral: Coral is the close button, the one red on this screen.
	toggles(left, T.Sections.Comfort, "heart", "Mint", COMFORT, 2)
	toggles(right, T.Sections.Play, "play", "Teal", PLAY, 3)

	local credits = section(right, T.Sections.Credits, "star", "Sun", 4)
	-- On a Sand card: as loose muted lines the credits read as a footnote stuck to the panel.
	local card = Make.fill(CARD, { Name = "Lines", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1 }, credits)
	Make.corner(card, "Medium")
	if twoColumns then
		Make.flex(credits)
		Make.flex(card)
	end
	Make.padding(card, Theme.Space.L, Theme.Space.M)
	Make.list(card, "V", Theme.Space.XS, { VerticalAlignment = Enum.VerticalAlignment.Center })
	for index, line in Game.Credits do
		Make.label(line, { Size = "Body", Font = "Body", Text = "InkSoft", On = CARD }, {
			LayoutOrder = index,
			AutomaticSize = Enum.AutomaticSize.Y,
			Size = UDim2.fromScale(1, 0),
			TextWrapped = true,
		}, card)
	end

	local UIController = require(Controllers.UIController) :: any
	if UIController.has("Admin") then
		table.insert(parts, Button.new({
			Text = T.Admin,
			Variant = "ghost",
			Glyph = "wrench",
			Name = "Admin",
			LayoutOrder = 5,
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

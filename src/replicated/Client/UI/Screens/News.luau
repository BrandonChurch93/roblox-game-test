--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Net = require(Shared.Net)
local News = require(Shared.Config.News) :: any
local Text = require(Shared.Config.Text) :: any
local UI = script.Parent.Parent
local Glyph = require(UI.Glyph)
local Layers = require(UI.Layers)
local Make = require(UI.Make)
local Theme = require(UI.Theme)
local Components = UI.Components
local Button = require(Components.Button)
local Panel = require(Components.Panel)

local T = Text.NewsScreen
local COMPONENT = Theme.Component
local FILL = "Paper"
local HERO = COMPONENT.NewsHeroFill
local WELL = COMPONENT.NewsWellFill
local LINE = COMPONENT.NewsLineFill

local function build(context: { close: () -> (), args: any })
	local entry = News.Entries[#News.Entries]
	local connections: { RBXScriptConnection } = {}
	local sent = false

	-- Any way out counts as seen (Play, the close button, the back key), so the card never comes back for the same version.
	local function seen()
		if not sent then
			sent = true
			Net.send("SeenNews")
		end
	end

	-- On a short screen the lines push Play below the fold, so Play moves to a footer that always shows.
	local sheet = Layers.isSheet()
	local panel = Panel.new({
		Title = T.Title,
		Glyph = "sparkle",
		Name = "News",
		Width = COMPONENT.NewsPanelWidth,
		Height = COMPONENT.NewsPanelHeight,
		Footer = sheet,
	})
	local spacer = Make.frame({ Name = "Spacer", Size = UDim2.fromScale(1, 0), LayoutOrder = 0 }, panel.Body)
	local body = Make.frame({ Name = "Stack", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1 }, panel.Body)
	Make.list(panel.Body, "V", 0)
	Make.list(body, "V", if sheet then Theme.Space.M else Theme.Space.L)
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

	local heroHeight: number = if sheet then COMPONENT.NewsHeroHeightSheet else COMPONENT.NewsHeroHeight
	local hero = Make.fill(HERO, { Name = "Hero", Size = UDim2.new(1, 0, 0, heroHeight), LayoutOrder = 1 }, body)
	Make.gradient(hero, HERO, COMPONENT.NewsHeroFillLow)
	Make.corner(hero, "Large")
	Make.stroke(hero, "Regular", "Ink")
	Make.shadow(hero)
	Make.padding(hero, Theme.Space.XL, Theme.Space.L)
	Make.list(hero, "H", Theme.Space.L, { VerticalAlignment = Enum.VerticalAlignment.Center })
	local wellSize: number = if sheet then COMPONENT.NewsWellSheet else COMPONENT.NewsWell
	local well = Make.fill(WELL, { Name = "Well", Size = UDim2.fromOffset(wellSize, wellSize), LayoutOrder = 1 }, hero)
	Make.corner(well, "Pill")
	Make.stroke(well, "Regular", "Ink")
	local mark = Glyph.new("sparkle", COMPONENT.GlyphSize.Large, Theme.text("Ink", WELL))
	mark.AnchorPoint = Vector2.new(0.5, 0.5)
	mark.Position = UDim2.fromScale(0.5, 0.5)
	mark.Parent = well
	local heading = Make.label(if entry then entry.Title else T.Title, { Size = "Headline", Font = "Display", Text = "Ink", On = HERO }, {
		Name = "Heading",
		AutomaticSize = Enum.AutomaticSize.None,
		Size = UDim2.fromScale(0, 1),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextWrapped = true,
		LayoutOrder = 2,
	}, hero)
	Make.flex(heading)

	local list = Make.frame({ Name = "Lines", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2 }, body)
	Make.list(list, "V", if sheet then Theme.Space.S else Theme.Space.M)
	local badgeSize: number = COMPONENT.NewsLineBadge
	for order, line in (if entry then entry.Lines else {}) :: { string } do
		local row = Make.frame({ Name = "Line" .. order, Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order }, list)
		Make.list(row, "H", Theme.Space.M, { VerticalAlignment = Enum.VerticalAlignment.Center })
		local badge = Make.fill(LINE, { Name = "Badge", Size = UDim2.fromOffset(badgeSize, badgeSize), LayoutOrder = 1 }, row)
		Make.corner(badge, "Pill")
		Make.stroke(badge, "Thin", "Ink")
		local dot = Glyph.new("star", COMPONENT.GlyphSize.Small, Theme.text("Ink", LINE))
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		dot.Position = UDim2.fromScale(0.5, 0.5)
		dot.Parent = badge
		local words = Make.label(line, { Size = "Label", Font = "Body", Text = "Ink", On = FILL }, {
			AutomaticSize = Enum.AutomaticSize.Y,
			Size = UDim2.fromScale(0, 0),
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			LayoutOrder = 2,
		}, row)
		Make.flex(words)
	end

	local play = Button.new({
		Text = T.Play,
		Variant = "primary",
		Size = if sheet then nil else "Large",
		Glyph = "play",
		Width = if sheet then nil else panel:contentWidth(),
		Parent = if sheet then panel.Footer else body,
		LayoutOrder = 3,
		Name = "Play",
		OnActivated = function()
			seen()
			context.close()
		end,
	})
	if sheet then
		Make.flex(play.Instance)
	end

	return {
		Panel = panel,
		FirstFocus = play.Instance,
		Destroy = function()
			seen()
			for _, connection in connections do
				connection:Disconnect()
			end
			play:Destroy()
		end,
	}
end

return {
	Name = "News",
	build = build,
}

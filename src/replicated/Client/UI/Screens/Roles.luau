--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Format = require(Shared.Format)
local Net = require(Shared.Net)
local Callouts = require(Shared.Config.Callouts) :: any
local Pets = require(Shared.Config.Pets) :: any
local Roles = require(Shared.Config.Roles) :: any
local Text = require(Shared.Config.Text) :: any
local Vehicles = require(Shared.Config.Vehicles) :: any
local UI = script.Parent.Parent
local Focus = require(UI.Focus)
local Glyph = require(UI.Glyph)
local Layers = require(UI.Layers)
local Make = require(UI.Make)
local Motion = require(UI.Motion)
local Preview = require(UI.Preview)
local Theme = require(UI.Theme)
local UiSound = require(UI.UiSound)
local Components = UI.Components
local Chip = require(Components.Chip)
local Countdown = require(Components.Countdown)
local Panel = require(Components.Panel)
local ProgressBar = require(Components.ProgressBar)
local Controllers = UI.Parent.Controllers

local T = Text.RolesScreen
local COMPONENT = Theme.Component
local FILL = "Paper"
local LINE = "Ink"
local SOFT = "InkSoft"
local MUTED = "TextMuted"
local CURRENT = "Teal"
local READY_PATH = { "Session", "RoleReadyAt" }

type Owned = { Destroy: (any) -> () }

local function callFor(roleId: string): any?
	for _, kind in Callouts.Kinds do
		if kind.Role == roleId then
			return kind
		end
	end
	return nil
end

local function build(context: { close: () -> (), args: any })
	local StateController = require(Controllers.StateController) :: any
	local NotificationController = require(Controllers.NotificationController) :: any

	local owned: { Owned } = {}
	local unsubscribe: { () -> () } = {}
	local connections: { RBXScriptConnection } = {}
	local firstFocus: GuiObject? = nil
	local busy = false
	local running = true
	local timer: Countdown.Countdown? = nil
	local later: () -> ()

	local function keep<X>(object: X): X
		table.insert(owned, object :: any)
		return object
	end

	local function instanceOwned<X>(instance: X): X
		keep({ Destroy = function()
			(instance :: any):Destroy()
		end })
		return instance
	end

	local panel = Panel.new({
		Title = T.Title,
		Glyph = "people",
		Name = "Roles",
		Footer = true,
		Width = COMPONENT.RolesPanelWidth,
		Height = COMPONENT.RolesPanelHeight,
		OnClose = context.close,
	})
	local body = panel.Body
	local footerLine = Make.label(T.Hint, { Size = "Body", Font = "Body", Text = SOFT, On = FILL }, {
		Name = "Hint",
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = 1,
	}, panel.Footer)
	Make.flex(footerLine)

	local function choose(roleId: string)
		if busy or roleId == StateController.get("Role") then
			return
		end
		busy = true
		local ok, reason = Net.request("SetRole", roleId)
		busy = false
		-- The server already sends the notice for a refusal it can name; only a bare failure needs a line here.
		if not ok and reason ~= "Busy" and reason ~= "NotAllowed" then
			NotificationController.toast(Preview.reason(reason), "bad")
		end
	end

	local function refreshFooter()
		if timer then
			timer:Destroy()
			timer = nil
		end
		local readyAt = StateController.get(READY_PATH)
		if type(readyAt) == "number" and readyAt > StateController.serverNow() then
			timer = Countdown.new({
				Label = footerLine,
				EndsAt = readyAt,
				Now = StateController.serverNow,
				Write = function(clock: string): string
					return Copy.named(T.Cooldown, { time = clock })
				end,
				OnDone = function()
					if running then
						later()
					end
				end,
			})
		else
			footerLine.Text = T.Hint
			for _, child in footerLine:GetChildren() do
				if child:IsA("TextLabel") then
					child.Text = ""
				end
			end
		end
	end

	local function line(parent: Instance, order: number, glyphName: string, words: string, tone: string, font: string?)
		local row = Make.frame({ Name = glyphName, Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order }, parent)
		Make.list(row, "H", Theme.Space.XS, { VerticalAlignment = Enum.VerticalAlignment.Center })
		local mark = Glyph.new(glyphName, COMPONENT.GlyphSize.Tiny, Theme.text(tone, FILL))
		mark.LayoutOrder = 1
		mark.Parent = row
		local label = Make.label(words, { Size = "Body", Font = font or "Heading", Text = tone, On = FILL }, {
			TextTruncate = Enum.TextTruncate.AtEnd,
			LayoutOrder = 2,
		}, row)
		Make.flex(label, Enum.UIFlexMode.Shrink)
		return row
	end

	local function roleCard(parent: Instance, order: number, roleId: string, current: string, stats: any, claimed: any)
		local role = Roles.ById[roleId]
		local mine = roleId == current
		local root = Make.frame({ Name = roleId, LayoutOrder = order }, parent)
		local face = Make.fill(FILL, {
			Name = "Face",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1),
		}, root)
		Make.corner(face, "Medium")
		Make.stroke(face, if mine then "Heavy" else "Regular", if mine then CURRENT else LINE)
		local scale = Make.scale(face)
		Make.padding(face, Theme.Space.S)

		local top = Make.frame({ Name = "Top", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y }, face)
		Make.list(top, "V", Theme.Space.S)
		local header = Make.frame({
			Name = "Header",
			Size = UDim2.new(1, 0, 0, COMPONENT.RoleHeaderHeight),
			BackgroundTransparency = 0,
			BackgroundColor3 = Theme.roleFill(roleId),
			LayoutOrder = 1,
		}, top)
		Make.corner(header, "Small")
		Make.stroke(header, "Thin", LINE)
		Make.padding(header, Theme.Space.M, 0)
		Make.list(header, "H", Theme.Space.S, { VerticalAlignment = Enum.VerticalAlignment.Center })
		local icon = Glyph.new(COMPONENT.RoleGlyphs[roleId], COMPONENT.GlyphSize.Medium, Theme.roleText())
		icon.LayoutOrder = 1
		icon.Parent = header
		local name = Make.label(role.Name, { Size = "Title", Font = "Heading", Color = Theme.roleText() }, {
			TextTruncate = Enum.TextTruncate.AtEnd,
			LayoutOrder = 2,
		}, header)
		Make.flex(name, Enum.UIFlexMode.Shrink)
		local perk = Make.label(Copy.fill(role.PerkText, role.Fill, role), { Size = "Body", Font = "Body", Text = SOFT, On = FILL }, {
			Name = "Perk",
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			TextWrapped = true,
			LayoutOrder = 2,
		}, top)
		perk.TextXAlignment = Enum.TextXAlignment.Left

		local bottom = Make.frame({
			Name = "Bottom",
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0, 1),
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
		}, face)
		Make.list(bottom, "V", Theme.Space.XS)
		local call = callFor(roleId)
		if call or mine then
			local chips = Make.frame({ Name = "Chips", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1 }, bottom)
			-- Your role and the call chip together outrun a narrow card, so the second drops to its own line.
			Make.list(chips, "H", Theme.Space.XS, { VerticalAlignment = Enum.VerticalAlignment.Center, Wraps = true })
			Make.padding(chips, 0, 0, 0, Theme.Space.XS)
			if mine then
				keep(Chip.new({ Text = T.Current, Glyph = "check", Fill = CURRENT, Size = "Small", Parent = chips, LayoutOrder = 1, Name = "Current" }))
			end
			if call then
				keep(Chip.new({ Text = call.Name, Glyph = call.Glyph, Fill = "Ink", Size = "Small", Parent = chips, LayoutOrder = 2, Name = "Call" }))
			end
		end
		if role.Vehicle ~= "" then
			line(bottom, 2, "car", Vehicles.ById[role.Vehicle].Name, SOFT)
		end
		if role.MasteryGoal > 0 then
			local count = math.min(stats[role.MasteryMetric] or 0, role.MasteryGoal)
			local done = claimed[roleId] == true
			keep(ProgressBar.new({ Value = count / role.MasteryGoal, Color = COMPONENT.RoleBarColor, Height = COMPONENT.RoleBarHeight, Parent = bottom, LayoutOrder = 3 }))
			local foot = Make.frame({ Name = "Mastery", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 4 }, bottom)
			Make.list(foot, "H", Theme.Space.S, { VerticalAlignment = Enum.VerticalAlignment.Center })
			local progress = Make.label(
				if done then T.Mastered
					else Copy.named(T.Progress, { count = Format.number(count), goal = Format.number(role.MasteryGoal), metric = T.Metrics[role.MasteryMetric] }),
				{ Size = "Caption", Font = if done then "Heading" else "Body", Text = if done then "TextGood" else MUTED, On = FILL },
				{ TextTruncate = Enum.TextTruncate.AtEnd, LayoutOrder = 1 },
				foot
			)
			Make.flex(progress)
			Make.label(Pets.ById[role.MasteryPet].Name, { Size = "Caption", Font = "Heading", Text = LINE, On = FILL }, {
				TextXAlignment = Enum.TextXAlignment.Right,
				LayoutOrder = 2,
			}, foot)
		end

		local hit = Make.hit({ Name = "Hit", Size = UDim2.fromScale(1, 1), ZIndex = 2 }, root)
		Focus.attach(hit, "Medium")
		for _, connection in Motion.pressable(hit, scale) do
			table.insert(connections, connection)
		end
		table.insert(connections, hit.Activated:Connect(function()
			UiSound.play("click")
			task.spawn(choose, roleId)
		end))
		if mine or firstFocus == nil then
			firstFocus = hit
		end
		return root
	end

	local function render()
		for _, connection in connections do
			connection:Disconnect()
		end
		table.clear(connections)
		for _, object in owned do
			object:Destroy()
		end
		table.clear(owned)
		firstFocus = nil
		local current: string = StateController.get("Role") or Roles.Order[1]
		local stats = StateController.get("RoleStats") or {}
		local claimed = StateController.get("RoleMasteryClaimed") or {}
		local grid = instanceOwned(Make.frame({ Name = "Grid", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y }, body))
		local gap = Theme.Space.M
		local columns: number = if Layers.isSheet() then COMPONENT.RoleColumnsSheet else COMPONENT.RoleColumns
		local cell = math.floor((panel:contentWidth() - (columns - 1) * gap) / columns)
		Make.new("UIGridLayout", {
			CellSize = UDim2.fromOffset(cell, COMPONENT.RoleCardHeight),
			CellPadding = UDim2.fromOffset(gap, gap),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}, grid)
		for index, roleId in Roles.Order do
			roleCard(grid, index, roleId, current, stats, claimed)
		end
		-- On a wide screen every card shows at once, so the panel takes the grid's height; a phone sheet scrolls.
		if not Layers.isSheet() then
			local rows = math.ceil(#Roles.Order / columns)
			panel:fit(rows * COMPONENT.RoleCardHeight + (rows - 1) * gap)
		end
		refreshFooter()
	end

	render()
	local pending = false
	function later()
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
	for _, path in { { "Role" }, { "RoleStats" }, { "RoleMasteryClaimed" }, READY_PATH } do
		table.insert(unsubscribe, StateController.observe(path, later))
	end

	return {
		Panel = panel,
		FirstFocus = firstFocus,
		Destroy = function()
			running = false
			if timer then
				timer:Destroy()
			end
			for _, release in unsubscribe do
				release()
			end
			for _, connection in connections do
				connection:Disconnect()
			end
			for _, object in owned do
				object:Destroy()
			end
		end,
	}
end

return {
	Name = "Roles",
	build = build,
}

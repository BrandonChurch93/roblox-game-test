--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Format = require(Shared.Format)
local Formulas = require(Shared.Formulas)
local Net = require(Shared.Net)
local Callouts = require(Shared.Config.Callouts) :: any
local JobRules = require(Shared.Config.JobRules) :: any
local Jobs = require(Shared.Config.Jobs) :: any
local Roles = require(Shared.Config.Roles) :: any
local Text = require(Shared.Config.Text) :: any
local Vehicles = require(Shared.Config.Vehicles) :: any
local UI = script.Parent.Parent
local Glyph = require(UI.Glyph)
local Layers = require(UI.Layers)
local Make = require(UI.Make)
local Preview = require(UI.Preview)
local Theme = require(UI.Theme)
local Components = UI.Components
local Button = require(Components.Button)
local Chip = require(Components.Chip)
local Panel = require(Components.Panel)
local Controllers = UI.Parent.Controllers

local T = Text.JobsScreen
local C = Text.Calls
local COMPONENT = Theme.Component
local FILL = "Paper"
local LINE = "Ink"
local SOFT = "InkSoft"
local CURRENT = "Teal"
local STREAK = "Sun"
local CASH_MARK = "SunDeep"
local CASH_TEXT = "TextGood"
local JOB_PATH = { "Session", "Job" }
local CALL_STREAK_PATH = { "Session", "CallStreak" }
local PATROL = "patrol"
local TAB_JOBS = "Jobs"
local TAB_CALLS = "Calls"

type Owned = { Destroy: (any) -> () }

local function build(context: { close: () -> (), args: any })
	local StateController = require(Controllers.StateController) :: any
	local NotificationController = require(Controllers.NotificationController) :: any
	local UIController = require(Controllers.UIController) :: any

	local owned: { Owned } = {}
	local unsubscribe: { () -> () } = {}
	local pages: { [string]: Frame } = {}
	local busy = false
	local running = true
	local tab: string = if context.args and context.args.Tab == TAB_CALLS then TAB_CALLS else TAB_JOBS
	local firstFocus: GuiObject? = nil
	local hint: TextLabel

	local function keep<X>(object: X): X
		table.insert(owned, object :: any)
		return object
	end

	local function showTab(id: string)
		tab = id
		for name, page in pages do
			page.Visible = name == id
		end
		hint.Text = if id == TAB_CALLS then C.Hint else T.Hint
	end

	local panel
	panel = Panel.new({
		Title = T.Title,
		Glyph = "parcel",
		Name = "Jobs",
		Footer = true,
		Width = COMPONENT.JobsPanelWidth,
		Height = COMPONENT.JobsPanelHeight,
		Tabs = { { Id = TAB_JOBS, Text = T.Tab }, { Id = TAB_CALLS, Text = C.Tab } },
		SelectedTab = tab,
		OnTab = function(id: string)
			showTab(id)
			panel.Body.CanvasPosition = Vector2.zero
		end,
		OnClose = context.close,
	})
	local body = panel.Body
	Make.list(body, "V", 0)
	hint = Make.label(T.Hint, { Size = "Body", Font = "Body", Text = SOFT, On = FILL }, {
		Name = "Hint",
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		LayoutOrder = 1,
	}, panel.Footer)
	Make.flex(hint, Enum.UIFlexMode.Shrink)
	local rolesButton = Button.new({
		Text = Text.RolesScreen.Title,
		Glyph = "people",
		Variant = "ghost",
		Size = "Small",
		Parent = panel.Footer,
		LayoutOrder = 2,
		Name = "Roles",
		OnActivated = function()
			UIController.open("Roles")
		end,
	})

	local function reach(): number
		return StateController.get("Reach") or 1
	end

	local function multiplier(): number
		return StateController.get({ "Session", "Multiplier" }) or 1
	end

	local function seats(): number
		local row = Vehicles.ById[StateController.get({ "Vehicles", "Active" }) or ""]
		return if row then row.Seats else 0
	end

	local function need(jobId: string): string?
		if jobId == PATROL and StateController.get("Role") ~= PATROL then
			return T.Needs.Patrol
		elseif jobId == "taxi" and seats() < Jobs.taxi.MinSeats then
			return Copy.named(T.Needs.Seats, { seats = Copy.fillNumber(Jobs.taxi.MinSeats) })
		end
		return nil
	end

	local function act(jobId: string, quitting: boolean)
		if busy then
			return
		end
		busy = true
		local ok, reason
		if quitting then
			ok, reason = Net.request("QuitJob")
		else
			ok, reason = Net.request("StartJob", jobId)
		end
		busy = false
		if not ok and reason ~= Net.Reason.Busy and reason ~= Net.Reason.NotAllowed then
			NotificationController.toast(Preview.reason(reason), "bad")
		elseif ok and not quitting then
			context.close()
		end
	end

	local function badge(parent: Instance, glyphName: string, roleId: string)
		local size: number = COMPONENT.JobBadge
		local disc = Make.frame({
			Name = "Badge",
			Size = UDim2.fromOffset(size, size),
			BackgroundTransparency = 0,
			BackgroundColor3 = Theme.roleFill(roleId),
			LayoutOrder = 1,
		}, parent)
		Make.corner(disc, "Pill")
		Make.stroke(disc, "Regular", LINE)
		local mark = Glyph.new(glyphName, COMPONENT.GlyphSize.Large, Theme.roleText())
		mark.AnchorPoint = Vector2.new(0.5, 0.5)
		mark.Position = UDim2.fromScale(0.5, 0.5)
		mark.Parent = disc
	end

	local function payLine(parent: Instance, order: number, words: string)
		local row = Make.frame({ Name = "Pay", AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = order }, parent)
		Make.list(row, "H", Theme.Space.XS, { VerticalAlignment = Enum.VerticalAlignment.Center, HorizontalAlignment = Enum.HorizontalAlignment.Right })
		local coin = Glyph.new("coin", COMPONENT.GlyphSize.Small, Theme.color(CASH_MARK))
		coin.LayoutOrder = 1
		coin.Parent = row
		Make.label(words, { Size = "Label", Font = "Heading", Text = CASH_TEXT, On = FILL }, { LayoutOrder = 2 }, row)
	end

	local function row(parent: Instance, order: number, name: string, live: boolean): (Frame, Frame, Frame)
		local face = Make.fill(FILL, {
			Name = name,
			Size = UDim2.new(1, 0, 0, COMPONENT.JobRowHeight),
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = order,
		}, parent)
		Make.corner(face, "Medium")
		Make.stroke(face, if live then "Heavy" else "Regular", if live then CURRENT else LINE)
		Make.padding(face, Theme.Space.L, Theme.Space.M)
		Make.list(face, "H", Theme.Space.L, { VerticalAlignment = Enum.VerticalAlignment.Center })
		local middle = Make.frame({ Name = "Words", Size = UDim2.fromScale(0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2 }, face)
		Make.list(middle, "V", Theme.Space.XS)
		Make.flex(middle)
		local side = Make.frame({ Name = "Side", AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = 3 }, face)
		Make.list(side, "V", Theme.Space.S, { HorizontalAlignment = Enum.HorizontalAlignment.Right })
		return face, middle, side
	end

	local function words(parent: Instance, title: string, line: string)
		Make.label(title, { Size = "Title", Font = "Heading", Text = LINE, On = FILL }, {
			Name = "Name",
			TextTruncate = Enum.TextTruncate.AtEnd,
			LayoutOrder = 1,
		}, parent)
		Make.label(line, { Size = "Body", Font = "Body", Text = SOFT, On = FILL }, {
			Name = "About",
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			TextWrapped = true,
			LayoutOrder = 2,
		}, parent)
	end

	local function jobsPage(page: Frame)
		local current = StateController.get(JOB_PATH)
		local active: string? = if type(current) == "table" then current.Id else nil
		local role: string? = StateController.get("Role")
		for index, jobId in JobRules.Order do
			local job = Jobs[jobId]
			local mine = active == jobId
			local face, middle, side = row(page, index, jobId, mine)
			badge(face, JobRules.Glyphs[jobId], JobRules.Colors[jobId])
			words(middle, job.Name, T.About[jobId])
			local streak = if mine then current.Streak or 0 else 0
			local amount = Formulas.jobPay(jobId, reach(), 0, Formulas.jobStreakBonus(jobId, streak), Formulas.roleJobBonus(role, jobId), multiplier())
			payLine(side, 1, Copy.named(if jobId == PATROL then T.PayCheckpoint else T.Pay, { amount = Format.cash(amount) }))
			local actions = Make.frame({ Name = "Actions", AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = 2 }, side)
			Make.list(actions, "H", Theme.Space.S, { VerticalAlignment = Enum.VerticalAlignment.Center })
			if mine and streak > 0 then
				keep(Chip.new({ Text = Copy.named(T.Streak, { count = Copy.fillNumber(streak) }), Fill = STREAK, Size = "Small", Parent = actions, LayoutOrder = 1, Name = "Streak" }))
			end
			local blocked = if mine then nil else need(jobId)
			if blocked then
				Make.label(blocked, { Size = "Caption", Font = "Body", Text = SOFT, On = FILL }, { Name = "Needs", LayoutOrder = 2 }, actions)
			end
			local button = keep(Button.new({
				Text = if mine then T.Quit else T.Start,
				Variant = if mine then "ghost" else "primary",
				Size = "Small",
				Disabled = blocked ~= nil or (active ~= nil and not mine),
				Parent = actions,
				LayoutOrder = 3,
				Name = "Action",
				OnActivated = function()
					task.spawn(act, jobId, mine)
				end,
				OnRefused = function()
					NotificationController.toast(blocked or Text.Jobs.OneJob, "bad")
				end,
			}))
			if mine or (firstFocus == nil and not blocked) then
				firstFocus = button.Instance
			end
		end
	end

	local function callsPage(page: Frame)
		local role: string? = StateController.get("Role")
		for index, kindId in Callouts.Order do
			local kind = Callouts.Kinds[kindId]
			local face, middle, side = row(page, index, kindId, role == kind.Role)
			badge(face, kind.Glyph, kind.Role)
			words(middle, kind.Name, Copy.named(C.ForRole, { role = Roles.ById[kind.Role].Name }))
			local streak = if role == kind.Role then StateController.get(CALL_STREAK_PATH) or 0 else 0
			local amount = Formulas.callPay(kindId, reach(), 0, Formulas.callStreakBonus(streak), multiplier())
			payLine(side, 1, Copy.named(C.PayLine, { amount = Format.cash(amount) }))
			if streak > 0 then
				keep(Chip.new({ Text = Copy.named(C.Streak, { count = Copy.fillNumber(streak) }), Fill = STREAK, Size = "Small", Parent = side, LayoutOrder = 2, Name = "Streak" }))
			end
		end
	end

	local function render()
		for _, object in owned do
			object:Destroy()
		end
		table.clear(owned)
		for _, page in pages do
			page:Destroy()
		end
		table.clear(pages)
		firstFocus = nil
		local gap = Theme.Space.M
		for order, id in { TAB_JOBS, TAB_CALLS } do
			local page = Make.frame({ Name = id, Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order }, body)
			Make.list(page, "V", gap)
			pages[id] = page
		end
		jobsPage(pages[TAB_JOBS])
		callsPage(pages[TAB_CALLS])
		showTab(tab)
		if not Layers.isSheet() then
			local rows = #JobRules.Order
			panel:fit(rows * COMPONENT.JobRowHeight + (rows - 1) * gap)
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
	for _, path in { JOB_PATH, { "Role" }, { "Reach" }, { "Session", "Multiplier" }, { "Vehicles", "Active" }, CALL_STREAK_PATH } do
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
			rolesButton:Destroy()
		end,
	}
end

return {
	Name = "Jobs",
	build = build,
}

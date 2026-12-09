--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Format = require(Shared.Format)
local Eggs = require(Shared.Config.Eggs) :: any
local Text = require(Shared.Config.Text) :: any
local UI = script.Parent
local Layers = require(UI.Layers)
local Make = require(UI.Make)
local Preview = require(UI.Preview)
local Theme = require(UI.Theme)
local Components = UI.Components
local OddsTable = require(Components.OddsTable)
local Panel = require(Components.Panel)
local Viewport3D = require(Components.Viewport3D)
local Controllers = UI.Parent.Controllers

local T = Text.EggsScreen
local COMPONENT = Theme.Component
local FILL = "Paper"
local WELL = "Sand"

local EggOddsSheet = {}

export type Props = {
	EggId: string,
	Details: any,
	-- Fills the footer and returns what to destroy with the sheet; with none the sheet has no footer.
	Footer: ((footer: Frame) -> { { Destroy: (any) -> () } })?,
	OnClosed: (() -> ())?,
}

local function percent(value: number): string
	return Format.percent(value) .. "%"
end

function EggOddsSheet.open(props: Props)
	local UIController = require(Controllers.UIController) :: any
	local eggId = props.EggId
	local details = props.Details
	local sheet = Panel.new({
		Title = Copy.named(T.DetailsTitle, { egg = Eggs.ById[eggId].Name }),
		Glyph = "info",
		Name = "Details",
		Footer = props.Footer ~= nil,
		Back = true,
		-- Over the screen (phones) the sheet covers it whole: a narrower one let clipped text show at both sides.
		Width = if Layers.isSheet() then COMPONENT.EggsPanelWidth else COMPONENT.SheetWidth,
		Height = COMPONENT.EggsPanelHeight,
		OnClose = UIController.closeSheet,
	})
	Make.list(sheet.Body, "V", Theme.Space.M)
	-- A taller well left the desktop list ending exactly on a row edge, so it read as complete with pets still below.
	local previewSize: number = COMPONENT.RingSize.Medium
	local lead = Make.frame({ Name = "Lead", Size = UDim2.new(1, 0, 0, previewSize), LayoutOrder = -1 }, sheet.Body)
	Make.list(lead, "H", Theme.Space.L)
	local leadWell = Make.fill(WELL, { Size = UDim2.fromOffset(previewSize, previewSize), LayoutOrder = 1 }, lead)
	Make.corner(leadWell, "Medium")
	Preview.eggStage(leadWell, eggId, "Medium")
	local leadEgg = Viewport3D.new({ Model = Preview.egg(eggId), Fallback = "egg", FallbackOn = WELL, Turning = true, Parent = leadWell })
	local leadLine = Make.label(T.DetailsLead, { Size = "Label", Font = "Heading", Text = "Ink", On = FILL }, {
		AutomaticSize = Enum.AutomaticSize.None,
		Size = UDim2.new(1, -previewSize - Theme.Space.L, 1, 0),
		TextWrapped = true,
		LayoutOrder = 2,
	}, lead)
	leadLine.TextXAlignment = Enum.TextXAlignment.Left
	local rows = {}
	for _, entry in details.Rows do
		table.insert(rows, {
			Name = Preview.petName(entry.Pet),
			Rarity = Preview.rarity(entry.Pet),
			Chance = percent(entry.Percent),
			Model = Preview.pet(entry.Pet, "Normal", "Regular"),
		})
	end
	local finishes, sizes = {}, {}
	for _, entry in details.Finish do
		table.insert(finishes, { Name = entry.Id, Chance = percent(entry.Percent) })
	end
	for _, entry in details.Size do
		table.insert(sizes, { Name = entry.Id, Chance = percent(entry.Percent) })
	end
	local odds = OddsTable.new({
		Rows = rows,
		Finish = finishes,
		Size = sizes,
		Luck = if details.Luck > 1 then Copy.fillNumber(details.Luck) else nil,
		Note = if details.PetOddsFixed then T.NoteFixed else nil,
		Parent = sheet.Body,
	})
	local extras = if props.Footer then props.Footer(sheet.Footer) else {}
	UIController.openSheet(sheet, function()
		if props.OnClosed then
			props.OnClosed()
		end
		task.delay(Theme.Motion.Slow, function()
			odds:Destroy()
			leadEgg:Destroy()
			for _, object in extras do
				object:Destroy()
			end
		end)
	end)
end

return EggOddsSheet

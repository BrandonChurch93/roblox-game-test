--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Text = require(Shared.Config.Text) :: any
local UI = script.Parent.Parent
local Make = require(UI.Make)
local Theme = require(UI.Theme)
local Chip = require(script.Parent.Chip)

local OddsTable = {}
OddsTable.__index = OddsTable

export type Row = { Name: string, Rarity: string, Chance: string }
export type Entry = { Name: string, Chance: string }
export type Props = {
	Rows: { Row },
	Finish: { Entry }?,
	Size: { Entry }?,
	Luck: string?,
	Note: string?,
	Parent: Instance?,
	LayoutOrder: number?,
}

local COMPONENT = Theme.Component
local FILL = "Paper"
local BAND = "Sand"
local SEPARATOR = "   "

local function entries(list: { Entry }): string
	local parts = {}
	for _, entry in list do
		table.insert(parts, Copy.named(Text.Odds.Entry, { name = entry.Name, chance = entry.Chance }))
	end
	return table.concat(parts, SEPARATOR)
end

local function section(parent: Instance, heading: string, list: { Entry }, order: number)
	local block = Make.frame({ Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order }, parent)
	Make.list(block, "V", Theme.Space.XS)
	Make.label(heading, { Size = "Body", Font = "Heading", Text = "Ink", On = FILL }, { LayoutOrder = 1 }, block)
	Make.label(entries(list), { Size = "Body", Font = "Body", Text = "InkSoft", On = FILL }, {
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		TextWrapped = true,
		LayoutOrder = 2,
	}, block)
end

function OddsTable.new(props: Props)
	local root = Make.frame({
		Name = "OddsTable",
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = props.LayoutOrder or 0,
	})
	Make.list(root, "V", Theme.Space.M)

	if props.Luck then
		Chip.new({
			Text = Copy.named(Text.Odds.LuckNow, { luck = props.Luck }),
			Fill = "VioletDeep",
			Size = "Medium",
			Parent = root,
			LayoutOrder = 1,
			Name = "Luck",
		})
	end

	local rows = Make.frame({ Name = "Rows", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2 }, root)
	Make.list(rows, "V", 0)
	local rowHeight: number = COMPONENT.OddsRowHeight
	local barWidth: number = COMPONENT.OddsBarWidth
	for index, row in props.Rows do
		local banded = index % 2 == 1
		local fill = if banded then BAND else FILL
		local line = Make.fill(fill, {
			Name = row.Name,
			Size = UDim2.new(1, 0, 0, rowHeight),
			BackgroundTransparency = if banded then 0 else 1,
			LayoutOrder = index,
		}, rows)
		Make.corner(line, "Small")
		Make.padding(line, Theme.Space.M, 0, Theme.Space.L, 0)
		Make.list(line, "H", Theme.Space.M)
		local bar = Make.new("Frame", {
			Name = "Rarity",
			Size = UDim2.new(0, barWidth, 1, -2 * Theme.Space.S),
			BackgroundColor3 = Theme.rarityFill(row.Rarity),
			BorderSizePixel = 0,
			LayoutOrder = 1,
		}, line)
		Make.corner(bar, "Pill")
		local names = Make.frame({ Size = UDim2.fromScale(0, 1), LayoutOrder = 2 }, line)
		Make.flex(names)
		Make.list(names, "V", 0, { VerticalAlignment = Enum.VerticalAlignment.Center })
		Make.label(row.Name, { Size = "Label", Font = "Heading", Text = "Ink", On = fill }, {
			AutomaticSize = Enum.AutomaticSize.Y,
			Size = UDim2.fromScale(1, 0),
			TextTruncate = Enum.TextTruncate.AtEnd,
			LayoutOrder = 1,
		}, names)
		Make.label(row.Rarity, { Size = "Caption", Font = "Body", Text = "InkSoft", On = fill }, { LayoutOrder = 2 }, names)
		Make.label(row.Chance, { Size = "Title", Font = "Numbers", Text = "Ink", On = fill }, {
			TextXAlignment = Enum.TextXAlignment.Right,
			LayoutOrder = 3,
		}, line)
	end

	if props.Finish and #props.Finish > 0 then
		section(root, Text.Odds.Finish, props.Finish, 3)
	end
	if props.Size and #props.Size > 0 then
		section(root, Text.Odds.Size, props.Size, 4)
	end
	local notes = Make.frame({ Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 5 }, root)
	Make.list(notes, "V", 0)
	if props.Note then
		Make.label(props.Note, { Size = "Caption", Font = "Body", Text = "TextMuted", On = FILL }, {
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			TextWrapped = true,
			LayoutOrder = 1,
		}, notes)
	end
	Make.label(Text.Odds.Rounded, { Size = "Caption", Font = "Body", Text = "TextMuted", On = FILL }, { LayoutOrder = 2 }, notes)

	local self = setmetatable({ Instance = root }, OddsTable)
	root.Parent = props.Parent
	return self
end

export type OddsTable = typeof(OddsTable.new({ Rows = {} }))

function OddsTable.Destroy(self: OddsTable)
	self.Instance:Destroy()
end

return OddsTable

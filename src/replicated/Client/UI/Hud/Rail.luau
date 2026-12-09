--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Text = require(Shared.Config.Text) :: any
local UI = script.Parent.Parent
local Make = require(UI.Make)
local Theme = require(UI.Theme)
local Badge = require(UI.Components.Badge)
local IconButton = require(UI.Components.IconButton)
local Tooltip = require(UI.Components.Tooltip)

local Rail = {}
Rail.__index = Rail

export type Props = { Parent: Instance?, OnActivated: (name: string) -> () }

type Entry = { Button: IconButton.IconButton, Badge: Badge.Badge, Detach: () -> () }

local HUD = Theme.Hud
local ITEMS = {
	{ Name = "Menu", Glyph = "grid", Fill = "Paper" },
	{ Name = "Pets", Glyph = "paw", Fill = "Paper" },
	{ Name = "Garage", Glyph = "car", Fill = "Paper" },
	{ Name = "Quests", Glyph = "scroll", Fill = "Paper" },
	{ Name = "Shop", Glyph = "cart", Fill = "Sun" },
}

function Rail.new(props: Props)
	local root = Make.frame({ Name = "Rail", AutomaticSize = Enum.AutomaticSize.XY })
	Make.list(root, "H", HUD.RailGap)
	local entries: { [string]: Entry } = {}
	for index, item in ITEMS do
		local button = IconButton.new({
			Glyph = item.Glyph,
			Fill = item.Fill,
			Name = item.Name,
			Parent = root,
			LayoutOrder = index,
			OnActivated = function()
				props.OnActivated(item.Name)
			end,
		})
		local badge = Badge.new({ Count = 0, Parent = button.Instance })
		local detach = Tooltip.attach(button.Hit, Text.Hud.Rail[item.Name])
		entries[item.Name] = { Button = button, Badge = badge, Detach = detach }
	end
	local self = setmetatable({ Instance = root, _entries = entries }, Rail)
	root.Parent = props.Parent
	return self
end

export type Rail = typeof(Rail.new({ OnActivated = function() end }))

function Rail.width(): number
	return #ITEMS * Theme.Component.IconButtonSize + (#ITEMS - 1) * HUD.RailGap
end

function Rail.setBadge(self: Rail, name: string, count: number?, dot: boolean?)
	local entry = self._entries[name]
	if not entry then
		error("Rail: no button named " .. tostring(name), 2)
	end
	if dot then
		entry.Badge:set(nil)
	else
		entry.Badge:set(count or 0)
	end
end

function Rail.setWord(self: Rail, name: string, word: string?)
	local entry = self._entries[name]
	if not entry then
		error("Rail: no button named " .. tostring(name), 2)
	end
	entry.Badge:setWord(word)
end

-- Mirrored, the row runs the other way so the Shop stays at the outer edge on either side.
function Rail.setMirrored(self: Rail, mirrored: boolean)
	for index, item in ITEMS do
		self._entries[item.Name].Button.Instance.LayoutOrder = if mirrored then #ITEMS + 1 - index else index
	end
end

function Rail.pulse(self: Rail, name: string)
	local entry = self._entries[name]
	if entry then
		entry.Button:pulse()
	end
end

function Rail.hits(self: Rail): { GuiButton }
	local hits: { GuiButton } = {}
	for _, item in ITEMS do
		table.insert(hits, self._entries[item.Name].Button.Hit)
	end
	return hits
end

function Rail.Destroy(self: Rail)
	for _, entry in self._entries do
		entry.Detach()
		entry.Badge:Destroy()
		entry.Button:Destroy()
	end
	self.Instance:Destroy()
end

return Rail

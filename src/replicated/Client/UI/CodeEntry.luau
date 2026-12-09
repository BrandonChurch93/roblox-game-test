--!strict
-- No toast on refusal here: the server sends its own notice for an unknown or used code.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Net = require(Shared.Net)
local Game = require(Shared.Config.Game) :: any
local Text = require(Shared.Config.Text) :: any
local Make = require(script.Parent.Make)
local Theme = require(script.Parent.Theme)
local Button = require(script.Parent.Components.Button)

local CodeEntry = {}
CodeEntry.__index = CodeEntry

export type Props = { Parent: Instance?, LayoutOrder: number?, Text: string? }

local T = Text.RewardsScreen
local COMPONENT = Theme.Component
local FILL = "Paper"

function CodeEntry.new(props: Props)
	local row = Make.frame({ Name = "CodeEntry", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = props.LayoutOrder or 0 })
	Make.list(row, "H", Theme.Space.S, { VerticalAlignment = Enum.VerticalAlignment.Center })
	local box = Make.new("TextBox", {
		Name = "Code",
		Size = UDim2.new(0, COMPONENT.RewardCodeWidth, 0, COMPONENT.ButtonHeight.Small),
		BackgroundColor3 = Theme.color(FILL),
		BorderSizePixel = 0,
		ClearTextOnFocus = false,
		Text = props.Text or "",
		PlaceholderText = T.CodePlaceholder,
		PlaceholderColor3 = Theme.text("TextMuted", FILL),
		TextColor3 = Theme.text("Ink", FILL),
		FontFace = Theme.font("Heading"),
		TextSize = Theme.Size.Label,
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = 1,
	}, row)
	Make.flex(box)
	Make.corner(box, "Small")
	Make.stroke(box, "Regular", "Ink")
	Make.padding(box, Theme.Space.M, 0)
	local connections: { RBXScriptConnection } = {}
	local busy = false
	table.insert(connections, box:GetPropertyChangedSignal("Text"):Connect(function()
		if #box.Text > Game.Net.CodeMaxLength then
			box.Text = string.sub(box.Text, 1, Game.Net.CodeMaxLength)
		end
	end))
	local function redeem()
		local code = box.Text
		if code == "" or busy then
			return
		end
		busy = true
		task.spawn(function()
			local ok = Net.request("RedeemCode", code)
			busy = false
			if ok and box.Parent then
				box.Text = ""
			end
		end)
	end
	table.insert(connections, box.FocusLost:Connect(function(enter: boolean)
		if enter then
			redeem()
		end
	end))
	local button = Button.new({ Text = T.Redeem, Variant = "primary", Size = "Small", Parent = row, LayoutOrder = 2, Name = "Redeem", OnActivated = redeem })
	local self = setmetatable({ Instance = row, Box = box, _button = button, _connections = connections }, CodeEntry)
	row.Parent = props.Parent
	return self
end

export type CodeEntry = typeof(CodeEntry.new({}))

function CodeEntry.text(self: CodeEntry): string
	return self.Box.Text
end

function CodeEntry.Destroy(self: CodeEntry)
	for _, connection in self._connections do
		connection:Disconnect()
	end
	self._button:Destroy()
	self.Instance:Destroy()
end

return CodeEntry

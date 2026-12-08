--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Physics = require(Shared.Config.VehiclePhysics) :: any
local Types = require(Shared.Types)
local VehicleTune = require(Shared.VehicleTune)
local UI = script.Parent
local Make = require(UI.Make)
local Theme = require(UI.Theme)
local Chip = require(UI.Components.Chip)
local Viewport3D = require(UI.Components.Viewport3D)

local CarStage = {}
CarStage.__index = CarStage

export type Props = {
	Id: string,
	Size: UDim2,
	Turning: boolean?,
	Fill: number?,
	Label: string?,
	Glyph: string?,
	ChipFill: string?,
	ChipInset: number?,
	ChipName: string?,
	Look: Types.VehicleLook?,
	Parent: Instance?,
	LayoutOrder: number?,
	Name: string?,
}

local COMPONENT = Theme.Component
local CHIP_FILL = "Paper"

local function template(id: string): Model?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local library = assets and assets:FindFirstChild(Physics.Folders.Library)
	local found = library and library:FindFirstChild(id)
	return if found and found:IsA("Model") then found else nil
end

-- A pale wall over a sand floor gives the car a studio to stand in; a flat fill read as an empty box (G9.6 round 1).
function CarStage.new(props: Props)
	local tone = COMPONENT.DealerStageFill
	local frame = Make.fill(tone, {
		Name = props.Name or "Stage",
		Size = props.Size,
		LayoutOrder = props.LayoutOrder or 0,
		ClipsDescendants = true,
	})
	Make.corner(frame, "Medium")
	local wall, floor = Theme.color(COMPONENT.DealerStageWall), Theme.color(tone)
	local horizon = COMPONENT.DealerStageHorizon
	frame.BackgroundColor3 = Theme.color(CHIP_FILL)
	Make.new("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, wall),
			ColorSequenceKeypoint.new(horizon.From, wall),
			ColorSequenceKeypoint.new(horizon.To, floor),
			ColorSequenceKeypoint.new(1, floor),
		}),
	}, frame)
	local model = template(props.Id)
	local clone = if model then model:Clone() else nil
	if clone and props.Look then
		VehicleTune.apply(clone, props.Id, props.Look)
	end
	local viewport = Viewport3D.new({
		Model = clone,
		Turning = props.Turning,
		Fill = props.Fill or COMPONENT.DealerViewportFill,
		Fallback = "car",
		FallbackOn = tone,
		Parent = frame,
	})
	viewport.Instance.ZIndex = 1
	viewport.Instance.Ambient = Theme.color(COMPONENT.DealerViewportAmbient)
	local chip: Chip.Chip? = nil
	if props.Label then
		local made = Chip.new({ Text = props.Label, Glyph = props.Glyph, Fill = props.ChipFill or CHIP_FILL, Parent = frame, Name = props.ChipName or "Class" })
		local inset = props.ChipInset or Theme.Space.M
		made.Instance.Position = UDim2.fromOffset(inset, inset)
		made.Instance.ZIndex = 2
		chip = made
	end
	frame.Parent = props.Parent
	return setmetatable({ Instance = frame, _viewport = viewport, _chip = chip, _id = props.Id }, CarStage)
end

-- Shows the car in another look; the Tune screen calls it on every pick so the car updates live.
function CarStage.setLook(self: any, look: Types.VehicleLook?)
	local model = template(self._id)
	if not model then
		return
	end
	local clone = model:Clone()
	VehicleTune.apply(clone, self._id, look)
	self._viewport:setModel(clone)
end

export type CarStage = typeof(CarStage.new({ Id = "", Size = UDim2.new() }))

function CarStage.Destroy(self: CarStage)
	if self._chip then
		self._chip:Destroy()
	end
	self._viewport:Destroy()
	self.Instance:Destroy()
end

return CarStage

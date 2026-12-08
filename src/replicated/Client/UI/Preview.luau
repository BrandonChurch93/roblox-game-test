--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Formulas = require(Shared.Formulas)
local PetLook = require(Shared.PetLook)
local EggBuild = require(Shared.Config.EggBuild) :: any
local PetBuild = require(Shared.Config.PetBuild) :: any
local Pets = require(Shared.Config.Pets) :: any
local Rarities = require(Shared.Config.Rarities) :: any
local Text = require(Shared.Config.Text) :: any
local Eggs = require(Shared.Config.Eggs) :: any
local Make = require(script.Parent.Make)
local Theme = require(script.Parent.Theme)

local Preview = {}

local EFFECT_CLASSES = { "ParticleEmitter", "Light", "Beam", "Trail", "Sparkles", "BillboardGui" }

local function template(folderName: string, id: string): Model?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local folder = assets and assets:FindFirstChild(folderName)
	local found = folder and folder:FindFirstChild(id)
	return if found and found:IsA("Model") then found else nil
end

-- A ViewportFrame draws no particles or lights, and the rarity rings and pillars are world marks, so a preview keeps only the body.
local function bodyOnly(model: Model)
	for _, item in model:GetDescendants() do
		local isEffect = false
		for _, className in EFFECT_CLASSES do
			if item:IsA(className) then
				isEffect = true
				break
			end
		end
		if isEffect or (item:IsA("BasePart") and item:GetAttribute("Fx") ~= nil) then
			item:Destroy()
		end
	end
end

function Preview.pet(id: string, finish: string?, size: string?): Model?
	local source = template(PetBuild.Folder, id)
	if not source then
		return nil
	end
	local model = source:Clone()
	PetLook.apply(model, finish or "Normal", size or "Regular")
	bodyOnly(model)
	return model
end

function Preview.egg(id: string): Model?
	local source = template(EggBuild.Folder, id)
	if not source then
		return nil
	end
	local model = source:Clone()
	bodyOnly(model)
	return model
end

-- One Sand stage under every kind looked generic and lost the pale Pond Egg: a light wash of the kind's color sets each apart.
function Preview.eggStage(well: Frame, eggId: string, corner: string)
	local tint = Theme.Component.EggStage[Eggs.ById[eggId].Kind]
	if tint then
		local wash = Make.fill(tint, { Name = "Stage", Size = UDim2.fromScale(1, 1), BackgroundTransparency = Theme.Component.EggStageTint, ZIndex = 0 }, well)
		Make.corner(wash, corner)
	end
end

function Preview.petName(id: string): string
	local row = Pets.ById[id]
	return if row then row.Name else id
end

function Preview.rarity(id: string): string
	local row = Pets.ById[id]
	return if row then row.Rarity else Rarities.Order[1]
end

function Preview.rarityOrder(id: string): number
	return Rarities.ById[Preview.rarity(id)].Order
end

function Preview.income(record: any, reach: number, multiplier: number): number
	local onShowcase = record.Slot ~= nil and record.Slot.Kind == "showcase"
	return Formulas.petIncome(record.Id, reach, record.Finish, record.Size, record.Auras or {}, onShowcase) * multiplier
end

function Preview.reason(reason: any): string
	return Text.Reasons[reason] or Text.Reasons.failed
end

return Preview

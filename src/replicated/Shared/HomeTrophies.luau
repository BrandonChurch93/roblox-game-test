--!strict
local HomeTrophies = {}

export type State = "Empty" | "Started" | "Complete"
export type Look = { Color: string, Material: string, Transparency: number }

HomeTrophies.CUP = "TrophyCup"
HomeTrophies.HANDLES = "TrophyHandles"
HomeTrophies.PAGE = "Page"

function HomeTrophies.state(found: number, total: number): State
	if total <= 0 or found <= 0 then
		return "Empty"
	end
	return if found >= total then "Complete" else "Started"
end

-- A resident has no Index: their wall grows with their home tier.
function HomeTrophies.resident(tier: number, pages: number, perTier: number): { State }
	local complete = math.min(math.floor(tier * perTier), pages)
	local states: { State } = {}
	for page = 1, pages do
		states[page] = if page <= complete then "Complete" elseif page == complete + 1 then "Started" else "Empty"
	end
	return states
end

-- `states[n]` is the look of the cup whose `Page` attribute is n; a cup past the list stays empty.
function HomeTrophies.apply(home: Instance, states: { State }, looks: { [string]: Look })
	for _, item in home:GetDescendants() do
		if item:IsA("BasePart") and (item.Name == HomeTrophies.CUP or item.Name == HomeTrophies.HANDLES) then
			local page = item:GetAttribute(HomeTrophies.PAGE)
			local state: State = if type(page) == "number" and states[page] then states[page] else "Empty"
			local look = looks[state]
			item.Color = Color3.fromHex(look.Color)
			item.Material = (Enum.Material :: any)[look.Material]
			item.Transparency = look.Transparency
		end
	end
end

function HomeTrophies.count(home: Instance): number
	local count = 0
	for _, item in home:GetDescendants() do
		if item:IsA("BasePart") and item.Name == HomeTrophies.CUP then
			count += 1
		end
	end
	return count
end

return HomeTrophies

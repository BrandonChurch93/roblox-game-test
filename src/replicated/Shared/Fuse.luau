--!strict
local Config = script.Parent:WaitForChild("Config")
local Finishes = require(Config.Finishes) :: any
local Types = require(script.Parent.Types)

local Fuse = {}

export type Refusal = "count" | "mismatch" | "top" | "favorite" | "bonded"

local PAID_STRENGTH: { [string]: number } = { none = 0, luck = 1, egg = 2 }

Fuse.Origin = "fused"

function Fuse.nextFinish(finish: string): string?
	for index, row in Finishes.Finishes do
		if row.Id == finish then
			local after = Finishes.Finishes[index + 1]
			return if after then after.Id else nil
		end
	end
	return nil
end

function Fuse.strongestPaid(records: { Types.PetRecord }): Types.PaidMark
	local best: Types.PaidMark = "none"
	for _, record in records do
		if (PAID_STRENGTH[record.Paid] or 0) > PAID_STRENGTH[best] then
			best = record.Paid
		end
	end
	return best
end

-- Bonded and favorite come before a mismatch, so the player hears the reason they can fix.
function Fuse.check(records: { Types.PetRecord }): Refusal?
	if #records ~= Finishes.FuseCount then
		return "count"
	end
	for _, record in records do
		if record.Bonded then
			return "bonded"
		end
		if record.Favorite then
			return "favorite"
		end
	end
	local first = records[1]
	for _, record in records do
		if record.Id ~= first.Id or record.Finish ~= first.Finish or record.Size ~= first.Size then
			return "mismatch"
		end
	end
	if not Fuse.nextFinish(first.Finish) then
		return "top"
	end
	return nil
end

function Fuse.result(records: { Types.PetRecord }, now: number): Types.PetRecord
	local first = records[1]
	return {
		Id = first.Id,
		Finish = Fuse.nextFinish(first.Finish) :: string,
		Size = first.Size,
		Auras = {},
		Favorite = false,
		Bonded = false,
		Paid = Fuse.strongestPaid(records),
		Origin = Fuse.Origin,
		HatchedAt = now,
		Slot = nil,
	}
end

return Fuse

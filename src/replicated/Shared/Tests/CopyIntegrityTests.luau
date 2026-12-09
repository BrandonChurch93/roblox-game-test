--!strict
local Shared = script.Parent.Parent
local Config = Shared.Config
local Copy = require(Shared.Copy)
local Runner = require(script.Parent.Runner)
local Badges = require(Config.Badges) :: any
local Events = require(Config.Events) :: any
local Monetization = require(Config.Monetization) :: any
local Quests = require(Config.Quests) :: any
local Roles = require(Config.Roles) :: any

type Entry = { where: string, row: any, fields: { string } }

local QUEST_PLACEHOLDER = "{n}"

local function entries(): { Entry }
	local list: { Entry } = {}
	for _, pass in Monetization.Passes do
		table.insert(list, { where = "Passes." .. pass.Id, row = pass, fields = { "Name", "Description" } })
	end
	for _, product in Monetization.Products do
		table.insert(list, { where = "Products." .. product.Id, row = product, fields = { "Name", "Description" } })
	end
	for _, badge in Badges.List do
		table.insert(list, { where = "Badges." .. badge.Id, row = badge, fields = { "Description" } })
	end
	for _, roleId in Roles.Order do
		table.insert(list, { where = "Roles." .. roleId, row = Roles.ById[roleId], fields = { "PerkText" } })
	end
	for _, weather in Events.Weather do
		table.insert(list, { where = "Weather." .. weather.Id, row = weather, fields = { "Effect" } })
	end
	for _, event in Events.CityEvents do
		table.insert(list, { where = "CityEvents." .. event.Id, row = event, fields = { "Summary" } })
	end
	table.insert(list, { where = "Subscription", row = Monetization.Subscription, fields = { "Benefits" } })
	return list
end

local function texts(entry: Entry): { string }
	local found = {}
	for _, field in entry.fields do
		local value = entry.row[field]
		if type(value) == "string" then
			table.insert(found, value)
		elseif type(value) == "table" then
			for _, line in value do
				table.insert(found, line)
			end
		else
			error(entry.where .. "." .. field .. " is missing", 0)
		end
	end
	return found
end

return function(t: Runner.Context)
	local all = entries()

	t.describe("Copy integrity", function()
		t.test("the listed fields exist on every row", function()
			local lines = 0
			for _, entry in all do
				lines += #texts(entry)
			end
			t.expect(lines > #all).truthy()
		end)

		t.test("no digit is typed in a line of copy", function()
			for _, entry in all do
				for _, text in texts(entry) do
					if string.find(text, "%d") then
						error(entry.where .. ": a digit is typed in " .. text, 0)
					end
				end
			end
		end)

		t.test("every placeholder has a Fill entry", function()
			for _, entry in all do
				local fill = entry.row.Fill or {}
				for _, text in texts(entry) do
					for _, name in Copy.placeholders(text) do
						if fill[name] == nil then
							error(entry.where .. ": {" .. name .. "} has no Fill entry", 0)
						end
					end
				end
			end
		end)

		t.test("every Fill entry is used", function()
			for _, entry in all do
				local used: { [string]: boolean } = {}
				for _, text in texts(entry) do
					for _, name in Copy.placeholders(text) do
						used[name] = true
					end
				end
				for name in entry.row.Fill or {} do
					if not used[name] then
						error(entry.where .. ": Fill entry " .. name .. " is never used", 0)
					end
				end
			end
		end)

		t.test("every From path resolves to a number and fills cleanly", function()
			for _, entry in all do
				for name, fillEntry in entry.row.Fill or {} do
					local value = Copy.resolve(fillEntry.From, entry.row)
					if type(value) ~= "number" then
						error(entry.where .. ": " .. name .. " resolves to a " .. type(value), 0)
					end
					Copy.convert(value, fillEntry.As)
				end
				for _, text in texts(entry) do
					local filled = Copy.fill(text, entry.row.Fill, entry.row)
					if string.find(filled, "[{}]") then
						error(entry.where .. ": a placeholder is left in " .. filled, 0)
					end
				end
			end
		end)

		t.test("quest text holds {n} and no digit", function()
			for _, list in { Quests.Daily, Quests.Weekly } do
				for _, quest in list do
					if not string.find(quest.Text, QUEST_PLACEHOLDER, 1, true) then
						error(quest.Id .. ": no {n} in " .. quest.Text, 0)
					end
					if string.find(quest.Text, "%d") then
						error(quest.Id .. ": a digit is typed in " .. quest.Text, 0)
					end
					if quest.TextOne and string.find(quest.TextOne, "[%d{}]") then
						error(quest.Id .. ": TextOne holds a digit or a placeholder: " .. quest.TextOne, 0)
					end
					for _, target in quest.Targets do
						if target == 1 and not quest.TextOne then
							error(quest.Id .. ": a target of one needs TextOne", 0)
						end
						local filled = Copy.quest(quest.Text, target, quest.TextOne)
						if string.find(filled, "[{}]") then
							error(quest.Id .. ": a placeholder is left in " .. filled, 0)
						end
					end
				end
			end
		end)
	end)
end

--!strict
local Shared = script.Parent.Parent
local Config = Shared.Config
local Runner = require(script.Parent.Runner)
local Expect = require(script.Parent.ExpectAddendum01) :: any
local Callouts = require(Config.Callouts) :: any
local Game = require(Config.Game) :: any
local Pets = require(Config.Pets) :: any
local Quests = require(Config.Quests) :: any
local Races = require(Config.Races) :: any
local Roles = require(Config.Roles) :: any
local Titles = require(Config.Titles) :: any
local Vehicles = require(Config.Vehicles) :: any
local World = require(Config.World) :: any

type Line = { where: string, text: string }

local NUMBER_TOLERANCE = 1e-9
local RULES = Game.CopyRules
local NEW_QUESTS = { Daily = "d_calls", Weekly = "w_calls" }
local NEW_TITLES = { "fire_chief", "sneak_catcher", "pet_finder" }
local CONTAINS_COPY_PATHS = { ["Game.LoadingTips"] = true, ["News.Entries"] = true }

local function byField(list: { any }, key: string, id: any): any
	for _, row in list do
		if row[key] == id then
			return row
		end
	end
	return nil
end

local function walk(path: string): any
	local parts = string.split(path, ".")
	local current: any = require(Config:FindFirstChild(parts[1]) :: ModuleScript)
	for index = 2, #parts do
		if type(current) ~= "table" then
			error(path .. " does not resolve at " .. parts[index], 0)
		end
		current = current[parts[index]]
	end
	return current
end

local function matches(subject: any, value: any, where: string): (boolean, string?)
	if type(value) == "number" then
		if type(subject) ~= "number" or math.abs(subject - value) > NUMBER_TOLERANCE then
			return false, where .. ": " .. tostring(subject) .. " is not " .. tostring(value)
		end
		return true, nil
	elseif type(value) ~= "table" then
		if subject ~= value then
			return false, where .. ": " .. tostring(subject) .. " is not " .. tostring(value)
		end
		return true, nil
	end
	if type(subject) ~= "table" then
		return false, where .. ": a " .. type(subject) .. " is not a table"
	end
	if value[1] ~= nil then
		if #subject ~= #value then
			return false, where .. ": length " .. #subject .. " is not " .. #value
		end
		for index, entry in value do
			local ok, why = matches(subject[index], entry, where .. "[" .. index .. "]")
			if not ok then
				return false, why
			end
		end
		return true, nil
	end
	for key, entry in value do
		local ok, why = matches(subject[key], entry, where .. "." .. tostring(key))
		if not ok then
			return false, why
		end
	end
	return true, nil
end

local function subjectOf(row: any): any
	local subject = walk(row.Path)
	if row.Key == nil then
		return subject
	end
	local found = byField(subject, row.Key, row.Id)
	if found == nil then
		error(row.Path .. ": no row with " .. row.Key .. " " .. tostring(row.Id), 0)
	end
	if row.Field then
		return found[row.Field]
	end
	return found
end

local function copyLines(): { Line }
	local lines: { Line } = {}
	local function add(where: string, text: any)
		if type(text) ~= "string" then
			error(where .. " is not a string", 0)
		end
		table.insert(lines, { where = where, text = text })
	end
	for _, kind in Callouts.Order do
		add("Callouts.Kinds." .. kind .. ".Name", Callouts.Kinds[kind].Name)
	end
	add("Roles.ById.firefighter.Name", Roles.ById.firefighter.Name)
	add("Vehicles.ById.fire_engine.Name", Vehicles.ById.fire_engine.Name)
	add("Pets.ById.role_hydrant_hound.Name", Pets.ById.role_hydrant_hound.Name)
	for list, id in NEW_QUESTS do
		add("Quests." .. list .. "." .. id .. ".Text", byField(Quests[list], "Id", id).Text)
	end
	for _, id in NEW_TITLES do
		add("Titles.List." .. id .. ".Name", byField(Titles.List, "Id", id).Name)
	end
	add("World.Landmarks.fire_station.Name", byField(World.Landmarks, "Id", "fire_station").Name)
	for _, rival in Races.Rivals.List do
		add("Races.Rivals.List." .. rival.Id .. ".Name", rival.Name)
	end
	for _, row in Expect do
		if row.Contains and CONTAINS_COPY_PATHS[row.Path] then
			add(row.Path .. " line", row.Contains)
		end
	end
	return lines
end

local function hasWord(text: string, word: string): boolean
	local lowered = " " .. string.lower(text) .. " "
	return string.find(lowered, "%f[%a]" .. word .. "%f[%A]") ~= nil
end

return function(t: Runner.Context)
	t.describe("Addendum 01 data", function()
		for index, row in Expect do
			local label = string.format("%d %s%s", index, row.Path, if row.Id then " " .. tostring(row.Id) else "")
			t.test(label, function()
				local subject = subjectOf(row)
				if row.Value ~= nil then
					local ok, why = matches(subject, row.Value, row.Path)
					if not ok then
						error(why :: string, 0)
					end
				end
				if row.Contains ~= nil then
					if type(subject) ~= "table" then
						error(row.Path .. " is not a list", 0)
					end
					local found = false
					for _, entry in subject do
						if matches(entry, row.Contains, row.Path) then
							found = true
							break
						end
					end
					if not found then
						error(row.Path .. " does not hold " .. tostring(row.Contains), 0)
					end
				end
				t.expect(row.Value ~= nil or row.Contains ~= nil).truthy()
				t.expect(type(row.Locked)).equal("boolean")
			end)
		end

		local lines = copyLines()
		t.test("copy check reads " .. #lines .. " strings", function()
			for _, line in lines do
				for _, character in RULES.BannedCharacters do
					if string.find(line.text, character, 1, true) then
						error(line.where .. ": banned character in " .. line.text, 0)
					end
				end
				for _, word in RULES.BannedWords do
					if hasWord(line.text, word) then
						error(line.where .. ": the word " .. word .. " is in " .. line.text, 0)
					end
				end
				local lowered = string.lower(line.text)
				for _, phrase in RULES.BannedPhrases do
					if string.find(lowered, phrase, 1, true) then
						error(line.where .. ": the phrase " .. phrase .. " is in " .. line.text, 0)
					end
				end
				if string.find(line.text, "%d") then
					error(line.where .. ": a digit is typed in " .. line.text, 0)
				end
			end
		end)

		t.test("the eight call sounds are searched for or found", function()
			local Audio = require(Config.Audio) :: any
			for _, name in { "call_chirp", "fire_bell", "fire_crackle_loop", "hose_spray_loop", "steam_hiss", "siren_engine", "sneak_alert", "lost_pet_cry" } do
				if not table.find(Audio.SearchNeeded, name) and not Audio.Tracks[name] then
					error(name .. " is in neither Audio.SearchNeeded nor Audio.Tracks", 0)
				end
			end
		end)
	end)
end

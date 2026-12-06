--!strict
local Shared = script.Parent.Parent
local Config = Shared.Config
local Copy = require(Shared.Copy)
local Runner = require(script.Parent.Runner)
local Audio = require(Config.Audio) :: any
local Game = require(Config.Game) :: any
local Input = require(Config.Input) :: any
local Text = require(Config.Text) :: any
local Theme = require(Config.Theme) :: any

type Line = { where: string, text: string }

local RULES = Game.CopyRules

local function collect(value: any, where: string, into: { Line })
	if type(value) == "string" then
		table.insert(into, { where = where, text = value })
	elseif type(value) == "table" then
		for key, child in value do
			collect(child, where .. "." .. tostring(key), into)
		end
	else
		error(where .. " is a " .. type(value) .. ", not a line of copy", 0)
	end
end

local function hasWord(text: string, word: string): boolean
	local lowered = " " .. string.lower(text) .. " "
	return string.find(lowered, "%f[%a]" .. word .. "%f[%A]") ~= nil
end

return function(t: Runner.Context)
	local lines: { Line } = {}
	collect(Text, "Text", lines)
	local labels: { Line } = {}
	collect(Input.KeyLabels, "Input.KeyLabels", labels)

	t.describe("Interface copy", function()
		t.test("Config/Text holds lines in every group", function()
			t.expect(#lines > 0).truthy()
			for group, value in Text do
				local found: { Line } = {}
				collect(value, group, found)
				if #found == 0 then
					error("Text." .. tostring(group) .. " is empty", 0)
				end
			end
		end)

		t.test("no banned character in a line", function()
			for _, line in lines do
				for _, character in RULES.BannedCharacters do
					if string.find(line.text, character, 1, true) then
						error(line.where .. ": banned character in " .. line.text, 0)
					end
				end
			end
		end)

		t.test("no banned word or phrase in a line", function()
			for _, line in lines do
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
			end
		end)

		t.test("no digit is typed in a line", function()
			for _, line in lines do
				if string.find(line.text, "%d") then
					error(line.where .. ": a digit is typed in " .. line.text, 0)
				end
			end
		end)

		t.test("every placeholder is well formed and fills cleanly", function()
			for _, line in lines do
				local values: { [string]: string } = {}
				for _, name in Copy.placeholders(line.text) do
					values[name] = "x"
				end
				local filled = Copy.named(line.text, values)
				if string.find(filled, "[{}]") then
					error(line.where .. ": a brace is left in " .. filled, 0)
				end
			end
		end)

		t.test("key labels are short and clean", function()
			t.expect(#labels > 0).truthy()
			for _, label in labels do
				for _, character in RULES.BannedCharacters do
					if string.find(label.text, character, 1, true) then
						error(label.where .. ": banned character", 0)
					end
				end
				if #label.text == 0 then
					error(label.where .. " is empty", 0)
				end
			end
		end)

		t.test("every key and pad button of an action is a real KeyCode", function()
			local function check(where: string, name: string)
				local ok = pcall(function()
					return (Enum.KeyCode :: any)[name]
				end)
				if not ok then
					error(where .. ": " .. name .. " is not a KeyCode", 0)
				end
			end
			for _, row in Input.Actions do
				for _, key in row.Keys or {} do
					check(row.Name, key)
				end
				for _, key in row.Pad or {} do
					check(row.Name, key)
				end
				for _, axes in row.Axes or {} do
					for _, key in axes do
						check(row.Name, key)
					end
				end
				for _, field in { "PadTap", "PadHold" } do
					if row[field] then
						check(row.Name, row[field])
					end
				end
				for _, context in row.Contexts do
					if not Input.Contexts[context] then
						error(row.Name .. ": no context named " .. context, 0)
					end
				end
			end
		end)

		t.test("no key is bound to two actions in one context", function()
			local seen: { [string]: string } = {}
			for _, row in Input.Actions do
				for _, context in row.Contexts do
					for _, key in row.Keys or {} do
						local slot = context .. ":" .. key
						if seen[slot] then
							error(key .. " is bound to " .. seen[slot] .. " and " .. row.Name .. " in " .. context, 0)
						end
						seen[slot] = row.Name
					end
				end
			end
		end)

		t.test("Shift is bound to Nitro only", function()
			for _, row in Input.Actions do
				for _, key in row.Keys or {} do
					if string.find(key, "Shift") and row.Name ~= "Nitro" then
						error(row.Name .. " is bound to " .. key, 0)
					end
				end
			end
		end)

		t.test("every interface sound names a track with an id", function()
			for name, key in Audio.Ui do
				local track = Audio.Tracks[key]
				if not track or type(track.AssetId) ~= "number" or track.AssetId <= 0 then
					error("Audio.Ui." .. name .. " has no track", 0)
				end
			end
		end)

		t.test("the required glyph list has no repeats", function()
			local seen: { [string]: boolean } = {}
			for _, name in Theme.Glyphs do
				if seen[name] then
					error("glyph " .. name .. " is listed twice", 0)
				end
				seen[name] = true
			end
			t.expect(#Theme.Glyphs > 0).truthy()
		end)
	end)
end

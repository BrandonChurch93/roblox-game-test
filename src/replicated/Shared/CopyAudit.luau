--!strict
-- The copy audit (`14-BUILD-ORDER.md` Phase 16 step 8): every string a player may read, checked against
-- `Game.CopyRules`. Pure: the caller passes the rules, the Config modules and the client sources.
local CopyAudit = {}

export type Rules = {
	BannedCharacters: { string },
	BannedWords: { string },
	BannedPhrases: { string },
	NotPlayerFacing: { string },
}
export type Finding = { Where: string, Text: string, Rule: string }
export type Report = { Findings: { Finding }, Checked: number, Skipped: number }

local WILDCARD = "*"

-- Client code shows text through these: a property or prop named Text, Title, PlaceholderText or Label set to a
-- literal, or a literal passed first to a label, toast, notice or tooltip call.
local SHOWN_PATTERNS = {
	"Text%s*=%s*(%b\"\")",
	"Title%s*=%s*(%b\"\")",
	"PlaceholderText%s*=%s*(%b\"\")",
	"Label%s*=%s*(%b\"\")",
	"[%.:]label%s*%(%s*(%b\"\")",
	"[%.:]toast%s*%(%s*(%b\"\")",
	"[%.:]attach%s*%([^,]+,%s*(%b\"\")",
}

local function split(path: string): { string }
	local parts = {}
	for part in string.gmatch(path, "[^%.]+") do
		table.insert(parts, part)
	end
	return parts
end

-- True when `path` lies at or under one of the entries; `*` stands for any one key or list position.
function CopyAudit.skipped(path: { string }, entries: { string }): boolean
	for _, entry in entries do
		local parts = split(entry)
		if #parts <= #path then
			local match = true
			for index, part in parts do
				if part ~= WILDCARD and part ~= path[index] then
					match = false
					break
				end
			end
			if match then
				return true
			end
		end
	end
	return false
end

function CopyAudit.hasWord(text: string, word: string): boolean
	return string.find(" " .. string.lower(text) .. " ", "%f[%a]" .. string.lower(word) .. "%f[%A]") ~= nil
end

-- Every rule the text breaks, by name.
function CopyAudit.check(rules: Rules, text: string): { string }
	local broken = {}
	for _, character in rules.BannedCharacters do
		if string.find(text, character, 1, true) then
			table.insert(broken, "character " .. character)
		end
	end
	for _, word in rules.BannedWords do
		if CopyAudit.hasWord(text, word) then
			table.insert(broken, "word " .. word)
		end
	end
	local lowered = string.lower(text)
	for _, phrase in rules.BannedPhrases do
		if string.find(lowered, string.lower(phrase), 1, true) then
			table.insert(broken, "phrase " .. phrase)
		end
	end
	return broken
end

local function walk(rules: Rules, value: any, path: { string }, report: Report, seen: { [any]: boolean })
	if CopyAudit.skipped(path, rules.NotPlayerFacing) then
		report.Skipped += 1
		return
	end
	if type(value) == "string" then
		report.Checked += 1
		for _, rule in CopyAudit.check(rules, value) do
			table.insert(report.Findings, { Where = table.concat(path, "."), Text = value, Rule = rule })
		end
	elseif type(value) == "table" then
		if seen[value] then
			return
		end
		seen[value] = true
		for key, child in value do
			local next = table.clone(path)
			table.insert(next, tostring(key))
			walk(rules, child, next, report, seen)
		end
	end
end

-- Every string value of every Config module, by module name.
function CopyAudit.config(rules: Rules, modules: { [string]: any }): Report
	local report: Report = { Findings = {}, Checked = 0, Skipped = 0 }
	for name, value in modules do
		walk(rules, value, { name }, report, {})
	end
	return report
end

-- The string literals a client source shows as text, without their quotes.
function CopyAudit.shown(source: string): { string }
	local found = {}
	for _, pattern in SHOWN_PATTERNS do
		for literal in string.gmatch(source, pattern) do
			local inner = string.sub(literal, 2, -2)
			if inner ~= "" then
				table.insert(found, inner)
			end
		end
	end
	return found
end

-- Every shown literal of every client source, by script path.
function CopyAudit.client(rules: Rules, sources: { [string]: string }): Report
	local report: Report = { Findings = {}, Checked = 0, Skipped = 0 }
	for where, source in sources do
		for _, text in CopyAudit.shown(source) do
			report.Checked += 1
			for _, rule in CopyAudit.check(rules, text) do
				table.insert(report.Findings, { Where = where, Text = text, Rule = rule })
			end
		end
	end
	return report
end

return CopyAudit

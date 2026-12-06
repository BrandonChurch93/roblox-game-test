-- Push mode helper (12-STUDIO-WORKFLOW.md section 4). Studio only, Edit datamodel only.
-- Never part of the place: paste this whole file into one execute_luau call per Studio session.
-- It stores its functions in `shared.HatchPush`, which lives until Studio closes.
--   pull(ref, paths)       fetch each file of the pushed repo at commit `ref` and set the script source
--   tree(ref)              pull every file under src/ that differs, list scripts the repo does not have
--   text(path, text)       set one script from text passed in the call (the kit's first way)
--   patch(path, old, new)  replace one exact occurrence inside a script
--   sums(paths)            checksum lines for the listed paths, or for every script when paths is nil
-- Paths are relative to src/, for example "replicated/Shared/Format.luau".
-- Every line of a report is "<crc> <size> <path> <what happened>", the first two as `cksum` prints them.
local HttpService = game:GetService("HttpService")
local ScriptEditorService = game:GetService("ScriptEditorService")

local RAW = "https://raw.githubusercontent.com/BrandonChurch93/roblox-game-test/"
local API = "https://api.github.com/repos/BrandonChurch93/roblox-game-test/git/trees/"
local ROOTS = {
	server = game:GetService("ServerScriptService"):WaitForChild("Source"),
	replicated = game:GetService("ReplicatedStorage"):WaitForChild("Source"),
}

local TABLE = table.create(256)
for i = 0, 255 do
	local c = bit32.lshift(i, 24)
	for _ = 1, 8 do
		c = if bit32.btest(c, 0x80000000) then bit32.bxor(bit32.lshift(c, 1), 0x04C11DB7) else bit32.lshift(c, 1)
	end
	TABLE[i + 1] = c
end

local function cksum(text: string): number
	local crc = 0
	local function feed(byte: number)
		crc = bit32.bxor(bit32.lshift(crc, 8), TABLE[bit32.bxor(bit32.rshift(crc, 24), byte) + 1])
	end
	for i = 1, #text do
		feed(string.byte(text, i))
	end
	local n = #text
	while n > 0 do
		feed(bit32.band(n, 0xFF))
		n = bit32.rshift(n, 8)
	end
	return bit32.bnot(crc)
end

local function kindOf(file: string): (string, string, Enum.RunContext?)
	local name = string.match(file, "^(.+)%.server%.luau$")
	if name then
		return name, "Script", Enum.RunContext.Server
	end
	name = string.match(file, "^(.+)%.client%.luau$")
	if name then
		return name, "Script", Enum.RunContext.Client
	end
	name = string.match(file, "^(.+)%.luau$")
	if name then
		return name, "ModuleScript", nil
	end
	error("not a .luau file: " .. file, 0)
end

local function childOfClass(parent: Instance, name: string, className: string): Instance?
	for _, child in parent:GetChildren() do
		if child.Name == name and child.ClassName == className then
			return child
		end
	end
	return nil
end

local function locate(path: string, create: boolean): Instance?
	local parts = string.split(path, "/")
	local parent: Instance = ROOTS[parts[1]]
	if not parent then
		error("path must start with server/ or replicated/: " .. path, 0)
	end
	for index = 2, #parts - 1 do
		local folder = childOfClass(parent, parts[index], "Folder")
		if not folder then
			if not create then
				return nil
			end
			folder = Instance.new("Folder")
			folder.Name = parts[index]
			folder.Parent = parent
		end
		parent = folder :: Instance
	end
	local name, className, runContext = kindOf(parts[#parts])
	local found = childOfClass(parent, name, className)
	if not found and create then
		local made = Instance.new(className) :: any
		made.Name = name
		if runContext then
			made.RunContext = runContext
		end
		made.Parent = parent
		found = made
	end
	if found and runContext and (found :: any).RunContext ~= runContext then
		(found :: any).RunContext = runContext
	end
	return found
end

local function read(instance: Instance): string
	local source = ScriptEditorService:GetEditorSource(instance :: any)
	return (string.gsub(source, "\r", ""))
end

local function line(path: string, text: string, what: string): string
	return string.format("%d %d %s %s", cksum(text), #text, path, what)
end

local function write(path: string, text: string): string
	text = string.gsub(text, "\r", "")
	local existing = locate(path, false)
	if existing and read(existing) == text then
		return line(path, text, "same")
	end
	local what = if existing then "changed" else "new"
	local target = locate(path, true) :: Instance
	ScriptEditorService:UpdateSourceAsync(target :: any, function()
		return text
	end)
	local after = read(target)
	if after ~= text then
		return line(path, after, "MISMATCH after write, wanted " .. cksum(text) .. " " .. #text)
	end
	return line(path, after, what)
end

local function repoPath(instance: Instance): string?
	local parts = {}
	local current: Instance? = instance
	local rootName: string? = nil
	while current do
		for name, root in ROOTS do
			if current == root then
				rootName = name
			end
		end
		if rootName then
			break
		end
		table.insert(parts, 1, current.Name)
		current = current.Parent
	end
	if not rootName then
		return nil
	end
	local last = #parts
	if instance:IsA("ModuleScript") then
		parts[last] ..= ".luau"
	elseif instance:IsA("Script") then
		parts[last] ..= if (instance :: any).RunContext == Enum.RunContext.Client then ".client.luau" else ".server.luau"
	end
	return rootName .. "/" .. table.concat(parts, "/")
end

local function allScripts(): { [string]: Instance }
	local found = {}
	for _, root in ROOTS do
		for _, descendant in root:GetDescendants() do
			if descendant:IsA("LuaSourceContainer") then
				local path = repoPath(descendant)
				if path then
					found[path] = descendant
				end
			end
		end
	end
	return found
end

local Push = {}

function Push.pull(ref: string, paths: { string }): string
	local report = {}
	for _, path in paths do
		local ok, result = pcall(HttpService.GetAsync, HttpService, RAW .. ref .. "/src/" .. path, true)
		if ok then
			table.insert(report, write(path, result))
		else
			table.insert(report, "0 0 " .. path .. " FETCH FAILED " .. tostring(result))
		end
		task.wait()
	end
	return table.concat(report, "\n")
end

function Push.tree(ref: string): string
	local body = HttpService:GetAsync(API .. ref .. "?recursive=1", true)
	local tree = HttpService:JSONDecode(body)
	if tree.truncated then
		error("tree listing truncated", 0)
	end
	local wanted = {}
	local paths = {}
	for _, entry in tree.tree do
		local path = string.match(entry.path, "^src/(.+%.luau)$")
		if path and entry.type == "blob" then
			wanted[path] = true
			table.insert(paths, path)
		end
	end
	table.sort(paths)
	local report = {}
	local same = 0
	for _, path in paths do
		local ok, result = pcall(HttpService.GetAsync, HttpService, RAW .. ref .. "/src/" .. path, true)
		if ok then
			local written = write(path, result)
			if string.sub(written, -5) == " same" then
				same += 1
			else
				table.insert(report, written)
			end
		else
			table.insert(report, "0 0 " .. path .. " FETCH FAILED " .. tostring(result))
		end
		task.wait()
	end
	for path in allScripts() do
		if not wanted[path] then
			table.insert(report, "0 0 " .. path .. " IN STUDIO ONLY")
		end
	end
	table.insert(report, string.format("files=%d same=%d", #paths, same))
	return table.concat(report, "\n")
end

function Push.text(path: string, text: string): string
	return write(path, text)
end

function Push.patch(path: string, old: string, new: string): string
	local target = locate(path, false)
	if not target then
		return "0 0 " .. path .. " NOT FOUND"
	end
	local source = read(target)
	local first, last = string.find(source, old, 1, true)
	if not first or not last then
		return "0 0 " .. path .. " OLD TEXT NOT FOUND"
	end
	if string.find(source, old, last + 1, true) then
		return "0 0 " .. path .. " OLD TEXT FOUND TWICE"
	end
	return write(path, string.sub(source, 1, first - 1) .. new .. string.sub(source, last + 1))
end

function Push.sums(paths: { string }?): string
	local report = {}
	if paths then
		for _, path in paths do
			local target = locate(path, false)
			table.insert(report, if target then line(path, read(target), "") else "0 0 " .. path .. " NOT FOUND")
		end
	else
		local scripts = allScripts()
		local sorted = {}
		for path in scripts do
			table.insert(sorted, path)
		end
		table.sort(sorted)
		for _, path in sorted do
			table.insert(report, line(path, read(scripts[path]), ""))
		end
	end
	return table.concat(report, "\n")
end

shared.HatchPush = Push
return "HatchPush ready"

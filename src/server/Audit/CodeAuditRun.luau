--!strict
-- Runs in the Edit datamodel through the generator loader (`12-STUDIO-WORKFLOW.md` section 5): only there can a script
-- read every source and the place's settings. Phase 16 step 8 and the security lines of step 1 that live in the source.
type Ctx = { load: (ModuleScript) -> any }
type Finding = { Audit: string, Where: string, What: string }

local CodeAuditRun = {}

local SKIPPED_FOLDERS = { Packages = true, Audit = true }

local SECURITY_PATTERNS = {
	{ Pattern = "%f[%w_]loadstring%s*[%(\"'{]", What = "loadstring call" },
	{ Pattern = "[=,%(%[]%s*loadstring%f[^%w_]", What = "loadstring reference" },
	{ Pattern = "require%s*%(%s*%d", What = "require by asset id" },
	{ Pattern = "HttpService:GetAsync", What = "an HTTP GET" },
	{ Pattern = "HttpService:PostAsync", What = "an HTTP POST" },
	{ Pattern = ":RequestAsync%(", What = "an HTTP request" },
	{ Pattern = "https?://", What = "a web address" },
}

local DEPRECATED_PATTERNS = {
	{ Pattern = "%f[%w_.:]wait%s*%(", What = "wait()" },
	{ Pattern = "%f[%w_.:]spawn%s*%(", What = "spawn()" },
	{ Pattern = "%f[%w_.:]delay%s*%(", What = "delay()" },
	{ Pattern = ":GetProductInfo%(", What = "GetProductInfo" },
	{ Pattern = ":AwardBadge%(", What = "AwardBadge" },
	{ Pattern = ":ApplyDescription%(", What = "ApplyDescription" },
	{ Pattern = ":SearchCatalog%(", What = "SearchCatalog" },
	{ Pattern = "AnalyticsService:Fire", What = "AnalyticsService:Fire*" },
	{ Pattern = "RigType%.R6", What = "R6 rig" },
}

-- Only these create a Studio test hook; each must check RunService:IsStudio().
local TEST_HOOKS = { "TestBus", "ClientTestBus" }

local function codeOnly(source: string): { string }
	local lines = {}
	local inBlock = false
	for line in (source .. "\n"):gmatch("(.-)\n") do
		local text = line
		if inBlock then
			local close = text:find("]]", 1, true)
			if close then
				text = text:sub(close + 2)
				inBlock = false
			else
				text = ""
			end
		end
		local blockStart = text:find("--[[", 1, true)
		if blockStart then
			local close = text:find("]]", blockStart + 4, true)
			if close then
				text = text:sub(1, blockStart - 1) .. text:sub(close + 2)
			else
				text = text:sub(1, blockStart - 1)
				inBlock = true
			end
		end
		local comment = text:find("--", 1, true)
		if comment then
			text = text:sub(1, comment - 1)
		end
		table.insert(lines, text)
	end
	return lines
end

local function scripts(): { LuaSourceContainer }
	local list = {}
	local roots = { game:GetService("ServerScriptService"):FindFirstChild("Source"), game:GetService("ReplicatedStorage"):FindFirstChild("Source") }
	for _, root in roots do
		if not root then
			continue
		end
		for _, item in root:GetDescendants() do
			if item:IsA("LuaSourceContainer") then
				local skip = false
				local parent = item.Parent
				while parent and parent ~= root do
					if SKIPPED_FOLDERS[parent.Name] then
						skip = true
						break
					end
					parent = parent.Parent
				end
				if not skip then
					table.insert(list, item)
				end
			end
		end
	end
	return list
end

local function isPure(color: Color3): string?
	local r, g, b = math.round(color.R * 255), math.round(color.G * 255), math.round(color.B * 255)
	if r == 0 and g == 0 and b == 0 then
		return "pure black"
	end
	if r == 255 and g == 255 and b == 255 then
		return "pure white"
	end
	return nil
end

local function textured(part: Instance): boolean
	if part:IsA("MeshPart") and part.TextureID ~= "" then
		return true
	end
	return part:FindFirstChildWhichIsA("Texture") ~= nil
		or part:FindFirstChildWhichIsA("Decal") ~= nil
		or part:FindFirstChildWhichIsA("SurfaceAppearance") ~= nil
end

local function colorFindings(findings: { Finding }): (number, number)
	local checked, offLights = 0, 0
	local roots = {
		workspace,
		game:GetService("ReplicatedStorage"),
		game:GetService("ServerStorage"),
		game:GetService("StarterGui"),
		game:GetService("Lighting"),
	}
	local function note(item: Instance, what: string)
		table.insert(findings, { Audit = "Color", Where = item:GetFullName(), What = what })
	end
	for _, root in roots do
		for _, item in root:GetDescendants() do
			if item:IsA("BasePart") then
				if item:IsA("Terrain") or textured(item) or item.Transparency >= 1 then
					continue
				end
				checked += 1
				local pure = isPure(item.Color)
				if pure then
					note(item, pure)
				end
			elseif item:IsA("Light") then
				-- A light that is off shows no color; WorldFx and Vfx set the Config color when they turn it on.
				if not item.Enabled or item.Brightness <= 0 then
					offLights += 1
					continue
				end
				checked += 1
				local pure = isPure(item.Color)
				if pure then
					note(item, pure .. " light")
				end
			elseif item:IsA("GuiObject") then
				checked += 1
				local gui = item :: any
				if gui.BackgroundTransparency < 1 and isPure(gui.BackgroundColor3) then
					note(item, (isPure(gui.BackgroundColor3) :: string) .. " fill")
				end
				if (item:IsA("TextLabel") or item:IsA("TextButton") or item:IsA("TextBox")) and gui.TextTransparency < 1 and isPure(gui.TextColor3) then
					note(item, (isPure(gui.TextColor3) :: string) .. " text")
				end
			elseif item:IsA("UIStroke") then
				checked += 1
				local pure = isPure(item.Color)
				if pure and item.Transparency < 1 then
					note(item, pure .. " stroke")
				end
			end
		end
	end
	return checked, offLights
end

local function hexFindings(ctx: Ctx, findings: { Finding }): number
	local checked = 0
	local Config = game:GetService("ReplicatedStorage").Source.Shared.Config
	local function walk(value: any, path: string, seen: { [any]: boolean })
		if type(value) == "table" then
			if seen[value] then
				return
			end
			seen[value] = true
			for key, child in value do
				walk(child, path .. "." .. tostring(key), seen)
			end
		elseif type(value) == "string" and value:match("^#%x%x%x%x%x%x$") then
			checked += 1
			local upper = value:upper()
			if upper == "#000000" or upper == "#FFFFFF" then
				table.insert(findings, { Audit = "Color", Where = path, What = upper })
			end
		elseif typeof(value) == "Color3" then
			checked += 1
			local pure = isPure(value)
			if pure then
				table.insert(findings, { Audit = "Color", Where = path, What = pure })
			end
		end
	end
	for _, module in Config:GetChildren() do
		if module:IsA("ModuleScript") then
			walk(ctx.load(module), "Config." .. module.Name, {})
		end
	end
	return checked
end

function CodeAuditRun.run(ctx: Ctx): any
	local findings: { Finding } = {}
	local loops = {}
	local list = scripts()
	for _, script in list do
		local source = (script :: any).Source :: string
		local where = script:GetFullName()
		local lines = codeOnly(source)
		for number, line in lines do
			for _, rule in SECURITY_PATTERNS do
				if line:find(rule.Pattern) then
					table.insert(findings, { Audit = "Security", Where = `{where}:{number}`, What = rule.What })
				end
			end
			for _, rule in DEPRECATED_PATTERNS do
				if line:find(rule.Pattern) then
					table.insert(findings, { Audit = "Deprecated", Where = `{where}:{number}`, What = rule.What })
				end
			end
			if line:find("while%s+true%s+do") then
				table.insert(loops, `{where}:{number}`)
			end
		end
		for _, hook in TEST_HOOKS do
			local code = table.concat(lines, "\n")
			if code:find(`Name = "{hook}"`, 1, true) or code:find(`_NAME = "{hook}"`, 1, true) then
				if not code:find("IsStudio", 1, true) then
					table.insert(findings, { Audit = "Security", Where = where, What = `{hook} made without a Studio check` })
				end
			end
		end
	end

	-- No script can read LoadStringEnabled; the source scan above is what proves loadstring is never called.
	local readOk, loadString = pcall(function()
		return (game:GetService("ServerScriptService") :: any).LoadStringEnabled
	end)
	if readOk and loadString ~= false then
		table.insert(findings, { Audit = "Security", Where = "ServerScriptService.LoadStringEnabled", What = tostring(loadString) })
	end
	local http = game:GetService("HttpService").HttpEnabled
	if http ~= false then
		table.insert(findings, { Audit = "Security", Where = "HttpService.HttpEnabled", What = tostring(http) })
	end
	-- Game Settings' avatar type cannot be read by a script either; R15 is proven in Play by the character's RigType.
	local avatarOk, avatar = pcall(function()
		return (game:GetService("StarterPlayer") :: any).GameSettingsAvatar
	end)
	if avatarOk and avatar ~= Enum.GameAvatarType.R15 then
		table.insert(findings, { Audit = "R15", Where = "StarterPlayer.GameSettingsAvatar", What = tostring(avatar) })
	end

	local colorChecked, offLights = colorFindings(findings)
	local hexChecked = hexFindings(ctx, findings)

	local byAudit = { Security = 0, Deprecated = 0, R15 = 0, Color = 0 }
	for _, finding in findings do
		byAudit[finding.Audit] += 1
	end
	return {
		Scripts = #list,
		ColorInstances = colorChecked,
		OffLights = offLights,
		ConfigColors = hexChecked,
		Avatar = if avatarOk then tostring(avatar) else "not readable",
		LoadStringReadable = readOk,
		Counts = byAudit,
		Findings = findings,
		Loops = loops,
	}
end

return CodeAuditRun

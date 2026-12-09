--!strict
-- Runs the copy audit in the Edit datamodel through the generator loader (`12-STUDIO-WORKFLOW.md` section 5): only there
-- can a script read the client sources. Typed digits are checked by `CopyIntegrityTests` and `TextTests`, not here.
type Ctx = { load: (ModuleScript) -> any }

local CopyAuditRun = {}

function CopyAuditRun.run(ctx: Ctx): any
	local Source = game:GetService("ReplicatedStorage"):WaitForChild("Source")
	local Shared = Source:WaitForChild("Shared")
	local CopyAudit = ctx.load(Shared:WaitForChild("CopyAudit") :: ModuleScript)
	local Game = ctx.load(Shared.Config:WaitForChild("Game") :: ModuleScript)
	local modules: { [string]: any } = {}
	for _, module in Shared.Config:GetChildren() do
		if module:IsA("ModuleScript") then
			modules[module.Name] = ctx.load(module)
		end
	end
	local sources: { [string]: string } = {}
	for _, script in Source:WaitForChild("Client"):GetDescendants() do
		if script:IsA("ModuleScript") or script:IsA("LocalScript") or script:IsA("Script") then
			sources[script:GetFullName()] = (script :: any).Source
		end
	end
	local config = CopyAudit.config(Game.CopyRules, modules)
	local client = CopyAudit.client(Game.CopyRules, sources)
	local findings = {}
	for _, finding in config.Findings do
		table.insert(findings, finding)
	end
	for _, finding in client.Findings do
		table.insert(findings, finding)
	end
	local count = 0
	for _ in modules do
		count += 1
	end
	return {
		Modules = count,
		ConfigStrings = config.Checked,
		ConfigSkipped = config.Skipped,
		ClientScripts = #Source.Client:GetDescendants(),
		ClientLiterals = client.Checked,
		Findings = findings,
	}
end

return CopyAuditRun

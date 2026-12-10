-- Capture staging helpers for the quality loop (Phase 17). Paste each half into execute_luau after Play starts.
-- They live in `shared`, so they vanish when Play stops.

-- CLIENT half (datamodel Client)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local bus = Players.LocalPlayer.PlayerScripts:WaitForChild("ClientTestBus")
task.wait(3)
shared.CB = function(name, args)
	return bus:Invoke(name, args or {})
end
shared.ShotPin = shared.ShotPin or {}
shared.Shot = function(cam, target, clock, keepGui)
	if shared.ShotPin.conn then
		shared.ShotPin.conn:Disconnect()
	end
	settings().Rendering.QualityLevel = Enum.QualityLevel.Level21
	if clock then
		bus:Invoke("worldClock", { Clock = clock })
	end
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false)
	end)
	for _, g in Players.LocalPlayer.PlayerGui:GetChildren() do
		if g:IsA("ScreenGui") and not keepGui then
			g.Enabled = false
		end
	end
	local cf = CFrame.lookAt(Vector3.new(cam[1], cam[2], cam[3]), Vector3.new(target[1], target[2], target[3]))
	local camera = workspace.CurrentCamera
	shared.ShotPin.conn = RunService.RenderStepped:Connect(function()
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = cf
	end)
	task.wait(0.5)
	return "pinned"
end
shared.ShotRelease = function()
	if shared.ShotPin.conn then
		shared.ShotPin.conn:Disconnect()
		shared.ShotPin.conn = nil
	end
	workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
	for _, g in Players.LocalPlayer.PlayerGui:GetChildren() do
		if g:IsA("ScreenGui") then
			g.Enabled = true
		end
	end
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, true)
	end)
	bus:Invoke("worldClock", { Clock = nil })
	return "released"
end
return "helpers ready"

--[[ SERVER half (datamodel Server)
local bus = game.ServerStorage:WaitForChild("TestBus", 30)
shared.B = function(name, args) return bus:Invoke(name, args or {}) end
-- Stands the player 40 studs behind the camera on the ground, so the view streams in and the zone grade applies.
-- For a district the player has not unlocked, the zone turns them back to the gate: unlock it first (setUnlocked).
shared.ShotStand = function(cam, target)
	local c = Vector3.new(cam[1], cam[2], cam[3])
	local t = Vector3.new(target[1], target[2], target[3])
	local flat = Vector3.new(c.X - t.X, 0, c.Z - t.Z)
	local back = c + (flat.Magnitude > 1 and flat.Unit or Vector3.xAxis) * 40
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { workspace:FindFirstChild("Runtime") }
	local hit = workspace:Raycast(Vector3.new(back.X, 400, back.Z), Vector3.new(0, -800, 0), params)
	local y = hit and hit.Position.Y + 4 or back.Y
	local r = bus:Invoke("teleport", { Position = { back.X, y, back.Z } })
	task.wait(2.5)
	return r.ok and ("stood at " .. math.floor(back.X) .. "," .. math.floor(y) .. "," .. math.floor(back.Z)) or tostring(r.error)
end
-- Sets the home tier and places the pets the player owns on the showcase and interior pads.
shared.SetTier = function(tier)
	bus:Invoke("setHome", { Tier = tier })
	task.wait(1.5)
	local pets = bus:Invoke("pets", {}).result.Pets
	local uids = {}
	for _, p in pets do table.insert(uids, p.Uid) end
	local k = 1
	local placed = { showcase = 0, interior = 0 }
	for _, kind in { "showcase", "interior" } do
		for index = 1, 20 do
			if k > #uids then break end
			local r = bus:Invoke("placePet", { Uid = uids[k], Kind = kind, Index = index })
			if r.ok and r.result.Ok then placed[kind] += 1 k += 1 elseif r.ok and r.result.Reason ~= "not_allowed" then k += 1 else break end
		end
	end
	task.wait(1.5)
	return string.format("tier %d showcase %d interior %d", tier, placed.showcase, placed.interior)
end
-- Setup used in session 1 of the loop, after a fresh Play:
--   for _, d in {"neon","skyport","ember","cloud"} do bus:Invoke("setUnlocked", {District = d, On = true}) end
--   bus:Invoke("clearWeather", {}) bus:Invoke("weatherOdds", {Weather = 0, Aura = 0})
-- givePet takes Finish Normal | Gold | Diamond | Rainbow and Size Regular | Big | Huge (Config/Finishes). A wrong id
-- is written before publish fails and breaks the player's income for the session: stop Play to clear the mock store.
]]

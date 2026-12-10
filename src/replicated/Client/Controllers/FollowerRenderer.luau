--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local PetLook = require(Shared.PetLook)
local Budgets = require(Shared.Config.Budgets) :: any
local PetBuild = require(Shared.Config.PetBuild) :: any
local Pets = require(Shared.Config.Pets) :: any
local AuraFx = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("AuraFx"))
local ClientTestBus = require(script.Parent.ClientTestBus)
local StateController = require(script.Parent.StateController)

local FollowerRenderer = {}

type Follower = {
	Key: string,
	Owner: string,
	Look: string,
	Model: Model,
	Slot: number,
	Position: Vector3,
	Velocity: Vector3,
	Yaw: number,
	Lift: number,
	HopStart: number?,
	StepPhase: number,
	Hover: boolean,
	HoverLift: number,
	Rainbow: boolean,
	NextTint: number,
	Hidden: boolean,
	Seed: number,
}
type Want = { Key: string, Owner: string, Entry: any, Slot: number, Distance: number }

local FOLLOW = PetBuild.Follow
local MOTION = PetBuild.Motion
local TAU = 2 * math.pi

local followers: { [string]: Follower } = {}
local connections: { any } = {}
local container: Folder? = nil
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = false
local dirty = true
local lastSync = 0
local rng = Random.new()

local function template(petId: string): Model?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local folder = assets and assets:FindFirstChild(PetBuild.Folder)
	local found = folder and folder:FindFirstChild(petId)
	return if found and found:IsA("Model") then found else nil
end

local function rootOf(owner: string): (BasePart?, Humanoid?)
	local player = Players:GetPlayerByUserId(tonumber(owner) or 0)
	local character = player and player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if root and root:IsA("BasePart") and humanoid and humanoid.Health > 0 then
		return root, humanoid
	end
	return nil, nil
end

local spreads: { [string]: number } = {}

-- The whole formation widens by the owner's largest pet, so a Big or Huge pet never stands inside its neighbours.
local function slotOffset(slot: number, spread: number): Vector3
	local formation = FOLLOW.Formation
	local spot = formation[math.clamp(slot, 1, #formation)]
	return Vector3.new(spot[1] * FOLLOW.SideStuds, 0, FOLLOW.BehindStuds + (spot[2] - 1) * FOLLOW.RowStuds) * spread
end

local function groundAt(position: Vector3): number?
	local origin = position + Vector3.yAxis * FOLLOW.RayUpStuds
	local hit = workspace:Raycast(origin, Vector3.yAxis * -(FOLLOW.RayUpStuds + FOLLOW.RayDownStuds), rayParams)
	return if hit then hit.Position.Y else nil
end

local function destroy(key: string)
	local follower = followers[key]
	if follower then
		follower.Model:Destroy()
		followers[key] = nil
	end
end

local function build(want: Want, at: Vector3): Follower?
	local entry = want.Entry
	local source = template(entry.Id)
	if not source then
		return nil
	end
	local model = source:Clone()
	PetLook.apply(model, entry.Finish, entry.Size)
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			item.Anchored = true
			item.CanCollide = false
			item.CanQuery = false
			item.CanTouch = false
		end
	end
	local swim = model:GetAttribute("Swim")
	local floats = model:GetAttribute("Hover") == true
		or swim == true
		or (swim == nil and MOTION.Swim.Rigs[model:GetAttribute("Rig") :: string] == true)
	AuraFx.attach(model, entry.Auras)
	model.Name = want.Key
	model:SetAttribute("Owner", want.Owner)
	model:SetAttribute("Uid", entry.Uid)
	model:PivotTo(CFrame.new(at))
	model.Parent = container
	return {
		Key = want.Key,
		Owner = want.Owner,
		Look = `{entry.Uid}|{entry.Id}|{entry.Finish}|{entry.Size}|{AuraFx.key(entry.Auras)}`,
		Model = model,
		Slot = want.Slot,
		Position = at,
		Velocity = Vector3.zero,
		Yaw = 0,
		Lift = 0,
		HopStart = nil,
		StepPhase = rng:NextNumber(),
		Hover = floats,
		HoverLift = FOLLOW.HoverLiftByRig[model:GetAttribute("Rig") :: string] or FOLLOW.HoverLiftStuds,
		Rainbow = entry.Finish == "Rainbow",
		NextTint = 0,
		Hidden = false,
		Seed = rng:NextNumber(0, 100),
	}
end

local function cameraPosition(): Vector3
	local camera = workspace.CurrentCamera
	return if camera then camera.CFrame.Position else Vector3.zero
end

local function resync()
	dirty = false
	lastSync = os.clock()
	local from = cameraPosition()
	local mine = StateController.localKey()
	local showOthers = StateController.get({ "Settings", "ShowFollowers" }) ~= false
	local wants: { Want } = {}
	table.clear(spreads)
	for owner, entry in StateController.allPublic() do
		local list = entry.Followers
		if type(list) == "table" and (owner == mine or showOthers) then
			local spread = 1
			for _, pet in list do
				if type(pet) == "table" and type(pet.Size) == "string" then
					spread = math.max(spread, PetLook.scale(pet.Size))
				end
			end
			spreads[owner] = spread
			local root = rootOf(owner)
			local distance = if root then (root.Position - from).Magnitude else math.huge
			if owner == mine or distance <= FOLLOW.RenderStuds then
				for slot, pet in list do
					if type(pet) == "table" and Pets.ById[pet.Id] then
						table.insert(wants, {
							Key = `{owner}_{pet.Uid}`,
							Owner = owner,
							Entry = pet,
							Slot = slot,
							Distance = if owner == mine then -1 else distance,
						})
					end
				end
			end
		end
	end
	table.sort(wants, function(a, b)
		return a.Distance < b.Distance
	end)
	local keep: { [string]: boolean } = {}
	for index = 1, math.min(#wants, Budgets.FollowersRenderedMax) do
		local want = wants[index]
		local entry = want.Entry
		local look = `{entry.Uid}|{entry.Id}|{entry.Finish}|{entry.Size}|{AuraFx.key(entry.Auras)}`
		local follower = followers[want.Key]
		if follower and follower.Look ~= look then
			destroy(want.Key)
			follower = nil
		end
		if follower then
			follower.Slot = want.Slot
		else
			local root = rootOf(want.Owner)
			local at = if root then root.CFrame:PointToWorldSpace(slotOffset(want.Slot, spreads[want.Owner] or 1)) else Vector3.zero
			local built = build(want, at)
			if built then
				followers[want.Key] = built
			end
		end
		keep[want.Key] = true
	end
	for key in followers do
		if not keep[key] then
			destroy(key)
		end
	end
end

local function setHidden(follower: Follower, hidden: boolean)
	if follower.Hidden == hidden then
		return
	end
	follower.Hidden = hidden
	follower.Model.Parent = if hidden then nil else container
end

local function step(follower: Follower, now: number, dt: number)
	local root, humanoid = rootOf(follower.Owner)
	-- Followers wait unseen while their owner drives, and come back beside them on foot.
	if not root or not humanoid or humanoid.SeatPart ~= nil then
		setHidden(follower, true)
		return
	end
	local flatLook = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	local facing = if flatLook.Magnitude > 1e-3 then CFrame.lookAt(root.Position, root.Position + flatLook) else CFrame.new(root.Position)
	local target = facing:PointToWorldSpace(slotOffset(follower.Slot, spreads[follower.Owner] or 1))
	local wasHidden = follower.Hidden
	setHidden(follower, false)
	if wasHidden or (target - follower.Position).Magnitude > FOLLOW.SnapStuds then
		follower.Position = target
		follower.Velocity = Vector3.zero
		follower.Yaw = math.atan2(-flatLook.X, -flatLook.Z)
	end

	local spring = FOLLOW.Spring
	local omega = TAU * spring.Hz
	local stepSeconds = math.min(dt, MOTION.SpringStepMaxSeconds)
	local flatTarget = Vector3.new(target.X, follower.Position.Y, target.Z)
	local accel = (flatTarget - follower.Position) * omega * omega - follower.Velocity * 2 * spring.Damping * omega
	local velocity = follower.Velocity + accel * stepSeconds
	local flatSpeed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
	if flatSpeed > FOLLOW.MaxSpeed then
		velocity *= FOLLOW.MaxSpeed / flatSpeed
	end
	follower.Velocity = Vector3.new(velocity.X, 0, velocity.Z)
	local position = follower.Position + follower.Velocity * stepSeconds

	local ground = groundAt(position)
	local groundY = ground or root.Position.Y - humanoid.HipHeight - root.Size.Y / 2
	-- A step up onto a curb starts a hop, so the pet goes over the edge and never slides up through it.
	if not follower.Hover and not follower.HopStart and groundY - follower.Position.Y > FOLLOW.CurbStuds then
		follower.HopStart = now
	end
	local lift = 0
	local speed = follower.Velocity.Magnitude
	local moving = speed > FOLLOW.MoveSpeedMin
	if follower.Hover then
		lift = follower.HoverLift + math.sin((now + follower.Seed) * TAU * MOTION.HoverHz) * MOTION.HoverStuds
	else
		local hopStart = follower.HopStart
		if hopStart then
			local share = (now - hopStart) / FOLLOW.HopSeconds
			if share >= 1 then
				follower.HopStart = nil
			else
				lift = 4 * FOLLOW.HopStuds * share * (1 - share)
			end
		elseif moving then
			follower.StepPhase = (follower.StepPhase + dt * FOLLOW.StepHz * math.min(speed / FOLLOW.StepFullSpeed, 1)) % 1
			lift = FOLLOW.StepStuds * math.abs(math.sin(math.pi * follower.StepPhase))
		end
	end
	local y = follower.Position.Y
	y = if groundY >= y then groundY else y + (groundY - y) * (1 - math.exp(-FOLLOW.FallSharpness * dt))
	follower.Position = Vector3.new(position.X, y, position.Z)

	local wantYaw = follower.Yaw
	if moving then
		wantYaw = math.atan2(-follower.Velocity.X, -follower.Velocity.Z)
	elseif (root.Position - follower.Position).Magnitude > 1e-3 then
		local toward = root.Position - follower.Position
		wantYaw = math.atan2(-toward.X, -toward.Z)
	end
	local turn = (wantYaw - follower.Yaw + math.pi) % TAU - math.pi
	follower.Yaw += turn * (1 - math.exp(-FOLLOW.TurnSharpness * dt))
	local lean = if moving then -math.rad(FOLLOW.LeanDeg) * math.min(speed / FOLLOW.StepFullSpeed, 1) else 0
	follower.Model:PivotTo(CFrame.new(follower.Position + Vector3.yAxis * lift) * CFrame.Angles(0, follower.Yaw, 0) * CFrame.Angles(lean, 0, 0))

	if follower.Rainbow and now >= follower.NextTint then
		follower.NextTint = now + 1 / MOTION.RainbowStepHz
		PetLook.tint(follower.Model, now)
	end
end

local function render(dt: number)
	if dirty or os.clock() - lastSync >= FOLLOW.ResyncSeconds then
		resync()
	end
	local now = os.clock()
	for _, follower in followers do
		step(follower, now, dt)
	end
end

local function refreshFilter()
	local list: { Instance } = {}
	if container then
		table.insert(list, container)
	end
	local pets = workspace:FindFirstChild("Pets")
	if pets then
		table.insert(list, pets)
	end
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(list, player.Character)
		end
	end
	rayParams.FilterDescendantsInstances = list
end

function FollowerRenderer.followers(): { [string]: Follower }
	return followers
end

function FollowerRenderer.init()
	ClientTestBus.register("followerRigs", function()
		local list = {}
		for key, follower in followers do
			local position = follower.Model:GetPivot().Position
			table.insert(list, {
				Key = key,
				Owner = follower.Owner,
				Look = follower.Look,
				Slot = follower.Slot,
				Hidden = follower.Hidden,
				At = { position.X, position.Y, position.Z },
			})
		end
		return list
	end)
end

function FollowerRenderer.start()
	local folder = Instance.new("Folder")
	folder.Name = "Followers"
	folder.Parent = workspace
	container = folder
	refreshFilter()
	local function onCharacter(player: Player)
		table.insert(connections, player.CharacterAdded:Connect(function()
			refreshFilter()
			dirty = true
		end))
	end
	for _, player in Players:GetPlayers() do
		onCharacter(player)
	end
	table.insert(connections, Players.PlayerAdded:Connect(onCharacter))
	table.insert(connections, Players.PlayerRemoving:Connect(function()
		dirty = true
	end))
	table.insert(connections, StateController.PublicChanged:Connect(function(_key: string, path: { string | number }?)
		if path == nil or #path == 0 or path[1] == "Followers" then
			dirty = true
		end
	end))
	table.insert(connections, StateController.observe({ "Settings", "ShowFollowers" }, function()
		dirty = true
	end))
	table.insert(connections, RunService.RenderStepped:Connect(render))
end

function FollowerRenderer.stop()
	for _, connection in connections do
		if typeof(connection) == "RBXScriptConnection" then
			connection:Disconnect()
		elseif type(connection) == "function" then
			connection()
		else
			connection:Disconnect()
		end
	end
	table.clear(connections)
	for key in followers do
		destroy(key)
	end
	if container then
		container:Destroy()
		container = nil
	end
end

return FollowerRenderer

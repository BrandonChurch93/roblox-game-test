--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Copy = require(Shared.Copy)
local Format = require(Shared.Format)
local Goals = require(Shared.Goals)
local Text = require(Shared.Config.Text) :: any
local TutorialFlow = require(Shared.TutorialFlow)
local Vehicles = require(Shared.Config.Vehicles) :: any
local World = require(Shared.Config.World) :: any
local ClientTestBus = require(script.Parent.ClientTestBus)
local HudController = require(script.Parent.HudController)
local StateController = require(script.Parent.StateController)

local GoalController = {}

local WATCHED: { StateController.Path } = {
	"Cash",
	"Home",
	"Sprint",
	"Vehicles",
	"UnlockedDistricts",
	"Tutorial",
	"Rank",
}

local player = Players.LocalPlayer
local current: Goals.Goal? = nil
local marked: string? = nil
local stopObservers: { () -> () } = {}

local function owned(): Goals.Owned
	local home = StateController.get("Home") or {}
	local sprint = StateController.get("Sprint") or {}
	local vehicles = StateController.get("Vehicles") or {}
	return {
		HomeTier = home.Tier or 1,
		Treadmill = sprint.Treadmill or 1,
		Vehicles = vehicles.Owned or { [Vehicles.StarterVehicle] = true },
		Unlocked = StateController.get("UnlockedDistricts") or {},
		Rank = StateController.get("Rank") or 0,
	}
end

local function keyOf(goal: Goals.Goal): string
	return `{goal.Kind}:{goal.Id}`
end

local function landmarkOf(goal: Goals.Goal): any
	for _, row in World.Landmarks do
		if row.Id == goal.Landmark then
			return row
		end
	end
	return nil
end

local function pointOf(goal: Goals.Goal): Vector2?
	if goal.Landmark then
		local row = landmarkOf(goal)
		return if row then Vector2.new(row.Position[1], row.Position[2]) else nil
	end
	local plot = World.Plots[StateController.getPublic(player.UserId, { "Plot" })]
	return if plot then Vector2.new(plot.FrontCenter[1], plot.FrontCenter[2]) else nil
end

local function refresh()
	local tutorial = TutorialFlow.normalize(StateController.get("Tutorial"))
	local goal = if tutorial.Done then Goals.pick(owned()) else nil
	if marked and (goal == nil or keyOf(goal) ~= marked) then
		marked = nil
		HudController.setMarker(nil)
	end
	current = goal
	if not goal then
		HudController.setGoal(nil)
		return
	end
	local place = if goal.Landmark then landmarkOf(goal) else nil
	HudController.setGoal({
		Thing = goal.Name,
		Place = if place then Copy.named(Text.Hud.GoalPlace, { place = place.Name }) else nil,
		Price = Format.cash(goal.Price),
		Progress = Goals.progress(StateController.get("Cash") or 0, goal.Price),
	})
end

-- Tapping the chip marks where the goal is bought; tapping again clears the mark.
local function toggleMarker()
	local goal = current
	if not goal then
		return
	end
	local key = keyOf(goal)
	if marked == key then
		marked = nil
		HudController.setMarker(nil)
		return
	end
	local point = pointOf(goal)
	if point then
		marked = key
		HudController.setMarker(point)
	end
end

function GoalController.init()
	ClientTestBus.register("goal", function()
		local goal = current
		return {
			Kind = if goal then goal.Kind else nil,
			Id = if goal then goal.Id else nil,
			Name = if goal then goal.Name else nil,
			Price = if goal then goal.Price else nil,
			Marked = marked,
		}
	end)
	ClientTestBus.register("goalTap", function()
		toggleMarker()
		return { Marked = marked }
	end)
end

function GoalController.start()
	for _, path in WATCHED do
		table.insert(stopObservers, StateController.observe(path, refresh))
	end
	HudController.GoalActivated:Connect(toggleMarker)
	refresh()
end

function GoalController.stop()
	for _, stop in stopObservers do
		stop()
	end
	table.clear(stopObservers)
end

return GoalController

--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Config = require(Shared.Config.Input) :: any
local Signal = require(Shared.Signal)
local ClientTestBus = require(script.Parent.ClientTestBus)
local UIController = require(script.Parent.UIController)

local InputController = {}

-- Photo turns every context off: the photo camera reads its own keys, and a stray Tab or pad tap opened a screen over it.
export type Mode = "OnFoot" | "Driving" | "Photo"
export type Device = "Keyboard" | "Gamepad" | "Touch"

local FOLDER_NAME = "Input"

InputController.Fired = Signal.new()
InputController.Released = Signal.new()
InputController.DeviceChanged = Signal.new()

local contexts: { [string]: InputContext } = {}
local actions: { [string]: { InputAction } } = {}
local rows: { [string]: any } = {}
local handlers: { [string]: Signal.Signal<...any> } = {}
local counts: { [string]: number } = {}
local mode: Mode = "OnFoot"
local menuOpen = false

local function keyCode(name: string): Enum.KeyCode
	return (Enum.KeyCode :: any)[name]
end

local function signalFor(name: string): Signal.Signal<...any>
	local signal = handlers[name]
	if not signal then
		signal = Signal.new()
		handlers[name] = signal
	end
	return signal
end

local function fire(name: string)
	counts[name] = (counts[name] or 0) + 1
	signalFor(name):Fire()
	InputController.Fired:Fire(name)
end

local function bind(action: InputAction, props: { [string]: string })
	local binding = Instance.new("InputBinding")
	for property, key in props do
		(binding :: any)[property] = keyCode(key)
	end
	binding.Parent = action
end

local function makeAction(context: InputContext, name: string, kind: string): InputAction
	local action = Instance.new("InputAction")
	action.Name = name
	action.Type = (Enum.InputActionType :: any)[kind]
	action.Parent = context
	return action
end

local function buildRow(row: any)
	rows[row.Name] = row
	actions[row.Name] = {}
	for _, contextName in row.Contexts do
		local action = makeAction(contexts[contextName], row.Name, row.Kind)
		for _, key in row.Keys or {} do
			bind(action, { KeyCode = key })
		end
		for _, key in row.Pad or {} do
			bind(action, { KeyCode = key })
		end
		for _, axes in row.Axes or {} do
			bind(action, axes)
		end
		if row.Kind == "Bool" then
			action.Pressed:Connect(function()
				fire(row.Name)
			end)
			action.Released:Connect(function()
				InputController.Released:Fire(row.Name)
			end)
		end
		table.insert(actions[row.Name], action)
	end
end

-- One D pad direction carries two actions: a tap and a hold.
local function buildPad(contextName: string, key: string)
	local tap: string? = nil
	local hold: string? = nil
	for _, row in Config.Actions do
		if row.PadTap == key and table.find(row.Contexts, contextName) then
			tap = row.Name
		end
		if row.PadHold == key and table.find(row.Contexts, contextName) then
			hold = row.Name
		end
	end
	if not tap and not hold then
		return
	end
	local action = makeAction(contexts[contextName], key, "Bool")
	bind(action, { KeyCode = key })
	local pressId = 0
	local held = false
	action.Pressed:Connect(function()
		pressId += 1
		held = false
		local mine = pressId
		if hold then
			task.delay(Config.PadHoldSeconds, function()
				if pressId == mine and action:GetState() == true then
					held = true
					fire(hold)
				end
			end)
		end
	end)
	action.Released:Connect(function()
		pressId += 1
		if tap and not held then
			fire(tap)
		end
	end)
end

local function refresh()
	contexts.Menus.Enabled = menuOpen
	contexts.OnFoot.Enabled = not menuOpen and mode == "OnFoot"
	contexts.Driving.Enabled = mode == "Driving"
end

function InputController.on(name: string, handler: () -> ()): Signal.Connection
	if not rows[name] then
		error("InputController: no action named " .. tostring(name), 2)
	end
	return signalFor(name):Connect(handler)
end

function InputController.trigger(name: string)
	if not rows[name] then
		error("InputController: no action named " .. tostring(name), 2)
	end
	fire(name)
end

function InputController.value(name: string): any
	for _, action in actions[name] or {} do
		local context = action.Parent :: InputContext
		if context.Enabled then
			return action:GetState()
		end
	end
	return nil
end

function InputController.setMode(newMode: Mode)
	mode = newMode
	refresh()
end

function InputController.mode(): Mode
	return mode
end

function InputController.device(): Device
	local preferred = UserInputService.PreferredInput
	if preferred == Enum.PreferredInput.Touch then
		return "Touch"
	elseif preferred == Enum.PreferredInput.Gamepad then
		return "Gamepad"
	end
	return "Keyboard"
end

function InputController.hint(name: string): string?
	local row = rows[name]
	local device = InputController.device()
	if not row or device == "Touch" then
		return nil
	end
	local key: string? = if device == "Gamepad" then (row.Pad and row.Pad[1]) else (row.Keys and row.Keys[1])
	if not key then
		return nil
	end
	return Config.KeyLabels[key] or key
end

function InputController.snapshot(): { [string]: any }
	local enabled = {}
	for name, context in contexts do
		enabled[name] = context.Enabled
	end
	local list = {}
	for name, made in actions do
		local bindings = 0
		for _, action in made do
			bindings += #action:GetChildren()
		end
		list[name] = { Contexts = #made, Bindings = bindings }
	end
	return { Mode = mode, MenuOpen = menuOpen, Device = InputController.device(), Enabled = enabled, Actions = list, Counts = table.clone(counts) }
end

function InputController.init()
	local folder = Instance.new("Folder")
	folder.Name = FOLDER_NAME
	for name, settings in Config.Contexts do
		local context = Instance.new("InputContext")
		context.Name = name
		context.Priority = settings.Priority
		context.Sink = settings.Sink
		context.Parent = folder
		contexts[name] = context
	end
	for _, row in Config.Actions do
		buildRow(row)
	end
	for contextName in Config.Contexts do
		for _, key in Config.DPad do
			buildPad(contextName, key)
		end
	end
	refresh()
	folder.Parent = Players.LocalPlayer:WaitForChild("PlayerScripts")
	ClientTestBus.register("inputState", function()
		return InputController.snapshot()
	end)
	ClientTestBus.register("inputMode", function(arguments: ClientTestBus.Arguments)
		InputController.setMode(arguments.Mode)
		return InputController.snapshot().Enabled
	end)
end

function InputController.start()
	UIController.Changed:Connect(function()
		menuOpen = UIController.isBlocking()
		refresh()
	end)
	InputController.on("Close", UIController.back)
	for actionName, screenName in Config.Screens do
		InputController.on(actionName, function()
			if UIController.has(screenName) then
				UIController.toggle(screenName)
			end
		end)
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
		InputController.DeviceChanged:Fire(InputController.device())
	end)
end

return InputController

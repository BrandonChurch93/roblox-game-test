--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Spring = require(Shared.Spring)
local Theme = require(script.Parent.Theme)

local Motion = {}

local MOTION = Theme.Motion
local REST = 1

local reduced = false
local active: { [UIScale]: Spring.Spring } = {}
local activeCount = 0
local stepConnection: RBXScriptConnection? = nil

local function step(dt: number)
	for scale, spring in active do
		if scale.Parent == nil then
			active[scale] = nil
			activeCount -= 1
			continue
		end
		scale.Scale = spring:step(dt)
		if spring:isResting() then
			scale.Scale = spring.Target
			active[scale] = nil
			activeCount -= 1
		end
	end
	if activeCount <= 0 and stepConnection then
		activeCount = 0
		stepConnection:Disconnect()
		stepConnection = nil
	end
end

local function springFor(scale: UIScale): Spring.Spring
	local spring = active[scale]
	if not spring then
		spring = Spring.new(scale.Scale, MOTION.SpringFrequency, MOTION.SpringDamping)
		active[scale] = spring
		activeCount += 1
		if not stepConnection then
			stepConnection = RunService.RenderStepped:Connect(step)
		end
	end
	return spring
end

function Motion.setReduced(value: boolean)
	reduced = value
end

function Motion.isReduced(): boolean
	return reduced
end

function Motion.tween(instance: Instance, seconds: number, goals: { [string]: any }, style: Enum.EasingStyle?, direction: Enum.EasingDirection?): Tween
	local info = TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out)
	local tween = TweenService:Create(instance, info, goals)
	tween:Play()
	return tween
end

function Motion.to(scale: UIScale, target: number)
	if reduced then
		Motion.stop(scale)
		scale.Scale = target
		return
	end
	springFor(scale).Target = target
end

function Motion.stop(scale: UIScale)
	if active[scale] then
		active[scale] = nil
		activeCount -= 1
	end
end

function Motion.pop(scale: UIScale)
	if reduced then
		scale.Scale = REST
		return
	end
	local spring = springFor(scale)
	spring.Value = MOTION.PopFrom
	spring.Velocity = 0
	spring.Target = REST
	scale.Scale = MOTION.PopFrom
end

function Motion.pressable(hit: GuiButton, scale: UIScale, isEnabled: (() -> boolean)?): { RBXScriptConnection }
	local hovering = false
	local pressing = false
	local function update()
		if isEnabled and not isEnabled() then
			Motion.to(scale, REST)
		elseif pressing then
			Motion.to(scale, MOTION.PressScale)
		elseif hovering then
			Motion.to(scale, MOTION.HoverScale)
		else
			Motion.to(scale, REST)
		end
	end
	return {
		hit.MouseEnter:Connect(function()
			hovering = true
			update()
		end),
		hit.MouseLeave:Connect(function()
			hovering = false
			pressing = false
			update()
		end),
		hit.MouseButton1Down:Connect(function()
			pressing = true
			update()
		end),
		hit.MouseButton1Up:Connect(function()
			pressing = false
			update()
		end),
		hit.SelectionGained:Connect(function()
			hovering = true
			update()
		end),
		hit.SelectionLost:Connect(function()
			hovering = false
			pressing = false
			update()
		end),
	}
end

function Motion.enter(group: CanvasGroup, mover: GuiObject, rest: UDim2)
	group.GroupTransparency = 1
	if reduced then
		mover.Position = rest
	else
		mover.Position = rest + UDim2.fromOffset(0, MOTION.RisePixels)
		Motion.tween(mover, MOTION.Base, { Position = rest })
	end
	Motion.tween(group, MOTION.Base, { GroupTransparency = 0 })
end

function Motion.leave(group: CanvasGroup, mover: GuiObject, rest: UDim2, onDone: () -> ())
	if not reduced then
		Motion.tween(mover, MOTION.Fast, { Position = rest + UDim2.fromOffset(0, MOTION.RisePixels) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end
	local tween = Motion.tween(group, MOTION.Fast, { GroupTransparency = 1 })
	tween.Completed:Once(onDone)
end

function Motion.shake(target: GuiObject)
	if reduced then
		return
	end
	local rest = target.Position
	local pixels = MOTION.ShakePixels
	local quarter = MOTION.ShakeSeconds / 4
	task.spawn(function()
		for _, offset in { -pixels, pixels, -pixels / 2, 0 } do
			local tween = Motion.tween(target, quarter, { Position = rest + UDim2.fromOffset(offset, 0) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
			tween.Completed:Wait()
			if target.Parent == nil then
				return
			end
		end
		target.Position = rest
	end)
end

return Motion

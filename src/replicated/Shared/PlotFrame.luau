--!strict
-- The local frame of a plot (`04-WORLD.md` section 6): origin at FrontCenter, +X to the right when you face
-- the home from the street, +Z from the street into the plot. Requires nothing.
local PlotFrame = {}

export type Plot = { AngleDeg: number, FrontCenter: { number }, [string]: any }

local function axes(plot: Plot): (number, number, number, number)
	local radians = math.rad(plot.AngleDeg)
	local sin, cos = math.sin(radians), math.cos(radians)
	return cos, sin, sin, -cos
end

function PlotFrame.toWorld(plot: Plot, localX: number, localZ: number): (number, number)
	local rightX, rightZ, depthX, depthZ = axes(plot)
	local front = plot.FrontCenter
	return front[1] + rightX * localX + depthX * localZ, front[2] + rightZ * localX + depthZ * localZ
end

function PlotFrame.toLocal(plot: Plot, x: number, z: number): (number, number)
	local rightX, rightZ, depthX, depthZ = axes(plot)
	local dx, dz = x - plot.FrontCenter[1], z - plot.FrontCenter[2]
	return dx * rightX + dz * rightZ, dx * depthX + dz * depthZ
end

-- A CFrame at FrontCenter that looks into the plot. A plot point (x, z) at height y is
-- `cframe * Vector3.new(x, y, -z)`: the plot frame is the mirror of a CFrame's own Z.
function PlotFrame.cframe(plot: Plot, y: number): CFrame
	local _, _, depthX, depthZ = axes(plot)
	local front = Vector3.new(plot.FrontCenter[1], y, plot.FrontCenter[2])
	return CFrame.lookAt(front, front + Vector3.new(depthX, 0, depthZ))
end

function PlotFrame.point(plot: Plot, y: number, localX: number, localZ: number, height: number?): Vector3
	local x, z = PlotFrame.toWorld(plot, localX, localZ)
	return Vector3.new(x, y + (height or 0), z)
end

return PlotFrame

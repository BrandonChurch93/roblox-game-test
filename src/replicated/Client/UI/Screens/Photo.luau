--!strict
local Controllers = script.Parent.Parent.Parent:WaitForChild("Controllers")

return {
	Name = "Photo",
	Launch = function()
		(require(Controllers.PhotoController) :: any).enter()
	end,
}

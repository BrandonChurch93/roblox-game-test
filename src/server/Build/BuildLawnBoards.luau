--!strict
type Ctx = { load: (ModuleScript) -> any }

local BUILDER = "BuildLawnBoards"
local UP = Vector3.yAxis

local function modules(ctx: Ctx)
	local Shared = game.ReplicatedStorage.Source.Shared
	local Build = game.ServerScriptService.Source.Build
	return {
		World = ctx.load(Shared.Config.World),
		Palette = ctx.load(Shared.Config.WorldPalette),
		Theme = ctx.load(Shared.Config.Theme),
		Stats = ctx.load(Shared.Config.Stats),
		Kit = ctx.load(Build.Kit),
	}
end

local function boardName(m: any, id: string): string
	for _, row in m.Stats.Leaderboards do
		if row.Id == id then
			return row.Name
		end
	end
	error(`BuildLawnBoards: no board {id} in Stats.Leaderboards`, 0)
end

local function ground(m: any, x: number, z: number): number
	local params = RaycastParams.new()
	local world = workspace:FindFirstChild("World")
	local proxies = world and world:FindFirstChild("Proxies")
	local excluded: { Instance } = {}
	if proxies then
		table.insert(excluded, proxies)
	end
	local runtime = workspace:FindFirstChild("Runtime")
	if runtime then
		table.insert(excluded, runtime)
	end
	params.ExcludeInstances = excluded
	local top: number = m.World.LawnBoards.ProbeTopStuds
	local hit = workspace:Raycast(Vector3.new(x, top, z), Vector3.new(0, -top - 200, 0), params)
	assert(hit, `BuildLawnBoards: no ground at {x}, {z}`)
	return hit.Position.Y
end

local function themeColor(m: any, token: string): Color3
	return m.Kit.color(m.Theme.Color[token])
end

local function font(m: any, weight: string): Font
	return Font.fromName(m.Theme.Font.Family, (Enum.FontWeight :: any)[weight])
end

local function label(m: any, name: string, text: string, color: Color3, weight: string, align: Enum.TextXAlignment, parent: Instance): TextLabel
	local item = Instance.new("TextLabel")
	item.Name = name
	item.BackgroundTransparency = 1
	item.Text = text
	item.TextScaled = true
	item.TextColor3 = color
	item.TextXAlignment = align
	item.TextTruncate = Enum.TextTruncate.AtEnd
	item.FontFace = font(m, weight)
	item.Parent = parent
	return item
end

-- Rows are written later by LeaderboardService; the generator leaves them empty.
local function face(m: any, part: BasePart, adornee: BasePart, side: Enum.NormalId, title: string)
	local c = m.World.LawnBoards
	local gui = Instance.new("SurfaceGui")
	gui.Name = side.Name
	gui.Face = side
	gui.Adornee = adornee
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = c.PixelsPerStud
	gui.LightInfluence = 1
	gui.Parent = part
	local header = Instance.new("Frame")
	header.Name = "Header"
	header.BorderSizePixel = 0
	header.BackgroundColor3 = m.Kit.color(m.Palette[c.Colors.Header])
	header.Size = UDim2.fromScale(1, c.HeaderShare)
	header.Parent = gui
	local heading = label(m, "Title", title, themeColor(m, c.Text.Header), m.Theme.Font.Display, Enum.TextXAlignment.Center, header)
	heading.AnchorPoint = Vector2.new(0.5, 0.5)
	heading.Position = UDim2.fromScale(0.5, 0.5)
	heading.Size = UDim2.fromScale(1 - 2 * c.PaddingShare, c.RowTextShare)
	local rowShare = (1 - c.HeaderShare) / c.Rows
	for index = 1, c.Rows do
		local row = Instance.new("Frame")
		row.Name = "Row" .. index
		row.BorderSizePixel = 0
		row.BackgroundColor3 = themeColor(m, c.Text.Row)
		-- Every other row is banded, so a board with few names still reads as a table.
		row.BackgroundTransparency = if index % 2 == 0 then c.StripeTransparency else 1
		row.Position = UDim2.fromScale(c.PaddingShare, c.HeaderShare + rowShare * (index - 1))
		row.Size = UDim2.fromScale(1 - 2 * c.PaddingShare, rowShare)
		row.Parent = gui
		local nameShare = 1 - c.RankShare - c.ValueShare
		local rank = label(m, "Rank", "", themeColor(m, c.Text.Rank), m.Theme.Font.Display, Enum.TextXAlignment.Left, row)
		rank.AnchorPoint = Vector2.new(0, 0.5)
		rank.Position = UDim2.fromScale(0, 0.5)
		rank.Size = UDim2.fromScale(c.RankShare, c.RowTextShare)
		local name = label(m, "Player", "", themeColor(m, c.Text.Row), m.Theme.Font.Heading, Enum.TextXAlignment.Left, row)
		name.AnchorPoint = Vector2.new(0, 0.5)
		name.Position = UDim2.fromScale(c.RankShare, 0.5)
		name.Size = UDim2.fromScale(nameShare, c.RowTextShare)
		local value = label(m, "Value", "", themeColor(m, c.Text.Soft), m.Theme.Font.Numbers, Enum.TextXAlignment.Right, row)
		value.AnchorPoint = Vector2.new(1, 0.5)
		value.Position = UDim2.fromScale(1, 0.5)
		value.Size = UDim2.fromScale(c.ValueShare, c.RowTextShare)
	end
end

local function board(m: any, kit: any, row: any, parent: Instance): { [string]: any }
	local c = m.World.LawnBoards
	local Kit = m.Kit
	local x, z = row.At[1], row.At[2]
	local y = ground(m, x, z)
	local w, h, d = c.FaceStuds[1], c.FaceStuds[2], c.FaceStuds[3]
	local model = Kit.static(kit:model("LawnBoard_" .. row.Front, parent))
	local facing = Kit.facing(Vector3.new(x, y, z), c.FacingDeg)
	local right = facing.RightVector
	local center = Vector3.new(x, y + c.LiftStuds + h / 2, z)
	local frontCenter = center + facing.LookVector * (d / 4)
	local panel = Kit.part({
		Name = "Face",
		Size = Vector3.new(w, h, d / 2),
		CFrame = CFrame.lookAt(frontCenter, frontCenter + facing.LookVector),
		Color = Kit.color(m.Palette[c.Colors.Face]),
		Tag = c.Tag,
		Parent = model,
	})
	panel:AddTag("NeonSign")
	-- Measured: a second SurfaceGui on the same part does not draw, so the back side gets its own half panel.
	local backCenter = center - facing.LookVector * (d / 4)
	local backPanel = Kit.part({
		Name = "FaceBack",
		Size = Vector3.new(w, h, d / 2),
		CFrame = CFrame.lookAt(backCenter, backCenter + facing.LookVector),
		Color = Kit.color(m.Palette[c.Colors.Face]),
		Parent = model,
	})
	backPanel:AddTag("NeonSign")
	for _, side in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local id = row[side.Name]
		panel:SetAttribute(side.Name, id)
		face(m, panel, if side == Enum.NormalId.Back then backPanel else panel, side, boardName(m, id))
	end
	local postHeight = c.LiftStuds + h
	for _, side in { -1, 1 } do
		local base = Vector3.new(x, y, z) + right * side * (w / 2 + c.PostDiameterStuds / 2)
		Kit.column(base, postHeight, c.PostDiameterStuds, { Name = "Post", Color = m.Palette[c.Colors.Post], Parent = model })
	end
	local capCenter = Vector3.new(x, y + postHeight + c.CapStuds[2] / 2, z)
	Kit.part({
		Name = "Cap",
		Size = Vector3.new(c.CapStuds[1], c.CapStuds[2], c.CapStuds[3]),
		CFrame = CFrame.lookAt(capCenter, capCenter + facing.LookVector),
		Color = m.Palette[c.Colors.Cap],
		Material = Enum.Material.Metal,
		Parent = model,
	})
	Kit.ball(capCenter + UP * (c.CapStuds[2] / 2 + c.CrownDiameterStuds / 2), c.CrownDiameterStuds, {
		Name = "Crown",
		Color = m.Palette[c.Colors.Cap],
		Material = Enum.Material.Metal,
		Parent = model,
	})
	model.PrimaryPart = panel
	return { At = string.format("%.1f, %.2f, %.1f", x, y, z) }
end

local function run(ctx: Ctx)
	local m = modules(ctx)
	local kit = m.Kit.new(BUILDER)
	local removed = kit:clear()
	local parent = m.Kit.folder(m.World.LawnBoards.Zone, "Props")
	local notes: { [string]: any } = {}
	for _, row in m.World.LawnBoards.Boards do
		notes[row.Front] = board(m, kit, row, parent)
	end
	local report = kit:report()
	report.Removed = removed
	report.Notes = notes
	return report
end

return { run = run }

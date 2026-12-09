--!strict
local CollectionService = game:GetService("CollectionService")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserService = game:GetService("UserService")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Format = require(Shared.Format)
local Log = require(Shared.Log)
local Net = require(Shared.Net)
local Types = require(Shared.Types)
local Balance = require(Shared.Config.Balance) :: any
local Game = require(Shared.Config.Game) :: any
local Races = require(Shared.Config.Races) :: any
local Stats = require(Shared.Config.Stats) :: any
local Text = require(Shared.Config.Text) :: any
local World = require(Shared.Config.World) :: any
local ActorService = require(script.Parent.ActorService)
local AdminService = require(script.Parent.AdminService)

local LeaderboardService = {}

type Actor = Types.Actor
-- One board as the player sees it: a board of Stats.Leaderboards, or for a PerRoute board one route of it.
export type Board = { Key: string, Source: string, Kind: string, Ascending: boolean }
export type Row = { Rank: number, UserId: number, Name: string, Value: number, Mine: boolean? }
type Store = {
	set: (self: Store, key: string, value: number) -> (),
	top: (self: Store, ascending: boolean, count: number) -> { { key: string, value: number } },
}

local TAG = "Leaderboards"
local LAWN = World.LawnBoards
local LAWN_SIDES = { "Front", "Back" }
local CASH_SCALE = 1000000
local MS = 1000

local boards: { [string]: Board } = {}
local stores: { [string]: Store } = {}
local cache: { [string]: { Row } } = {}
local written: { [number]: { [string]: number } } = {}
local lastWrite: { [number]: number } = {}
local writeCounts: { [number]: number } = {}
local names: { [number]: string } = {}
local connections: { RBXScriptConnection } = {}
local refreshing = false
local elapsed = 0

-- In Studio with the mock store the boards live in memory with the same interface, so tests never touch live data.
local function memoryStore(): Store
	local values: { [string]: number } = {}
	local store = {}
	function store.set(_self: Store, key: string, value: number)
		values[key] = value
	end
	function store.remove(_self: Store, key: string)
		values[key] = nil
	end
	function store.top(_self: Store, ascending: boolean, count: number): { { key: string, value: number } }
		local list: { { key: string, value: number } } = {}
		for key, value in values do
			table.insert(list, { key = key, value = value })
		end
		table.sort(list, function(a, b)
			if a.value == b.value then
				return a.key < b.key
			end
			return if ascending then a.value < b.value else a.value > b.value
		end)
		while #list > count do
			table.remove(list)
		end
		return list
	end
	return store :: any
end

local function orderedStore(name: string): Store
	local ordered = DataStoreService:GetOrderedDataStore(name)
	local store = {}
	function store.set(_self: Store, key: string, value: number)
		local ok, why = pcall(function()
			ordered:SetAsync(key, value)
		end)
		if not ok then
			Log.warn(TAG, "Board %s not written: %s", name, tostring(why))
		end
	end
	function store.top(_self: Store, ascending: boolean, count: number): { { key: string, value: number } }
		local ok, result = pcall(function()
			return ordered:GetSortedAsync(ascending, count):GetCurrentPage()
		end)
		if not ok then
			Log.warn(TAG, "Board %s not read: %s", name, tostring(result))
			return {}
		end
		return result
	end
	return store :: any
end

local function useMemory(): boolean
	return RunService:IsStudio() and Game.UseMockStoreInStudio
end

local function kindOf(source: string): string
	if source == "LifetimeCash" then
		return "cash"
	elseif source == "RaceBestTime" then
		return "time"
	end
	return "count"
end

local function buildBoards()
	table.clear(boards)
	for _, row in Stats.Leaderboards do
		if row.PerRoute then
			for _, route in Races.Routes do
				boards[route.Id] = { Key = route.Id, Source = row.Source, Kind = kindOf(row.Source), Ascending = true }
			end
		else
			boards[row.Id] = { Key = row.Id, Source = row.Source, Kind = kindOf(row.Source), Ascending = false }
		end
	end
	for key in boards do
		if not stores[key] then
			stores[key] = if useMemory() then memoryStore() else orderedStore(Balance.LeaderboardStorePrefix .. key)
		end
	end
end

-- The value a player shows on a board, or nil when they are not on it.
function LeaderboardService.valueOf(data: Types.PlayerData, board: Board): number?
	local source = board.Source
	if source == "LifetimeCash" then
		return data.LifetimeCash
	elseif source == "IndexCount" then
		local count = 0
		for _ in data.Index do
			count += 1
		end
		return count
	elseif source == "RaceBestTime" then
		local record = data.Races[board.Key]
		return if record and record.BestTime > 0 then record.BestTime else nil
	elseif string.sub(source, 1, 5) == "Stat:" then
		return (data.Stats :: any)[string.sub(source, 6)] or 0
	end
	return nil
end

-- Ordered stores hold integers: cash as a log scale, race times in milliseconds.
function LeaderboardService.encode(board: Board, value: number): number
	if board.Kind == "cash" then
		return math.floor(math.log10(value + 1) * CASH_SCALE)
	elseif board.Kind == "time" then
		return math.floor(value * MS + 0.5)
	end
	return math.floor(value)
end

function LeaderboardService.decode(board: Board, stored: number): number
	if board.Kind == "cash" then
		return 10 ^ (stored / CASH_SCALE) - 1
	elseif board.Kind == "time" then
		return stored / MS
	end
	return stored
end

local function nameOf(userId: number): string
	return names[userId] or tostring(userId)
end

local function learnNames(ids: { number })
	local missing: { number } = {}
	for _, id in ids do
		if not names[id] and id > 0 then
			table.insert(missing, id)
		end
	end
	if #missing == 0 then
		return
	end
	local ok, result = pcall(function()
		return UserService:GetUserInfosByUserIdsAsync(missing)
	end)
	if ok and type(result) == "table" then
		for _, info in result do
			names[info.Id] = info.DisplayName
		end
	end
end

local function encodedValues(data: Types.PlayerData): { [string]: number }
	local values: { [string]: number } = {}
	for key, board in boards do
		local value = LeaderboardService.valueOf(data, board)
		if value then
			values[key] = LeaderboardService.encode(board, value)
		end
	end
	return values
end

-- Writes only the values that changed since this server last wrote them, and never twice in one refresh interval.
local function writeValues(userId: number, values: { [string]: number }): boolean
	local now = os.clock()
	local last = lastWrite[userId]
	if last and now - last < Balance.LeaderboardRefreshSeconds then
		return false
	end
	local mine = written[userId] or {}
	written[userId] = mine
	local any = false
	for key, stored in values do
		if mine[key] ~= stored then
			mine[key] = stored
			stores[key]:set(tostring(userId), stored)
			any = true
		end
	end
	if any then
		lastWrite[userId] = now
		writeCounts[userId] = (writeCounts[userId] or 0) + 1
	end
	return any
end

local function writePlayer(actor: Actor)
	local data = actor.Data :: Types.PlayerData?
	if data and not actor.Simulated then
		writeValues(actor.UserId, encodedValues(data))
	end
end

-- On leaving, the last values wait out the interval if a write was just made, so the cap holds.
local function writeOnLeave(actor: Actor)
	local data = actor.Data :: Types.PlayerData?
	if not data or actor.Simulated then
		return
	end
	local userId = actor.UserId
	local values = encodedValues(data)
	local last = lastWrite[userId]
	local wait = if last then Balance.LeaderboardRefreshSeconds - (os.clock() - last) else 0
	task.delay(math.max(0, wait), function()
		writeValues(userId, values)
		written[userId] = nil
	end)
end

-- Test hook for G14.7: the stored writes made for one player, and a way to write as the refresh does.
function LeaderboardService.writeCount(userId: number): number
	return writeCounts[userId] or 0
end

function LeaderboardService.writeNow(userId: number, data: Types.PlayerData): boolean
	return writeValues(userId, encodedValues(data))
end

-- Only the in-memory boards of a Studio test can forget a row.
function LeaderboardService.forgetForTest(userId: number)
	if not useMemory() then
		return
	end
	for _, store in stores do
		(store :: any):remove(tostring(userId))
	end
	written[userId] = nil
	lastWrite[userId] = nil
	writeCounts[userId] = nil
end

function LeaderboardService.refresh()
	if refreshing then
		return
	end
	refreshing = true
	for _, actor in ActorService.all() do
		writePlayer(actor)
	end
	for key, board in boards do
		local rows: { Row } = {}
		local ids: { number } = {}
		for index, entry in stores[key]:top(board.Ascending, Balance.LeaderboardTopCount) do
			local userId = tonumber(entry.key) or 0
			table.insert(ids, userId)
			table.insert(rows, { Rank = index, UserId = userId, Name = "", Value = LeaderboardService.decode(board, entry.value) })
		end
		learnNames(ids)
		for _, row in rows do
			row.Name = nameOf(row.UserId)
		end
		cache[key] = rows
	end
	refreshing = false
	LeaderboardService.fillLawn()
end

local function shown(board: Board, value: number): string
	if board.Kind == "cash" then
		return Format.cash(value)
	elseif board.Kind == "time" then
		return Format.raceTime(value)
	end
	return Format.number(value)
end

local function fillSide(part: Instance, side: string): boolean
	local board = boards[part:GetAttribute(side) :: string]
	local gui = part:FindFirstChild(side)
	if not board or not gui then
		return false
	end
	local rows = cache[board.Key] or {}
	for index = 1, LAWN.Rows do
		local frame = gui:FindFirstChild("Row" .. index)
		local rank = frame and frame:FindFirstChild("Rank") :: TextLabel?
		local name = frame and frame:FindFirstChild("Player") :: TextLabel?
		local value = frame and frame:FindFirstChild("Value") :: TextLabel?
		if rank and name and value then
			local row = rows[index]
			rank.Text = if row then Format.number(row.Rank) else ""
			name.Text = if row then row.Name elseif index == 1 then Text.Leaderboards.Empty else ""
			value.Text = if row then shown(board, row.Value) else ""
		end
	end
	return true
end

-- The City Hall lawn boards show the global top rows; BuildLawnBoards builds them and only their text changes here.
function LeaderboardService.fillLawn(): number
	local filled = 0
	for _, part in CollectionService:GetTagged(LAWN.Tag) do
		for _, side in LAWN_SIDES do
			if fillSide(part, side) then
				filled += 1
			end
		end
	end
	return filled
end

local function serverRows(board: Board): { Row }
	local rows: { Row } = {}
	for _, actor in ActorService.all() do
		local data = actor.Data :: Types.PlayerData?
		local value = data and LeaderboardService.valueOf(data, board)
		if value then
			local player = actor.Player
			table.insert(rows, { Rank = 0, UserId = actor.UserId, Name = if player then player.DisplayName else actor.Name, Value = value })
		end
	end
	table.sort(rows, function(a, b)
		if a.Value == b.Value then
			return a.UserId < b.UserId
		end
		return if board.Ascending then a.Value < b.Value else a.Value > b.Value
	end)
	for index, row in rows do
		row.Rank = index
	end
	return rows
end

function LeaderboardService.rows(actor: Actor?, key: string, global: boolean): { [string]: any }?
	local board = boards[key]
	if not board then
		return nil
	end
	local source = if global then cache[key] or {} else serverRows(board)
	local rows: { Row } = {}
	local mine: Row? = nil
	for _, row in source do
		local copy: Row = { Rank = row.Rank, UserId = row.UserId, Name = row.Name, Value = row.Value }
		if actor and row.UserId == actor.UserId then
			copy.Mine = true
			mine = copy
		end
		table.insert(rows, copy)
	end
	if not mine and actor and actor.Data then
		local value = LeaderboardService.valueOf(actor.Data :: Types.PlayerData, board)
		if value then
			local player = actor.Player
			mine = { Rank = 0, UserId = actor.UserId, Name = if player then player.DisplayName else actor.Name, Value = value, Mine = true }
		end
	end
	return { Key = key, Kind = board.Kind, Rows = rows, Mine = mine, Loaded = not global or cache[key] ~= nil }
end

function LeaderboardService.boards(): { [string]: Board }
	return boards
end

local function registerCommands()
	AdminService.register("leaderboard", function(arguments, caller)
		local actor = if arguments.Target then AdminService.target(arguments, caller) else nil
		return LeaderboardService.rows(actor, tostring(arguments.Key), arguments.Global == true)
	end)
	-- Staging only, and only on the in memory store: fills the plain boards with the given names so a capture shows a full board.
	AdminService.register("leaderboardStage", function(arguments)
		if not useMemory() then
			return false
		end
		local list = arguments.Names or {}
		for index, name in list do
			local userId = -(LAWN.StageUserIdBase + index)
			names[userId] = tostring(name)
			local share = #list - index + 1
			for key, board in boards do
				if not board.Ascending then
					local value = if board.Kind == "cash" then 2 ^ (share + 12) else share * 7
					stores[key]:set(tostring(userId), LeaderboardService.encode(board, value))
				end
			end
		end
		LeaderboardService.refresh()
		return #list
	end)
	AdminService.register("leaderboardRefresh", function()
		LeaderboardService.refresh()
		local counts = {}
		for key, rows in cache do
			counts[key] = #rows
		end
		return counts
	end)
end

function LeaderboardService.init()
	buildBoards()
	registerCommands()
end

function LeaderboardService.start()
	Net.on("Leaderboard", function(player: Player, key: string, global: boolean)
		local actor = ActorService.get(player)
		if not actor or not actor.Data then
			return false, Net.Reason.NotReady
		end
		local result = LeaderboardService.rows(actor, key, global)
		if not result then
			return false, Net.Reason.NotFound
		end
		return true, result
	end)
	table.insert(connections, ActorService.Removing:Connect(writeOnLeave))
	task.spawn(LeaderboardService.refresh)
	table.insert(connections, RunService.Heartbeat:Connect(function(dt: number)
		elapsed += dt
		if elapsed >= Balance.LeaderboardRefreshSeconds then
			elapsed = 0
			task.spawn(LeaderboardService.refresh)
		end
	end))
end

function LeaderboardService.stop()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
end

return LeaderboardService

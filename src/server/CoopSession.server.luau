-- Single shared session. The server decides assignments, movement hits, and progress.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local shared = ReplicatedStorage:WaitForChild("Shared")
local puzzle = require(shared:WaitForChild("Puzzles"):WaitForChild("Axolotl16"))
local PuzzleState = require(shared:WaitForChild("PuzzleState"))
local ColorBalance = require(shared:WaitForChild("ColorBalance"))
local world = workspace:WaitForChild("DuoMosaicWorld")
world:WaitForChild("Ready")
local tiles = world:WaitForChild("Tiles")
local state = PuzzleState.new(puzzle)
local sets, totals = ColorBalance.partition(puzzle)
local seats = { {}, {} }
local contributions = {}
local contributorNames = {}
local remaining = {}
local roundTime = 0
local completionTime = nil
local roundId = 1
local function resetRemaining()
	remaining = {}
	for _, color in ipairs(puzzle.colors) do remaining[color.key] = 0 end
	for _, row in ipairs(puzzle.rows) do
		for column = 1, puzzle.size do
			local key = string.sub(row, column, column)
			if remaining[key] then remaining[key] += 1 end
		end
	end
end
resetRemaining()
local function nextColor(slot)
	for _, key in ipairs(sets[slot]) do
		if remaining[key] > 0 then return key end
	end
	return ""
end
local colors = {}
for _, color in ipairs(puzzle.colors) do colors[color.key] = color.color end
local setLookup = { {}, {} }
for i = 1, 2 do for _, key in ipairs(sets[i]) do setLookup[i][key] = true end end
local remotes = Instance.new("Folder")
remotes.Name = "MosaicRemotes"
local event = Instance.new("RemoteEvent")
event.Name = "Session"
event.Parent = remotes
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = { tiles }
local lastAction = {}

local function seatFor(player)
	for i = 1, 2 do if seats[i].player == player then return i end end
	return nil
end
local function bothPresent()
	return seats[1].player ~= nil and seats[2].player ~= nil
end
local function tileUnder(player)
	local character = player and player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 or humanoid.FloorMaterial == Enum.Material.Air then return nil end
	local hit = workspace:Raycast(root.Position, Vector3.new(0, -8, 0), params)
	return hit and hit.Instance or nil
end
local function snapshot(player)
	local slot = seatFor(player)
	local other = slot and (3 - slot) or nil
	local partner = other and seats[other].player
	local scores = {}
	for userId, count in pairs(contributions) do
		table.insert(scores, { name = contributorNames[userId] or "Player", count = count, userId = userId })
	end
	table.sort(scores, function(a, b)
		if a.count == b.count then return a.userId < b.userId end
		return a.count > b.count
	end)
	return {
		seat = slot or 0,
		assigned = slot and sets[slot] or {},
		selected = slot and seats[slot].selected or "",
		individual = contributions[player.UserId] or 0,
		partnerName = partner and partner.DisplayName or "",
		partnerIndividual = partner and (contributions[partner.UserId] or 0) or 0,
		setDone = slot and seats[slot].done or 0,
		setTotal = slot and totals[slot] or 0,
		completed = state.completed,
		total = state.total,
		active = bothPresent(),
		finished = state:isComplete(),
		remaining = remaining,
		roundId = roundId,
		completionTime = completionTime or 0,
		scores = scores,
	}
end
local function broadcast(excluded)
	if not remotes.Parent then return end
	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= excluded then event:FireClient(player, "state", snapshot(player)) end
	end
end
local function fillSeats(leaving)
	for _, candidate in ipairs(Players:GetPlayers()) do
		if candidate ~= leaving and not seatFor(candidate) then
			for i = 1, 2 do
				if not seats[i].player then
					seats[i].player = candidate
					seats[i].selected = nextColor(i)
					break
				end
			end
		end
	end
end
for i = 1, 2 do seats[i].done = 0 end
local function joined(player)
	fillSeats()
	broadcast()
end
Players.PlayerAdded:Connect(joined)
Players.PlayerRemoving:Connect(function(player)
	local slot = seatFor(player)
	if slot then
		seats[slot].player = nil
		seats[slot].selected = nil
		seats[slot].ignore = nil
	end
	lastAction[player] = nil
	fillSeats(player)
	broadcast(player)
end)
fillSeats()

local function reset()
	state:restart()
	contributions = {}
	contributorNames = {}
	resetRemaining()
	roundTime = 0
	completionTime = nil
	roundId += 1
	for i = 1, 2 do
		seats[i].done = 0
		seats[i].selected = nextColor(i)
		seats[i].ignore = tileUnder(seats[i].player)
	end
	for _, tile in ipairs(tiles:GetChildren()) do
		local row, column = tile:GetAttribute("Row"), tile:GetAttribute("Column")
		local key = string.sub(puzzle.rows[row], column, column)
		tile.Color = if key == "." then puzzle.background else Color3.fromRGB(250, 247, 243)
		local number = tile:FindFirstChild("Number")
		if number then number.Enabled = true end
	end
	broadcast()
end

event.OnServerEvent:Connect(function(player, action, value)
	if action == "ready" then
		event:FireClient(player, "state", snapshot(player))
		return
	end
	local now = os.clock()
	if now - (lastAction[player] or 0) < 0.15 then return end
	lastAction[player] = now
	local slot = seatFor(player)
	if not slot then return end
	if action == "select" and type(value) == "string" and setLookup[slot][value] and remaining[value] > 0 then
		seats[slot].selected = value
		broadcast()
	elseif action == "restart" and bothPresent() then
		reset()
	end
end)
-- Expose the remote only after its server listener is ready.
remotes.Parent = ReplicatedStorage

local elapsed = 0
RunService.Heartbeat:Connect(function(dt)
	if bothPresent() and not state:isComplete() then roundTime += dt end
	elapsed += dt
	if elapsed < 0.1 then return end
	elapsed = 0
	if not bothPresent() or state:isComplete() then return end
	for i = 1, 2 do
		local seat = seats[i]
		local tile = tileUnder(seat.player)
		if tile ~= seat.ignore then
			seat.ignore = nil
			if tile then
				local row, column = tile:GetAttribute("Row"), tile:GetAttribute("Column")
				if row and column then
					local key = string.sub(puzzle.rows[row], column, column)
					if setLookup[i][key] and state:paintFor(row, column, seat.selected) == "painted" then
						seat.done += 1
						contributions[seat.player.UserId] = (contributions[seat.player.UserId] or 0) + 1
						contributorNames[seat.player.UserId] = seat.player.DisplayName
						remaining[key] -= 1
						if remaining[key] == 0 then seat.selected = nextColor(i) end
						if state:isComplete() then completionTime = roundTime end
						tile.Color = colors[key]
						local number = tile:FindFirstChild("Number")
						if number then number.Enabled = false end
						event:FireAllClients("paint", row, column)
						broadcast()
						if state:isComplete() then break end
					end
				end
			end
		end
	end
end)

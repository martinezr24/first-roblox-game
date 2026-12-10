-- One server-authoritative pair and one shared round at a time.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local shared = ReplicatedStorage:WaitForChild("Shared")
local Catalog = require(shared:WaitForChild("PuzzleCatalog"))
local PuzzleState = require(shared:WaitForChild("PuzzleState"))
local ColorBalance = require(shared:WaitForChild("ColorBalance"))
local world = require(script.Parent:WaitForChild("Modules"):WaitForChild("MosaicWorld")).create()
local catalog = Catalog.list()
assert(#catalog > 0, "No valid puzzles found in Shared/Puzzles")
local MYSTERY_VOTE = "__DUO_MYSTERY__"
assert(not Catalog.get(MYSTERY_VOTE), "Reserved mystery vote conflicts with a puzzle module")
local random = Random.new()
local defaultId = catalog[1].id
local seats = { { done = 0, vote = defaultId, ready = false }, { done = 0, vote = defaultId, ready = false } }
local phase, roundId, puzzleId = "choose", 0, nil
local puzzle, state, sets, totals, setLookup, remaining, colors
local contributions, contributorNames = {}, {}
local roundTime, completionTime, elapsed = 0, nil, 0
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
local lastAction = {}
local remotes = Instance.new("Folder")
remotes.Name = "MosaicRemotes"
local event = Instance.new("RemoteEvent")
event.Name, event.Parent = "Session", remotes

local function seatFor(player)
	for i = 1, 2 do if seats[i].player == player then return i end end
	return nil
end
local function bothPresent() return seats[1].player ~= nil and seats[2].player ~= nil end
local function nextColor(slot)
	if not sets then return "" end
	for _, key in ipairs(sets[slot]) do if remaining[key] > 0 then return key end end
	return ""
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
	local partner = slot and seats[3 - slot].player or nil
	local scores = {}
	for userId, count in pairs(contributions) do table.insert(scores, { name = contributorNames[userId] or "Player", count = count, userId = userId }) end
	table.sort(scores, function(a, b) if a.count == b.count then return a.userId < b.userId end return a.count > b.count end)
	return {
		phase = phase, puzzleId = puzzleId or "", roundId = roundId,
		seat = slot or 0, assigned = slot and sets and sets[slot] or {},
		selected = slot and seats[slot].selected or "", individual = contributions[player.UserId] or 0,
		partnerName = partner and partner.DisplayName or "", partnerIndividual = partner and (contributions[partner.UserId] or 0) or 0,
		setDone = slot and seats[slot].done or 0, setTotal = slot and totals and totals[slot] or 0,
		completed = state and state.completed or 0, total = state and state.total or 0,
		active = bothPresent(), finished = phase == "complete", remaining = remaining or {},
		completionTime = completionTime or 0, scores = scores,
		yourVote = slot and seats[slot].vote or "", partnerVote = slot and seats[3 - slot].vote or "",
		yourReady = slot and seats[slot].ready or false, partnerReady = slot and seats[3 - slot].ready or false,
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
					seats[i].player, seats[i].ready = candidate, false
					seats[i].selected = nextColor(i)
					break
				end
			end
		end
	end
end
local function resetReady() for i = 1, 2 do seats[i].ready = false end end
Players.PlayerAdded:Connect(function() fillSeats() broadcast() end)
Players.PlayerRemoving:Connect(function(player)
	local slot = seatFor(player)
	if slot then
		seats[slot].player, seats[slot].selected, seats[slot].ignore = nil, nil, nil
		resetReady()
	end
	lastAction[player] = nil
	fillSeats(player)
	broadcast(player)
end)
fillSeats()

local function startRound(id)
	local definition = Catalog.get(id)
	if not definition then return end
	puzzle, puzzleId = definition, id
	state = PuzzleState.new(puzzle)
	sets, totals = ColorBalance.partition(puzzle)
	remaining, colors, setLookup = {}, {}, { {}, {} }
	for _, entry in ipairs(puzzle.colors) do remaining[entry.key], colors[entry.key] = 0, entry.color end
	for _, row in ipairs(puzzle.rows) do
		for column = 1, puzzle.width do
			local key = string.sub(row, column, column)
			if remaining[key] then remaining[key] += 1 end
		end
	end
	for i = 1, 2 do for _, key in ipairs(sets[i]) do setLookup[i][key] = true end end
	contributions, contributorNames, roundTime, completionTime = {}, {}, 0, nil
	roundId += 1
	world:build(puzzle, roundId)
	params.FilterDescendantsInstances = { world.tiles }
	for i = 1, 2 do
		seats[i].done, seats[i].selected, seats[i].ready = 0, nextColor(i), false
		seats[i].ignore = tileUnder(seats[i].player)
	end
	phase = "playing"
	broadcast()
end
local function choosePhase(replay)
	phase = "choose"
	resetReady()
	if replay and puzzleId then
		seats[1].vote, seats[2].vote = puzzleId, puzzleId
	end
	broadcast()
end

event.OnServerEvent:Connect(function(player, action, value)
	if action == "sync" then
		event:FireClient(player, "catalog", catalog)
		event:FireClient(player, "state", snapshot(player))
		return
	end
	if action ~= "vote" and action ~= "ready" and action ~= "select" and action ~= "choose" and action ~= "replay" then return end
	local now = os.clock()
	local actionTimes = lastAction[player]
	if not actionTimes then
		actionTimes = {}
		lastAction[player] = actionTimes
	end
	if actionTimes[action] and now - actionTimes[action] < 0.12 then return end
	actionTimes[action] = now
	local slot = seatFor(player)
	if not slot then return end
	if phase == "choose" and action == "vote" and type(value) == "string" and (value == MYSTERY_VOTE or Catalog.get(value)) then
		if seats[slot].vote ~= value then seats[slot].vote = value resetReady() end
		broadcast()
	elseif phase == "choose" and action == "ready" and type(value) == "boolean" then
		seats[slot].ready = value
		if bothPresent() and seats[1].ready and seats[2].ready and seats[1].vote == seats[2].vote then
			local choice = seats[1].vote
			if choice == MYSTERY_VOTE then choice = catalog[random:NextInteger(1, #catalog)].id end
			startRound(choice)
		else
			broadcast()
		end
	elseif phase == "playing" and action == "select" and type(value) == "string" and setLookup[slot][value] and remaining[value] > 0 then
		seats[slot].selected = value
		broadcast()
	elseif (phase == "complete" or phase == "playing") and action == "choose" then
		choosePhase(false)
	elseif phase == "complete" and action == "replay" then
		choosePhase(true)
	end
end)
remotes.Parent = ReplicatedStorage

RunService.Heartbeat:Connect(function(dt)
	if phase == "playing" and bothPresent() then roundTime += dt end
	elapsed += dt
	if elapsed < 0.05 then return end
	elapsed = 0
	if phase ~= "playing" or not bothPresent() then return end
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
						if state:isComplete() then completionTime, phase = roundTime, "complete" end
						tile.Color = colors[key]
						local label = world.labelMap[(row - 1) * puzzle.width + column]
						if label then label.Visible = false end
						event:FireAllClients("paint", roundId, row, column)
						broadcast()
						if state:isComplete() then break end
					end
				end
			end
		end
	end
end)

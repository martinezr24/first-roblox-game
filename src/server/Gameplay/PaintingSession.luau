-- All mutable puzzle state and outbound messages belong to exactly one pair.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local shared = ReplicatedStorage:WaitForChild("Shared")
local Catalog = require(shared:WaitForChild("PuzzleCatalog"))
local PuzzleState = require(shared:WaitForChild("PuzzleState"))
local ColorBalance = require(shared:WaitForChild("ColorBalance"))
local MosaicWorld = require(script.Parent:WaitForChild("MosaicWorld"))
local PaintingSession = {}
local MYSTERY = "__DUO_MYSTERY__"
local random = Random.new()
local catalog = Catalog.list()
assert(#catalog > 0 and not Catalog.get(MYSTERY), "Puzzle catalog is empty or uses the reserved mystery name")

function PaintingSession.new(config, origin, members, event)
	local id = config.matchId
	local first, second = members[1], members[2]
	local self = { id = id, origin = origin, players = { first, second }, phase = "choose", roundId = 0 }
	local world = MosaicWorld.create(origin, id)
	self.world = world
	local defaultId = config.puzzleId
	local seats = { { player = first, done = 0, vote = defaultId, ready = false }, { player = second, done = 0, vote = defaultId, ready = false } }
	local puzzleId, puzzle, state, sets, totals, setLookup, remaining, colors
	local contributions, contributorNames, lastAction = {}, {}, {}
	local roundTime, completionTime, elapsed = 0, nil, 0
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	local function seatFor(player)
		for i = 1, 2 do if seats[i].player == player then return i end end
		return nil
	end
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
	function self:snapshot(player)
		local slot = seatFor(player)
		if not slot then return nil end
		local partner = seats[3 - slot].player
		local scores = {}
		for userId, count in pairs(contributions) do table.insert(scores, { name = contributorNames[userId] or "Player", count = count, userId = userId }) end
		table.sort(scores, function(a, b) if a.count == b.count then return a.userId < b.userId end return a.count > b.count end)
		return {
			sessionId = id, arenaName = world.instance.Name, arenaOrigin = origin,
			phase = self.phase, puzzleId = puzzleId or "", roundId = self.roundId,
			seat = slot, assigned = sets and sets[slot] or {}, selected = seats[slot].selected or "",
			individual = contributions[player.UserId] or 0, partnerName = partner.DisplayName,
			partnerIndividual = contributions[partner.UserId] or 0,
			setDone = seats[slot].done, setTotal = totals and totals[slot] or 0,
			completed = state and state.completed or 0, total = state and state.total or 0,
			active = true, finished = self.phase == "complete", remaining = remaining or {},
			completionTime = completionTime or 0, scores = scores,
			yourVote = seats[slot].vote, partnerVote = seats[3 - slot].vote,
			yourReady = seats[slot].ready, partnerReady = seats[3 - slot].ready,
		}
	end
	function self:broadcast()
		for _, player in ipairs(self.players) do
			if player.Parent then event:FireClient(player, "state", self:snapshot(player)) end
		end
	end
	local function resetReady() for i = 1, 2 do seats[i].ready = false end end
	local function startRound(idValue)
		local definition = Catalog.get(idValue)
		if not definition then return end
		puzzle, puzzleId = definition, idValue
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
		self.roundId += 1
		world:build(puzzle, self.roundId)
		params.FilterDescendantsInstances = { world.tiles }
		for i = 1, 2 do
			seats[i].done, seats[i].selected, seats[i].ready = 0, nextColor(i), false
			seats[i].ignore = tileUnder(seats[i].player)
		end
		self.phase = "playing"
		self:broadcast()
	end
	function self:action(player, action, value)
		local slot = seatFor(player)
		if not slot then return end
		if action ~= "vote" and action ~= "ready" and action ~= "select" and action ~= "choose" and action ~= "replay" then return end
		local now = os.clock()
		local times = lastAction[player] or {}
		lastAction[player] = times
		if times[action] and now - times[action] < 0.12 then return end
		times[action] = now
		if self.phase == "choose" and action == "vote" and type(value) == "string" and (value == MYSTERY or Catalog.get(value)) then
			if seats[slot].vote ~= value then seats[slot].vote = value resetReady() end
			self:broadcast()
		elseif self.phase == "choose" and action == "ready" and type(value) == "boolean" then
			seats[slot].ready = value
			if seats[1].ready and seats[2].ready and seats[1].vote == seats[2].vote then
				local choice = seats[1].vote
				if choice == MYSTERY then choice = catalog[random:NextInteger(1, #catalog)].id end
				startRound(choice)
			else self:broadcast() end
		elseif self.phase == "playing" and action == "select" and type(value) == "string" and setLookup[slot][value] and remaining[value] > 0 then
			seats[slot].selected = value
			self:broadcast()
		elseif (self.phase == "complete" or self.phase == "playing") and action == "choose" then
			self.phase = "choose"
			resetReady()
			self:broadcast()
		elseif self.phase == "complete" and action == "replay" then
			self.phase = "choose"
			resetReady()
			seats[1].vote, seats[2].vote = puzzleId, puzzleId
			self:broadcast()
		end
	end
	function self:step(dt)
		if self.phase == "playing" then roundTime += dt end
		elapsed += dt
		if elapsed < 0.05 then return end
		elapsed = 0
		if self.phase ~= "playing" then return end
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
							if state:isComplete() then completionTime, self.phase = roundTime, "complete" end
							tile.Color = colors[key]
							local label = world.labelMap[(row - 1) * puzzle.width + column]
							if label then label.Visible = false end
							for _, member in ipairs(self.players) do event:FireClient(member, "paint", id, self.roundId, row, column) end
							self:broadcast()
							if state:isComplete() then break end
						end
					end
				end
			end
		end
	end
	function self:destroy() world:destroy() end
	return self
end
return PaintingSession

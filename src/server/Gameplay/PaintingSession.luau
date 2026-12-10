-- All mutable puzzle state and outbound messages belong to one arena.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local shared = ReplicatedStorage:WaitForChild("Shared")
local Catalog = require(shared:WaitForChild("PuzzleCatalog"))
local Modes = require(shared:WaitForChild("ModeConfig"))
local PuzzleState = require(shared:WaitForChild("PuzzleState"))
local ColorAssignment = require(script.Parent.ColorAssignment)
local settings = require(script.Parent.Parent.Infrastructure.PlaceConfig)
local MosaicWorld = require(script.Parent:WaitForChild("MosaicWorld"))
local PaintingSession = {}
local MYSTERY = "__DUO_MYSTERY__"
local random = Random.new()
local catalog = Catalog.list()
assert(#catalog > 0 and not Catalog.get(MYSTERY), "Puzzle catalog is empty or uses the reserved mystery name")

function PaintingSession.new(config, origin, members, event)
	local id = config.matchId
	local mode = Modes.enabled[config.mode]
	local solo = mode.requiredPlayers == 1
	local colorRule = mode.colorRule
	if RunService:IsStudio() and config.mode == "ClassicDuo" then
		colorRule = settings.StudioClassicDuoPalette
	end
	assert(colorRule == "Assigned" or colorRule == "Shared", "Set StudioClassicDuoPalette to Shared or Assigned")
	local self = { id = id, mode = config.mode, players = members, phase = "choose", roundId = 0 }
	local world = MosaicWorld.create(origin, id)
	self.world = world
	local defaultId = config.puzzleId
	local seats = {}
	for _, player in ipairs(members) do
		table.insert(seats, { player = player, vote = defaultId, ready = false, selected = "" })
	end
	local puzzleId, puzzle, state, palettes, allowed, remaining, colors
	local contributions, lastAction = {}, {}
	local startedAt, completionTime, elapsed = nil, nil, 0
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	local function seatFor(player)
		for index, seat in ipairs(seats) do if seat.player == player then return index end end
		return nil
	end
	local function nextColor(slot)
		for _, key in ipairs(palettes[slot]) do if remaining[key] > 0 then return key end end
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
		local partnerSeat = if #seats == 2 then seats[3 - slot] else nil
		local partner = partnerSeat and partnerSeat.player
		local scores = {}
		for _, member in ipairs(members) do
			table.insert(scores, { name = member.DisplayName, count = contributions[member.UserId] or 0, userId = member.UserId })
		end
		table.sort(scores, function(a, b) if a.count == b.count then return a.userId < b.userId end return a.count > b.count end)
		return {
			sessionId = id, mode = self.mode, arenaName = world.instance.Name, arenaOrigin = origin,
			phase = self.phase, puzzleId = puzzleId or "", roundId = self.roundId,
			seat = slot, colorRule = colorRule, allowedColors = palettes and palettes[slot] or {}, selected = seats[slot].selected,
			individual = contributions[player.UserId] or 0, partnerName = partner and partner.DisplayName or "",
			partnerIndividual = partner and contributions[partner.UserId] or 0,
			completed = state and state.completed or 0, total = state and state.total or 0,
			active = true, finished = self.phase == "complete", remaining = remaining or {},
			roundStartedAt = startedAt, completionTime = completionTime or 0, scores = scores,
			yourVote = seats[slot].vote, partnerVote = partnerSeat and partnerSeat.vote or "",
			yourReady = seats[slot].ready, partnerReady = partnerSeat and partnerSeat.ready or false,
		}
	end
	function self:broadcast()
		for _, player in ipairs(self.players) do
			if player.Parent then event:FireClient(player, "state", self:snapshot(player)) end
		end
	end
	local function resetReady() for _, seat in ipairs(seats) do seat.ready = false end end
	local function startRound(idValue)
		local definition = Catalog.get(idValue)
		if not definition then return end
		puzzle, puzzleId = definition, idValue
		state = PuzzleState.new(puzzle)
		palettes = ColorAssignment.forSeats(colorRule, puzzle, #seats)
		remaining, colors, allowed = {}, {}, {}
		for _, entry in ipairs(puzzle.colors) do remaining[entry.key], colors[entry.key] = 0, entry.color end
		for _, row in ipairs(puzzle.rows) do
			for column = 1, puzzle.width do
				local key = string.sub(row, column, column)
				if remaining[key] then remaining[key] += 1 end
			end
		end
		for index, keys in ipairs(palettes) do
			local lookup = {}
			for _, key in ipairs(keys) do lookup[key] = true end
			allowed[index] = lookup
		end
		contributions, completionTime = {}, nil
		self.roundId += 1
		world:build(puzzle, self.roundId)
		params.FilterDescendantsInstances = { world.tiles }
		for index, seat in ipairs(seats) do
			seat.selected, seat.ready = nextColor(index), false
			if solo then seat.vote = idValue end
			seat.ignore = tileUnder(seat.player)
		end
		startedAt = workspace:GetServerTimeNow()
		self.phase = "playing"
		self:broadcast()
	end
	function self:begin()
		if solo then startRound(defaultId) else self:broadcast() end
	end
	function self:action(player, action, value)
		local slot = seatFor(player)
		if not slot then return end
		if action ~= "vote" and action ~= "ready" and action ~= "select" and action ~= "choose" and action ~= "replay" and action ~= "soloStart" then return end
		local now = os.clock()
		local times = lastAction[player] or {}
		lastAction[player] = times
		if times[action] and now - times[action] < 0.12 then return end
		times[action] = now
		if self.phase == "choose" and solo and action == "soloStart" and type(value) == "string" then
			startRound(value)
		elseif self.phase == "choose" and not solo and action == "vote" and type(value) == "string" and (value == MYSTERY or Catalog.get(value)) then
			if seats[slot].vote ~= value then seats[slot].vote = value resetReady() end
			self:broadcast()
		elseif self.phase == "choose" and not solo and action == "ready" and type(value) == "boolean" then
			seats[slot].ready = value
			local choice = seats[1].vote
			local allReady = true
			for _, seat in ipairs(seats) do
				if not seat.ready or seat.vote ~= choice then
					allReady = false
					break
				end
			end
			if allReady then
				if choice == MYSTERY then choice = catalog[random:NextInteger(1, #catalog)].id end
				startRound(choice)
			else self:broadcast() end
		elseif self.phase == "playing" and action == "select" and type(value) == "string" and allowed[slot][value] then
			seats[slot].selected = value
			self:broadcast()
		elseif (self.phase == "complete" or self.phase == "playing") and action == "choose" then
			self.phase = "choose"
			resetReady()
			self:broadcast()
		elseif self.phase == "complete" and action == "replay" then
			if solo then
				startRound(puzzleId)
			else
				self.phase = "choose"
				resetReady()
				for _, seat in ipairs(seats) do seat.vote = puzzleId end
				self:broadcast()
			end
		end
	end
	function self:step(dt)
		elapsed += dt
		if elapsed < 0.05 then return end
		elapsed = 0
		if self.phase ~= "playing" then return end
		for i, seat in ipairs(seats) do
			local tile = tileUnder(seat.player)
			if tile ~= seat.ignore then
				seat.ignore = nil
				if tile then
					local row, column = tile:GetAttribute("Row"), tile:GetAttribute("Column")
					if row and column then
						local key = string.sub(puzzle.rows[row], column, column)
						if allowed[i][key] and state:paintFor(row, column, seat.selected) == "painted" then
							contributions[seat.player.UserId] = (contributions[seat.player.UserId] or 0) + 1
							remaining[key] -= 1
							if remaining[key] == 0 then
								for slot, teammate in ipairs(seats) do
									if teammate.selected == key then teammate.selected = nextColor(slot) end
								end
							end
							if state:isComplete() then
								completionTime = math.max(0, workspace:GetServerTimeNow() - startedAt)
								self.phase = "complete"
							end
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

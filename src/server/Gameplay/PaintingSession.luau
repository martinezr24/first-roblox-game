local Analytics = require(script.Parent.Parent.Infrastructure.Analytics)
-- All mutable puzzle state and outbound messages belong to one arena.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local shared = ReplicatedStorage:WaitForChild("Shared")
local Catalog = require(shared:WaitForChild("PuzzleCatalog"))
local Modes = require(shared:WaitForChild("ModeConfig"))
local Shop = require(shared.ShopCatalog)
local PlayerData = require(script.Parent.Parent.Infrastructure.PlayerData)
local PaintBoard = require(script.Parent.PaintBoard)
local Character = require(script.Parent.ArenaCharacter)
local settings = require(script.Parent.Parent.Infrastructure.PlaceConfig)
local MosaicWorld = require(script.Parent:WaitForChild("MosaicWorld"))
local PaintingSession = {}
local MYSTERY = "__DUO_MYSTERY__"
local random = Random.new()
local COUNTDOWN_SECONDS = 3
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
	for index, player in ipairs(members) do
		local spawn = Character.seatPosition(world.spawnPosition, index, #members)
		table.insert(seats, { player = player, spawn = spawn, vote = defaultId, ready = false, selected = "" })
	end
	local puzzleId, board
	local contributions, lastAction = {}, {}
	local startedAt, completionTime, elapsed = nil, nil, 0
	local function seatFor(player)
		for index, seat in ipairs(seats) do if seat.player == player then return index end end
		return nil
	end
	function self:snapshot(player)
		local slot = seatFor(player)
		if not slot then return nil end
		local partnerSeat = if #seats == 2 then seats[3 - slot] else nil
		local partner = partnerSeat and partnerSeat.player
		local accessible = {}
		for _, entry in ipairs(catalog) do
			if entry.unlockItem then
				for _, member in ipairs(members) do
					if PlayerData.canPlay(member, entry.id) then accessible[entry.id] = true break end
				end
			end
		end
		local scores = {}
		for _, member in ipairs(members) do
			table.insert(scores, { name = member.DisplayName, count = contributions[member.UserId] or 0, userId = member.UserId })
		end
		return {
			sessionId = id, mode = self.mode, arenaName = world.instance.Name, arenaOrigin = origin, accessible = accessible,
			phase = self.phase, puzzleId = puzzleId or "", roundId = self.roundId,
			seat = slot, colorRule = colorRule, allowedColors = board and board.palettes[slot] or {}, selected = seats[slot].selected,
			individual = contributions[player.UserId] or 0, partnerName = partner and partner.DisplayName or "",
			partnerIndividual = partner and contributions[partner.UserId] or 0,
			completed = board and board.state.completed or 0, total = board and board.state.total or 0,
			active = true, finished = self.phase == "complete", remaining = board and board.remaining or {},
			roundStartedAt = startedAt, completionTime = completionTime or 0, scores = scores,
			startPosition = seats[slot].spawn,
			yourVote = seats[slot].vote, partnerVote = partnerSeat and partnerSeat.vote or "",
			yourReady = seats[slot].ready, partnerReady = partnerSeat and partnerSeat.ready or false,
			yourNext = seats[slot].nextChoice or "", partnerNext = partnerSeat and partnerSeat.nextChoice or "",
		}
	end
	function self:broadcast()
		for _, player in ipairs(self.players) do
			if player.Parent then event:FireClient(player, "state", self:snapshot(player)) end
		end
	end
	local function releaseSeat(seat)
		local root = seat.frozenRoot
		if root and root.Parent then root.Anchored = seat.wasAnchored end
		seat.frozenRoot, seat.wasAnchored = nil, nil
		seat.clientReady = false
	end
	local function releaseAll()
		for _, seat in ipairs(seats) do releaseSeat(seat) end
	end
	local function lockAtStart(seat)
		local character = seat.player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not root or not humanoid or humanoid.Health <= 0 then
			releaseSeat(seat)
			return false, false
		end
		local changed = seat.frozenRoot ~= root
		if changed then
			releaseSeat(seat)
			seat.frozenRoot, seat.wasAnchored = root, root.Anchored
			root.Anchored = true
			Character.move(seat.player, seat.spawn)
			event:FireClient(seat.player, "cameraReset", seat.spawn)
		else
			root.Anchored = true
		end
		return true, changed
	end
	function self:spawnPlayer(player)
		local slot = seatFor(player)
		if not slot then return end
		local seat = seats[slot]
		if self.phase == "preparing" or self.phase == "countdown" then
			local ready, changed = lockAtStart(seat)
			if self.phase == "countdown" and (not ready or changed) then
				self.phase, startedAt = "preparing", nil
				self:broadcast()
			end
		else
			Character.move(player, seat.spawn)
			event:FireClient(player, "cameraReset", seat.spawn)
		end
	end
	local function resetReady() for _, seat in ipairs(seats) do seat.ready = false end end
	local finishedBefore = false
	local function roundEvent(name, seconds)
		for _, member in ipairs(members) do Analytics.event(member, name, self.mode, seconds, puzzleId) end
	end
	local function abandon()
		if self.phase == "playing" then roundEvent("PuzzleAbandoned", workspace:GetServerTimeNow() - startedAt) end
	end
	local function startRound(idValue)
		local definition = Catalog.get(idValue)
		if not definition then return end
		local entitled = solo and self.roundId == 0 and idValue == config.puzzleId -- initial Solo handoff was validated by lobby
		for _, member in ipairs(members) do
			if PlayerData.canPlay(member, idValue) then entitled = true break end
		end
		if not entitled then
			resetReady()
			self:broadcast()
			return
		end
		puzzleId = idValue
		contributions, completionTime = {}, nil
		self.roundId += 1
		local host = members[1]
		local frameItem = Shop.get(host:GetAttribute("MosaicArtworkframes"))
		local environment = Shop.get(host:GetAttribute("MosaicEnvironments"))
		world:setEnvironment(environment and environment.id, frameItem and frameItem.tint, frameItem)
		board = PaintBoard.new(world, definition, self.roundId, colorRule, #seats)
		startedAt = nil
		self.phase = "preparing"
		for index, seat in ipairs(seats) do
			seat.selected, seat.ready = board:nextColor(index), false
			seat.nextChoice = nil
			if solo then seat.vote = idValue end
			seat.ignore = nil
			seat.clientReady = false
			lockAtStart(seat)
		end
		self:broadcast()
	end
	local function beginPainting()
		releaseAll()
		startedAt = workspace:GetServerTimeNow()
		self.phase = "playing"
		for _, member in ipairs(members) do
			Analytics.step(member, 5)
			Analytics.step(member, 9)
		end
		roundEvent("PuzzleStarted")
		if finishedBefore then roundEvent("RematchStarted") end
		finishedBefore = false
		self:broadcast()
	end
	function self:begin()
		if solo then
			startRound(defaultId)
		else
			for _, seat in ipairs(seats) do self:spawnPlayer(seat.player) end
			self:broadcast()
		end
	end
	function self:action(player, action, value)
		local slot = seatFor(player)
		if not slot then return end
		if action == "roundReady" then
			local seat = seats[slot]
			if self.phase == "preparing" and value.roundId == self.roundId and value.character == player.Character
				and seat.frozenRoot and seat.frozenRoot == value.character:FindFirstChild("HumanoidRootPart") then
				seat.clientReady = true
			end
			return
		end
		if action == "dismissTutorial" and self.phase == "playing" then
			if PlayerData.dismissTutorial(player) then
				local completed = value == "completed" and (contributions[player.UserId] or 0) > 0
				Analytics.event(player, if completed then "TutorialCompleted" else "TutorialSkipped", self.mode)
			end
			return
		end
		if action ~= "vote" and action ~= "ready" and action ~= "select" and action ~= "choose" and action ~= "replay" and action ~= "soloStart" and action ~= "cancelNext" then return end
		local now = os.clock()
		local times = lastAction[player] or {}
		lastAction[player] = times
		if times[action] and now - times[action] < 0.12 then return end
		times[action] = now
		if self.phase == "choose" and solo and action == "soloStart" and type(value) == "string" then
			startRound(value)
		elseif self.phase == "choose" and not solo and action == "vote" and type(value) == "string" and (value == MYSTERY or Catalog.get(value)) then
			Analytics.step(player, 5)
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
				if choice == MYSTERY then
					local available = {}
					for _, entry in ipairs(catalog) do
						if not Catalog.get(entry.id).unlockItem then table.insert(available, entry) end
					end
					choice = available[random:NextInteger(1, #available)].id
				end
				startRound(choice)
			else self:broadcast() end
		elseif (self.phase == "preparing" or self.phase == "countdown" or self.phase == "playing") and action == "select" and board:allows(slot, value) and board.remaining[value] > 0 then
			seats[slot].selected = value
			self:broadcast()
		elseif self.phase == "complete" and not solo and (action == "choose" or action == "replay" or action == "cancelNext") then
			-- Each player can finish admiring the picture before opting into selection.
			seats[slot].nextChoice = if action == "cancelNext" then nil else action
			if seats[1].nextChoice and seats[2].nextChoice then
				local replayTogether = seats[1].nextChoice == "replay" and seats[2].nextChoice == "replay"
				self.phase = "choose"
				resetReady()
				for _, seat in ipairs(seats) do
					seat.nextChoice = nil
					if replayTogether then seat.vote = puzzleId end
				end
			end
			self:broadcast()
		elseif (self.phase == "complete" or self.phase == "playing" or self.phase == "preparing" or self.phase == "countdown") and action == "choose" then
			abandon()
			releaseAll()
			self.phase = "choose"
			resetReady()
			self:broadcast()
		elseif self.phase == "complete" and solo and action == "replay" then
			startRound(puzzleId)
		end
	end
	function self:step(dt)
		elapsed += dt
		if elapsed < 0.05 then return end
		elapsed = 0
		if self.phase == "preparing" or self.phase == "countdown" then
			local ready, changed = true, false
			for _, seat in ipairs(seats) do
				local valid, newRoot = lockAtStart(seat)
				ready = ready and valid and seat.clientReady == true
				changed = changed or newRoot
			end
			if not ready then
				if self.phase == "countdown" then
					self.phase, startedAt = "preparing", nil
					self:broadcast()
				end
				return
			end
			if self.phase == "preparing" or changed then
				startedAt = workspace:GetServerTimeNow() + COUNTDOWN_SECONDS
				self.phase = "countdown"
				self:broadcast()
			elseif workspace:GetServerTimeNow() >= startedAt then
				beginPainting()
			end
			return
		end
		for _, seat in ipairs(seats) do
			local character = seat.player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if root and world:isOutside(root.Position) then
				Character.move(seat.player, seat.spawn)
				event:FireClient(seat.player, "cameraReset", seat.spawn)
			end
		end
		if self.phase ~= "playing" then return end
		for index, seat in ipairs(seats) do
			local tile = board:tileUnder(seat.player)
			if tile ~= seat.ignore then
				seat.ignore = nil
				local key = seat.selected
				local row, column, exhausted = board:paint(tile, index, key)
				if row then
					local userId = seat.player.UserId
					if not contributions[userId] then Analytics.step(seat.player, 6) end
					contributions[userId] = (contributions[userId] or 0) + 1
					if exhausted then
						for slot, teammate in ipairs(seats) do
							if teammate.selected == key then teammate.selected = board:nextColor(slot, key) end
						end
					end
					if board.state:isComplete() then
						completionTime = math.max(0, workspace:GetServerTimeNow() - startedAt)
						self.phase = "complete"
						finishedBefore = true
						roundEvent("PuzzleCompleted", completionTime)
						for _, member in ipairs(members) do Analytics.step(member, 7) end
						PlayerData.complete(self, puzzleId, completionTime, contributions, board.state.total)
					end
					for _, member in ipairs(self.players) do event:FireClient(member, "paint", id, self.roundId, row, column, seat.player:GetAttribute("MosaicPaintingeffects")) end
					self:broadcast()
					if board.state:isComplete() then break end
				end
			end
		end
	end
	function self:destroy()
		abandon()
		releaseAll()
		world:destroy()
	end
	return self
end
return PaintingSession

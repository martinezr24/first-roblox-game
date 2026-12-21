-- Battle owns the clock and teams. PaintBoard owns each team's tile state.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Catalog = require(Shared.PuzzleCatalog)
local Modes = require(Shared.ModeConfig)
local settings = require(script.Parent.Parent.Infrastructure.PlaceConfig)
local Character = require(script.Parent.ArenaCharacter)
local MosaicWorld = require(script.Parent.MosaicWorld)
local PaintBoard = require(script.Parent.PaintBoard)

local PlayerData = require(script.Parent.Parent.Infrastructure.PlayerData)
local Battle = {}
local MODE = "MosaicBattle"
local COUNTDOWN = 3
local ARRIVAL_LIMIT = 45
local WALK_SPEED = 16
local ROTATION_SECONDS = 3600
local teamSize = Modes.enabled[MODE].playersPerTeam
local roundLimit = settings.BattleRoundSeconds
assert(type(roundLimit) == "number" and roundLimit >= 5 and roundLimit <= 3600, "BattleRoundSeconds must be between 5 and 3600")
local pool = {}
for _, entry in ipairs(Catalog.list()) do
	if Catalog.battleEligible(entry.id) then table.insert(pool, entry.id) end
end
assert(#pool > 0, "Mosaic Battle needs an Easy or Medium puzzle")

table.sort(pool)

-- Every lobby uses the same UTC-hour rotation. Rematches advance through
-- the same ordered pool, keeping the roster and both boards together.
function Battle.pickPuzzle(previous, timestamp)
	local index = previous and table.find(pool, previous)
	if index then return pool[index % #pool + 1] end
	return pool[math.floor((timestamp or os.time()) / ROTATION_SECONDS) % #pool + 1]
end

function Battle.new(config, origin, members, event)
	local self = { id = config.matchId, mode = MODE, players = members, phase = "waiting", roundId = 0 }
	local teams, seats, byPlayer = {}, {}, {}
	local puzzleId, startedAt, waitingUntil, finalTime, winner, reason
	local accumulator = 0

	for index, name in ipairs({ "Coral", "Sky" }) do
		local center = origin + Vector3.new(if index == 1 then -42 else 42, 0, 0)
		teams[index] = { name = name, origin = center, world = MosaicWorld.create(center, config.matchId .. "_T" .. index, index), seats = {} }
	end
	for index, player in ipairs(members) do
		local teamIndex = math.ceil(index / teamSize)
		local team = teams[teamIndex]
		local slot = #team.seats + 1
		local seat = {
			player = player, team = teamIndex, slot = slot, painted = 0, selected = "",
			spawn = team.world.spawnPosition + Vector3.new(if slot == 1 then -4 else 4, 0, 0),
		}
		seats[index], byPlayer[player], team.seats[slot] = seat, seat, seat
	end

	local function releaseRoot(seat)
		if seat.frozenRoot then
			if seat.frozenRoot.Parent then seat.frozenRoot.Anchored = seat.wasAnchored end
			seat.frozenRoot = nil
		end
		seat.clientReady = false
	end

	local function restoreMovement(seat)
		releaseRoot(seat)
		if seat.humanoid then
			seat.humanoid.WalkSpeed = seat.originalSpeed
			seat.humanoid = nil
		end
	end

	local function prepare(seat, reposition)
		local character = seat.player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not root or not humanoid or humanoid.Health <= 0 then
			releaseRoot(seat)
			return false, false
		end
		if seat.humanoid ~= humanoid then
			restoreMovement(seat)
			seat.humanoid, seat.originalSpeed = humanoid, humanoid.WalkSpeed
			reposition = true
		end
		if humanoid.WalkSpeed ~= WALK_SPEED then humanoid.WalkSpeed = WALK_SPEED end
		local offset = root.Position - teams[seat.team].origin
		if reposition or math.abs(offset.X) > 39 or math.abs(offset.Z) > 52 or offset.Y < 4 then
			Character.move(seat.player, seat.spawn)
			event:FireClient(seat.player, "cameraReset", seat.spawn)
		end
		local changed = false
		if self.phase == "waiting" or self.phase == "countdown" then
			changed = seat.frozenRoot ~= root
			if changed then
				releaseRoot(seat)
				seat.frozenRoot, seat.wasAnchored = root, root.Anchored
			end
			root.Anchored = true
		end
		return true, changed
	end

	function self:spawnPlayer(player)
		local seat = byPlayer[player]
		if not seat or seat.left then return end
		local ready, changed = prepare(seat, true)
		if self.phase == "countdown" and (not ready or changed) then
			startedAt, self.phase = nil, "waiting"
			self:broadcast()
		end
	end

	function self:snapshot(player)
		local seat = byPlayer[player]
		if not seat or seat.left then return nil end
		local team = teams[seat.team]
		local totals, rematches = {}, 0
		local canRematch = true
		for index, group in ipairs(teams) do
			local state = group.board.state
			totals[index] = { name = group.name, completed = state.completed, total = state.total,
				completionTime = if self.phase == "complete" and state:isComplete() then finalTime else nil }
		end
		local scores = {}
		for _, member in ipairs(seats) do
			table.insert(scores, { name = member.player.DisplayName, count = member.painted, team = member.team })
			if member.rematch then rematches += 1 end
			if member.left then canRematch = false end
		end
		local state = team.board.state
		return {
			sessionId = self.id, mode = MODE, phase = self.phase, roundId = self.roundId,
			arenaOrigin = team.origin, arenaName = team.world.instance.Name, puzzleId = puzzleId,
			seat = seat.slot, team = seat.team, teams = totals, winner = winner, battleReason = reason, rewardEligible = seat.rewardEligible == true,
			roundStartedAt = startedAt, roundLimit = roundLimit, completionTime = finalTime or 0,
			startPosition = seat.spawn,
			selected = seat.selected, allowedColors = team.board.palettes[seat.slot], remaining = team.board.remaining,
			completed = state.completed, total = state.total, individual = seat.painted,
			active = true, finished = self.phase == "complete", scores = scores,
			canRematch = canRematch, rematches = rematches, votedRematch = seat.rematch,
		}
	end

	function self:broadcast()
		for _, seat in ipairs(seats) do
			if not seat.left and seat.player.Parent then event:FireClient(seat.player, "state", self:snapshot(seat.player)) end
		end
	end

	local function finish(result, why, timestamp)
		if self.phase == "complete" then return end
		finalTime = if self.phase == "playing" and startedAt then math.clamp(timestamp - startedAt, 0, roundLimit) else 0
		self.phase, winner, reason = "complete", result, why
		for _, seat in ipairs(seats) do
			releaseRoot(seat)
			seat.rematch = false
			if (why == "painted" or why == "time") and not seat.left then
				local state = teams[seat.team].board.state
				local teammate = teams[seat.team].seats[3-seat.slot]
				seat.rewardEligible = PlayerData.battle(self, seat.player, puzzleId, finalTime, result == seat.team, state:isComplete(), seat.painted, state.total, teammate and teammate.player.UserId)
			end
		end
		self:broadcast()
	end

	local function startRound(id)
		puzzleId, startedAt, finalTime, winner, reason = id, nil, nil, nil, nil
		self.roundId += 1
		self.phase = "waiting"
		for _, team in ipairs(teams) do
			team.board = PaintBoard.new(team.world, Catalog.get(id), self.roundId, "Shared", #team.seats)
			for _, seat in ipairs(team.seats) do
				seat.selected, seat.painted, seat.rematch = team.board:nextColor(seat.slot), 0, false
				seat.lastSelect, seat.rewardEligible = nil, false
				seat.clientReady = false
				prepare(seat, true)
			end
		end
		waitingUntil = workspace:GetServerTimeNow() + ARRIVAL_LIMIT
		self:broadcast()
	end

	function self:begin()
		startRound(config.puzzleId)
	end

	function self:playerLeft(player)
		local seat = byPlayer[player]
		if not seat or seat.left then return end
		seat.left, seat.rematch = true, false
		restoreMovement(seat)
		if self.phase == "complete" then
			self:broadcast()
		else
			if self.phase == "playing" then
				finish(3 - seat.team, "forfeit", workspace:GetServerTimeNow())
			else
				finish(0, "unready", workspace:GetServerTimeNow())
			end
		end
	end

	function self:action(player, action, value)
		local seat = byPlayer[player]
		if not seat or seat.left then return end
		if action == "roundReady" then
			if self.phase == "waiting" and value.roundId == self.roundId and value.character == player.Character
				and seat.frozenRoot and seat.frozenRoot == value.character:FindFirstChild("HumanoidRootPart") then
				seat.clientReady = true
			end
			return
		end
		if (self.phase == "playing" or self.phase == "countdown") and action == "select" then
			if value ~= seat.selected and teams[seat.team].board:allows(seat.slot, value) and teams[seat.team].board.remaining[value] > 0 then
				local now = os.clock()
				if seat.lastSelect and now - seat.lastSelect < 0.12 then return end
				seat.lastSelect = now
				seat.selected = value
				self:broadcast()
			end
		elseif self.phase == "complete" and action == "replay" then
			for _, member in ipairs(seats) do if member.left then return end end
			if seat.rematch then
				seat.rematch = false
				self:broadcast()
				return
			end
			seat.rematch = true
			for _, member in ipairs(seats) do
				if not member.rematch then
					self:broadcast()
					return
				end
			end
			startRound(Battle.pickPuzzle(puzzleId))
		end
	end

	function self:step(dt)
		if self.phase == "complete" then return end
		accumulator += dt
		if accumulator < 0.05 then return end
		accumulator = 0
		local now = workspace:GetServerTimeNow()
		if self.phase == "waiting" or self.phase == "countdown" then
			local ready, changed = true, false
			for _, seat in ipairs(seats) do
				local valid, newRoot = prepare(seat, false)
				ready, changed = ready and valid and seat.clientReady == true, changed or newRoot
			end
			if not ready then
				if now >= waitingUntil then
					finish(0, "unready", now)
				elseif self.phase == "countdown" then
					startedAt, self.phase = nil, "waiting"
					self:broadcast()
				end
				return
			end
			if self.phase == "waiting" or changed then
				startedAt, self.phase = now + COUNTDOWN, "countdown"
				self:broadcast()
			elseif now >= startedAt then
				-- Reset to equivalent positions before releasing all four avatars.
				for _, seat in ipairs(seats) do
					prepare(seat, true)
					releaseRoot(seat)
				end
				self.phase, startedAt = "playing", workspace:GetServerTimeNow()
				self:broadcast()
			end
			return
		end

		if now >= startedAt + roundLimit then
			local coral, sky = teams[1].board.state.completed, teams[2].board.state.completed
			finish(if coral == sky then 0 elseif coral > sky then 1 else 2, "time", now)
			return
		end

		local changed = false
		for _, seat in ipairs(seats) do
			local board = teams[seat.team].board
			if not board.state:isComplete() and prepare(seat, false) then
				local key = seat.selected
				local row, column, exhausted = board:paint(board:tileUnder(seat.player), seat.slot, key)
				if row then
					seat.painted += 1
					changed = true
					for _, teammate in ipairs(teams[seat.team].seats) do
						if exhausted and teammate.selected == key then teammate.selected = board:nextColor(teammate.slot, key) end
						event:FireClient(teammate.player, "paint", self.id, self.roundId, row, column, seat.player:GetAttribute("MosaicPaintingeffects"))
					end
				end
			end
		end
		-- A simultaneous finish in the same server sample is a tie.
		local coral, sky = teams[1].board.state:isComplete(), teams[2].board.state:isComplete()
		if coral or sky then
			finish(if coral and sky then 0 elseif coral then 1 else 2, "painted", now)
		elseif changed then
			self:broadcast()
		end
	end

	function self:destroy()
		for _, seat in ipairs(seats) do restoreMovement(seat) end
		for _, team in ipairs(teams) do team.world:destroy() end
	end
	return self
end

return Battle

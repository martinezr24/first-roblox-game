local Analytics = require(script.Parent.Parent.Infrastructure.Analytics)
-- Lobby composition and session routing. Membership is assigned by the server.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Catalog = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PuzzleCatalog"))
local server = script.Parent.Parent
local Island = require(script.Parent.MosaicIsland).create()
local LocalLauncher = require(server.Gameplay.LocalLauncher)
local LocalQueue = require(script.Parent.LocalQueue)
local Matchmaking = require(script.Parent.Matchmaking)
local settings = require(server.Infrastructure.PlaceConfig)
local PlayerData = require(server.Infrastructure.PlayerData)
local requests = require(server.Infrastructure.SessionRequests).new()
assert(Catalog.get(settings.InitialPuzzleId), "Invalid initial puzzle")
assert(settings.Launcher == "Local" or settings.Launcher == "Reserved", "Invalid launcher")
local reserved = not RunService:IsStudio() and settings.Launcher == "Reserved"
if reserved then
	assert(settings.UniverseId == game.GameId and settings.LobbyPlaceId == game.PlaceId
		and settings.ArenaPlaceId > 0 and settings.ArenaPlaceId ~= game.PlaceId,
		"Reserved lobby configuration does not match this Roblox experience and place")
end
local catalog = Catalog.list()
local remotes = Instance.new("Folder")
remotes.Name = "MosaicRemotes"
local event = Instance.new("RemoteEvent")
event.Name, event.Parent = "Session", remotes
PlayerData.start(event)
local elapsed = 0
local localHost = LocalLauncher.new(event, settings.InitialPuzzleId, 4, function(slot)
	return Vector3.new(500 + (slot - 1) * 240, 0, 0)
end)
local matchmaking
local soloMenus = {}
local function plazaPosition(player)
	local number = math.abs(player.UserId)
	return Island.spawn + Vector3.new(((number % 3) - 1) * 5, 0, (math.floor(number / 3) % 2) * 5)
end
local function placeCharacter(player, character)
	if not character:WaitForChild("HumanoidRootPart", 10) or player.Character ~= character then return end
	local session = localHost:get(player)
	if session and session.spawnPlayer then
		session:spawnPlayer(player)
	else
		LocalLauncher.move(player, if session then session.world.spawnPosition else plazaPosition(player))
	end
end
-- Only a server-written, place-validated roster can restore a returning party.
local returning, returnKeyByPlayer = {}, {}
local function clearReturn(player, key)
	if returnKeyByPlayer[player] ~= key then return end
	returnKeyByPlayer[player] = nil
	if returning[key] == player then returning[key] = nil end
end
local function showReturning(player)
	if not returnKeyByPlayer[player] then return false end
	event:FireClient(player, "queueOpen", { mode = "ClassicDuo", restoring = true })
	return true
end
local function restoreParty(player, key)
	local handoff = require(server.Infrastructure.MatchHandoff)
	local ok, record = pcall(handoff.read, key)
	if returnKeyByPlayer[player] ~= key or player.Parent ~= Players then return end
	if not ok or type(record) ~= "table" or record.matchId ~= key or record.canceled
		or type(record.expiresAt) ~= "number" or record.expiresAt <= os.time()
		or type(record.userIds) ~= "table" or #record.userIds ~= 2 or record.userIds[1] == record.userIds[2]
		or not table.find(record.userIds, player.UserId) then
		clearReturn(player, key)
		matchmaking:refresh()
		return
	end
	local partner = returning[key]
	if partner and partner ~= player and partner.Parent == Players and returnKeyByPlayer[partner] == key
		and table.find(record.userIds, partner.UserId) then
		local claimed, replacement = pcall(handoff.claim, key, game.JobId)
		if returnKeyByPlayer[player] ~= key or returnKeyByPlayer[partner] ~= key then return end
		clearReturn(player, key)
		clearReturn(partner, key)
		if claimed and type(replacement) == "table" and replacement.jobId == game.JobId then
			local leader = if record.userIds[1] == player.UserId then player else partner
			matchmaking:restorePair(leader, if leader == player then partner else player)
		else
			matchmaking:refresh()
		end
		return
	end
	returning[key] = player
	showReturning(player)
	task.delay(60, function()
		if returnKeyByPlayer[player] == key then
			clearReturn(player, key)
			matchmaking:refresh()
			if player.Parent == Players then matchmaking:open(player, "ClassicDuo", "Your partner has not returned. You can invite them again.") end
		end
	end)
end

local function onPlayer(player)
	Analytics.step(player, 1)
	local origin = player:GetJoinData()
	if reserved and origin.SourceGameId == game.GameId and origin.SourcePlaceId == settings.ArenaPlaceId then
		local metadata = origin.TeleportData
		local key = type(metadata) == "table" and metadata.partyReturn
		if type(key) == "string" and #key <= 64 and key:match("^party%-%x[%x%-]+$") then
			returnKeyByPlayer[player] = key
			task.spawn(restoreParty, player, key)
		end
		task.delay(8, PlayerData.refresh, player)
		task.delay(32, PlayerData.refresh, player)
	end
	if not returnKeyByPlayer[player] and (type(origin.LaunchData) ~= "string" or origin.LaunchData == "") then
		-- Native invite launch data sometimes arrives after the first handshake.
		task.spawn(function()
			for _ = 1, 6 do
				task.wait(1)
				if player.Parent ~= Players or not matchmaking:canOpenSolo(player) then return end
				local launchData = player:GetJoinData().LaunchData
				if type(launchData) == "string" and launchData ~= "" then
					local inviter = tonumber(launchData:match("^duo:(%d+)$") or "")
					if inviter then
						local snapshot = matchmaking:snapshot(player)
						snapshot.suggestedFriend = inviter
						event:FireClient(player, "queue", snapshot)
					end
					return
				end
			end
		end)
	end
	player.CharacterAdded:Connect(function(character) placeCharacter(player, character) end)
	if player.Character then task.spawn(placeCharacter, player, player.Character) end
end
local function lobbyState(message)
	return { phase = "lobby", sessionId = 0, seat = 0, roundId = 0, puzzleId = "", areas = Island.areas, message = message }
end
local function closeSession(session, leaving, message)
	localHost:close(session)
	for _, member in ipairs(session.players) do
		if member ~= leaving and member.Parent == Players then
			LocalLauncher.move(member, plazaPosition(member))
			event:FireClient(member, "state", lobbyState(message))
		end
	end
end
local function soloState(menu)
	return {
		phase = "soloMenu", mode = "Solo", seat = 1, sessionId = 0, roundId = 0, puzzleId = "",
		yourVote = menu.puzzleId, busy = menu.busy, message = menu.message,
	}
end
local launcher = localHost
if reserved then
	launcher = require(script.Parent.ReservedLauncher).new(settings, function(player, config)
		if config.mode == "Solo" then
			-- The reserved launcher has released its lock and fenced the old
			-- admission. The existing lobby host can now run the same puzzle.
			if localHost:start("Solo", { player }, config.puzzleId) then
				soloMenus[player] = nil
			else
				local menu = { puzzleId = config.puzzleId, message = "Could not open your studio. Try Start painting again." }
				soloMenus[player] = menu
				event:FireClient(player, "state", soloState(menu))
			end
		else
			matchmaking:open(player, config.mode, "The arena could not open. Try again.")
		end
		matchmaking:refresh()
	end)
end
matchmaking = Matchmaking.new(LocalQueue.new(), launcher, function(player, kind, data)
	event:FireClient(player, kind, data)
end, function(player)
	return soloMenus[player] == nil and not localHost:get(player) and not returnKeyByPlayer[player]
end)

local function canUsePrompt(player, prompt)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return player.Parent == Players and root and humanoid and humanoid.Health > 0
		and (root.Position - prompt.Parent.Position).Magnitude <= prompt.MaxActivationDistance + 2
end

Island.prompt.Triggered:Connect(function(player)
	if canUsePrompt(player, Island.prompt) and not showReturning(player) then matchmaking:open(player, "ClassicDuo") end
end)
Island.battlePrompt.Triggered:Connect(function(player)
	if canUsePrompt(player, Island.battlePrompt) and not showReturning(player) then matchmaking:open(player, "MosaicBattle") end
end)
local Boards = require(server.Infrastructure.Leaderboards)
local rankRequests = {}
Players.PlayerRemoving:Connect(function(player) rankRequests[player.UserId] = nil end)
task.spawn(function()
	while Island.boardText.Parent do
		local lines = {"MOSAIC RECORDS"}
		for _, entry in ipairs({{"Total","Puzzles completed"},{"Victories","Battle victories"}}) do
			table.insert(lines, entry[2])
			local rows = Boards.read(entry[1])
			if rows and rows[1] then
				local ok, name = pcall(Players.GetNameFromUserIdAsync, Players, tonumber(rows[1].key))
				table.insert(lines, (if ok then name else "Player") .. "  ·  " .. tostring(rows[1].value))
			else
				table.insert(lines, if rows then "No records yet" else "Records unavailable")
			end
		end
		Island.boardText.Text = table.concat(lines,"\n")
		task.wait(60)
	end
end)
local function canReadRanks(player)
	return not returnKeyByPlayer[player] and not launcher:get(player) and not localHost:get(player)
		and not soloMenus[player]
end
local function openRanks(player)
	if canReadRanks(player) then
		PlayerData.refresh(player)
		event:FireClient(player, "ranks")
	end
end
Island.rankPrompt.Triggered:Connect(function(player)
	if canUsePrompt(player, Island.rankPrompt) then openRanks(player) end
end)
local function openShop(player)
	if returnKeyByPlayer[player] or launcher:get(player) or localHost:get(player) or soloMenus[player] or not matchmaking:canVisitMuseum(player) then return end
	PlayerData.refresh(player)
	event:FireClient(player, "shop")
end
Island.shopPrompt.Triggered:Connect(function(player) if canUsePrompt(player,Island.shopPrompt) then openShop(player) end end)
local function openMuseum(player)
	if launcher:get(player) or localHost:get(player) or soloMenus[player] then return end
	if showReturning(player) then return end
	if not matchmaking:canVisitMuseum(player) then
		event:FireClient(player, "queueOpen", matchmaking:snapshot(player, "Finish your invitation or queue before visiting the museum."))
		return
	end
	if reserved then PlayerData.refresh(player) end
	Analytics.event(player, "MuseumOpened")
	Analytics.step(player, 8)
	event:FireClient(player, "museum")
end
Island.museumPrompt.Triggered:Connect(function(player) if canUsePrompt(player,Island.museumPrompt) then openMuseum(player) end end)
local function openSolo(player)
	if showReturning(player) then return end
	if launcher:get(player) or localHost:get(player) then return end
	if soloMenus[player] then
		event:FireClient(player, "state", soloState(soloMenus[player]))
	elseif matchmaking:canOpenSolo(player) then
		local menu = { puzzleId = settings.InitialPuzzleId }
		soloMenus[player] = menu
		Analytics.enter(player, "Solo")
		event:FireClient(player, "state", soloState(menu))
		matchmaking:refresh()
	else
		event:FireClient(player, "queueOpen", matchmaking:snapshot(player, "Leave your party, queue or invitation to paint solo."))
	end
end
Island.soloPrompt.Triggered:Connect(function(player)
	if canUsePrompt(player, Island.soloPrompt) then openSolo(player) end
end)

Players.PlayerAdded:Connect(function(player)
	onPlayer(player)
	matchmaking:refresh()
end)
Players.PlayerRemoving:Connect(function(player)
	requests:remove(player)
	local key = returnKeyByPlayer[player]
	if key then clearReturn(player, key) end
	soloMenus[player] = nil
	matchmaking:remove(player)
	if reserved then launcher:remove(player) end
	local session = localHost:get(player)
	if session and not localHost:departBattle(player) then closeSession(session, player, "Your partner left. Find a new partner at Classic Duo.") end
	task.defer(matchmaking.refresh, matchmaking)
end)
for _, player in ipairs(Players:GetPlayers()) do onPlayer(player) end

event.OnServerEvent:Connect(function(player, action, value, clientSessionId)
	if player.Parent ~= Players or not requests:allow(player, action, value, clientSessionId) then return end
	if action == "audioPreference" then
		PlayerData.setAudio(player, value)
		return
	end
	local session = localHost:get(player)
	if action == "openShop" then openShop(player) return end
	if action == "openMuseum" then openMuseum(player) return end
	if action == "openRanks" then openRanks(player) return end
	if action == "rankRead" then
		if not canReadRanks(player) then return end
		if os.clock() - (rankRequests[player.UserId] or -math.huge) < 2 then return end
		local mode, puzzle = value:match("^T_([%w]+)_([%w_]+)$")
		local global = value == "Total" or value == "Unique" or value == "Victories"
		if not global and not (puzzle and Catalog.get(puzzle) and (mode == "Solo" or mode == "ClassicDuo" or (mode == "Battle" and Catalog.battleEligible(puzzle)))) then return end
		local requestedAt = os.clock()
		rankRequests[player.UserId] = requestedAt
		local score = if global then PlayerData.rankScore(player, value) else nil
		local rows, own = Boards.read(value, if global then player.UserId else nil, score)
		if player.Parent ~= Players or not canReadRanks(player) then return end
		event:FireClient(player,"rankRows",value,rows,own)
		if rows and (mode == "ClassicDuo" or mode == "Battle") and rankRequests[player.UserId] == requestedAt then
			local partners = PlayerData.rankPartners(rows, mode, puzzle)
			if player.Parent == Players and canReadRanks(player) and rankRequests[player.UserId] == requestedAt and next(partners) then
				event:FireClient(player,"rankPartners",value,partners)
			end
		end
		return
	end
	if action == "shopBuy" or action == "shopEquip" or action == "shopUnequip" then
		if not session and not launcher:get(player) and not soloMenus[player] and not returnKeyByPlayer[player] and matchmaking:canVisitMuseum(player) then
			PlayerData.shop(player, value, action ~= "shopBuy", action == "shopUnequip")
		end
		return
	end
	if action == "sync" then
		PlayerData.sync(player)
		event:FireClient(player, "catalog", catalog)
		local menu = soloMenus[player]
		event:FireClient(player, "state", if session then session:snapshot(player) elseif menu then soloState(menu) else lobbyState())
		if not session and not menu then
			local snapshot = if returnKeyByPlayer[player] then {mode = "ClassicDuo", restoring = true} else matchmaking:snapshot(player)
			-- Native invite links can suggest a roster row, never authorize a party.
			local launchData = player:GetJoinData().LaunchData
			if type(launchData) == "string" then
				snapshot.suggestedFriend = tonumber(launchData:match("^duo:(%d+)$") or "")
			end
			event:FireClient(player, "queue", snapshot)
		end
		return
	end
	if returnKeyByPlayer[player] then
		if action == "partyLeave" then
			clearReturn(player, returnKeyByPlayer[player])
			matchmaking:refresh()
			matchmaking:open(player, "ClassicDuo")
		elseif action == "quickPlay" then showReturning(player) end
		return
	end
	local menu = soloMenus[player]
	if menu then
		if clientSessionId ~= 0 or menu.busy then return end
		if action == "leave" then
			soloMenus[player] = nil
			event:FireClient(player, "state", lobbyState())
			matchmaking:refresh()
		elseif action == "soloStart" and type(value) == "string" and PlayerData.canPlay(player, value) then
			Analytics.step(player, 5)
			if launcher:start("Solo", { player }, value) then
				if reserved then
					menu.busy, menu.puzzleId, menu.message = true, value, "Opening your studio…"
					event:FireClient(player, "state", soloState(menu))
				else
					soloMenus[player] = nil
				end
			else
				menu.puzzleId, menu.message = value, "All studios are busy. Try again in a moment."
				event:FireClient(player, "state", soloState(menu))
			end
		end
		return
	end
	if action == "quickSolo" and not launcher:get(player) then
		matchmaking:cancelSingleTicket(player, value)
		openSolo(player)
		return
	end
	if action == "browseFriends" or action == "quickPlay" or action == "partyPlay" or action == "partyLeave"
		or action == "queueJoin" or action == "queueCancel" or action == "partyInvite"
		or action == "partyAccept" or action == "partyDecline" then
		matchmaking:action(player, action, value)
		return
	end
	if not session or clientSessionId ~= session.id then return end
	if action == "leave" then
		if session.mode == "MosaicBattle" then
			for _, member in ipairs(localHost:partyGroup(player)) do
				localHost:departBattle(member)
				LocalLauncher.move(member, plazaPosition(member))
				event:FireClient(member, "state", lobbyState("Welcome back to Mosaic Island."))
			end
		else
			closeSession(session, nil, if session.mode == "Solo" then "Welcome back to Mosaic Island." else "Your pair returned to Mosaic Island.")
		end
		matchmaking:refresh()
		matchmaking:step()
	else
		session:action(player, action, value)
	end
end)
remotes.Parent = ReplicatedStorage

RunService.Heartbeat:Connect(function(dt)
	localHost:step(dt)
	elapsed += dt
	if elapsed >= 0.25 then
		elapsed = 0
		matchmaking:step()
	end
end)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local CollectionService = game:GetService("CollectionService")
local player = Players.LocalPlayer
local shared = ReplicatedStorage:WaitForChild("Shared")
local Catalog = require(shared:WaitForChild("PuzzleCatalog"))
local MosaicHUD = require(script.Parent:WaitForChild("Modules"):WaitForChild("MosaicHUD"))
local MosaicEffects = require(script.Parent:WaitForChild("Modules"):WaitForChild("MosaicEffects"))
local AudioConfig = require(shared:WaitForChild("AudioConfig"))
local audio = require(script.Parent.Modules:WaitForChild("MosaicAudio")).new()
local event = ReplicatedStorage:WaitForChild("MosaicRemotes"):WaitForChild("Session")
local MatchmakingMenu = require(script.Parent:WaitForChild("PlaceMenu"))
local hud, pendingState, progress, mountingHud
local museum, museumCatalog, shop, ranks
local menuOpen = false
local matchmaking
local setWorldLabels = require(script.Parent.Modules:WaitForChild("WorldLabels")).new(player:WaitForChild("PlayerGui"))
local function syncOverlay()
	local external = museum ~= nil or shop ~= nil or ranks ~= nil
	if matchmaking and matchmaking.setExternalOverlay then matchmaking:setExternalOverlay(external) end
	setWorldLabels(not (menuOpen or external))
	if hud then hud:setOverlayOpen(menuOpen or external) end
end
matchmaking = MatchmakingMenu.mount(player:WaitForChild("PlayerGui"), function(action, value)
	event:FireServer(action, value)
end, function(open)
	menuOpen = open
	syncOverlay()
end)
local effects = MosaicEffects.new(audio.effectsGroup)
local setCosmetics = require(script.Parent.Modules.MosaicCosmetics).new()
local audioReady, museumAudioOpen = false, false
local audioSequence, audioRequests = 0, {}
local currentState, currentPuzzle, cameraTween
local admiring, seat, revealId, loadingRound = false, 0, 0, nil
local arenaAtmosphere = require(script.Parent.Modules.ArenaAtmosphere).new()
local setIslandMotion = require(script.Parent.Modules:WaitForChild("IslandMotion")).new()
local sprayEnabled = false
local function setSpray(emitter)
	emitter.Enabled = sprayEnabled
	if not sprayEnabled then emitter:Clear() end
end
CollectionService:GetInstanceAddedSignal("MosaicLobbySpray"):Connect(setSpray)
local function syncSpray()
	local enabled = currentState ~= nil and currentState.phase == "lobby" and not effects.reduced
	if enabled == sprayEnabled then return end
	sprayEnabled = enabled
	setIslandMotion(enabled)
	for _, emitter in ipairs(CollectionService:GetTagged("MosaicLobbySpray")) do setSpray(emitter) end
end
local function updateMusicContext(data)
	if museum then audio:setContext("Museum")
	elseif data then
		if data.phase == "lobby" or data.phase == "soloMenu" then audio:setContext("Lobby")
		elseif AudioConfig.Playlists[data.mode] then audio:setContext(data.mode)
		else audio:setContext("Lobby") end
	end
end
local function requestAudio(channel, level)
	audioSequence += 1
	local request = { id = audioSequence, level = level }
	audioRequests[channel] = request
	local function send()
		event:FireServer("audioPreference", { channel = channel, level = level, requestId = request.id })
	end
	send()
	-- A burst of other UI actions can exhaust the remote rate limit. Retry
	-- only the most recent unacknowledged local preference, once.
	task.delay(1.5, function()
		if audioRequests[channel] == request then send() end
	end)
end
local function applyAudioProgress(data)
	if not data.audioPreferences then return end
	audioReady = audioReady or data.loaded
	local levels = table.clone(data.audioPreferences)
	for channel, request in pairs(audioRequests) do
		if data.audioAck and (data.audioAck[channel] or 0) >= request.id then
			audioRequests[channel] = nil
		else
			levels[channel] = request.level
		end
	end
	if hud then hud:setAudioPreferences(levels)
	else audio:setVolumes(if audioReady then levels.music else 0, levels.effects) end
end
local function followCharacter(character, position)
	if not character or character ~= player.Character then return end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	local camera = workspace.CurrentCamera
	if not camera then return end
	if not humanoid or not root then
		camera.CameraType = Enum.CameraType.Custom
		return
	end
	local focus = (position or root.Position) + Vector3.new(0, 2, 0)
	camera.CameraSubject = humanoid
	camera.Focus = CFrame.new(focus)
	camera.CFrame = CFrame.lookAt(focus - root.CFrame.LookVector * 12 + Vector3.new(0, 5, 0), focus)
	camera.CameraType = Enum.CameraType.Custom
end
local function restoreCamera()
	if cameraTween then cameraTween:Cancel() cameraTween = nil end
	if admiring then
		admiring = false
		followCharacter(player.Character)
	end
end
local function admireCanvas(puzzle, refit)
	if (admiring and not refit) or not puzzle or not currentState or currentState.phase ~= "complete"
		or currentPuzzle ~= puzzle or seat == 0 then return end
	local camera = workspace.CurrentCamera
	if not camera then return end
	-- Reserve the safe bottom strip for Continue throughout the reveal.
	-- Offset the focus toward that strip so the board sits in the remaining
	-- viewport, including on short landscape displays.
	local viewport = camera.ViewportSize
	local insetTop, insetBottom = GuiService:GetGuiInset()
	local left, right = insetTop.X + 8, insetBottom.X + 8
	local top, bottom = insetTop.Y + 8, insetBottom.Y + 70
	local usableWidth = math.max(32,viewport.X-left-right)
	local usableHeight = math.max(32,viewport.Y-top-bottom)
	local step = 64 / math.max(puzzle.width, puzzle.height)
	local tangent = math.tan(math.rad(camera.FieldOfView/2))
	local distance = math.max((puzzle.width*step/2+2.5)*viewport.Y/usableWidth,
		(puzzle.height*step/2+2.5)*viewport.Y/usableHeight)/tangent
	local unitsPerPixel = 2*distance*tangent/math.max(viewport.Y,1)
	local center = currentState.arenaOrigin + Vector3.new((right-left)*unitsPerPixel/2,5.9,(bottom-top)*unitsPerPixel/2)
	admiring = true
	camera.CameraType = Enum.CameraType.Scriptable
	camera.Focus=CFrame.new(center)
	local target = CFrame.lookAt(center + Vector3.new(0, distance, 0), center, Vector3.new(0, 0, -1))
	if refit or effects.reduced then
		if cameraTween then cameraTween:Cancel() cameraTween = nil end
		camera.CFrame = target
		return
	end
	local duration = if currentState.mode=="MosaicBattle" then 1.45 else 1.65
	cameraTween = TweenService:Create(camera, TweenInfo.new(duration, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
		CFrame = target,
	})
	cameraTween:Play()
	return duration
end
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
		if admiring and currentState and currentState.phase == "complete" then
			admireCanvas(currentPuzzle, true)
		end
	end)
end
local function closeShop()
	if shop then shop:close() shop = nil end
	if ranks then ranks:close() ranks = nil end
	syncOverlay()
end
local function closeMuseum()
	if museum then
		museum:close()
		museum = nil
		museumAudioOpen = false
		if hud then hud:setMuseumAudioOpen(false) end
		updateMusicContext(currentState)
		syncOverlay()
	end
end
local function bindBoard(data, definition)
	local key = tostring(data.sessionId) .. ":" .. tostring(data.roundId)
	if not definition or effects.boundRound == key or loadingRound == key then return end
	local id, sessionId = data.roundId, data.sessionId
	loadingRound = key
	task.spawn(function()
		local arena, board
		while currentState and currentState.sessionId == sessionId and currentState.roundId == id and currentState.phase ~= "choose" and currentState.phase ~= "lobby" do
			arena = workspace:FindFirstChild(data.arenaName) or workspace:WaitForChild(data.arenaName, 2)
			if arena then board = arena:FindFirstChild("Board_" .. id) or arena:WaitForChild("Board_" .. id, 2) end
			if board then break end
		end
		if board and currentState and currentState.sessionId == sessionId and currentState.roundId == id
			and currentState.phase ~= "choose" and currentState.phase ~= "lobby" then
			arenaAtmosphere:setArena(arena)
			effects:bind(board, definition, key)
			if currentState then effects:refreshHints(currentState, true) end
		end
		if loadingRound == key then loadingRound = nil end
	end)
end
-- The server may have spawned the avatar long before this client has received
-- the board and mounted its HUD. Acknowledge readiness only after the actual
-- camera, avatar and complete grid have been present for a short settling time.
local readyKey, readyCharacter, readySince
local lastReadyCheck, lastReadySend = 0, -math.huge
RunService.Heartbeat:Connect(function()
	local now = os.clock()
	if now-lastReadyCheck < .2 then return end
	lastReadyCheck = now
	local state, puzzle = currentState, currentPuzzle
	if not hud or not state or not puzzle or not state.startPosition
		or (state.phase ~= "preparing" and state.phase ~= "waiting") then
		readyKey, readyCharacter, readySince = nil, nil, nil
		return
	end
	local key = tostring(state.sessionId)..":"..tostring(state.roundId)
	local character = player.Character
	if key ~= readyKey or character ~= readyCharacter then
		readyKey, readyCharacter, readySince = key, character, nil
		lastReadySend = -math.huge
	end
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local camera = workspace.CurrentCamera
	local arena = workspace:FindFirstChild(state.arenaName)
	local board = arena and arena:FindFirstChild("Board_"..state.roundId)
	local tiles = board and board:FindFirstChild("Tiles")
	if effects.boundRound ~= key then bindBoard(state,puzzle) end
	local ready = game:IsLoaded() and root and root.Anchored and humanoid and humanoid.Health > 0
		and (root.Position-state.startPosition).Magnitude < 6
		and camera and camera.CameraSubject == humanoid and camera.CameraType == Enum.CameraType.Custom
		and tiles and #tiles:GetChildren() == puzzle.width*puzzle.height and effects.boundRound == key
	if not ready then
		readySince = nil
		return
	end
	readySince = readySince or now
	if now-readySince >= .85 and now-lastReadySend >= .8 then
		lastReadySend = now
		event:FireServer("roundReady", {roundId=state.roundId, character=character}, state.sessionId)
	end
end)
player.CharacterAdded:Connect(function(character)
	closeMuseum()
	closeShop()
	restoreCamera()
	if not character:WaitForChild("HumanoidRootPart", 10) or not character:WaitForChild("Humanoid", 10)
		or character ~= player.Character then return end
	if currentState and currentState.phase == "complete" and seat ~= 0 then
		admireCanvas(currentPuzzle, true)
	else
		followCharacter(character)
	end
end)
local function applyState(data)
		local previous = currentState
		currentState, currentPuzzle, seat = data, Catalog.get(data.puzzleId), data.seat
		syncSpray()
		if previous and previous.sessionId ~= data.sessionId then
			arenaAtmosphere:setArena(nil)
			revealId += 1
			restoreCamera()
			-- Invalidate even a board binding that is still waiting for replication.
			effects:clear()
		end
		if data.phase == "choose" or data.phase == "lobby" or data.phase == "arenaWait" or data.phase == "soloMenu" then
			if data.phase=="arenaWait" and data.returnGarden then
				local garden=workspace:FindFirstChild("ArrivalGarden")
				if garden then arenaAtmosphere:setArena(garden) else
					task.spawn(function()
						local landing=workspace:WaitForChild("ArrivalGarden",3)
						if landing and currentState and currentState.phase=="arenaWait" and currentState.returnGarden then
							arenaAtmosphere:setArena(landing)
						end
					end)
				end
			elseif data.phase ~= "choose" then arenaAtmosphere:setArena(nil) end
			revealId += 1
			hud:setReveal(false)
			restoreCamera()
			if effects.boundRound or loadingRound then effects:clear() end
		elseif currentPuzzle then
			bindBoard(data, currentPuzzle)
			effects:refreshHints(data)
			if previous and previous.phase == "playing" and data.phase == "playing"
				and previous.sessionId == data.sessionId and previous.roundId == data.roundId and data.completed > previous.completed then
				local major=false
				for _,threshold in ipairs({.25,.5,.75}) do
					if previous.completed < data.total*threshold and data.completed >= data.total*threshold then major=true break end
				end
				local finishedColors={}
				for _, entry in ipairs(currentPuzzle.colors) do
					if (previous.remaining[entry.key] or 0)>0 and data.remaining[entry.key]==0 then table.insert(finishedColors,entry.key) end
				end
				if major or #finishedColors>0 then
					effects:milestone(major, data.mode=="MosaicBattle", #finishedColors>0)
					hud:milestone(major,finishedColors,data.team)
				end
			end
			if data.phase == "complete" and seat ~= 0 and (not previous or previous.phase ~= "complete" or previous.roundId ~= data.roundId or previous.sessionId ~= data.sessionId or previous.seat == 0) then
				revealId += 1
				local token = revealId
				hud:setReveal(true)
				effects:complete(tostring(data.sessionId) .. ":" .. tostring(data.roundId), data.mode == "MosaicBattle", data.winner == data.team, data.completed == data.total)
				task.delay(if effects.reduced then 0 else .55,function()
					if token~=revealId or not currentState or currentState.phase~="complete" then return end
					local travel=admireCanvas(currentPuzzle) or 0
					task.delay(travel+3,function()
						if token==revealId and currentState and currentState.phase=="complete" then hud:finishReveal() end
					end)
				end)
			elseif data.phase ~= "complete" or seat == 0 then
				revealId += 1
				hud:setReveal(false)
				restoreCamera()
			end
		end
		hud:update(data, currentPuzzle)
	end
event.OnClientEvent:Connect(function(kind, data, row, column, lastColumn, cosmetic)
	if kind == "cameraReset" then
		if not admiring then followCharacter(player.Character, data) end
	elseif kind == "progress" then
		local old = progress and progress.economy
		local reward = data.economy and data.economy.reward
		if progress and progress.loaded and old and reward and reward.amount > 0 and (not old.reward or old.reward.token ~= reward.token)
			and data.economy.balance > old.balance and hud then
			hud:reward(reward.amount, data.economy.balance, reward.token)
			if currentState and currentState.phase=="lobby" then effects:reward() end
		end
		if progress and progress.loaded and old and data.economy and shop then
			for id in pairs(data.economy.owned) do
				if not old.owned[id] then effects:reward() break end
			end
		end
		progress = data
		applyAudioProgress(data)
		if hud then hud:setProgress(data) end
		if museum then museum:setProgress(data) end
		if shop then shop:setProgress(data) end
		if ranks then ranks:setProgress(data) end
	elseif kind == "ranks" and hud and currentState and currentState.phase == "lobby" and not ranks then
		closeMuseum()
		closeShop()
		ranks = require(script.Parent.Modules.MosaicRanks).open(player.PlayerGui, closeShop, function(key) event:FireServer("rankRead",key) end, progress)
		syncOverlay()
	elseif kind == "rankRows" and ranks then ranks:rows(data,row,column)
	elseif kind == "rankPartners" and ranks then ranks:partners(data,row)
	elseif kind == "shop" and hud and currentState and currentState.phase == "lobby" and not shop then
		closeMuseum()
		closeShop()
		shop = require(script.Parent.Modules.MosaicShop).open(player.PlayerGui, progress, closeShop, function(action, value)
			event:FireServer(action, value)
		end, effects.reduced)
		syncOverlay()
	elseif kind == "museum" and hud and currentState and currentState.phase == "lobby" and not museum then
		closeShop()
		local Museum = require(script.Parent.Modules:WaitForChild("MosaicMuseum"))
		if currentState.phase == "lobby" and not museum then
			museum = Museum.open(player.PlayerGui, museumCatalog, progress, closeMuseum, function()
				museumAudioOpen = not museumAudioOpen
				hud:setMuseumAudioOpen(museumAudioOpen)
			end)
			updateMusicContext(currentState)
			syncOverlay()
		end
	elseif kind == "queue" or kind == "queueOpen" then
		if kind == "queueOpen" then closeMuseum() closeShop() end
		matchmaking:update(data, kind == "queueOpen")
	elseif kind == "matchFound" then
		matchmaking:flash(if data == "MosaicBattle" then "Battle found!" elseif currentState and currentState.phase == "lobby" then "Partner found! Opening arena…" else "Partner found! Choose a puzzle together.")
	elseif kind == "catalog" and not hud and not mountingHud then
		mountingHud = true
		task.spawn(function()
			local folder = shared:WaitForChild("Puzzles")
			for _, entry in ipairs(data) do folder:WaitForChild(entry.id) end
			Catalog.refresh()
			museumCatalog = data
			hud = MosaicHUD.mount(player:WaitForChild("PlayerGui"), data, function(action, value)
				if action == "quickFriends" then
					if matchmaking.openFriends then matchmaking:openFriends() end
				else event:FireServer(action, value, currentState and currentState.sessionId) end
			end, function(musicVolume, effectsVolume, reduced, channel)
				if channel then
					if channel == "music" then audioReady = true end
					local level = if channel == "music" then musicVolume else effectsVolume
					requestAudio(channel, level)
				end
				audio:setVolumes(if audioReady then musicVolume else 0, effectsVolume)
				local visualsChanged = effects.reduced ~= reduced
				effects.soundEnabled = effectsVolume > 0
				effects:setReduced(reduced)
				setCosmetics(not reduced)
				arenaAtmosphere:setReduced(reduced)
				if currentState and visualsChanged then
					syncSpray()
					effects:refreshHints(currentState, true)
				end
			end, function(second)
				effects:countdownTick(second)
			end, function(achievement)
				if achievement=="collection" then effects:collection() elseif achievement=="best" then effects:personalBest() else effects:reward() end
			end)
			if progress then applyAudioProgress(progress) hud:setProgress(progress) end
			if pendingState then applyState(pendingState) pendingState = nil end
			syncOverlay()
		end)
	elseif kind == "state" then
		if data.phase ~= "lobby" then closeMuseum() closeShop() end
		updateMusicContext(data)
		matchmaking:setLobby(data.phase == "lobby")
		if hud then applyState(data) else pendingState = data end
	elseif kind == "paint" and currentState and data == currentState.sessionId and type(row) == "number" and type(column) == "number" and type(lastColumn) == "number" then
		effects:paint(tostring(data) .. ":" .. tostring(row), column, lastColumn, currentState.mode == "MosaicBattle", cosmetic)
	end
end)
event:FireServer("sync")

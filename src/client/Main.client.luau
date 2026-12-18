local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer
local shared = ReplicatedStorage:WaitForChild("Shared")
local Catalog = require(shared:WaitForChild("PuzzleCatalog"))
local MosaicHUD = require(script.Parent:WaitForChild("Modules"):WaitForChild("MosaicHUD"))
local MosaicEffects = require(script.Parent:WaitForChild("Modules"):WaitForChild("MosaicEffects"))
local event = ReplicatedStorage:WaitForChild("MosaicRemotes"):WaitForChild("Session")
local MatchmakingMenu = require(script.Parent:WaitForChild("PlaceMenu"))
local hud, pendingState, progress, mountingHud
local museum, museumCatalog
local menuOpen = false
local function syncOverlay()
	if hud then hud:setOverlayOpen(menuOpen or museum ~= nil) end
end
local matchmaking = MatchmakingMenu.mount(player:WaitForChild("PlayerGui"), function(action, value)
	event:FireServer(action, value)
end, function(open)
	menuOpen = open
	syncOverlay()
end)
local effects = MosaicEffects.new()
local currentState, currentPuzzle, cameraTween
local admiring, seat, revealId, loadingRound = false, 0, 0, nil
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
	local aspect = math.max(camera.ViewportSize.X / math.max(camera.ViewportSize.Y, 1), 0.2)
	local step = 64 / math.max(puzzle.width, puzzle.height)
	local distance = math.max(puzzle.height * step / 2 + 6, (puzzle.width * step / 2 + 6) / aspect) / math.tan(math.rad(camera.FieldOfView / 2))
	local center = currentState.arenaOrigin + Vector3.new(0, 5.9, 0)
	admiring = true
	camera.CameraType = Enum.CameraType.Scriptable
	local target = CFrame.lookAt(center + Vector3.new(0, distance, 0), center, Vector3.new(0, 0, -1))
	if refit then
		if cameraTween then cameraTween:Cancel() cameraTween = nil end
		camera.CFrame = target
		return
	end
	cameraTween = TweenService:Create(camera, TweenInfo.new(if effects.reduced then 0.5 else 2.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
		CFrame = target,
	})
	cameraTween:Play()
end
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
		if admiring and currentState and currentState.mode == "ClassicDuo" and currentState.phase == "complete" then
			admireCanvas(currentPuzzle, true)
		end
	end)
end
local function closeMuseum()
	if museum then
		museum:close()
		museum = nil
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
			effects:bind(board, definition, key)
			if currentState then effects:refreshHints(currentState, true) end
		end
		if loadingRound == key then loadingRound = nil end
	end)
end
player.CharacterAdded:Connect(function(character)
	closeMuseum()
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
		if previous and previous.sessionId ~= data.sessionId then
			revealId += 1
			restoreCamera()
			-- Invalidate even a board binding that is still waiting for replication.
			effects:clear()
		end
		if data.phase == "choose" or data.phase == "lobby" or data.phase == "arenaWait" or data.phase == "soloMenu" then
			revealId += 1
			hud:setReveal(false)
			restoreCamera()
			if effects.boundRound or loadingRound then effects:clear() end
		elseif currentPuzzle then
			bindBoard(data, currentPuzzle)
			effects:refreshHints(data)
			if data.phase == "complete" and seat ~= 0 and (not previous or previous.phase ~= "complete" or previous.roundId ~= data.roundId or previous.sessionId ~= data.sessionId or previous.seat == 0) then
				revealId += 1
				local token = revealId
				hud:setReveal(true)
				admireCanvas(currentPuzzle)
				if data.mode == "ClassicDuo" then effects:complete(tostring(data.sessionId) .. ":" .. tostring(data.roundId)) end
				task.delay(if effects.reduced then 1.2 else 3.2, function()
					if token == revealId and currentState and currentState.phase == "complete" then hud:setReveal(false) end
				end)
			elseif data.phase ~= "complete" or seat == 0 then
				revealId += 1
				hud:setReveal(false)
				restoreCamera()
			end
		end
		hud:update(data, currentPuzzle)
	end
event.OnClientEvent:Connect(function(kind, data, row, column, lastColumn)
	if kind == "cameraReset" then
		if not admiring then followCharacter(player.Character, data) end
	elseif kind == "progress" then
		progress = data
		if hud then hud:setProgress(data) end
		if museum then museum:setProgress(data) end
	elseif kind == "museum" and hud and currentState and currentState.phase == "lobby" and not museum then
		local Museum = require(script.Parent.Modules:WaitForChild("MosaicMuseum"))
		if currentState.phase == "lobby" and not museum then
			museum = Museum.open(player.PlayerGui, museumCatalog, progress, closeMuseum)
			syncOverlay()
		end
	elseif kind == "queue" or kind == "queueOpen" then
		if kind == "queueOpen" then closeMuseum() end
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
				event:FireServer(action, value, currentState and currentState.sessionId)
			end, function(soundEnabled, reduced)
				effects.soundEnabled, effects.reduced = soundEnabled, reduced
				if currentState then effects:refreshHints(currentState, true) end
			end, function(second)
				effects:countdownTick(second)
			end)
			if progress then hud:setProgress(progress) end
			if pendingState then applyState(pendingState) pendingState = nil end
			syncOverlay()
		end)
	elseif kind == "state" then
		if data.phase ~= "lobby" then closeMuseum() end
		matchmaking:setLobby(data.phase == "lobby")
		if hud then applyState(data) else pendingState = data end
	elseif kind == "paint" and currentState and data == currentState.sessionId and type(row) == "number" and type(column) == "number" and type(lastColumn) == "number" then
		effects:paint(tostring(data) .. ":" .. tostring(row), column, lastColumn)
	end
end)
event:FireServer("sync")

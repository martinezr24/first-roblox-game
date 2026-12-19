-- The server owns all painting. Everything here is local decoration.
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")
local Effects = {}
function Effects.new(soundGroup)
	local self = { soundEnabled = true, reduced = false, selected = "", roundId = -1, activeEffects = 0 }
	local sound = Instance.new("Sound")
	sound.Name, sound.SoundId, sound.Volume = "MosaicPaint", "rbxasset://sounds/volume_slider.ogg", 0.12
	sound.SoundGroup, sound.Parent = soundGroup, SoundService
	local completionSound = Instance.new("Sound")
	completionSound.Name, completionSound.SoundId, completionSound.Volume = "MosaicCompletion", sound.SoundId, 0.10
	completionSound.SoundGroup, completionSound.Parent = soundGroup, SoundService
	local readySound = Instance.new("Sound")
	readySound.Name, readySound.SoundId, readySound.Volume = "MosaicGetReady", sound.SoundId, 0.09
	readySound.SoundGroup, readySound.Parent = soundGroup, SoundService
	function self:countdownTick(second)
		if not self.soundEnabled then return end
		readySound.PlaybackSpeed = if second == 0 then 1.45 else 0.86 + (3 - second) * 0.12
		readySound.TimePosition = 0
		readySound:Play()
	end
	local completionKey
	function self:complete(roundKey)
		if completionKey == roundKey then return end
		completionKey = roundKey
		if not self.soundEnabled then return end
		-- Reuse the bundled paint sound at ascending pitches for a gentle finish.
		for index, pitch in ipairs({ 0.82, 1.04, 1.28 }) do
			task.delay((index - 1) * 0.16, function()
				if completionKey ~= roundKey or not self.soundEnabled then return end
				completionSound.PlaybackSpeed = pitch
				completionSound.TimePosition = 0
				completionSound:Play()
			end)
		end
	end
	local random = Random.new()
	local visuals = Instance.new("Folder")
	visuals.Name, visuals.Parent = "LocalMosaicEffects", workspace
	local tiles, numbers, puzzle, labelConnection
	local generation = 0
	function self:bind(board, definition, roundId)
		generation += 1
		local bindingGeneration = generation
		if labelConnection then labelConnection:Disconnect() labelConnection = nil end
		visuals:ClearAllChildren()
		self.activeEffects, self.selected, self.roundId = 0, "", -1
		local newTiles = board:WaitForChild("Tiles", 5)
		local layer = board:WaitForChild("NumberLayer", 5)
		local newNumbers = layer and layer:WaitForChild("Numbers", 5)
		if bindingGeneration ~= generation or not board.Parent or not newTiles or not newNumbers then return end
		tiles, numbers = newTiles, newNumbers
		puzzle = definition
		self.boundRound = roundId
		-- Number labels can arrive after the board itself on a slow client.
		labelConnection = numbers.ChildAdded:Connect(function(label)
			local index = tonumber(string.match(label.Name, "^Number_(%d+)$"))
			if index and puzzle and self.selected ~= "" then
				local row = math.floor((index - 1) / puzzle.width) + 1
				local col = (index - 1) % puzzle.width + 1
				if puzzle.rows[row] and string.sub(puzzle.rows[row], col, col) == self.selected then
					label.BackgroundColor3 = Color3.fromRGB(255, 207, 213)
					label.BackgroundTransparency = 0.75
				end
			end
		end)
	end
	function self:clear()
		completionKey = nil
		completionSound:Stop()
		generation += 1
		if labelConnection then labelConnection:Disconnect() labelConnection = nil end
		if numbers then
			for _, label in ipairs(numbers:GetChildren()) do
				if label:IsA("TextLabel") then label.BackgroundTransparency = 1 end
			end
		end
		visuals:ClearAllChildren()
		self.activeEffects, self.selected, self.roundId, self.boundRound = 0, "", -1, nil
		tiles, numbers, puzzle = nil, nil, nil
	end
	local function setHint(label, enabled)
		if label then
			label.BackgroundColor3 = Color3.fromRGB(255, 207, 213)
			label.BackgroundTransparency = if enabled then 0.75 else 1
		end
	end
	function self:refreshHints(data, force)
		local roundKey = tostring(data.sessionId) .. ":" .. tostring(data.roundId)
		if not numbers or not puzzle or self.boundRound ~= roundKey then return end
		local previewing = data.mode ~= "MosaicBattle" and (data.phase == "preparing" or data.phase == "countdown")
		local selected = if (data.phase == "playing" or previewing) and data.active and data.seat ~= 0 and not self.reduced then data.selected else ""
		if not force and selected == self.selected and self.roundId == roundKey then return end
		self.selected, self.roundId = selected, roundKey
		for _, label in ipairs(numbers:GetChildren()) do
			local index = tonumber(string.match(label.Name, "^Number_(%d+)$"))
			if index then
				local row = math.floor((index - 1) / puzzle.width) + 1
				local col = (index - 1) % puzzle.width + 1
				setHint(label, selected ~= "" and string.sub(puzzle.rows[row], col, col) == selected)
			end
		end
	end
	function self:paint(roundId, row, column)
		if not tiles or not puzzle or self.boundRound ~= roundId then return end
		local tile = tiles:FindFirstChild(string.format("Tile_%02d_%02d", row, column))
		if not tile then return end
		local number = numbers:FindFirstChild("Number_" .. ((row - 1) * puzzle.width + column))
		setHint(number, false)
		if self.soundEnabled then
			sound.PlaybackSpeed = random:NextNumber(0.94, 1.06)
			sound.TimePosition = 0
			sound:Play()
		end
		if self.reduced or self.activeEffects >= 8 then return end
		self.activeEffects += 1
		local currentGeneration = generation
		local overlay = Instance.new("Part")
		overlay.Name, overlay.Anchored = "LocalPaintBloom", true
		overlay.CanCollide, overlay.CanTouch, overlay.CanQuery, overlay.CastShadow = false, false, false, false
		overlay.Material, overlay.Color, overlay.Transparency = Enum.Material.Neon, Color3.fromRGB(255, 241, 234), 0.48
		overlay.Size = Vector3.new(tile.Size.X * 0.65, 0.03, tile.Size.Z * 0.65)
		overlay.CFrame = tile.CFrame * CFrame.new(0, tile.Size.Y / 2 + 0.02, 0)
		overlay.Parent = visuals
		TweenService:Create(overlay, TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(tile.Size.X, 0.03, tile.Size.Z), Transparency = 1 }):Play()
		local attachment = Instance.new("Attachment") attachment.Parent = overlay
		local particles = Instance.new("ParticleEmitter")
		particles.Texture, particles.Rate = "rbxasset://textures/particles/sparkles_main.dds", 0
		particles.Lifetime, particles.Speed, particles.SpreadAngle = NumberRange.new(0.25, 0.45), NumberRange.new(1, 2.5), Vector2.new(35, 35)
		particles.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.28), NumberSequenceKeypoint.new(1, 0) })
		particles.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
		particles.LightEmission, particles.Parent = 0.4, attachment
		particles:Emit(5)
		Debris:AddItem(overlay, 0.65)
		task.delay(0.65, function() if generation == currentGeneration then self.activeEffects -= 1 end end)
	end
	return self
end
return Effects

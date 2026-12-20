-- The server owns all painting. Everything here is local decoration.
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")
local Effects = {}
local Shop = require(game:GetService("ReplicatedStorage").Shared.ShopCatalog)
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
	local generation, phrase = 0, 0
	local lastNote, note = -math.huge, 0
	local completionKey
	local function melody(notes, spacing)
		phrase += 1
		local token, binding = phrase, generation
		if not self.soundEnabled then return end
		for index, pitch in ipairs(notes) do
			task.delay((index - 1) * spacing, function()
				if token ~= phrase or binding ~= generation or not self.soundEnabled then return end
				completionSound.PlaybackSpeed = pitch
				completionSound.TimePosition = 0
				completionSound:Play()
			end)
		end
	end
	function self:reward()
		melody({1.25,1.5,1.85},.12)
	end
	function self:milestone(halfway, battle)
		melody(if halfway then {1, 1.25, 1.5} else {1.12, 1.5}, if battle then 0.085 else 0.14)
	end
	local random = Random.new()
	local visuals = Instance.new("Folder")
	visuals.Name, visuals.Parent = "LocalMosaicEffects", workspace
	local tiles, numbers, puzzle, labelConnection
	local palette = {}
	function self:complete(roundKey, battle, won, finishedCanvas)
		if completionKey == roundKey then return end
		completionKey = roundKey
		if battle then
			melody(if won then {1, 1.25, 1.5, 2} else {1.12, 1}, 0.11)
		else
			melody({0.84, 1.05, 1.26, 1.68}, 0.19)
		end
		if self.reduced or not finishedCanvas or self.boundRound ~= roundKey or not tiles then return end
		-- Four pairs of colored inlays travel along the frame as the camera lifts.
		-- The tile surfaces stay visible, including on rectangular canvases.
		for band = 1, 4 do
			local col = math.ceil((band - 0.5) * puzzle.width / 4)
			for _, edge in ipairs({-1, 1}) do
				local row = if edge == -1 then 1 else puzzle.height
				local tile = tiles:FindFirstChild(string.format("Tile_%02d_%02d", row, col))
				if tile then
					local mark = Instance.new("Part")
					mark.Name, mark.Anchored = "FrameInlay", true
					mark.CanCollide, mark.CanQuery, mark.CanTouch, mark.CastShadow = false, false, false, false
					mark.Color = puzzle.colors[(band - 1) % #puzzle.colors + 1].color
					mark.Material, mark.Transparency = Enum.Material.SmoothPlastic, 0.22
					mark.Size = Vector3.new(tile.Size.X * 0.55, 0.045, 0.45)
					mark.CFrame = tile.CFrame * CFrame.new(0, tile.Size.Y / 2, edge * (tile.Size.Z / 2 + 0.48))
					mark.Parent = visuals
					local duration = if battle then 0.7 else 1.25
					TweenService:Create(mark, TweenInfo.new(duration, Enum.EasingStyle.Sine, Enum.EasingDirection.Out, 0, false, band * 0.12), {
						Size = Vector3.new(tile.Size.X * 1.5, 0.045, 0.45), Transparency = 1,
					}):Play()
					Debris:AddItem(mark, duration + 0.6)
				end
			end
		end
	end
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
		table.clear(palette)
		for _, entry in ipairs(definition.colors) do palette[entry.key] = entry.color end
		lastNote, note = -math.huge, 0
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
	function self:paint(roundId, row, column, battle, cosmetic)
		if not tiles or not puzzle or self.boundRound ~= roundId then return end
		local tile = tiles:FindFirstChild(string.format("Tile_%02d_%02d", row, column))
		if not tile then return end
		local number = numbers:FindFirstChild("Number_" .. ((row - 1) * puzzle.width + column))
		setHint(number, false)
		local ink = palette[puzzle.rows[row]:sub(column, column)] or tile.Color
		local now = os.clock()
		if self.soundEnabled and now - lastNote >= 0.075 then
			note = if now - lastNote > 0.7 then 1 else note % 4 + 1
			lastNote = now
			sound.PlaybackSpeed = ({1, 1.125, 1.25, 1.5})[note] * (if battle then 1.08 else 0.93) * random:NextNumber(0.98, 1.02)
			sound.TimePosition = 0
			sound:Play()
		end
		if self.reduced or self.activeEffects >= 8 then return end
		self.activeEffects += 1
		local currentGeneration = generation
		local overlay = Instance.new("Part")
		overlay.Name, overlay.Anchored = "LocalPaintBloom", true
		overlay.CanCollide, overlay.CanTouch, overlay.CanQuery, overlay.CastShadow = false, false, false, false
		overlay.Material, overlay.Color, overlay.Transparency = Enum.Material.SmoothPlastic, ink:Lerp(Color3.new(1, 1, 1), 0.24), 0.18
		overlay.Size = Vector3.new(tile.Size.X * 0.65, 0.03, tile.Size.Z * 0.65)
		overlay.CFrame = tile.CFrame * CFrame.new(0, tile.Size.Y / 2 + 0.02, 0)
		overlay.Parent = visuals
		local base = overlay.CFrame
		local rise = TweenService:Create(overlay, TweenInfo.new(0.10, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = base * CFrame.new(0, 0.19, 0), Size = Vector3.new(tile.Size.X * 0.96, 0.09, tile.Size.Z * 0.96),
		})
		rise.Completed:Once(function()
			if overlay.Parent then
				TweenService:Create(overlay, TweenInfo.new(0.20), { CFrame = base, Transparency = 1 }):Play()
			end
		end)
		rise:Play()
		local attachment = Instance.new("Attachment") attachment.Parent = overlay
		local particles = Instance.new("ParticleEmitter")
		particles.Texture, particles.Rate = "rbxasset://textures/particles/sparkles_main.dds", 0
		particles.Lifetime, particles.Speed, particles.SpreadAngle = NumberRange.new(0.25, 0.45), NumberRange.new(1, 2.5), Vector2.new(35, 35)
		particles.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.28), NumberSequenceKeypoint.new(1, 0) })
		particles.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
		particles.LightEmission, particles.Parent = 0.4, attachment
		local item = Shop.get(cosmetic)
		particles.Color = ColorSequence.new(ink, if item and item.category == "Painting effects" then item.tint else ink:Lerp(Color3.new(1, 1, 1), 0.4))
		particles:Emit(if battle then 3 else 4)
		Debris:AddItem(overlay, 0.65)
		task.delay(0.65, function() if generation == currentGeneration then self.activeEffects -= 1 end end)
	end
	return self
end
return Effects

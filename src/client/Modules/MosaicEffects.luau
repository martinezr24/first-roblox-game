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
	local generation, phrase, visualGeneration = 0, 0, 0
	local lastTile, lastPaint = nil, -math.huge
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
	local rewardSound = Instance.new("Sound")
	rewardSound.Name, rewardSound.SoundId, rewardSound.Volume = "MosaicReward",sound.SoundId,.075
	rewardSound.SoundGroup,rewardSound.Parent=soundGroup,SoundService
	local rewardPhrase=0
	function self:reward()
		rewardPhrase+=1
		local token,binding=rewardPhrase,generation
		for index,pitch in ipairs({1.25,1.5,1.85}) do
			task.delay((index-1)*.12,function()
				if token~=rewardPhrase or binding~=generation or not self.soundEnabled then return end
				rewardSound.PlaybackSpeed,rewardSound.TimePosition=pitch,0
				rewardSound:Play()
			end)
		end
	end
	function self:collection()
		melody({1,1.25,1.5,1.875,2},.15)
	end
	function self:personalBest()
		melody({1.1,1.4,1.8},.14)
	end
	function self:milestone(major, battle, colorFinished)
		local notes=if colorFinished then {1.12,1.5,1.88} elseif major then {1,1.25,1.5} else {1.12,1.5}
		melody(notes, if battle then 0.085 else 0.14)
	end
	local random = Random.new()
	local visuals = Instance.new("Folder")
	visuals.Name, visuals.Parent = "LocalMosaicEffects", workspace
	function self:setReduced(value)
		if value==self.reduced then return end
		self.reduced=value
		if value then
			visualGeneration+=1
			visuals:ClearAllChildren()
			self.activeEffects=0
		end
	end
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
		-- A bounded, translucent wave travels across the painted surface.
		local first=tiles:FindFirstChild("Tile_01_01")
		local last=tiles:FindFirstChild(string.format("Tile_%02d_%02d",puzzle.height,puzzle.width))
		if not first or not last then return end
		local boardWidth=math.abs(last.Position.X-first.Position.X)+first.Size.X
		local boardDepth=math.abs(last.Position.Z-first.Position.Z)+first.Size.Z
		local center=(first.Position+last.Position)/2+Vector3.new(0,first.Size.Y/2+.04,0)
		for band=1,6 do
			local sheen=Instance.new("Part")
			sheen.Name,sheen.Anchored="MosaicSheen",true
			sheen.CanCollide,sheen.CanTouch,sheen.CanQuery,sheen.CastShadow=false,false,false,false
			sheen.Color=puzzle.colors[(band-1)%#puzzle.colors+1].color:Lerp(Color3.new(1,1,1),.65)
			sheen.Material,sheen.Transparency=Enum.Material.SmoothPlastic,1
			sheen.Size=Vector3.new(boardWidth,.035,math.min(2,boardDepth/6))
			sheen.Position=center+Vector3.new(0,0,-boardDepth/2+boardDepth*(band-.5)/6)
			sheen.Parent=visuals
			local sparkles=Instance.new("ParticleEmitter")
			sparkles.Texture,sparkles.Rate="rbxasset://textures/particles/sparkles_main.dds",0
			sparkles.Color=ColorSequence.new(sheen.Color,Color3.fromRGB(255,232,170))
			sparkles.Lifetime,sparkles.Speed=NumberRange.new(.24,.42),NumberRange.new(.7,1.5)
			sparkles.Size=NumberSequence.new(.24,0)
			sparkles.Transparency=NumberSequence.new(.1,1)
			sparkles.LightEmission,sparkles.Parent=.5,sheen
			task.delay(band*.12,function()
				if sheen.Parent and not self.reduced then
					sheen.Transparency=.65
					sparkles:Emit(if battle then 2 else 3)
					TweenService:Create(sheen,TweenInfo.new(.58,Enum.EasingStyle.Sine,Enum.EasingDirection.Out),{
						Transparency=1,Size=Vector3.new(boardWidth,.035,boardDepth/6),
					}):Play()
				end
			end)
			Debris:AddItem(sheen,1.6)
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
		lastNote, note, lastTile, lastPaint = -math.huge, 0, nil, -math.huge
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
		rewardSound:Stop()
		generation += 1
		visualGeneration += 1
		lastTile,lastPaint=nil,-math.huge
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
		local previousTile=lastTile
		local flowing=previousTile and previousTile.Parent==tiles and now-lastPaint<.48 and (tile.Position-previousTile.Position).Magnitude<=math.max(tile.Size.X,tile.Size.Z)*1.6
		lastTile,lastPaint=tile,now
		if self.soundEnabled and now - lastNote >= 0.075 then
			note = if now - lastNote > 0.7 then 1 else note % 4 + 1
			lastNote = now
			sound.PlaybackSpeed = ({1, 1.125, 1.25, 1.5})[note] * (if battle then 1.08 else 0.93) * random:NextNumber(0.98, 1.02)
			sound.TimePosition = 0
			sound:Play()
		end
		if self.reduced or self.activeEffects >= 8 then return end
		self.activeEffects += 1
		local currentGeneration, currentVisual = generation, visualGeneration
		local overlay = Instance.new("Part")
		overlay.Name, overlay.Anchored = "LocalPaintBloom", true
		overlay.CanCollide, overlay.CanTouch, overlay.CanQuery, overlay.CastShadow = false, false, false, false
		overlay.Material, overlay.Color, overlay.Transparency = Enum.Material.SmoothPlastic, ink:Lerp(Color3.new(1, 1, 1), 0.20), 0.14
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
		particles.Drag,particles.Rotation,particles.RotSpeed=1.5,NumberRange.new(0,360),NumberRange.new(-85,85)
		particles.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.28), NumberSequenceKeypoint.new(1, 0) })
		particles.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
		particles.LightEmission, particles.Parent = 0.4, attachment
		local item = Shop.get(cosmetic)
		local petal=item~=nil and cosmetic=="petal_effect"
		local glass=item~=nil and cosmetic=="mint_effect"
		local bubble=item~=nil and item.visual=="bubbles"
		if petal then
			particles.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.34),NumberSequenceKeypoint.new(.55,.26),NumberSequenceKeypoint.new(1,0)})
			particles.Speed,particles.Lifetime=NumberRange.new(1,2),NumberRange.new(.4,.6)
			particles.SpreadAngle=Vector2.new(75,75)
		elseif glass then
			particles.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.16),NumberSequenceKeypoint.new(.35,.32),NumberSequenceKeypoint.new(1,0)})
			particles.Speed,particles.Lifetime=NumberRange.new(2.4,3.6),NumberRange.new(.22,.42)
			particles.SpreadAngle,particles.LightEmission=Vector2.new(18,18),.75
		end
		particles.Color = ColorSequence.new(ink, if item and item.category == "Painting effects" then item.tint else ink:Lerp(Color3.new(1, 1, 1), 0.4))
		particles:Emit(if battle then 3 elseif petal then 6 else 5)
		if (petal or glass or bubble) and not battle then
			for index=1,2 do
				local side=if index==1 then -1 else 1
				local fleck=Instance.new("Part")
				fleck.Name,fleck.Anchored="CosmeticFleck",true
				fleck.CanCollide,fleck.CanQuery,fleck.CanTouch,fleck.CastShadow=false,false,false,false
				fleck.Color=if petal then ink:Lerp(item.tint,.65) elseif bubble then item.tint:Lerp(item.accent,index*.25) else item.tint
				fleck.Shape=if petal or bubble then Enum.PartType.Ball else Enum.PartType.Block
				fleck.Size=if petal then Vector3.new(.22,.07,.34) elseif bubble then Vector3.new(.30,.30,.30) else Vector3.new(.14,.28,.14)
				if bubble then fleck.Transparency=.38 end
				fleck.CFrame=base*CFrame.new(side*.14,.08,0)*CFrame.Angles(.2,0,side*.5)
				fleck.Parent=visuals
				TweenService:Create(fleck,TweenInfo.new(.48,Enum.EasingStyle.Sine,Enum.EasingDirection.Out),{
					CFrame=base*CFrame.new(side*.7,if petal then .45 else .85,.28)*CFrame.Angles(.8,side*1.4,side*1.7),Transparency=1,
				}):Play()
				Debris:AddItem(fleck,.52)
			end
		end
		if flowing and not battle then
			local from=previousTile.Position+Vector3.new(0,previousTile.Size.Y/2+.07,0)
			local to=tile.Position+Vector3.new(0,tile.Size.Y/2+.07,0)
			local length=(to-from).Magnitude
			if length>.01 then
				local ribbon=Instance.new("Part")
				ribbon.Name,ribbon.Anchored="PaintRibbon",true
				ribbon.CanCollide,ribbon.CanQuery,ribbon.CanTouch,ribbon.CastShadow=false,false,false,false
				ribbon.Color,ribbon.Transparency=ink,.62
				ribbon.Size,ribbon.CFrame=Vector3.new(.13,.035,length),CFrame.lookAt((from+to)/2,to)
				ribbon.Parent=visuals
				TweenService:Create(ribbon,TweenInfo.new(.28),{Transparency=1}):Play()
				Debris:AddItem(ribbon,.35)
			end
		end
		Debris:AddItem(overlay, 0.65)
		task.delay(0.65, function() if generation == currentGeneration and visualGeneration == currentVisual then self.activeEffects = math.max(0,self.activeEffects-1) end end)
	end
	return self
end
return Effects

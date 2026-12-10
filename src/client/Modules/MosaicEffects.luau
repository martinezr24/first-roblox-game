-- All objects here are client-only decoration. They never modify the tile state.
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")
local Effects = {}

function Effects.new(tiles, puzzle)
	local self = { soundEnabled = true, reduced = false, selected = "", roundId = 0, activeEffects = 0 }
	local sound = Instance.new("Sound")
	sound.Name = "MosaicPaint"
	-- This is a Roblox-bundled UI sound, not a third-party asset ID.
	sound.SoundId = "rbxasset://sounds/volume_slider.ogg"
	sound.Volume = 0.12
	sound.Parent = SoundService
	local random = Random.new()
	local function labelFor(tile)
		local surface = tile:FindFirstChild("Number")
		return surface and surface:FindFirstChildOfClass("TextLabel")
	end
	local function setHint(tile, enabled)
		local label = labelFor(tile)
		if label then
			label.BackgroundColor3 = Color3.fromRGB(255, 207, 213)
			label.BackgroundTransparency = if enabled then 0.75 else 1
		end
	end
	function self:refreshHints(data, force)
		local selected = if data.active and not data.finished and data.seat ~= 0 and not self.reduced then data.selected else ""
		if not force and selected == self.selected and self.roundId == data.roundId then return end
		self.selected, self.roundId = selected, data.roundId
		for _, tile in ipairs(tiles:GetChildren()) do
			local row, column = tile:GetAttribute("Row"), tile:GetAttribute("Column")
			if row and column then
				setHint(tile, selected ~= "" and string.sub(puzzle.rows[row], column, column) == selected)
			end
		end
	end
	function self:paint(row, column)
		local tile = tiles:FindFirstChild(string.format("Tile_%02d_%02d", row, column))
		if not tile then return end
		setHint(tile, false)
		if self.soundEnabled then
			sound.PlaybackSpeed = random:NextNumber(0.94, 1.06)
			sound.TimePosition = 0
			sound:Play()
		end
		if self.reduced or self.activeEffects >= 8 then return end
		self.activeEffects += 1
		-- A thin non-colliding overlay expands and fades without altering the server's Part.
		local overlay = Instance.new("Part")
		overlay.Name = "LocalPaintBloom"
		overlay.Anchored = true
		overlay.CanCollide = false
		overlay.CanTouch = false
		overlay.CanQuery = false
		overlay.CastShadow = false
		overlay.Material = Enum.Material.Neon
		overlay.Color = Color3.fromRGB(255, 241, 234)
		overlay.Transparency = 0.48
		overlay.Size = Vector3.new(tile.Size.X * 0.65, 0.03, tile.Size.Z * 0.65)
		overlay.CFrame = tile.CFrame * CFrame.new(0, tile.Size.Y / 2 + 0.02, 0)
		overlay.Parent = workspace
		TweenService:Create(overlay, TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(tile.Size.X, 0.03, tile.Size.Z), Transparency = 1 }):Play()
		local attachment = Instance.new("Attachment")
		attachment.Parent = overlay
		local particles = Instance.new("ParticleEmitter")
		particles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		particles.Rate = 0
		particles.Lifetime = NumberRange.new(0.25, 0.45)
		particles.Speed = NumberRange.new(1, 2.5)
		particles.SpreadAngle = Vector2.new(35, 35)
		particles.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.28), NumberSequenceKeypoint.new(1, 0) })
		particles.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
		particles.LightEmission = 0.4
		particles.Parent = attachment
		particles:Emit(5)
		Debris:AddItem(overlay, 0.65)
		task.delay(0.65, function() self.activeEffects -= 1 end)
	end
	return self
end
return Effects

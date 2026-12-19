-- One local mixer and at most two music tracks: the playing track and its
-- preloaded successor. Only a deliberate transition can play both at once.
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local ContentProvider = game:GetService("ContentProvider")
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("AudioConfig"))
local Audio = {}

local function group(name, volume)
	local mixer = Instance.new("SoundGroup")
	mixer.Name, mixer.Volume, mixer.Parent = name, volume, SoundService
	return mixer
end

function Audio.new(config)
	config = config or Config
	local music = group("MosaicMusic", 0)
	local effects = group("MosaicSoundEffects", config.DefaultEffectsVolume)
	local self = { effectsGroup = effects }
	local playlists = {}
	for context, list in pairs(config.Playlists) do
		local tracks, seen = {}, {}
		for _, id in ipairs(list) do
			if type(id) == "string" and id:match("^rbxassetid://[1-9]%d*$") and not seen[id] then
				seen[id] = true
				table.insert(tracks, id)
			else
				warn("Ignoring invalid or duplicate music entry in " .. context)
			end
		end
		playlists[context] = tracks
	end
	local desired, active, incoming, fade
	local cursor, failedUntil = {}, {}
	local elapsed, polling = 0, 0
	local function dispose(track)
		if track then
			track.sound:Stop()
			track.sound:Destroy()
		end
	end
	local function cancelIncoming()
		dispose(incoming)
		incoming = nil
	end
	local function nextId(context)
		local list = playlists[context]
		if not list or #list == 0 then return nil end
		local index = cursor[context] or 0
		for _ = 1, #list do
			index = index % #list + 1
			local id = list[index]
			if (not active or active.id ~= id) and (failedUntil[id] or 0) <= elapsed then
				return id, index
			end
		end
		return nil
	end
	local function preload(context, id, index)
		local sound = Instance.new("Sound")
		sound.Name, sound.SoundId, sound.Volume = "MosaicMusicTrack", id, 0
		sound.SoundGroup, sound.Parent = music, SoundService
		local track = { sound = sound, id = id, context = context, index = index, requestedAt = elapsed }
		incoming = track
		task.spawn(function()
			local ok = pcall(function()
				ContentProvider:PreloadAsync({ sound }, function(_, status)
					if status ~= Enum.AssetFetchStatus.Success then track.failed = true end
				end)
			end)
			if not ok then track.failed = true end
		end)
	end
	local function startFade(to, duration)
		fade = { to = to, fromVolume = if active then active.sound.Volume else 0, duration = math.max(0.05, duration), time = 0 }
		if to then
			to.sound.Volume = 0
			to.sound.Looped = #(playlists[to.context] or {}) == 1
			to.sound:Play()
		end
	end
	local connection = RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if fade then
			fade.time += dt
			local fraction = math.clamp(fade.time / fade.duration, 0, 1)
			if active then active.sound.Volume = fade.fromVolume * (1 - fraction) end
			if fade.to then fade.to.sound.Volume = config.MusicTrackGain * fraction end
			if fraction >= 1 then
				dispose(active)
				active = fade.to
				if active then cursor[active.context] = active.index end
				incoming, fade = nil, nil
			end
			return
		end
		polling += dt
		if polling < 0.1 then return end
		polling = 0
		if active and not active.sound.IsPlaying then
			dispose(active)
			active = nil
		end
		if incoming and incoming.context ~= desired then cancelIncoming() end
		if active and active.context ~= desired then
			local index = table.find(playlists[desired] or {}, active.id)
			if index then
				-- Shared music between two contexts can keep its exact position.
				cancelIncoming()
				active.context, active.index = desired, index
				cursor[desired] = index
			end
		end
		if incoming and (incoming.failed or ((not incoming.sound.IsLoaded or incoming.sound.TimeLength <= 0) and elapsed - incoming.requestedAt >= config.LoadTimeout)) then
			failedUntil[incoming.id] = elapsed + config.RetrySeconds
			cursor[incoming.context] = incoming.index
			warn("Music track unavailable; skipping " .. incoming.id)
			cancelIncoming()
		end
		if not incoming and desired then
			local id, index = nextId(desired)
			if id then
				preload(desired, id, index)
			elseif active and active.context ~= desired then
				startFade(nil, config.FadeSeconds)
				return
			elseif active then
				-- One available track can loop while other assets are unavailable.
				active.sound.Looped = true
			end
		end
		if incoming and incoming.sound.IsLoaded and incoming.sound.TimeLength > 0 then
			if not active then
				startFade(incoming, math.min(config.FadeSeconds, incoming.sound.TimeLength / 2))
			elseif active.context ~= desired then
				startFade(incoming, math.min(config.FadeSeconds, incoming.sound.TimeLength / 2))
			else
				active.sound.Looped = false
				local remaining = active.sound.TimeLength - active.sound.TimePosition
				if remaining <= config.FadeSeconds then
					startFade(incoming, math.min(config.FadeSeconds, math.max(remaining, 0.05), incoming.sound.TimeLength / 2))
				end
			end
		elseif active then
			-- If the next stream is slow, keep the current track playing until
			-- it is ready instead of deliberately introducing a silent interval.
			active.sound.Looped = true
		end
	end)
	function self:setContext(context)
		assert(playlists[context] ~= nil, "Unknown music context")
		desired = context
	end
	function self:setVolumes(musicVolume, effectsVolume)
		music.Volume = math.clamp(musicVolume, 0, 1)
		effects.Volume = math.clamp(effectsVolume, 0, 1)
	end
	function self:destroy()
		connection:Disconnect()
		dispose(active)
		dispose(incoming)
		music:Destroy()
		effects:Destroy()
	end
	return self
end

return Audio

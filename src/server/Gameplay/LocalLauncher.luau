local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local MatchConfig = require(script.Parent.MatchConfig)
local PaintingSession = require(script.Parent.PaintingSession)
local LocalLauncher = {}

function LocalLauncher.move(player, position)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then return end
	character:PivotTo(CFrame.lookAt(position, position + Vector3.new(0, 0, -1)))
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
end

function LocalLauncher.new(event, initialPuzzle, maxSessions, originForSlot)
	local byPlayer, sessions, slots = {}, {}, {}
	local self = {}
	function self:get(player)
		return byPlayer[player]
	end
	function self:startConfigured(config, members)
		if not MatchConfig.validate(config) or (config.mode ~= "ClassicDuo" and config.mode ~= "Solo")
			or sessions[config.matchId] or #members ~= #config.userIds then return false end
		for index, player in ipairs(members) do
			if player.Parent ~= Players or byPlayer[player] or player.UserId ~= config.userIds[index] then return false end
		end
		local slot
		for i = 1, maxSessions do
			if not slots[i] then slot = i break end
		end
		if not slot then return false end
		local session = PaintingSession.new(config, originForSlot(slot), members, event)
		slots[slot], sessions[config.matchId] = session, session
		session.slot = slot
		for index, player in ipairs(members) do
			byPlayer[player] = session
			LocalLauncher.move(player, session.world.spawnPosition + Vector3.new((index - (#members + 1) / 2) * 8, 0, 0))
		end
		session:begin()
		return true
	end
	function self:start(mode, members, puzzleId)
		return self:startConfigured(MatchConfig.fromPlayers(HttpService:GenerateGUID(false), mode, puzzleId or initialPuzzle, members), members)
	end
	function self:close(session)
		if sessions[session.id] ~= session then return end
		sessions[session.id], slots[session.slot] = nil, nil
		for _, player in ipairs(session.players) do byPlayer[player] = nil end
		session:destroy()
	end
	function self:step(dt)
		for _, session in pairs(sessions) do session:step(dt) end
	end
	return self
end

return LocalLauncher

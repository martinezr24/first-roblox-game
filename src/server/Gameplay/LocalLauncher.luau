local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local MatchConfig = require(script.Parent.MatchConfig)
local PaintingSession = require(script.Parent.PaintingSession)
local BattleSession = require(script.Parent.BattleSession)
local Character = require(script.Parent.ArenaCharacter)
local LocalLauncher = {}

LocalLauncher.move = Character.move

function LocalLauncher.new(event, initialPuzzle, maxSessions, originForSlot)
	local byPlayer, sessions, slots = {}, {}, {}
	local self = {}
	function self:get(player)
		return byPlayer[player]
	end
	function self:startConfigured(config, members)
		if not MatchConfig.validate(config) or (config.mode ~= "ClassicDuo" and config.mode ~= "Solo" and config.mode ~= "MosaicBattle")
			or sessions[config.matchId] or #members ~= #config.userIds then return false end
		for index, player in ipairs(members) do
			if player.Parent ~= Players or byPlayer[player] or player.UserId ~= config.userIds[index] then return false end
		end
		local slot
		for i = 1, maxSessions do
			if not slots[i] then slot = i break end
		end
		if not slot then return false end
		local constructor = if config.mode == "MosaicBattle" then BattleSession else PaintingSession
		local session = constructor.new(config, originForSlot(slot), members, event)
		slots[slot], sessions[config.matchId] = session, session
		session.slot, session.matchConfig = slot, config
		for index, player in ipairs(members) do
			byPlayer[player] = session
			if not session.spawnPlayer then
				Character.move(player, Character.seatPosition(session.world.spawnPosition, index, #members))
			end
		end
		session:begin()
		return true
	end
	function self:start(mode, members, puzzleId, partyPairs)
		return self:startConfigured(MatchConfig.fromPlayers(HttpService:GenerateGUID(false), mode, puzzleId or (if mode == "MosaicBattle" then BattleSession.pickPuzzle(nil) else initialPuzzle), members, partyPairs), members)
	end
	function self:partyGroup(player)
		local session = byPlayer[player]
		local pair = session and MatchConfig.partyFor(session.matchConfig, player.UserId)
		if pair then
			local group = {}
			for _, id in ipairs(pair) do
				for _, member in ipairs(session.players) do
					if member.UserId == id and member.Parent == Players and byPlayer[member] == session then table.insert(group, member) end
				end
			end
			return group
		end
		return {player}
	end
	function self:departBattle(player)
		local session = byPlayer[player]
		if not session or session.mode ~= "MosaicBattle" then return false end
		byPlayer[player] = nil
		session:playerLeft(player)
		for _, member in ipairs(session.players) do
			if byPlayer[member] == session then return true end
		end
		self:close(session)
		return true
	end
	function self:close(session)
		if sessions[session.id] ~= session then return end
		sessions[session.id], slots[session.slot] = nil, nil
		for _, player in ipairs(session.players) do
			if byPlayer[player] == session then byPlayer[player] = nil end
		end
		session:destroy()
	end
	function self:step(dt)
		for _, session in pairs(sessions) do session:step(dt) end
	end
	return self
end

return LocalLauncher

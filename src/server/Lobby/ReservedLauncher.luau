local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local Server = script.Parent.Parent
local MatchConfig = require(Server.Gameplay.MatchConfig)
local Handoff = require(Server.Infrastructure.MatchHandoff)
local BattleSession = require(Server.Gameplay.BattleSession)
local Transfer = require(Server.Infrastructure.TeleportTransfer)
local PlayerData = require(Server.Infrastructure.PlayerData)
local ReservedLauncher = {}

function ReservedLauncher.new(settings, onFailure)
	local pending = {}
	local self = {}
	function self:get(player) return pending[player] end
	function self:remove(player) pending[player] = nil end

	function self:start(mode, members, puzzleId, partyPairs)
		local config = MatchConfig.fromPlayers(HttpService:GenerateGUID(false), mode, puzzleId or (if mode == "MosaicBattle" then BattleSession.pickPuzzle(nil) else settings.InitialPuzzleId), members, if type(partyPairs) == "table" then partyPairs else nil)
		if not MatchConfig.validate(config) then return false end
		for _, player in ipairs(members) do
			if player.Parent ~= Players or pending[player] then return false end
		end
		config.paired = partyPairs == true or (mode == "ClassicDuo" and config.partyPairs ~= nil and #config.partyPairs == 1)
		config.lobbyPlaceId = settings.LobbyPlaceId
		config.arenaPlaceId = settings.ArenaPlaceId
		config.expiresAt = os.time() + 90
		for _, player in ipairs(members) do pending[player] = config end
		local cancellationStarted, fenced = false, false
		local failedPlayers = {}
		local function releaseFailures()
			for player in pairs(failedPlayers) do
				failedPlayers[player] = nil
				if pending[player] == config then
					pending[player] = nil
					if player.Parent == Players then onFailure(player, config) end
				end
			end
		end
		local function fail(player, reason)
			if pending[player] ~= config then return end
			failedPlayers[player] = true
			warn("Arena launch failed", config.matchId, reason)
			if fenced then
				releaseFailures()
			elseif not cancellationStarted then
				cancellationStarted = true
				task.spawn(function()
					local ok, canceled = pcall(Handoff.cancel, config.matchId)
					if not ok or not canceled then
						-- Keep the players locked until the old admission record cannot be used.
						task.wait(math.max(0, config.expiresAt - os.time()))
					end
					fenced = true
					releaseFailures()
				end)
			end
		end
		local function launch()
			-- Give recent volume changes a short opportunity to reach the shared
			-- store before the next place loads. An outage never blocks play.
			local deadline = os.clock() + 2
			for _, player in ipairs(members) do
				while PlayerData.pendingAudio(player) and os.clock() < deadline do task.wait(0.1) end
			end
			for _, player in ipairs(members) do
				if player.Parent ~= Players or pending[player] ~= config then
					-- No admission record exists yet. Release the remaining members immediately.
					fenced = true
					for _, member in ipairs(members) do fail(member, "Partner left before launch") end
					return
				end
			end
			local ok, reason = pcall(Handoff.write, config)
			local sendable = ok
			for _, player in ipairs(members) do
				if player.Parent ~= Players or pending[player] ~= config then sendable = false end
			end
			if sendable then sendable = Transfer.send(settings.ArenaPlaceId, members, config.matchId, fail) end
			if not sendable then
				for _, player in ipairs(members) do fail(player, tostring(reason or "Pair unavailable")) end
			end
		end
		task.defer(launch)
		return true
	end
	return self
end

return ReservedLauncher

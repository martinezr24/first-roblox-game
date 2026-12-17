local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Modes = require(Shared.ModeConfig)
local Catalog = require(Shared.PuzzleCatalog)
local MatchConfig = {}

function MatchConfig.validate(config)
	if type(config) ~= "table" or config.version ~= 1 or type(config.matchId) ~= "string"
		or #config.matchId < 1 or #config.matchId > 64 or not config.matchId:match("^[%w%-]+$")
		or type(config.mode) ~= "string" or type(config.puzzleId) ~= "string" then return false end
	local mode = Modes.enabled[config.mode]
	local puzzle = Catalog.get(config.puzzleId)
	if not mode or not puzzle or type(config.userIds) ~= "table"
		or #config.userIds ~= mode.requiredPlayers then return false end
	if config.mode == "MosaicBattle" and puzzle.difficulty ~= "Easy" and puzzle.difficulty ~= "Medium" then return false end
	local seen = {}
	for index, id in pairs(config.userIds) do
		if type(index) ~= "number" or index % 1 ~= 0 or index < 1 or index > mode.requiredPlayers
			or type(id) ~= "number" or id % 1 ~= 0 or id == 0 or math.abs(id) > 2^53 - 1 or seen[id] then return false end
		seen[id] = true
	end
	for i = 1, mode.requiredPlayers do if config.userIds[i] == nil then return false end end
	return true
end

function MatchConfig.fromPlayers(matchId, mode, puzzleId, players)
	local userIds = {}
	for index, player in ipairs(players) do userIds[index] = player.UserId end
	return { version = 1, matchId = matchId, mode = mode, puzzleId = puzzleId, userIds = userIds }
end

function MatchConfig.contains(config, userId)
	return table.find(config.userIds, userId) ~= nil
end

return MatchConfig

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
	if config.mode == "MosaicBattle" and not Catalog.battleEligible(config.puzzleId) then return false end
	local seen = {}
	for index, id in pairs(config.userIds) do
		if type(index) ~= "number" or index % 1 ~= 0 or index < 1 or index > mode.requiredPlayers
			or type(id) ~= "number" or id % 1 ~= 0 or id == 0 or math.abs(id) > 2^53 - 1 or seen[id] then return false end
		seen[id] = true
	end
	for i = 1, mode.requiredPlayers do if config.userIds[i] == nil then return false end end
	if config.partyPairs ~= nil then
		if type(config.partyPairs) ~= "table" or #config.partyPairs > mode.teamCount or config.mode == "Solo" then return false end
		local paired = {}
		for index, pair in pairs(config.partyPairs) do
			if type(index) ~= "number" or index % 1 ~= 0 or index < 1 or index > #config.partyPairs
				or type(pair) ~= "table" or #pair ~= 2 or pair[1] == pair[2] then return false end
			for slot, userId in pairs(pair) do
				if (slot ~= 1 and slot ~= 2) or not seen[userId] or paired[userId] then return false end
				paired[userId] = true
			end
			local first, second = table.find(config.userIds, pair[1]), table.find(config.userIds, pair[2])
			if not first or not second or math.ceil(first / mode.playersPerTeam) ~= math.ceil(second / mode.playersPerTeam) then return false end
		end
	end
	return true
end

function MatchConfig.fromPlayers(matchId, mode, puzzleId, players, partyPairs)
	local userIds = {}
	for index, player in ipairs(players) do userIds[index] = player.UserId end
	return { version = 1, matchId = matchId, mode = mode, puzzleId = puzzleId, userIds = userIds, partyPairs = partyPairs }
end

-- Ordered IDs retain the original party leader across place transitions.
function MatchConfig.partyFor(config, userId)
	for _, pair in ipairs(config.partyPairs or {}) do
		if pair[1] == userId or pair[2] == userId then return pair end
	end
	-- Accept handoffs from an older lobby during a rolling deployment.
	if config.mode == "ClassicDuo" and config.paired and table.find(config.userIds, userId) then return config.userIds end
	return nil
end

function MatchConfig.contains(config, userId)
	return table.find(config.userIds, userId) ~= nil
end

return MatchConfig

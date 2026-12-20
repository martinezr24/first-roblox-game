-- Validate and bound work before dispatch. Each handler still owns its phase and roster checks.
local SessionRequests = {}

local function noValue(value) return value == nil end
local function boolean(value) return type(value) == "boolean" end
local function shortId(value) return type(value) == "string" and #value > 0 and #value <= 100 end
local function finite(value) return type(value) == "number" and math.abs(value) < math.huge end
local function userId(value) return finite(value) and value % 1 == 0 and value ~= 0 and math.abs(value) < 2^53 end

local validates = {
	openShop = noValue, openMuseum = noValue, openRanks = noValue, rankRead = shortId, shopBuy = shortId, shopEquip = shortId, shopUnequip = shortId, sync = noValue, quickPlay = noValue, quickSolo = function(value) return value == nil or finite(value) end,
	browseFriends = noValue, queueJoin = noValue, queueCancel = noValue,
	partyAccept = userId, partyDecline = userId, partyInvite = userId, partyLeave = noValue, partyPlay = function(value) return value == "ClassicDuo" or value == "MosaicBattle" end,
	soloStart = shortId, vote = shortId, ready = boolean,
	roundReady = function(value)
		return type(value) == "table" and finite(value.roundId) and value.roundId >= 1
			and value.roundId % 1 == 0 and typeof(value.character) == "Instance" and value.character:IsA("Model")
	end,
	select = function(value) return type(value) == "string" and #value == 1 end,
	dismissTutorial = function(value) return value == "completed" or value == "skipped" end,
	audioPreference = function(value)
		if type(value) ~= "table" or (value.channel ~= "music" and value.channel ~= "effects")
			or not finite(value.level) or value.level < 0 or value.level > 1
			or not finite(value.requestId) or value.requestId < 1 or value.requestId % 1 ~= 0 or value.requestId > 2^31 - 1 then return false end
		for key in pairs(value) do if key ~= "channel" and key ~= "level" and key ~= "requestId" then return false end end
		return true
	end,
	choose = noValue, replay = noValue, cancelNext = noValue, leave = noValue, arenaReturn = noValue,
}

function SessionRequests.new()
	local byPlayer = {}
	local self = {}

	function self:allow(player, action, value, sessionId)
		if type(action) ~= "string" or #action > 20 then return false end
		local validate = validates[action]
		if not validate then return false end
		local now = os.clock()
		local state = byPlayer[player]
		if not state then
			state = { tokens = 12, time = now, synced = -math.huge }
			byPlayer[player] = state
		end
		state.tokens = math.min(12, state.tokens + (now - state.time) * 10)
		state.time = now
		if state.tokens < 1 then return false end
		state.tokens -= 1
		if not validate(value) or (sessionId ~= nil and sessionId ~= 0 and not shortId(sessionId)) then return false end
		if action == "sync" then
			if now - state.synced < 2 then return false end
			state.synced = now
		end
		return true
	end

	function self:remove(player)
		byPlayer[player] = nil
	end
	return self
end

return SessionRequests

local Players = game:GetService("Players")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local Transfer = {}
local pending = {}

local function fail(player, token, reason, options)
	if pending[player] ~= token then return end
	pending[player] = nil
	token.onFailure(player, reason, options)
end

Players.PlayerRemoving:Connect(function(player)
	pending[player] = nil
end)

TeleportService.TeleportInitFailed:Connect(function(player, _, message, placeId, options)
	local token = pending[player]
	-- The nonce correlates Roblox failure callbacks only. Admission never reads TeleportData.
	local metadata = options and options:GetTeleportData()
	if token and token.placeId == placeId and type(metadata) == "table" and metadata.transferNonce == token.nonce then
		fail(player, token, message, options)
	end
end)

function Transfer.send(placeId, members, reservedId, onFailure, partyReturn, targetServerId)
	if #members == 0 or type(placeId) ~= "number" or placeId <= 0 then return false end
	local seen = {}
	for _, player in ipairs(members) do
		if player.Parent ~= Players or pending[player] or seen[player] then return false end
		seen[player] = true
	end
	local token = { placeId = placeId, nonce = HttpService:GenerateGUID(false), onFailure = onFailure }
	for _, player in ipairs(members) do pending[player] = token end
	task.defer(function()
		local travelers = {}
		for _, player in ipairs(members) do
			if pending[player] == token then table.insert(travelers, player) end
		end
		if #travelers == 0 then return end
		local ok, reason = pcall(function()
			local options = Instance.new("TeleportOptions")
			if reservedId then options.ReservedServerId = reservedId
			elseif targetServerId then options.ServerInstanceId = targetServerId end
			options:SetTeleportData({ transferNonce = token.nonce, partyReturn = partyReturn })
			TeleportService:TeleportAsync(placeId, travelers, options)
		end)
		if not ok then
			for _, player in ipairs(travelers) do fail(player, token, tostring(reason)) end
		end
	end)
	task.delay(35, function()
		for _, player in ipairs(members) do fail(player, token, "Teleport timed out") end
	end)
	return true
end

return Transfer

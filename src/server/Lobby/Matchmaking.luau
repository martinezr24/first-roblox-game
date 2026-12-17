local Players = game:GetService("Players")
local Modes = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("ModeConfig")).matchmaking
local Parties = require(script.Parent.LobbyParties)
local Matchmaking = {}

function Matchmaking.new(queue, host, send, isLobbyAvailable)
	local parties = Parties.new()
	local access, lastAction = {}, {}
	local self = {}
	local function inLobby(player)
		return player.Parent == Players and not host:get(player) and isLobbyAvailable(player)
	end
	local function available(player)
		return inLobby(player) and not queue:get(player) and not parties:get(player)
	end
	function self:canOpenSolo(player)
		return available(player)
	end
	function self:snapshot(player, message)
		local ticket, invite = queue:get(player), parties:get(player)
		local roster = {}
		for _, candidate in ipairs(Players:GetPlayers()) do
			if candidate ~= player and available(candidate) then
				table.insert(roster, { id = candidate.UserId, name = candidate.DisplayName, username = candidate.Name })
			end
		end
		table.sort(roster, function(a, b) return a.username < b.username end)
		local status = { roster = roster, message = message, mode = (ticket and ticket.mode) or (invite and invite.mode) or access[player] }
		if ticket then
			status.joinedAt = ticket.joinedAt
			status.withFriend = #ticket.members > 1
		end
		if invite then
			local incoming = invite.recipient == player
			status.invite = { id = invite.id, incoming = incoming, name = (if incoming then invite.sender else invite.recipient).DisplayName }
		end
		return status
	end
	function self:refresh()
		for _, player in ipairs(Players:GetPlayers()) do
			if inLobby(player) then send(player, "queue", self:snapshot(player)) end
		end
	end
	local function notify(player, message)
		if inLobby(player) then send(player, "queue", self:snapshot(player, message)) end
	end
	function self:open(player, mode, message)
		if inLobby(player) and Modes[mode] then
			if available(player) then access[player] = mode end
			send(player, "queueOpen", self:snapshot(player, message))
		end
	end
	function self:remove(player)
		access[player], lastAction[player] = nil, nil
		local ticket = queue:remove(player)
		local invite = parties:remove(player)
		if invite then
			notify(if invite.sender == player then invite.recipient else invite.sender, "The invitation ended.")
		end
		if ticket then
			for _, member in ipairs(ticket.members) do
				if member ~= player then notify(member, "Your partner left the queue.") end
			end
		end
	end
	function self:step()
		local changed = false
		for _, invite in ipairs(parties:expire(workspace:GetServerTimeNow())) do
			notify(invite.sender, "The invitation expired.")
			notify(invite.recipient, "The invitation expired.")
			changed = true
		end
		for mode, config in pairs(Modes) do
			while true do
				local members = queue:nextGroup(mode, config.teamCount, config.playersPerTeam)
				if not members then break end
				local valid = true
				for _, player in ipairs(members) do
					if not inLobby(player) then
						self:remove(player)
						valid = false
						changed = true
					end
				end
				if valid then
					if not host:start(mode, members) then break end
					for _, player in ipairs(members) do
						queue:remove(player)
						access[player] = nil
						send(player, "matchFound", mode)
					end
					changed = true
				end
			end
		end
		if changed then self:refresh() end
	end
	function self:action(player, action, value)
		if not inLobby(player) then return end
		local now = workspace:GetServerTimeNow()
		local actionTimes = lastAction[player] or {}
		lastAction[player] = actionTimes
		if actionTimes[action] and now - actionTimes[action] < 0.2 then return end
		actionTimes[action] = now
		if action == "queueJoin" and access[player] and available(player) then
			queue:add(access[player], {player}, now)
		elseif action == "queueCancel" then
			local ticket = queue:remove(player)
			if ticket then
				for _, member in ipairs(ticket.members) do notify(member, "Matchmaking canceled.") end
			end
		elseif action == "partyInvite" and access[player] and available(player) and type(value) == "number" and value % 1 == 0 then
			local recipient
			for _, candidate in ipairs(Players:GetPlayers()) do
				if candidate.UserId == value then
					recipient = candidate
					break
				end
			end
			if recipient and available(recipient) and parties:invite(player, recipient, access[player], now) then
				send(recipient, "queueOpen", self:snapshot(recipient))
			else
				notify(player, "That player is unavailable.")
			end
		elseif action == "partyAccept" or action == "partyDecline" then
			local invite = parties:get(player)
			if invite and invite.id == value and (action == "partyDecline" or invite.recipient == player) then
				parties:remove(player)
				if action == "partyAccept" and now < invite.expiresAt and available(invite.sender) and available(invite.recipient) then
					if queue:add(invite.mode, {invite.sender, invite.recipient}, now) then
						access[invite.sender], access[invite.recipient] = invite.mode, invite.mode
					end
				else
					notify(invite.sender, "The invitation ended.")
					notify(invite.recipient, "The invitation ended.")
				end
			end
		end
		self:refresh()
		self:step()
	end
	return self
end

return Matchmaking

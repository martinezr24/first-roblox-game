local Analytics = require(script.Parent.Parent.Infrastructure.Analytics)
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
	local function idle(player)
		return inLobby(player) and not queue:get(player) and not parties:get(player)
	end
	local function available(player)
		return idle(player) and not parties.partners[player]
	end
	function self:canVisitMuseum(player)
		return idle(player)
	end
	function self:restorePair(a, b)
		if available(a) and available(b) and parties:pair(a, b) then
			access[a], access[b] = "ClassicDuo", "ClassicDuo"
			self:refresh()
			for _, member in ipairs({a, b}) do send(member, "queueOpen", self:snapshot(member)) end
			return true
		end
		return false
	end
	function self:cancelSingleTicket(player, joinedAt)
		local ticket = queue:get(player)
		if ticket and ticket.mode == "ClassicDuo" and #ticket.members == 1 and ticket.joinedAt == joinedAt then
			queue:remove(player)
		end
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
		local partner = parties.partners[player]
		if partner then
			local leader = parties.leaders[player]
			local member = parties.partners[leader]
			status.mode = status.mode or "ClassicDuo"
			status.partner = partner.DisplayName
			status.partyLeader = leader == player
			status.partyMembers = {}
			for _, person in ipairs({leader, member}) do
				table.insert(status.partyMembers, { id = person.UserId, name = person.DisplayName,
					leader = person == leader, ready = idle(person) })
			end
		end
		if ticket then
			status.joinedAt = ticket.joinedAt
			status.withFriend = #ticket.members > 1
			if ticket.mode == "MosaicBattle" then status.queuedPlayers = math.min(Modes[ticket.mode].requiredPlayers, queue:count(ticket.mode)) end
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
			if available(player) then
				access[player] = mode
			elseif parties.partners[player] and not queue:get(player) then
				access[player] = mode
			end
			Analytics.step(player, 2)
			send(player, "queueOpen", self:snapshot(player, message))
		end
	end
	function self:remove(player)
		access[player], lastAction[player] = nil, nil
		local partner = parties:unpair(player)
		if partner then
			notify(partner, "Your painting partner left.")
		end
		local ticket = queue:remove(player)
		local invite = parties:remove(player)
		if invite then
			notify(if invite.sender == player then invite.recipient else invite.sender, "The invitation ended.")
		end
		if ticket then
			for _, member in ipairs(ticket.members) do
				if member ~= player and member ~= partner then notify(member, "Your partner left the queue.") end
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
					local pairs = {}
					for _, player in ipairs(members) do
						if parties.leaders[player] == player and table.find(members, parties.partners[player]) then
							table.insert(pairs, {player.UserId, parties.partners[player].UserId})
						end
					end
					if not host:start(mode, members, nil, if #pairs > 0 then pairs else nil) then break end
					for _, player in ipairs(members) do
						queue:remove(player, true)
						access[player] = if parties.partners[player] then mode else nil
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
		local partner = parties.partners[player]
		if action == "browseFriends" and available(player) and access[player] == "ClassicDuo" then
			Analytics.step(player, 3)
			Analytics.event(player, "FriendRosterOpened", "ClassicDuo")
			return
		elseif action == "quickPlay" then
			self:open(player, "ClassicDuo")
			return
		elseif action == "partyLeave" and partner then
			queue:remove(player)
			parties:unpair(player)
			notify(player, "You left the party.")
			notify(partner, player.DisplayName .. " left your party.")
		elseif action == "partyPlay" and partner and parties.leaders[player] == player and idle(player) and idle(partner) and Modes[value] then
			access[player], access[partner] = value, value
			if value == "ClassicDuo" then
				if host:start(value, {player, partner}, nil, {{player.UserId, partner.UserId}}) then
					for _, member in ipairs({player, partner}) do
						Analytics.enter(member, value)
						send(member, "matchFound", value)
					end
				else
					notify(player, "Studios are busy. Try again in a moment.")
				end
			elseif value == "MosaicBattle" then
				queue:add(value, {player, partner}, now)
			end
		elseif action == "queueJoin" and access[player] and available(player) then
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
				access[recipient] = access[player]
				Analytics.event(player, "InvitationSent", access[player])
				Analytics.step(recipient, 2)
				send(recipient, "queueOpen", self:snapshot(recipient))
				notify(player, "Invitation sent to " .. recipient.DisplayName .. ".")
			else
				notify(player, "That player is unavailable.")
			end
		elseif action == "partyAccept" or action == "partyDecline" then
			local invite = parties:get(player)
			if invite and invite.id == value and (action == "partyDecline" or invite.recipient == player) then
				parties:remove(player)
				if action == "partyAccept" and now < invite.expiresAt and available(invite.sender) and available(invite.recipient) then
					if parties:pair(invite.sender, invite.recipient) then
						Analytics.event(invite.sender, "InvitationAccepted", invite.mode)
						access[invite.sender], access[invite.recipient] = invite.mode, invite.mode
						for _, member in ipairs({invite.sender, invite.recipient}) do send(member, "queueOpen", self:snapshot(member)) end
					end
				elseif action == "partyDecline" then
					local canceled = player == invite.sender
					notify(invite.sender, if canceled then "Invitation canceled." else invite.recipient.DisplayName .. " declined your invitation.")
					notify(invite.recipient, if canceled then invite.sender.DisplayName .. " canceled the invitation." else "Invitation declined.")
				else
					notify(invite.sender, "That invitation is no longer available.")
					notify(invite.recipient, "That invitation is no longer available.")
				end
			else
				notify(player, "That invitation is no longer available.")
			end
		end
		self:refresh()
		self:step()
	end
	return self
end

return Matchmaking

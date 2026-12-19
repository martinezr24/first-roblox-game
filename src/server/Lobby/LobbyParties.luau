-- Same-server invitations. Both players must consent before a party is formed.
local Parties = {}
Parties.__index = Parties
local INVITE_SECONDS = 30

function Parties.new()
	return setmetatable({ pending = {}, partners = {}, leaders = {}, nextId = 0 }, Parties)
end

function Parties:pair(a, b)
	if a == b or self.partners[a] or self.partners[b] or self.pending[a] or self.pending[b] then return false end
	self.partners[a], self.partners[b] = b, a
	self.leaders[a], self.leaders[b] = a, a
	return true
end

function Parties:unpair(player)
	local partner = self.partners[player]
	if partner then
		self.partners[player], self.partners[partner] = nil, nil
		self.leaders[player], self.leaders[partner] = nil, nil
	end
	return partner
end

function Parties:invite(sender, recipient, mode, now)
	if sender == recipient or self.partners[sender] or self.partners[recipient] or self.pending[sender] or self.pending[recipient] then return nil end
	self.nextId += 1
	local invite = { id = self.nextId, sender = sender, recipient = recipient, mode = mode, expiresAt = now + INVITE_SECONDS }
	self.pending[sender], self.pending[recipient] = invite, invite
	return invite
end

function Parties:get(player)
	return self.pending[player]
end

function Parties:remove(player)
	local invite = self.pending[player]
	if invite then
		self.pending[invite.sender], self.pending[invite.recipient] = nil, nil
	end
	return invite
end

function Parties:expire(now)
	local expired = {}
	for player, invite in pairs(self.pending) do
		if player == invite.sender and now >= invite.expiresAt then table.insert(expired, invite) end
	end
	for _, invite in ipairs(expired) do self:remove(invite.sender) end
	return expired
end

return Parties

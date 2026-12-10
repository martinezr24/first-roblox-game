-- A ticket contains the members who must be matched together.
local LocalQueue = {}
LocalQueue.__index = LocalQueue

function LocalQueue.new()
	return setmetatable({ tickets = {}, byPlayer = {} }, LocalQueue)
end

function LocalQueue:add(mode, members, joinedAt)
	for _, player in ipairs(members) do
		if self.byPlayer[player] then return false end
	end
	local ticket = { mode = mode, members = members, joinedAt = joinedAt }
	table.insert(self.tickets, ticket)
	for _, player in ipairs(members) do self.byPlayer[player] = ticket end
	return true
end

function LocalQueue:get(player)
	return self.byPlayer[player]
end

function LocalQueue:remove(player)
	local ticket = self.byPlayer[player]
	if not ticket then return nil end
	table.remove(self.tickets, table.find(self.tickets, ticket))
	for _, member in ipairs(ticket.members) do self.byPlayer[member] = nil end
	return ticket
end

-- Return a full group without consuming it. The caller removes tickets after
-- the session host accepts the group, so a full host never drops a queue entry.
function LocalQueue:nextGroup(mode, requiredPlayers)
	local singles = {}
	for _, ticket in ipairs(self.tickets) do
		if ticket.mode == mode then
			if #ticket.members == requiredPlayers then return ticket.members end
			if #ticket.members == 1 then
				table.insert(singles, ticket.members[1])
				if #singles == requiredPlayers then return singles end
			end
		end
	end
	return nil
end

return LocalQueue

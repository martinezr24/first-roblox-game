local Analytics = require(script.Parent.Parent.Infrastructure.Analytics)
-- A ticket contains the members who must be matched together.
local LocalQueue = {}
LocalQueue.__index = LocalQueue

function LocalQueue.new()
	return setmetatable({ tickets = {}, byPlayer = {} }, LocalQueue)
end

function LocalQueue:add(mode, members, joinedAt)
	if #members == 0 then return false end
	local seen = {}
	for _, player in ipairs(members) do
		if self.byPlayer[player] or seen[player] then return false end
		seen[player] = true
	end
	local ticket = { mode = mode, members = members, joinedAt = joinedAt }
	table.insert(self.tickets, ticket)
	for _, player in ipairs(members) do
		self.byPlayer[player] = ticket
		Analytics.enter(player, mode)
		Analytics.event(player, "QueueEntered", mode)
	end
	return true
end

function LocalQueue:count(mode)
	local count = 0
	for _, ticket in ipairs(self.tickets) do
		if ticket.mode == mode then count += #ticket.members end
	end
	return count
end

function LocalQueue:get(player)
	return self.byPlayer[player]
end

function LocalQueue:remove(player, matched)
	local ticket = self.byPlayer[player]
	if not ticket then return nil end
	table.remove(self.tickets, table.find(self.tickets, ticket))
	for _, member in ipairs(ticket.members) do
		self.byPlayer[member] = nil
		Analytics.event(member, if matched then "QueueMatched" else "QueueCanceled", ticket.mode,
			math.max(0, workspace:GetServerTimeNow() - ticket.joinedAt))
	end
	return ticket
end

-- Return a full group without consuming it. The caller removes tickets after
-- the session host accepts the group, so a full host never drops a queue entry.
function LocalQueue:nextGroup(mode, teamCount, playersPerTeam)
	-- Enabled modes currently accept single players and two-player tickets.
	-- Ordered, contiguous team slots carry the solved grouping into the arena.
	local team, members = {}, {}
	for _, ticket in ipairs(self.tickets) do
		if ticket.mode == mode then
			local group
			if #ticket.members == playersPerTeam then
				group = ticket.members
			elseif #ticket.members == 1 then
				table.insert(team, ticket.members[1])
				if #team == playersPerTeam then
					group, team = team, {}
				end
			end
			if group then
				for _, player in ipairs(group) do table.insert(members, player) end
				if #members == teamCount * playersPerTeam then return members end
			end
		end
	end
	return nil
end

return LocalQueue

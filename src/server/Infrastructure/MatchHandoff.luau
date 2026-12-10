-- Ephemeral arena admission records. Matchmaking queues stay in the lobby process.
local MemoryStore = game:GetService("MemoryStoreService")
local map = MemoryStore:GetHashMap("DuoMosaicArenaAdmissionV1")
local Handoff = {}
local TTL = 120

function Handoff.write(config)
	map:SetAsync(config.matchId, config, TTL)
end

function Handoff.read(id)
	return map:GetAsync(id)
end

function Handoff.claim(id, jobId)
	return map:UpdateAsync(id, function(record)
		if type(record) ~= "table" or record.canceled or (record.jobId and record.jobId ~= jobId)
			or type(record.expiresAt) ~= "number" or os.time() >= record.expiresAt then return nil end
		record.jobId = jobId
		return record
	end, TTL)
end

function Handoff.cancel(id)
	local result = map:UpdateAsync(id, function(record)
		if record == nil then return { canceled = true } end
		if type(record) ~= "table" or record.jobId then return nil end
		record.canceled = true
		return record
	end, TTL)
	return type(result) == "table" and result.canceled == true
end

return Handoff

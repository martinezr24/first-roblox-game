-- Pure profile operations. UpdateAsync may call merge repeatedly with newer data.
local Profile = {}
Profile.receiptLifetime = 24 * 60 * 60

local function validNumber(value)
	return type(value) == "number" and value >= 0 and value < math.huge
end

function Profile.read(value)
	if value == nil then
		return { version = 1, puzzles = {}, receipts = {} }
	end
	assert(type(value) == "table" and value.version == 1, "Unsupported progression version")
	assert(type(value.puzzles) == "table" and type(value.receipts) == "table", "Invalid progression data")
	for id, record in pairs(value.puzzles) do
		assert(type(id) == "string" and type(record) == "table" and validNumber(record.firstCompletedAt)
			and validNumber(record.count) and record.count >= 1 and record.count % 1 == 0
			and type(record.bestSeconds) == "table", "Invalid puzzle record")
		for _, duration in pairs(record.bestSeconds) do
			assert(validNumber(duration), "Invalid completion time")
		end
	end
	for _, timestamp in pairs(value.receipts) do
		assert(validNumber(timestamp), "Invalid completion receipt")
	end
	return value
end

-- Preferences are optional extensions to v1 profiles. A damaged preference
-- record can fall back to a default without invalidating artwork progress.
function Profile.audioPreference(profile, channel)
	local record = profile and type(profile.audio) == "table" and profile.audio[channel]
	if type(record) == "table" and validNumber(record.level) and record.level <= 1
		and validNumber(record.changedAt) then
		return record.level, record.changedAt
	end
	return nil, -math.huge
end

function Profile.merge(value, batch, now)
	local previous = Profile.read(value)
	local profile = table.clone(previous)
	profile.puzzles = table.clone(previous.puzzles)
	profile.receipts = {}
	local cutoff = now - Profile.receiptLifetime
	for token, timestamp in pairs(previous.receipts) do
		if timestamp >= cutoff then profile.receipts[token] = timestamp end
	end
	for _, result in ipairs(batch) do
		if result.audioPreference then
			local _, previousTime = Profile.audioPreference(profile, result.audioPreference)
			if result.changedAt > previousTime then
				profile.audio = if type(profile.audio) == "table" then table.clone(profile.audio) else {}
				profile.audio[result.audioPreference] = { level = result.level, changedAt = result.changedAt }
			end
			continue
		end
		if result.funnelStep then
			if (profile.alphaStep or not next(profile.puzzles)) and result.funnelStep == (profile.alphaStep or 0) + 1 then
				profile.alphaStep = result.funnelStep
				profile.alphaReceipts = table.clone(profile.alphaReceipts or {})
				profile.alphaReceipts[tostring(result.funnelStep)] = result.receipt
			end
			continue
		end
		if result.dismissTutorial then
			profile.tutorialDismissed = true
			continue
		end
		-- Never replay a write after its deduplication window has elapsed.
		assert(result.timestamp >= cutoff, "Completion receipt expired")
		if profile.receipts[result.token] then continue end
		profile.receipts[result.token] = result.timestamp
		local old = profile.puzzles[result.puzzleId]
		local record = if old then table.clone(old) else { count = 0, bestSeconds = {} }
		-- Keep discovery tied to the first accepted write, even after an ambiguous retry.
		if not old then record.discoveryToken = result.token end
		if not old or result.timestamp < old.firstCompletedAt then
			record.firstCompletedAt = result.timestamp
			record.firstPartnerUserId = result.partnerId
		end
		record.count += 1
		record.bestSeconds = table.clone(record.bestSeconds)
		local best = record.bestSeconds[result.mode]
		record.bestSeconds[result.mode] = math.min(best or math.huge, result.seconds)
		profile.puzzles[result.puzzleId] = record
		if not old and result.collection then
			local full = true
			for _, id in ipairs(result.collection) do
				if not profile.puzzles[id] then full = false break end
			end
			if full then record.collectionFinishToken = result.token end
		end
	end
	return profile
end

return Profile

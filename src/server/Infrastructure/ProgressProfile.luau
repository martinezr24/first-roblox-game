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

function Profile.economy(profile)
	local data = profile and profile.economy or {}
	assert(type(data) == "table" and validNumber(data.balance or 0) and validNumber(data.earned or 0) and validNumber(data.victories or 0), "Invalid economy")
	return { balance = data.balance or 0, owned = table.clone(data.owned or {}), equipped = table.clone(data.equipped or {}),
		day = data.day or 0, earned = data.earned or 0, victories = data.victories or 0,
		battleBest = table.clone(data.battleBest or {}), battleCompleted = data.battleCompleted or 0,
		battlePartners = table.clone(data.battlePartners or {}), battleMatches = data.battleMatches or 0,
		battleMatchWins = data.battleMatchWins or 0, equipTimes = table.clone(data.equipTimes or {}), reward = data.reward }
end

-- Legacy profiles retain lifetime wins. Only matches with a recorded outcome
-- contribute to the rate denominator introduced with Mosaic Records.
function Profile.rankScore(profile, key)
	if not profile then return nil end
	local economy = Profile.economy(profile)
	if key == "Victories" then return economy.victories end
	local total = if key == "Total" then economy.battleCompleted else 0
	for _, record in pairs(profile.puzzles) do total += if key == "Total" then record.count else 1 end
	return total
end

-- Associate a teammate only with the exact published best time. Old first
-- partner data proves the pairing only when there has been one completion.
function Profile.recordPartner(profile, mode, id, milliseconds)
	local best, partner
	if mode == "ClassicDuo" then
		local record = profile.puzzles[id]
		if not record then return nil end
		best = record.bestSeconds.ClassicDuo
		partner = record.bestPartners and record.bestPartners.ClassicDuo
		if not partner and record.count == 1 then partner = record.firstPartnerUserId end
	elseif mode == "Battle" then
		local economy = profile.economy or {}
		best = economy.battleBest and economy.battleBest[id]
		partner = economy.battlePartners and economy.battlePartners[id]
	end
	if validNumber(best) and math.max(1,math.floor(best*1000)) == milliseconds and type(partner) == "number"
		and partner ~= 0 and math.abs(partner) < 2^53 and partner % 1 == 0 then return partner end
	return nil
end

function Profile.merge(value, batch, now)
	local previous = Profile.read(value)
	local profile = table.clone(previous)
	profile.puzzles = table.clone(previous.puzzles)
	profile.receipts = {}
	profile.receiptRewards = {}
	local economy = Profile.economy(previous)
	profile.economy = economy
	local cutoff = now - Profile.receiptLifetime
	for token, timestamp in pairs(previous.receipts) do
		if timestamp >= cutoff then
			profile.receipts[token] = timestamp
			local reward = type(previous.receiptRewards)=="table" and previous.receiptRewards[token]
			if validNumber(reward) then profile.receiptRewards[token] = reward end
		end
	end
	for _, result in ipairs(batch) do
		if result.shop then
			local item = result.shop
			local changedAt = result.changedAt or result.timestamp or 0
			local canEquip = not item.collectionId and changedAt > (economy.equipTimes[item.category] or -1)
			if result.equip then
				if economy.owned[item.id] and canEquip and (not result.unequip or economy.equipped[item.category] == item.id) then
					economy.equipped[item.category] = if result.unequip then nil else item.id
					economy.equipTimes[item.category] = changedAt
				end
			elseif not economy.owned[item.id] and economy.balance >= item.cost then
				economy.balance -= item.cost
				economy.owned[item.id] = true
				-- A new cosmetic purchase and its equipment choice are one
				-- durable transaction. A replayed grant cannot re-equip it,
				-- and a delayed purchase cannot overwrite a newer choice.
				if canEquip then
					economy.equipped[item.category] = item.id
					economy.equipTimes[item.category] = changedAt
				end
			end
			continue
		end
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
		local day = math.floor(result.timestamp / 86400)
		if day > economy.day then economy.day, economy.earned = day, 0 end
		local function grant(amount)
			local allowed = if day == economy.day then math.max(0, math.min(amount, 600 - economy.earned)) else 0
			economy.earned += allowed
			economy.balance += allowed
			economy.reward = { token = result.token, amount = allowed }
			profile.receiptRewards[result.token] = allowed
		end
		if result.battle then
			economy.battleMatches += 1
			if result.won then economy.victories += 1 economy.battleMatchWins += 1 end
			if result.finished then
				economy.battleCompleted += 1
				local best = economy.battleBest[result.puzzleId]
				if not best or result.seconds < best then economy.battlePartners[result.puzzleId] = result.partnerId end
				economy.battleBest[result.puzzleId] = math.min(economy.battleBest[result.puzzleId] or math.huge, result.seconds)
			end
			grant(result.reward or 0)
			continue
		end
		local old = profile.puzzles[result.puzzleId]
		local record = if old then table.clone(old) else { count = 0, bestSeconds = {} }
		if old and old.count == 1 and old.bestSeconds.ClassicDuo and old.firstPartnerUserId and not old.bestPartners then
			record.bestPartners = { ClassicDuo = old.firstPartnerUserId }
		end
		-- Keep discovery tied to the first accepted write, even after an ambiguous retry.
		if not old then record.discoveryToken = result.token end
		if not old or result.timestamp < old.firstCompletedAt then
			record.firstCompletedAt = result.timestamp
			record.firstPartnerUserId = result.partnerId
		end
		record.count += 1
		record.bestSeconds = table.clone(record.bestSeconds)
		local best = record.bestSeconds[result.mode]
		if result.mode == "ClassicDuo" and (not best or result.seconds < best) then
			record.bestPartners = table.clone(record.bestPartners or {})
			record.bestPartners.ClassicDuo = result.partnerId
		end
		if best and result.seconds < best then
			record.bestTokens = table.clone(record.bestTokens or {})
			record.bestTokens[result.mode] = result.token
		end
		record.bestSeconds[result.mode] = math.min(best or math.huge, result.seconds)
		profile.puzzles[result.puzzleId] = record
		if not old and result.collection then
			local full = true
			for _, id in ipairs(result.collection) do
				if not profile.puzzles[id] then full = false break end
			end
			if full then record.collectionFinishToken = result.token end
		end
		local unique = 0
		for _ in pairs(profile.puzzles) do unique += 1 end
		local bonus = if not old then 10 else 0
		if record.collectionFinishToken == result.token then bonus += 40 end
		if not old and unique % 5 == 0 then bonus += 25 end
		grant(if result.reward and result.reward > 0 then result.reward + bonus else 0)
	end
	return profile
end

return Profile

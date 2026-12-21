local RunService = game:GetService("RunService")
local DataStoreService = game:GetService("DataStoreService")
local Studio = RunService:IsStudio()
local memory, cached, pending = {}, {}, {}
local TOP_ROWS, RANK_WINDOW = 10, 100
local nextWrite = 0
local nextRead = 0
local Boards = {}
local function store(key)
	return DataStoreService:GetOrderedDataStore("MosaicRank_" .. key)
end
local function write(key, user, value, ascending)
	if Studio then
		memory[key] = memory[key] or {}
		local old = memory[key][user]
		memory[key][user] = if old then (if ascending then math.min(old,value) else math.max(old,value)) else value
		cached[key] = nil
		return
	end
	store(key):UpdateAsync(tostring(user), function(old)
		return if old then (if ascending then math.min(old,value) else math.max(old,value)) else value
	end)
end
function Boards.submit(user, profile, batch)
	local values = {}
	local total, unique = 0, 0
	for _, record in pairs(profile.puzzles) do total += record.count unique += 1 end
	values.Total = total + (profile.economy.battleCompleted or 0)
	values.Unique = unique
	values.Victories = profile.economy.victories
	if #batch == 0 then
		for id, record in pairs(profile.puzzles) do
			for _, mode in ipairs({"Solo", "ClassicDuo"}) do
				if record.bestSeconds[mode] then values["T_" .. mode .. "_" .. id] = math.max(1,math.floor(record.bestSeconds[mode]*1000)) end
			end
		end
		for id, best in pairs(profile.economy.battleBest) do values["T_Battle_" .. id] = math.max(1,math.floor(best*1000)) end
	end
	for _, item in ipairs(batch) do
		if not item.token then continue end
		local best = if item.battle then profile.economy.battleBest[item.puzzleId] else profile.puzzles[item.puzzleId].bestSeconds[item.mode]
		if best then values["T_" .. (if item.battle then "Battle" else item.mode) .. "_" .. item.puzzleId] = math.max(1,math.floor(best * 1000)) end
	end
	for key,value in pairs(values) do
		if value <= 0 then continue end
		local job = key .. ":" .. user
		local ascending = key:sub(1,2) == "T_"
		if pending[job] then
			local old = pending[job].value
			pending[job].value = if ascending then math.min(old,value) else math.max(old,value)
			continue
		end
		local entry = {value=value}
		pending[job] = entry
		task.spawn(function()
			for attempt = 1, 4 do
				if not Studio then
					local slot = math.max(os.clock(),nextWrite)
					nextWrite = slot + 2
					if slot > os.clock() then task.wait(slot - os.clock()) end
				end
				local snapshot = entry.value
				local ok = pcall(write,key,user,snapshot,ascending)
				if ok and snapshot == entry.value then break end
				task.wait(attempt * 2)
			end
			pending[job] = nil
		end)
	end
end
local function rankedRows(key)
	local record = cached[key]
	if record and os.clock() - record.at < 60 then return record.rows end
	if not Studio then
		local slot = math.max(os.clock(),nextRead)
		if slot - os.clock() > 15 then return record and record.rows or nil end
		nextRead = slot + 9
		if slot > os.clock() then task.wait(slot - os.clock()) end
		record = cached[key]
		if record and os.clock() - record.at < 60 then return record.rows end
	end
	local ascending = key:sub(1,2) == "T_"
	local limit = if ascending then TOP_ROWS else RANK_WINDOW
	local rows = {}
	local ok = pcall(function()
		if Studio then
			for user,value in pairs(memory[key] or {}) do table.insert(rows,{key=tostring(user),value=value}) end
			table.sort(rows,function(a,b)
				if a.value == b.value then return a.key < b.key end
				return if ascending then a.value < b.value else a.value > b.value
			end)
			while #rows > limit do table.remove(rows) end
		else
			rows = store(key):GetSortedAsync(ascending,limit):GetCurrentPage()
		end
	end)
	if not ok then return record and record.rows or nil end
	cached[key] = {at=os.clock(),rows=rows}
	return rows
end

-- Preserve the existing top-ten response. A single larger page on global
-- boards also locates the requesting player anywhere in the first 100.
-- Looking up one published value outside the page avoids a catalog-wide scan.
function Boards.read(key, user, profileScore)
	local rows = rankedRows(key)
	if not rows then return nil, { status = "unavailable", value = profileScore } end
	local top, own = {}, nil
	for index, record in ipairs(rows) do
		if index <= TOP_ROWS then table.insert(top, record) end
		if user and tostring(record.key) == tostring(user) then own = { rank = index, value = record.value } end
	end
	if user and not own then
		own = { status = "unranked", value = profileScore }
		-- Only check outside the bounded rank window for players who have a
		-- saved score. A new profile with no records needs no extra read.
		if profileScore and profileScore > 0 and #rows >= RANK_WINDOW then
			own.status = "pending"
			local value
			if Studio then
				value = (memory[key] or {})[user]
			elseif DataStoreService:GetRequestBudgetForRequestType(Enum.DataStoreRequestType.OrderedRead) > 5 then
				local ok, published = pcall(function() return store(key):GetAsync(tostring(user)) end)
				if ok then value = published else own.status = "unavailable" end
			else own.status = "unavailable" end
			if value and value > 0 then
				-- The page may be cached before a newly published score.
				own.status = if value <= rows[#rows].value then "outside" else "pending"
				own.value = value
			end
		elseif profileScore and profileScore > 0 then own.status = "pending" end
	end
	return top, own
end
return Boards

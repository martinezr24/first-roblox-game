local RunService = game:GetService("RunService")
local DataStoreService = game:GetService("DataStoreService")
local Studio = RunService:IsStudio()
local memory, cached, pending = {}, {}, {}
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
	local total = 0
	for _, record in pairs(profile.puzzles) do total += record.count end
	values.Total = total + (profile.economy.battleCompleted or 0)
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
function Boards.read(key)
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
	local rows = {}
	local ok = pcall(function()
		if Studio then
			for user,value in pairs(memory[key] or {}) do table.insert(rows,{key=tostring(user),value=value}) end
			table.sort(rows,function(a,b) return if ascending then a.value < b.value else a.value > b.value end)
			while #rows > 10 do table.remove(rows) end
		else
			rows = store(key):GetSortedAsync(ascending,10):GetCurrentPage()
		end
	end)
	if not ok then return record and record.rows or nil end
	cached[key] = {at=os.clock(),rows=rows}
	return rows
end
return Boards

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Theme = require(Shared:WaitForChild("DesignTokens"))
local Players = game:GetService("Players")
local Art = require(script.Parent.ArtworkUI)
local Catalog = require(Shared.PuzzleCatalog)
local Ranks = {}
local make = Art.make
local lastRequest = -math.huge
local metrics = {
	{ key = "Total", label = "Puzzles completed", explanation = "All completed rounds, including repeats and finished Battle boards." },
	{ key = "Unique", label = "Unique mosaics", explanation = "Distinct artwork collected in the Museum through Solo and Classic Duo." },
	{ key = "Victories", label = "Battle victories", explanation = "Lifetime recorded Mosaic Battle wins." },
}
local modes = {
	{ key = "Solo", label = "Solo" }, { key = "ClassicDuo", label = "Classic Duo" }, { key = "Battle", label = "Mosaic Battle" },
}
local tabs = {
	{ key = "Global", label = "Global Rankings", icon = "Records" },
	{ key = "Puzzles", label = "Puzzle Records", icon = "Collection" },
	{ key = "Stats", label = "My Stats", icon = "Friends" },
}
local medals = { Theme.goldLight, Color3.fromRGB(230,234,244), Color3.fromRGB(248,225,207) }

local function duration(milliseconds)
	if milliseconds == nil then return "—" end
	local centiseconds = math.floor(milliseconds / 10)
	local seconds = math.floor(centiseconds / 100)
	return string.format("%d:%02d.%02d",math.floor(seconds/60),seconds%60,centiseconds%100)
end

local function caption(parent,value,size,bold,position,dimensions)
	local text = Art.text(parent,value,size,if bold then Theme.bold else Theme.body)
	text.Position,text.Size = position, dimensions
	text.TextScaled = true
	make("UITextSizeConstraint",{MinTextSize=10,MaxTextSize=size},text)
	if not bold then text.TextColor3 = Theme.muted end
	return text
end

local function bestTime(progress,id,mode)
	if not progress.loaded then return nil end
	local record = (progress.completed or {})[id]
	local value = if mode == "Battle" then (progress.economy and progress.economy.battleBest or {})[id]
		else record and record.bestSeconds and record.bestSeconds[mode]
	return if value ~= nil then math.floor(value*1000) else nil
end

function Ranks.open(parent, close, request, initial)
	local progress = initial or { loaded=false, completed={} }
	local entries = Catalog.list()
	local groups = Catalog.collections(entries)
	local groupById = {}
	for _,group in ipairs(groups) do groupById[group.collection.id] = group end
	local tab,metric,mode = "Global","Total","Solo"
	local groupId,puzzle,statsGroup
	local collectionScroll,puzzleScroll,statsScroll = Vector2.zero,Vector2.zero,Vector2.zero
	local cache,pending,identityCache,identityWaiters = {},{},{},{}
	local requestRevision,renderRevision = 0,0
	local alive = true

	local gui = make("ScreenGui",{Name="MosaicRanks",ResetOnSpawn=false,DisplayOrder=9,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,
		ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets,ClipToDeviceSafeArea=true},parent)
	local panel = make("Frame",{Name="RecordsPanel",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),
		Size=UDim2.fromScale(.96,.96),BackgroundColor3=Theme.cream,BorderSizePixel=0,Active=true},gui)
	Art.corner(panel,Theme.radius.panel)
	make("UIStroke",{Color=Theme.shadow,Transparency=.78,Thickness=2},panel)
	make("UISizeConstraint",{MaxSize=Vector2.new(760,690)},panel)
	Theme.icon(panel,"Records",UDim2.fromOffset(12,9),UDim2.fromOffset(30,30),Theme.purple)
	caption(panel,"Mosaic Records",27,true,UDim2.fromOffset(49,4),UDim2.new(1,-108,0,44)).Font=Theme.title
	local exit = Art.button(panel,"×")
	exit.Name,exit.TextSize="CloseRecords",24
	exit.Position,exit.Size=UDim2.new(1,-51,0,4),UDim2.fromOffset(44,44)
	exit.Activated:Connect(close)

	local tabBar=make("Frame",{Name="RecordsTabs",Position=UDim2.fromOffset(8,53),Size=UDim2.new(1,-16,0,44),BackgroundTransparency=1},panel)
	local tabButtons={}
	local body=make("ScrollingFrame",{Name="RecordsBody",Position=UDim2.fromOffset(8,104),Size=UDim2.new(1,-16,1,-112),
		CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,BackgroundTransparency=1,BorderSizePixel=0,
		ScrollingDirection=Enum.ScrollingDirection.Y,ScrollBarThickness=4,ScrollBarImageColor3=Theme.purple},panel)
	local layout=make("UIListLayout",{Padding=UDim.new(0,7),SortOrder=Enum.SortOrder.LayoutOrder},body)
	local ownRow=make("Frame",{Name="YourRank",AnchorPoint=Vector2.new(0,1),Position=UDim2.new(0,8,1,-8),Size=UDim2.new(1,-16,0,48),
		BackgroundColor3=Theme.lavender,BorderSizePixel=0,Visible=false},panel)
	Art.corner(ownRow,Theme.radius.card)
	local ownTitle=caption(ownRow,"Your rank",15,true,UDim2.fromOffset(11,2),UDim2.new(.53,-14,0,24))
	local ownInfo=caption(ownRow,"",11,false,UDim2.fromOffset(11,25),UDim2.new(.53,-14,0,20))
	local ownScore=caption(ownRow,"—",18,true,UDim2.new(.53,0,0,3),UDim2.new(.47,-10,1,-6))
	ownScore.TextXAlignment,ownScore.TextColor3=Enum.TextXAlignment.Right,Theme.purple
	local render,loadSelected

	local function activeKey()
		if tab=="Global" then return metric end
		if tab=="Puzzles" and puzzle then return "T_"..mode.."_"..puzzle.id end
		return nil
	end

	local function metricInfo()
		for _,info in ipairs(metrics) do if info.key==metric then return info end end
	end

	local function localScore()
		if not progress.loaded then return nil end
		local economy=progress.economy or {}
		if metric=="Victories" then return economy.victories or 0 end
		local total=if metric=="Total" then economy.battleCompleted or 0 else 0
		for _,record in pairs(progress.completed or {}) do total+=if metric=="Total" then record.count else 1 end
		return total
	end

	local function updateOwn()
		ownRow.Visible=tab=="Global"
		body.Size=UDim2.new(1,-16,1,if ownRow.Visible then -167 else -112)
		if not ownRow.Visible then return end
		local data=cache[metric]
		local own=data and data.own
		ownTitle.Text=if own and own.rank then "Your rank  #"..own.rank elseif own and own.status=="outside" then "Your rank  100+" else "Your rank  —"
		ownInfo.Text=if not data then "Loading ranking…" elseif not data.rows then "Ranking unavailable"
			elseif own and own.rank then "Among the top 100" elseif own and own.status=="outside" then "Outside the top 100"
			elseif own and own.status=="pending" then "Awaiting ranking update" elseif own and own.status=="unavailable" then "Rank unavailable" else "Unranked"
		local score=if own and own.value~=nil then own.value else localScore()
		ownScore.Text=if score~=nil then tostring(score) else "—"
	end

	local function selectTab(key)
		if key==tab then return end
		tab=key
		if tab=="Puzzles" then groupId,puzzle=nil,nil collectionScroll,puzzleScroll=Vector2.zero,Vector2.zero end
		if tab=="Stats" then statsGroup=nil statsScroll=Vector2.zero end
		render(false)
		loadSelected()
	end
	for index,info in ipairs(tabs) do
		local button=Art.button(tabBar,"")
		button.Name="RecordsTab_"..info.key
		button.Position,button.Size=UDim2.new((index-1)/3,2,0,0),UDim2.new(1/3,-4,1,0)
		local iconBack=make("Frame",{Position=UDim2.fromOffset(4,9),Size=UDim2.fromOffset(25,26),BackgroundColor3=Theme.lavender,BorderSizePixel=0},button)
		Art.corner(iconBack,7)
		Theme.icon(iconBack,info.icon,UDim2.fromOffset(3,3),UDim2.fromOffset(19,19),Theme.purple)
		local label=caption(button,info.label,14,true,UDim2.fromOffset(29,2),UDim2.new(1,-33,1,-4))
		label.TextWrapped,label.TextXAlignment=true,Enum.TextXAlignment.Center
		tabButtons[info.key]={button=button,label=label}
		button.Activated:Connect(function()selectTab(info.key)end)
	end

	local function card(height,color,name)
		local frame=make("Frame",{Name=name or "RecordCard",Size=UDim2.new(1,-6,0,height),BackgroundColor3=color or Theme.paper,
			BorderSizePixel=0,LayoutOrder=#body:GetChildren()},body)
		Art.corner(frame,Theme.radius.card)
		return frame
	end
	local function heading(value,detail)
		local frame=card(if detail then 57 else 30,Theme.cream,"RecordsHeading")
		caption(frame,value,20,true,UDim2.fromOffset(4,0),UDim2.new(1,-8,0,30)).Font=Theme.title
		if detail then caption(frame,detail,12,false,UDim2.fromOffset(4,30),UDim2.new(1,-8,0,25)).TextWrapped=true end
	end
	local function message(value, retry)
		local frame=card(if retry then 94 else 68,Theme.lavender,"RecordsMessage")
		local text=caption(frame,value,14,false,UDim2.fromOffset(12,4),UDim2.new(1,-24,0,if retry then 39 else 60))
		text.TextWrapped,text.TextXAlignment=true,Enum.TextXAlignment.Center
		if retry then
			local button=Art.button(frame,"Try again",true)
			button.Name="RetryRecords"
			button.Position,button.Size=UDim2.new(.5,-72,1,-47),UDim2.fromOffset(144,44)
			button.Activated:Connect(function()loadSelected(true)end)
		end
	end
	local function back(label,callback)
		local frame=card(44,Theme.cream)
		local button=Art.button(frame,"‹  "..label)
		button.Name="RecordsBack"
		button.Size=UDim2.fromScale(1,1)
		button.TextSize,button.TextWrapped=14,true
		button.Activated:Connect(callback)
	end
	local function filters(options,selected,callback,prefix)
		local frame=card(44,Theme.cream)
		for index,info in ipairs(options) do
			local button=Art.button(frame,info.label,selected==info.key)
			button.Name=prefix..info.key
			button.Position,button.Size=UDim2.new((index-1)/#options,2,0,0),UDim2.new(1/#options,-4,1,0)
			button.TextScaled,button.TextWrapped=true,true
			make("UITextSizeConstraint",{MinTextSize=10,MaxTextSize=14},button)
			button.Activated:Connect(function()if selected~=info.key then callback(info.key)end end)
		end
	end
	local function artwork(parentFrame,definition,size,x,y)
		local preview=make("Frame",{Name="RecordArtwork",Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(size,size),
			BackgroundColor3=Theme.lavender,BorderSizePixel=0,ClipsDescendants=true},parentFrame)
		Art.corner(preview,8)
		Art.thumbnail(preview,definition)
	end

	-- Resolve each real user once per open screen. Multiple rows waiting for
	-- the same identity share a request, and destroyed rows are ignored.
	local function identity(userId,label,avatar,prefix,suffix)
		local function apply(data)
			if label and label.Parent then label.Text=(prefix or "")..data.name..(suffix or "") end
			if avatar and avatar.Parent and data.image then avatar.Image=data.image end
		end
		if identityCache[userId] then apply(identityCache[userId]) return end
		if identityWaiters[userId] then table.insert(identityWaiters[userId],apply) return end
		identityWaiters[userId]={apply}
		task.spawn(function()
			local localPlayer=Players.LocalPlayer
			local name=if localPlayer and localPlayer.UserId==userId then localPlayer.Name else nil
			if not name then
				local ok,result=pcall(Players.GetNameFromUserIdAsync,Players,userId)
				if ok then name=result end
			end
			local ok,image=pcall(Players.GetUserThumbnailAsync,Players,userId,Enum.ThumbnailType.HeadShot,Enum.ThumbnailSize.Size100x100)
			local data={name=if name then "@"..name else "User "..userId,image=if ok then image else nil}
			identityCache[userId]=data
			local callbacks=identityWaiters[userId]
			identityWaiters[userId]=nil
			if alive and callbacks then for _,callback in ipairs(callbacks) do callback(data) end end
		end)
	end

	local function rankCard(index,record,timed,partner)
		local userId=tonumber(record.key)
		if not userId then return end
		local you=Players.LocalPlayer and Players.LocalPlayer.UserId==userId
		local frame=card(if partner then 76 else 62,medals[index] or Theme.paper,"Rank_"..index)
		local rank=caption(frame,"#"..index,16,true,UDim2.fromOffset(3,4),UDim2.fromOffset(38,54))
		rank.TextXAlignment=Enum.TextXAlignment.Center
		local avatar=make("ImageLabel",{Position=UDim2.fromOffset(43,9),Size=UDim2.fromOffset(44,44),BackgroundColor3=Theme.cream,
			BackgroundTransparency=.15,BorderSizePixel=0,Image="",ScaleType=Enum.ScaleType.Fit},frame)
		Art.corner(avatar,24)
		local name=caption(frame,"User "..userId,15,true,UDim2.fromOffset(94,4),UDim2.new(.72,-101,0,29))
		identity(userId,name,avatar,nil,if you then " · You" else "")
		if partner then
			local partnerText=caption(frame,"with User "..partner.userId,12,false,UDim2.fromOffset(94,32),UDim2.new(.72,-101,0,26))
			identity(partner.userId,partnerText,nil,"with ")
		elseif timed then
			caption(frame,"Best time",12,false,UDim2.fromOffset(94,32),UDim2.new(.72,-101,0,22))
		elseif you then
			caption(frame,"Your record",12,false,UDim2.fromOffset(94,32),UDim2.new(.72,-101,0,22))
		end
		local score=caption(frame,if timed then duration(record.value) else tostring(record.value),20,true,UDim2.new(.72,0,0,4),UDim2.new(.28,-8,1,-8))
		score.TextColor3,score.TextXAlignment=Theme.teal,Enum.TextXAlignment.Right
	end

	local function leaderboard(key,timed)
		local data=cache[key]
		if not data or pending[key] then message("Loading records…") return end
		if not data.rows then message("Records are temporarily unavailable.",true) return end
		if #data.rows==0 then message("No records yet. Completed rounds will appear here.") return end
		for index,record in ipairs(data.rows) do
			local partner=data.partners and data.partners[tostring(record.key)]
			rankCard(index,record,timed,if partner and partner.value==record.value then partner else nil)
		end
	end

	local function eligible(group)
		local result={}
		for _,entry in ipairs(group.puzzles) do
			if mode~="Battle" or Catalog.battleEligible(entry.id) then table.insert(result,entry) end
		end
		return result
	end

	local function collectionCard(group,puzzles,personal,callback)
		local frame=card(80,Theme.paper)
		local button=Art.button(frame,"")
		button.Name=(if personal then "StatsCollection_" else "RecordsCollection_")..group.collection.id
		button.BackgroundColor3,button.Size=Theme.paper,UDim2.fromScale(1,1)
		artwork(button,Catalog.get(puzzles[1].id),62,9,9)
		caption(button,group.collection.name,17,true,UDim2.fromOffset(81,7),UDim2.new(1,-114,0,29))
		local count=if personal then Art.totals(group.puzzles,progress.completed or {}) else #puzzles
		local detail=if personal then count.." / "..#group.puzzles.." collected" else tostring(count)..(if count==1 then " puzzle" else " puzzles")
		caption(button,detail,12,false,UDim2.fromOffset(81,35),UDim2.new(1,-114,0,22))
		caption(button,"›",24,true,UDim2.new(1,-28,0,12),UDim2.fromOffset(24,50)).TextXAlignment=Enum.TextXAlignment.Center
		if personal then
			local track=make("Frame",{Position=UDim2.fromOffset(81,61),Size=UDim2.new(1,-116,0,7),BackgroundColor3=Theme.line,BorderSizePixel=0},button)
			Art.corner(track,4)
			local fill=make("Frame",{Size=UDim2.fromScale(count/#group.puzzles,1),BackgroundColor3=if count==#group.puzzles then Theme.gold else Theme.mint,BorderSizePixel=0},track)
			Art.corner(fill,4)
		end
		button.Activated:Connect(callback)
	end

	local function renderPuzzles()
		if puzzle then
			back("Puzzles",function()puzzle=nil render(puzzleScroll) end)
			local frame=card(86,Theme.mintLight,"PuzzleRecordHeader")
			artwork(frame,Catalog.get(puzzle.id),68,9,9)
			caption(frame,puzzle.name,19,true,UDim2.fromOffset(87,7),UDim2.new(1,-98,0,34))
			local modeName=mode
			for _,info in ipairs(modes) do if info.key==mode then modeName=info.label end end
			caption(frame,modeName.."  ·  "..puzzle.difficulty,13,false,UDim2.fromOffset(87,43),UDim2.new(1,-98,0,30))
			leaderboard(activeKey(),true)
			return
		end
		if groupId then back("Collections",function()groupId=nil render(collectionScroll)end) end
		filters(modes,mode,function(key)mode=key render(false)end,"RecordsMode_")
		if not groupId then
			heading("Collections","Choose a collection to browse puzzle records.")
			for _,group in ipairs(groups) do
				local puzzles=eligible(group)
				if #puzzles>0 then collectionCard(group,puzzles,false,function()
					collectionScroll=body.CanvasPosition groupId=group.collection.id render(false)
				end) end
			end
			return
		end
		local group=groupById[groupId]
		heading(group.collection.name)
		local puzzles=eligible(group)
		if #puzzles==0 then message("No competitive puzzles in this collection.") end
		for _,entry in ipairs(puzzles) do
			local frame=card(80,Theme.paper)
			local button=Art.button(frame,"")
			button.Name="RecordPuzzle_"..entry.id
			button.BackgroundColor3,button.Size=Theme.paper,UDim2.fromScale(1,1)
			artwork(button,Catalog.get(entry.id),62,9,9)
			caption(button,entry.name,16,true,UDim2.fromOffset(81,8),UDim2.new(1,-110,0,28))
			caption(button,entry.difficulty.."  ·  "..entry.width.." × "..entry.height,12,false,UDim2.fromOffset(81,36),UDim2.new(1,-110,0,22))
			caption(button,"›",24,true,UDim2.new(1,-28,0,9),UDim2.fromOffset(24,52)).TextXAlignment=Enum.TextXAlignment.Center
			button.Activated:Connect(function()
				puzzleScroll=body.CanvasPosition puzzle=entry render(false) loadSelected()
			end)
		end
	end

	local function renderStats()
		if not progress.loaded then message(if progress.status=="retrying" then "Your saved stats are temporarily unavailable. Retrying…" else "Loading your saved stats…") return end
		if statsGroup then
			local group=groupById[statsGroup]
			back("My collections",function()statsGroup=nil render(statsScroll)end)
			heading(group.collection.name,"Personal best completion times")
			for _,entry in ipairs(group.puzzles) do
				local frame=card(110,Theme.paper,"PersonalBest_"..entry.id)
				artwork(frame,Catalog.get(entry.id),66,8,10)
				caption(frame,entry.name,15,true,UDim2.fromOffset(82,4),UDim2.new(1,-90,0,25))
				for index,info in ipairs(modes) do
					local value=bestTime(progress,entry.id,info.key)
					local y=30+(index-1)*24
					caption(frame,info.label,12,false,UDim2.fromOffset(82,y),UDim2.new(.70,-86,0,23))
					local time=caption(frame,duration(value),13,true,UDim2.new(.70,0,0,y),UDim2.new(.30,-8,0,23))
					time.TextColor3,time.TextXAlignment=Theme.teal,Enum.TextXAlignment.Right
				end
			end
			return
		end
		local completed,economy=progress.completed or {},progress.economy or {}
		local unique,rounds=0,economy.battleCompleted or 0
		for _,record in pairs(completed) do unique+=1 rounds+=record.count end
		local completeCollections=0
		for _,group in ipairs(groups) do if Art.totals(group.puzzles,completed)==#group.puzzles then completeCollections+=1 end end
		local matches=economy.battleMatches or 0
		local stats={
			{ "Total puzzles completed", tostring(rounds), Theme.mintLight },
			{ "Unique artwork collected", tostring(unique).." / "..#entries, Theme.lavender },
			{ "Collections completed", completeCollections.." / "..#groups, Theme.goldLight },
			{ "Battle victories", tostring(economy.victories or 0), Theme.blush },
			{ "Battle win rate", if matches>0 then math.floor((economy.battleMatchWins or 0)*100/matches+.5).."%" else "—", Theme.mintLight },
			{ "Recorded Battle matches", tostring(matches), Theme.lavender },
		}
		for i=1,#stats,2 do
			local frame=card(75,Theme.cream,"StatRow")
			for j=0,1 do
				local value=stats[i+j]
				local tile=make("Frame",{Position=UDim2.new(j*.5,2,0,0),Size=UDim2.new(.5,-4,1,0),BackgroundColor3=value[3],BorderSizePixel=0},frame)
				Art.corner(tile,12)
				local number=caption(tile,value[2],24,true,UDim2.fromOffset(9,4),UDim2.new(1,-18,0,36))
				number.TextColor3,number.Font=Theme.ink,Theme.title
				caption(tile,value[1],13,false,UDim2.fromOffset(9,40),UDim2.new(1,-18,0,29)).TextWrapped=true
			end
		end
		local note=card(39,Theme.cream)
		caption(note,"Win rate uses qualifying Battle matches recorded since this feature was introduced.",12,false,UDim2.fromOffset(4,0),UDim2.new(1,-8,1,0)).TextWrapped=true
		heading("Your collections","Open a collection to see your personal best times.")
		for _,group in ipairs(groups) do collectionCard(group,group.puzzles,true,function()
			statsScroll=body.CanvasPosition statsGroup=group.collection.id render(false)
		end) end
	end

	render=function(position)
		if not alive then return end
		renderRevision+=1
		local revision=renderRevision
		local target=if position==true then body.CanvasPosition elseif position then position else Vector2.zero
		for _,child in ipairs(body:GetChildren()) do if child~=layout then child:Destroy() end end
		for key,parts in pairs(tabButtons) do
			parts.button.BackgroundColor3=if key==tab then Theme.purple else Theme.lavender
			parts.label.TextColor3=if key==tab then Theme.paper else Theme.ink
		end
		updateOwn()
		if tab=="Global" then
			filters(metrics,metric,function(key)metric=key render(false) loadSelected()end,"RecordsMetric_")
			heading(metricInfo().label,metricInfo().explanation)
			leaderboard(metric,false)
		elseif tab=="Puzzles" then renderPuzzles() else renderStats() end
		task.defer(function()if alive and revision==renderRevision then body.CanvasPosition=target end end)
	end

	-- Keep one deliberate request per active board. A quick tab/filter switch
	-- replaces a queued request; responses are cached by board ID.
	loadSelected=function(force)
		requestRevision+=1
		local revision=requestRevision
		local key=activeKey()
		if not key then return end
		local existing=cache[key]
		if not force and existing and os.clock()-existing.at<60 then return end
		if pending[key] then return end
		cache[key]=nil
		render(true)
		task.delay(math.max(0,2.1-(os.clock()-lastRequest)),function()
			if not alive or revision~=requestRevision or activeKey()~=key then return end
			lastRequest=os.clock()
			local token={}
			pending[key]=token
			request(key)
			task.delay(25,function()
				if not alive or pending[key]~=token then return end
				pending[key]=nil
				cache[key]={at=os.clock()}
				if activeKey()==key then render(true) end
			end)
		end)
	end

	local api={}
	function api:rows(key,rows,own)
		if not alive then return end
		pending[key]=nil
		cache[key]={rows=rows,own=own,at=os.clock()}
		if activeKey()==key then render(true) end
	end
	function api:partners(key,partners)
		if not alive or not cache[key] then return end
		cache[key].partners=partners
		if activeKey()==key then render(true) end
	end
	function api:setProgress(data)
		progress=data
		if tab=="Stats" then render(true) else updateOwn() end
	end
	function api:close()
		alive=false
		gui:Destroy()
	end
	render(false)
	loadSelected()
	Theme.enter(panel)
	return api
end
return Ranks

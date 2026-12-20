local Theme = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("DesignTokens"))
local Players = game:GetService("Players")
local Art = require(script.Parent.ArtworkUI)
local Catalog = require(game:GetService("ReplicatedStorage").Shared.PuzzleCatalog)
local Ranks = {}
function Ranks.open(parent, close, request)
	local make = Art.make
	local gui = make("ScreenGui",{Name="MosaicRanks",ResetOnSpawn=false,DisplayOrder=9,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets,ClipToDeviceSafeArea=true},parent)
	local panel = make("Frame",{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromScale(.92,.92),BackgroundColor3=Theme.cream},gui)
	Art.corner(panel,14)
	make("UISizeConstraint",{MaxSize=Vector2.new(500,510)},panel)
	local title = Art.text(panel,"Mosaic Records",22,Theme.title)
	title.Position,title.Size=UDim2.fromOffset(12,4),UDim2.new(1,-60,0,38)
	local exit=Art.button(panel,"×")
	exit.Position,exit.Size=UDim2.new(1,-47,0,4),UDim2.fromOffset(43,40)
	exit.Activated:Connect(close)
	local scroll=make("ScrollingFrame",{Position=UDim2.fromOffset(9,48),Size=UDim2.new(.43,-10,1,-58),CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,BackgroundTransparency=1,ScrollBarThickness=4},panel)
	make("UIListLayout",{Padding=UDim.new(0,5)},scroll)
	local results=make("ScrollingFrame",{Position=UDim2.new(.43,4,0,48),Size=UDim2.new(.57,-14,1,-58),CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,BackgroundTransparency=1,ScrollBarThickness=4},panel)
	local list=make("UIListLayout",{Padding=UDim.new(0,5)},results)
	local selected, last = nil,-math.huge
	local function choose(key)
		if os.clock()-last<2 then return end
		last,selected=os.clock(),key
		for _, child in ipairs(results:GetChildren()) do if child~=list then child:Destroy() end end
		local label=Art.text(results,"Loading records…",13)
		label.Size=UDim2.new(1,-4,0,32)
		request(key)
		task.delay(22,function() if label.Parent then label.Text="Records unavailable · Tap again" end end)
	end
	local function row(text,key)
		local button=Art.button(scroll,text)
		button.Size=UDim2.new(1,-4,0,42)
		button.TextWrapped=true
		button.Activated:Connect(function()choose(key)end)
	end
	row("Puzzles completed","Total")
	row("Battle victories","Victories")
	for _,entry in ipairs(Catalog.list()) do
		for _,mode in ipairs({"Solo","ClassicDuo","Battle"}) do
			if mode~="Battle" or Catalog.battleEligible(entry.id) then row(entry.name.." · "..mode,"T_"..mode.."_"..entry.id) end
		end
	end
	local api={}
	function api:rows(key, rows)
		if selected~=key then return end
		for _,child in ipairs(results:GetChildren()) do if child~=list then child:Destroy() end end
		if not rows or #rows==0 then
			local label=Art.text(results,if rows then "No records yet" else "Records unavailable",13)
			label.Size=UDim2.new(1,-4,0,32)
			return
		end
		for index,record in ipairs(rows) do
			local value=if key:sub(1,2)=="T_" then string.format("%.2fs",record.value/1000) else tostring(record.value)
			local card=make("Frame",{Size=UDim2.new(1,-5,0,50),BackgroundColor3=if index==1 then Theme.gold else Theme.paper,BorderSizePixel=0,LayoutOrder=index},results)
			Art.corner(card,Theme.radius.card)
			local rank=Art.text(card,tostring(index),18,Theme.title)
			rank.Position,rank.Size=UDim2.fromOffset(5,4),UDim2.fromOffset(25,42)
			rank.TextXAlignment=Enum.TextXAlignment.Center
			local label=Art.text(card,"Player "..record.key,12,Theme.bold)
			label.Position,label.Size=UDim2.fromOffset(34,4),UDim2.new(1,-39,0,21)
			local score=Art.text(card,value,15,Theme.title)
			score.Position,score.Size=UDim2.fromOffset(34,25),UDim2.new(1,-39,0,20)
			score.TextColor3=Theme.teal
			task.spawn(function()
				local ok,name=pcall(Players.GetNameFromUserIdAsync,Players,tonumber(record.key))
				if ok and label.Parent then label.Text=name end
			end)
		end
	end
	function api:close()gui:Destroy()end
	choose("Total")
	Theme.enter(panel)
	return api
end
return Ranks

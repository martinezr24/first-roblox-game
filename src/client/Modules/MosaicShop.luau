local Shared = game:GetService("ReplicatedStorage").Shared
local Items = require(Shared.ShopCatalog)
local Catalog = require(Shared.PuzzleCatalog)
local Art = require(script.Parent.ArtworkUI)
local Drop = require(script.Parent.PaintDrop)
local Preview = require(script.Parent.ShopPreview)
local TweenService = game:GetService("TweenService")
local Theme = Art.theme
local make = Art.make
local Shop = {}

local function illustrate(swatch, item)
		if item.collectionId then
			for _, entry in ipairs(Catalog.list()) do
				if entry.collectionId == item.collectionId then Art.thumbnail(swatch,Catalog.get(entry.id)) break end
			end
		else
			if item.category == "Artwork frames" then
				local picture = make("Frame",{Position=UDim2.fromOffset(7,7),Size=UDim2.new(1,-14,1,-14),BorderSizePixel=0},swatch)
				Art.thumbnail(picture,Catalog.get("CozyCat"))
			elseif item.category == "Brush skins" then
				local handle=make("Frame",{Position=UDim2.fromScale(.46,.35),Size=UDim2.fromScale(.10,.55),Rotation=30,BackgroundColor3=Color3.fromRGB(255,224,172),BorderSizePixel=0},swatch)
				Art.corner(handle,4)
				local tip=make("Frame",{Position=UDim2.fromScale(.55,.15),Size=UDim2.fromScale(.25,.34),Rotation=30,BackgroundColor3=item.tint:Lerp(Color3.new(1,1,1),.55),BorderSizePixel=0},swatch)
				Art.corner(tip,8)
			elseif item.category == "Companions" then
				local body=make("Frame",{Position=UDim2.fromScale(.19,.25),Size=UDim2.fromScale(.62,.60),BackgroundColor3=item.tint:Lerp(Color3.new(1,1,1),.38),BorderSizePixel=0},swatch)
				Art.corner(body,24)
				for _,x in ipairs({.25,.65}) do
					local eye=make("Frame",{Position=UDim2.fromScale(x,.4),Size=UDim2.fromOffset(5,7),BackgroundColor3=Color3.fromRGB(61,52,66),BorderSizePixel=0},body)
					Art.corner(eye,5)
				end
			elseif item.category == "Environments" then
				for i=1,3 do
					local crown=make("Frame",{Position=UDim2.fromScale(.18*i,.24+(i%2)*.13),Size=UDim2.fromScale(.26,.35),BackgroundColor3=item.tint:Lerp(Color3.new(1,1,1),.45),BorderSizePixel=0},swatch)
					Art.corner(crown,13)
				end
				make("Frame",{Position=UDim2.fromScale(.15,.65),Size=UDim2.fromScale(.7,.2),BackgroundColor3=Color3.fromRGB(255,244,213),BorderSizePixel=0},swatch)
			elseif item.id == "petal_effect" then
				for i=0,7 do
					local angle=i*math.pi/4
					local petal=make("Frame",{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5+math.cos(angle)*.24,.5+math.sin(angle)*.24),Size=UDim2.fromScale(.27,.37),BackgroundColor3=Theme.pink:Lerp(Theme.paper,.25+(i%2)*.2),BorderSizePixel=0,Rotation=math.deg(angle)+90},swatch)
					Art.corner(petal,24)
				end
				local center=make("Frame",{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromScale(.22,.22),BackgroundColor3=Theme.gold,BorderSizePixel=0},swatch)
				Art.corner(center,24)
			elseif item.id == "mint_effect" then
				for i=-1,1 do
					local shard=make("Frame",{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5+i*.19,.48+math.abs(i)*.12),Size=UDim2.fromScale(.16,.55-math.abs(i)*.16),Rotation=i*28,BackgroundColor3=Theme.teal:Lerp(item.tint,.7),BorderSizePixel=0},swatch)
					make("UIGradient",{Color=ColorSequence.new(Theme.paper,item.tint),Rotation=100},shard)
					Art.corner(shard,5)
				end
			elseif item.category == "Player trails" then
				for i=1,10 do
					local angle=i*.5
					local ribbon=make("Frame",{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5+math.cos(angle)*.31,.16+i*.063),Size=UDim2.fromScale(.28,.10),Rotation=-math.deg(angle),BackgroundColor3=Theme.paper,BackgroundTransparency=i*.055,BorderSizePixel=0},swatch)
					Art.corner(ribbon,10)
				end
			else
				for i=1,6 do
					local angle=i*math.pi/3
					local dot=make("Frame",{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5+math.cos(angle)*.3,.5+math.sin(angle)*.3),Size=UDim2.fromScale(.14,.14),BackgroundColor3=Theme.gold,BorderSizePixel=0,Rotation=45},swatch)
					Art.corner(dot,3)
				end
			end
		end
end

function Shop.open(parent, progress, close, action, reduced)
	local gui = make("ScreenGui", {Name="MosaicShop", ResetOnSpawn=false, DisplayOrder=9, ZIndexBehavior=Enum.ZIndexBehavior.Sibling, ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets, ClipToDeviceSafeArea=true}, parent)
	local panel = make("Frame",{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromScale(.96,.96),BackgroundColor3=Theme.cream,BorderSizePixel=0},gui)
	Art.corner(panel,Theme.radius.panel)
	make("UIStroke",{Color=Theme.shadow,Transparency=.65,Thickness=2},panel)
	make("UISizeConstraint",{MaxSize=Vector2.new(850,760)},panel)
	local title=Art.text(panel,"Artist's Pavilion",24,Theme.title)
	title.Position,title.Size=UDim2.fromOffset(12,6),UDim2.new(1,-160,0,40)
	title.TextScaled=true
	make("UITextSizeConstraint",{MaxTextSize=24},title)
	local balance,amount=Drop.balance(panel,UDim2.new(1,-142,0,9),UDim2.fromOffset(93,35))
	local exit=Art.button(panel,"×")
	exit.Position,exit.Size=UDim2.new(1,-45,0,5),UDim2.fromOffset(40,42)
	exit.Activated:Connect(close)
	local tabs=make("ScrollingFrame",{Position=UDim2.fromOffset(10,53),Size=UDim2.new(1,-20,0,45),BackgroundTransparency=1,BorderSizePixel=0,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.X,ScrollingDirection=Enum.ScrollingDirection.X,ScrollBarThickness=3},panel)
	make("UIListLayout",{FillDirection=Enum.FillDirection.Horizontal,Padding=UDim.new(0,6),SortOrder=Enum.SortOrder.LayoutOrder},tabs)
	local scroll=make("ScrollingFrame",{Position=UDim2.fromOffset(10,105),Size=UDim2.new(1,-20,1,-115),BackgroundTransparency=1,BorderSizePixel=0,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=4},panel)
	local grid=make("UIGridLayout",{CellPadding=UDim2.fromOffset(8,8),SortOrder=Enum.SortOrder.LayoutOrder},scroll)
	local rows, categories={},{}
	local selected, category, detail, detailAction, detailPrice, detailArt, detailStatus
	local api={}
	local stopPreview, detailWalletText
	local function resize()
		local width=math.max(180,scroll.AbsoluteSize.X-6)
		local columns=if width>=630 then 3 elseif width>=250 then 2 else 1
		local cell=math.floor((width-(columns-1)*8)/columns)
		grid.CellSize=UDim2.fromOffset(cell,math.clamp(math.floor(cell*.72)+95,155,250))
	end
	scroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
	local function render()
		local economy=progress and progress.economy
		amount.Text=if economy and progress.loaded then tostring(economy.balance) else "—"
		for _,row in ipairs(rows) do
			local item=row.item
			local owned=economy and economy.owned[item.id]
			local equipped=economy and economy.equipped[item.category]==item.id
			row.card.Visible=category=="All" or category==item.category
			row.state.Text=if equipped then "Equipped" elseif owned then "Owned" elseif progress and progress.loaded and economy and economy.balance>=item.cost then "Available" else "Locked"
			row.state.TextColor3=if owned then Theme.teal else Theme.muted
			row.price.Visible=not owned
		end
		for key,tab in pairs(categories) do
			tab.BackgroundColor3=if key==category then Theme.purple else Theme.lavender
			tab.TextColor3=if key==category then Theme.paper else Theme.ink
		end
		if selected and detail then
			detailWalletText.Text = amount.Text
			local owned=economy and economy.owned[selected.id]
			local equipped=economy and economy.equipped[selected.category]==selected.id
			detailPrice.Visible=not owned
			detailAction.Text=if progress and progress.status=="saving" then "Saving…" elseif equipped then "Unequip" elseif owned then (if selected.collectionId then "Unlocked" else "Equip") elseif not economy or economy.balance<selected.cost then "Not enough Drops" else "Unlock"
			detailStatus.Text=if equipped then "Equipped" elseif owned then "Added to your inventory" elseif economy and economy.balance>=selected.cost then "Ready to unlock" else "Locked"
		end
	end
	local function hideDetail()
		if stopPreview then stopPreview() stopPreview=nil end
		if detail then detail:Destroy() detail=nil selected=nil end
		panel.Visible=true
	end
	local function preview(item)
		hideDetail()
		selected=item
		-- Use a separate page so the storefront cannot overlap preview controls.
		detail=make("Frame",{Name="ProductPreview",AnchorPoint=panel.AnchorPoint,Position=panel.Position,Size=panel.Size,BackgroundColor3=Theme.cream,BorderSizePixel=0,Active=true},gui)
		Art.corner(detail,Theme.radius.panel)
		make("UISizeConstraint",{MaxSize=Vector2.new(850,760)},detail)
		make("UIStroke",{Color=Theme.shadow,Transparency=.65,Thickness=2},detail)
		local back=Art.button(detail,"‹ Back")
		back.Position,back.Size=UDim2.fromOffset(10,8),UDim2.fromOffset(88,42)
		back.Activated:Connect(hideDetail)
		local name=Art.text(detail,item.name,26,Theme.title)
		name.Position,name.Size=UDim2.fromOffset(106,8),UDim2.new(1,-216,0,42)
		local _, walletText=Drop.balance(detail,UDim2.new(1,-101,0,10),UDim2.fromOffset(90,35))
		detailWalletText=walletText
		name.TextScaled=true
		make("UITextSizeConstraint",{MaxTextSize=26},name)
		detailArt=make("Frame",{Position=UDim2.fromOffset(14,58),Size=UDim2.new(1,-28,1,-150),BackgroundColor3=item.tint,ClipsDescendants=true,BorderSizePixel=0},detail)
		Art.corner(detailArt,Theme.radius.card)
		local sample=make("Frame",{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromScale(.86,.9),BackgroundColor3=item.tint,BorderSizePixel=0},detailArt)
		make("UIAspectRatioConstraint",{AspectRatio=1},sample)
		Art.corner(sample,Theme.radius.card)
		if item.collectionId or item.category=="Artwork frames" then
			illustrate(sample,item)
		else
			local live=make("Frame",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1},sample)
			local ok, cleanup=pcall(Preview.mount,live,item,reduced)
			if ok then
				stopPreview=cleanup
			else
				live:Destroy()
				illustrate(sample,item)
				warn("Live shop preview unavailable:",cleanup)
			end
		end
		detailStatus=Art.text(detail,"",14,Theme.bold)
		detailStatus.Position,detailStatus.Size=UDim2.new(0,16,1,-85),UDim2.new(1,-136,0,27)
		local price,priceText=Drop.balance(detail,UDim2.new(1,-112,1,-90),UDim2.fromOffset(96,35))
		detailPrice=price priceText.Text=tostring(item.cost)
		detailAction=Art.button(detail,"Unlock",true)
		detailAction.Position,detailAction.Size=UDim2.new(0,14,1,-52),UDim2.new(1,-28,0,42)
		detailAction.Activated:Connect(function()
			local economy=progress and progress.economy
			if not economy or not progress.loaded or progress.status=="saving" then return end
			if economy.owned[item.id] then
				if not item.collectionId then action(if economy.equipped[item.category]==item.id then "shopUnequip" else "shopEquip",item.id) end
			elseif economy.balance>=item.cost then action("shopBuy",item.id) end
		end)
		if not reduced then
			local scale=make("UIScale",{Scale=.9},sample)
			TweenService:Create(scale,TweenInfo.new(.25,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Scale=1}):Play()
		end
		render()
		panel.Visible=false
	end
	local function addTab(key,caption)
		local tab=Art.button(tabs,caption)
		tab.Size=UDim2.fromOffset(math.max(65,#caption*8+16),40)
		categories[key]=tab
		tab.Activated:Connect(function() category=key scroll.CanvasPosition=Vector2.zero render() end)
	end
	addTab("All","All")
	for index,item in ipairs(Items.list) do
		if not categories[item.category] then addTab(item.category,item.category) end
		local card=make("Frame",{LayoutOrder=index,BackgroundColor3=Theme.paper,BorderSizePixel=0},scroll)
		Art.corner(card,Theme.radius.card)
		make("UIStroke",{Color=Theme.line,Thickness=1},card)
		local swatch=make("Frame",{Position=UDim2.fromOffset(6,6),Size=UDim2.new(1,-12,1,-93),BackgroundColor3=item.tint,ClipsDescendants=true,BorderSizePixel=0},card)
		Art.corner(swatch,10)
		local sample=make("Frame",{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromScale(.94,.94),BackgroundColor3=item.tint,BorderSizePixel=0},swatch)
		make("UIAspectRatioConstraint",{AspectRatio=1},sample)
		illustrate(sample,item)
		local name=Art.text(card,item.name,16,Theme.title)
		name.Position,name.Size=UDim2.new(0,8,1,-84),UDim2.new(1,-16,0,24)
		name.TextScaled=true make("UITextSizeConstraint",{MaxTextSize=16},name)
		local state=Art.text(card,"",11,Theme.bold)
		state.Position,state.Size=UDim2.new(0,8,1,-60),UDim2.new(1,-70,0,20)
		local price,priceText=Drop.balance(card,UDim2.new(1,-67,1,-64),UDim2.fromOffset(62,28))
		priceText.Text=tostring(item.cost)
		local view=Art.button(card,"Preview")
		view.Position,view.Size=UDim2.new(0,6,1,-39),UDim2.new(1,-12,0,33)
		view.Activated:Connect(function() preview(item) end)
		table.insert(rows,{item=item,card=card,state=state,price=price})
	end
	function api:setProgress(data)
		local was=progress and progress.economy
		progress=data
		render()
		if selected and detail and was and data.economy and not was.owned[selected.id] and data.economy.owned[selected.id] and not reduced then
			local scale=make("UIScale",{Scale=.96},detailArt)
			TweenService:Create(scale,TweenInfo.new(.28,Enum.EasingStyle.Back),{Scale=1}):Play()
		end
	end
	function api:close() hideDetail() gui:Destroy() end
	category="All" resize() render()
	return api
end
return Shop

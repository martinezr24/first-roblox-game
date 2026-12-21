local Shared = game:GetService("ReplicatedStorage").Shared
local Items = require(Shared.ShopCatalog)
local Catalog = require(Shared.PuzzleCatalog)
local Art = require(script.Parent.ArtworkUI)
local Drop = require(script.Parent.PaintDrop)
local Preview = require(script.Parent.ShopPreview)
local TweenService = game:GetService("TweenService")
local Theme, make = Art.theme, Art.make
local Shop = {}

local categories = {
	{ key="Featured", label="Featured" },
	{ key="Effects", label="Effects", items={"Painting effects","Victory effects"} },
	{ key="Trails", label="Trails", items={"Player trails"} },
	{ key="Style", label="Style", items={"Artwork frames","Brush skins","Companions"} },
	{ key="Studios", label="Studios", items={"Environments"} },
	{ key="Packs", label="Packs", items={"Puzzle collections"} },
}
local featured = Items.get("petal_effect")

local function shape(parent,x,y,w,h,tint,rounding,rotation)
	local piece=make("Frame",{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(x,y),Size=UDim2.fromScale(w,h),
		BackgroundColor3=tint,BorderSizePixel=0,Rotation=rotation or 0},parent)
	Art.corner(piece,rounding or 8)
	return piece
end

local function illustrate(swatch,item)
	local tint=item.tint
	local pale=tint:Lerp(Theme.paper,.55)
	local deep=tint:Lerp(Theme.ink,.38)
	swatch.BackgroundColor3,swatch.BackgroundTransparency=Color3.new(1,1,1),0
	make("UIGradient",{Color=ColorSequence.new(tint,deep),Rotation=110},swatch)
	local halo=shape(swatch,.5,.48,.83,.83,pale,100)
	halo.BackgroundTransparency=.55
	if item.collectionId then
		for _,entry in ipairs(Catalog.list()) do
			if entry.collectionId==item.collectionId then
				local canvas=shape(swatch,.5,.5,.75,.75,Theme.cream,6)
				local picture=shape(canvas,.5,.5,.88,.88,Theme.cream,3)
				Art.thumbnail(picture,Catalog.get(entry.id))
				break
			end
		end
	elseif item.category=="Artwork frames" then
		local frame=shape(swatch,.5,.5,.77,.8,deep,10)
		shape(frame,.5,.5,.95,.94,tint,8)
		shape(frame,.5,.5,.82,.82,pale,6)
		local picture=shape(frame,.5,.5,.68,.68,Theme.paper,3)
		Art.thumbnail(picture,Catalog.get("CozyCat"))
		for _,x in ipairs({.1,.9}) do
			for _,y in ipairs({.1,.9}) do
				if item.visual=="blossomFrame" then
					for i=0,3 do
						local angle=i*math.pi/2
						shape(frame,x+math.cos(angle)*.033,y+math.sin(angle)*.033,.075,.075,item.accent,18)
					end
					shape(frame,x,y,.055,.055,Theme.gold,18)
				else shape(frame,x,y,.10,.10,Theme.goldLight,8,45) end
			end
		end
	elseif item.visual=="cometBrush" then
		shape(swatch,.43,.62,.14,.56,tint,10,38)
		shape(swatch,.62,.38,.20,.20,item.accent,20)
		shape(swatch,.72,.25,.16,.36,item.accent,5,45)
		shape(swatch,.72,.25,.16,.36,item.accent,5,-45)
		shape(swatch,.72,.25,.13,.13,tint,18)
	elseif item.visual=="cloudBunny" then
		shape(swatch,.50,.67,.70,.43,tint,40)
		shape(swatch,.50,.49,.52,.42,tint,40)
		for _,side in ipairs({-1,1}) do
			shape(swatch,.50+side*.15,.23,.18,.39,tint,32,side*10)
			shape(swatch,.50+side*.15,.23,.075,.23,item.accent,18,side*10)
			shape(swatch,.50+side*.105,.48,.07,.10,Theme.ink,15)
		end
		shape(swatch,.5,.56,.09,.055,item.accent,8)
		shape(swatch,.5,.72,.14,.14,Theme.gold,4,45)
	elseif item.visual=="bubbles" then
		for i,point in ipairs({{.24,.64,.20},{.55,.70,.29},{.73,.42,.24},{.39,.32,.35},{.22,.17,.13}}) do
			local bubble=shape(swatch,point[1],point[2],point[3],point[3],tint,100)
			make("UIStroke",{Thickness=2,Color=item.accent,Transparency=.15},bubble)
			make("UIGradient",{Color=ColorSequence.new(item.accent,tint),Rotation=55},bubble)
			shape(bubble,.28,.27,.17,.17,Theme.paper,20)
		end
	elseif item.visual=="twinRibbon" then
		for i=1,15 do
			local angle=i*.40
			local x,y=.46+math.cos(angle)*.29,.13+i*.046
			shape(swatch,x+.11,y+.065,.25,.065,item.accent,12,-math.deg(angle)).BackgroundTransparency=i*.025
			shape(swatch,x,y,.27,.10,tint:Lerp(item.accent,i/15),12,-math.deg(angle)).BackgroundTransparency=i*.022
		end
	elseif item.visual=="lanterns" then
		for i,point in ipairs({{.28,.64,.27},{.64,.40,.34},{.32,.20,.18}}) do
			local lantern=shape(swatch,point[1],point[2],point[3],point[3]*1.25,if i%2==0 then item.tint else item.accent,24)
			make("UIGradient",{Color=ColorSequence.new(Theme.goldLight,if i%2==0 then item.tint else item.accent),Rotation=90},lantern)
			shape(lantern,.5,.10,.55,.07,Theme.gold,4)
			shape(lantern,.5,.90,.55,.07,Theme.gold,4)
		end
	elseif item.category=="Brush skins" then
		local handle=shape(swatch,.43,.62,.15,.58,deep,12,38)
		shape(handle,.42,.48,.27,.85,pale,8)
		shape(swatch,.65,.34,.25,.16,Theme.gold,5,38)
		shape(swatch,.73,.24,.29,.25,tint,18,38)
		shape(swatch,.77,.19,.10,.12,Theme.paper,10,38)
		shape(swatch,.23,.84,.38,.10,tint,14,-15)
	elseif item.category=="Companions" then
		shape(swatch,.5,.83,.63,.12,deep,20).BackgroundTransparency=.35
		shape(swatch,.50,.54,.65,.60,tint,50)
		shape(swatch,.50,.62,.47,.40,pale,40)
		shape(swatch,.50,.22,.24,.26,Theme.gold,24,20)
		for _,x in ipairs({.35,.65}) do
			shape(swatch,x,.51,.10,.13,Theme.ink,15)
			shape(swatch,x-.02,.48,.03,.04,Theme.paper,8)
			shape(swatch,x,.65,.12,.055,Theme.blush,8)
		end
		shape(swatch,.5,.63,.08,.04,deep,8)
	elseif item.category=="Environments" then
		shape(swatch,.50,.78,.91,.23,deep,18)
		shape(swatch,.50,.68,.91,.20,Theme.cream,18)
		shape(swatch,.50,.62,.45,.23,Theme.mintLight,4)
		for _,x in ipairs({.20,.80}) do
			shape(swatch,x,.53,.055,.38,Theme.shadow,4)
			shape(swatch,x,.34,.26,.28,tint,32)
			shape(swatch,x-.07,.28,.17,.19,pale,24)
			shape(swatch,x+.08,.24,.14,.18,Theme.blush,22)
		end
		for i=0,3 do shape(swatch,.36+i*.09,.64,.07,.07,if i%2==0 then tint else Theme.paper,2) end
	elseif item.id=="petal_effect" then
		for i=0,6 do
			local angle=i*math.pi*2/7
			shape(swatch,.50+math.cos(angle)*.20,.48+math.sin(angle)*.20,.24,.38,if i%2==0 then pale else Theme.blush,22,math.deg(angle)+90)
		end
		shape(swatch,.5,.48,.22,.22,Theme.gold,20)
		for _,point in ipairs({{.16,.24},{.82,.22},{.80,.74},{.22,.76}}) do
			shape(swatch,point[1],point[2],.08,.08,Theme.paper,3,45)
		end
	elseif item.id=="mint_effect" then
		for i=-1,1 do
			local shard=shape(swatch,.5+i*.20,.44+math.abs(i)*.10,.17,.58-math.abs(i)*.12,Theme.teal:Lerp(tint,.55),5,i*29)
			make("UIGradient",{Color=ColorSequence.new(Theme.paper,tint),Rotation=75},shard)
			shape(shard,.3,.55,.20,.74,Theme.paper,3).BackgroundTransparency=.5
		end
		shape(swatch,.5,.79,.54,.09,pale,12)
	elseif item.category=="Player trails" then
		for i=1,15 do
			local angle=i*.40
			local ribbon=shape(swatch,.50+math.cos(angle)*.31,.15+i*.045,.28,.105,tint,12,-math.deg(angle))
			make("UIGradient",{Color=ColorSequence.new(Theme.paper,tint),Rotation=90},ribbon)
			ribbon.BackgroundTransparency=i*.022
		end
		for _,p in ipairs({{.19,.25},{.81,.40},{.32,.80}}) do shape(swatch,p[1],p[2],.08,.08,Theme.paper,3,45) end
	else
		shape(swatch,.5,.5,.30,.30,Theme.goldLight,4,45)
		for i=0,7 do
			local angle=i*math.pi/4
			shape(swatch,.5+math.cos(angle)*.32,.5+math.sin(angle)*.32,.09,.17,if i%2==0 then Theme.paper else Theme.gold,4,math.deg(angle)+45)
		end
	end
end

local function productArt(parent,item)
	local art=make("Frame",{Size=UDim2.fromScale(1,1),BackgroundColor3=item.tint,BorderSizePixel=0,ClipsDescendants=true},parent)
	Art.corner(art,Theme.radius.card)
	local sample=make("Frame",{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromScale(.94,.94),BackgroundTransparency=1,BorderSizePixel=0},art)
	make("UIAspectRatioConstraint",{AspectRatio=1},sample)
	Art.corner(sample,12)
	illustrate(sample,item)
	return art
end

local function affordability(parent)
	local track=make("Frame",{BackgroundColor3=Theme.line,BorderSizePixel=0},parent)
	Art.corner(track,5)
	local fill=make("Frame",{Size=UDim2.fromScale(0,1),BackgroundColor3=Theme.mint,BorderSizePixel=0},track)
	Art.corner(fill,5)
	return track,fill
end

function Shop.open(parent,progress,close,action,reduced)
	local gui=make("ScreenGui",{Name="MosaicShop",ResetOnSpawn=false,DisplayOrder=9,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,
		ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets,ClipToDeviceSafeArea=true},parent)
	local panel=make("Frame",{Name="Storefront",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromScale(.96,.96),
		BackgroundColor3=Theme.cream,BorderSizePixel=0,Active=true},gui)
	Art.corner(panel,Theme.radius.panel)
	make("UIStroke",{Color=Theme.shadow,Transparency=.77,Thickness=2},panel)
	make("UISizeConstraint",{MaxSize=Vector2.new(850,760)},panel)
	local title=Art.text(panel,"Artist's Pavilion",26,Theme.title)
	title.Position,title.Size=UDim2.fromOffset(12,5),UDim2.new(1,-160,0,44)
	title.TextScaled=true
	make("UITextSizeConstraint",{MaxTextSize=26},title)
	local _,amount=Drop.balance(panel,UDim2.new(1,-142,0,9),UDim2.fromOffset(93,35))
	local exit=Art.button(panel,"×")
	exit.Position,exit.Size,exit.TextSize=UDim2.new(1,-48,0,5),UDim2.fromOffset(44,44),24
	exit.Activated:Connect(close)
	local tabs=make("Frame",{Name="ShopCategories",Position=UDim2.fromOffset(10,54),BackgroundTransparency=1},panel)
	local tabGrid=make("UIGridLayout",{CellPadding=UDim2.fromOffset(5,5),SortOrder=Enum.SortOrder.LayoutOrder},tabs)
	local scroll=make("ScrollingFrame",{Name="Products",BackgroundTransparency=1,BorderSizePixel=0,CanvasSize=UDim2.new(),
		ScrollingDirection=Enum.ScrollingDirection.Y,ScrollBarThickness=4,ScrollBarImageColor3=Theme.purple},panel)
	local hero=make("Frame",{Name="FeaturedProduct",BackgroundColor3=Theme.lavender,BorderSizePixel=0},scroll)
	Art.corner(hero,Theme.radius.card)
	local heroImage=make("Frame",{BackgroundTransparency=1},hero)
	productArt(heroImage,featured)
	local heroTitle=Art.text(hero,featured.name,22,Theme.title)
	heroTitle.TextScaled=true
	make("UITextSizeConstraint",{MaxTextSize=22},heroTitle)
	local heroDescription=Art.text(hero,featured.description,13)
	heroDescription.TextWrapped=true
	heroDescription.TextTruncate=Enum.TextTruncate.None
	local heroButton=Art.button(hero,"Preview",true)
	local heroProgress=Art.text(hero,"",13,Theme.bold)
	heroProgress.TextColor3=Theme.teal
	heroProgress.TextScaled=true
	make("UITextSizeConstraint",{MaxTextSize=13},heroProgress)
	local body=make("Frame",{Name="ProductGrid",BackgroundTransparency=1},scroll)
	local grid=make("UIGridLayout",{CellPadding=UDim2.fromOffset(8,8),SortOrder=Enum.SortOrder.LayoutOrder,
		HorizontalAlignment=Enum.HorizontalAlignment.Center},body)
	local rows,tabButtons={},{}
	local category=categories[1]
	local selected,detail,detailAction,detailPrice,detailArt,detailStatus,detailTrack,detailFill,detailWalletText
	local stopPreview,detailLayout
	local api={}
	local function economyState(item)
		local economy=progress and progress.loaded and progress.economy
		local owned=economy and economy.owned[item.id]==true
		local equipped=owned and economy.equipped[item.category]==item.id
		local missing=economy and math.max(0,item.cost-economy.balance)
		local state=if equipped then "Equipped" elseif owned then "Owned" elseif not economy then "Loading…" elseif missing==0 then "Ready to unlock" else tostring(missing).." more to unlock"
		local fraction=if owned then 1 elseif economy then math.clamp(economy.balance/math.max(1,item.cost),0,1) else 0
		return economy,owned,equipped,missing,state,fraction
	end
	local function resize()
		local width=if panel.AbsoluteSize.X>0 then math.max(120,panel.AbsoluteSize.X-20) else 220
		local tabColumns=if width>=510 or (width>=360 and gui.AbsoluteSize.Y<340) then #categories else 3
		local tabHeight=math.ceil(#categories/tabColumns)*44+(math.ceil(#categories/tabColumns)-1)*5
		tabs.Size=UDim2.fromOffset(width,tabHeight)
		tabGrid.FillDirectionMaxCells=tabColumns
		tabGrid.CellSize=UDim2.new(1/tabColumns,-5,0,44)
		local header=54+tabHeight+8
		scroll.Position=UDim2.fromOffset(10,header)
		scroll.Size=UDim2.new(1,-20,1,-header-10)
		local contentWidth=width-6
		local count=0
		for _,row in ipairs(rows) do if row.card.Visible then count+=1 end end
		local columns=math.max(1,math.min(count,if contentWidth>=640 then 3 elseif contentWidth>=250 then 2 else 1))
		local cell=math.min(390,math.floor((contentWidth-(columns-1)*8)/columns))
		local cardHeight=math.clamp(math.floor(cell*.61)+112,187,300)
		grid.FillDirectionMaxCells=columns
		grid.CellSize=UDim2.fromOffset(cell,cardHeight)
		for _,row in ipairs(rows) do
			local narrow=cell<190
			row.state.Size=UDim2.new(1,if narrow then -18 else -78,0,22)
			row.price.Position=if narrow then UDim2.new(1,-70,0,9) else UDim2.new(1,-67,1,-80)
		end
		local heroHeight=if hero.Visible then (if contentWidth<365 then 146 else 128) else 0
		if hero.Visible then
			hero.Position,hero.Size=UDim2.fromOffset(0,0),UDim2.fromOffset(contentWidth,heroHeight)
			local heroImageWidth=if contentWidth<365 then 92 else 120
			heroImage.Position,heroImage.Size=UDim2.fromOffset(8,8),UDim2.fromOffset(heroImageWidth,heroHeight-16)
			local x=heroImageWidth+18
			local textWidth=contentWidth-x-10
			heroTitle.Position,heroTitle.Size=UDim2.fromOffset(x,8),UDim2.fromOffset(textWidth,27)
			heroDescription.Position,heroDescription.Size=UDim2.fromOffset(x,36),UDim2.fromOffset(textWidth,heroHeight-104)
			heroProgress.Position,heroProgress.Size=UDim2.fromOffset(x,heroHeight-66),UDim2.fromOffset(textWidth,19)
			heroButton.Position,heroButton.Size=UDim2.fromOffset(x,heroHeight-47),UDim2.fromOffset(textWidth,44)
		end
		local bodyY=if hero.Visible then heroHeight+8 else 0
		local bodyHeight=math.ceil(count/columns)*(cardHeight+8)
		body.Position,body.Size=UDim2.fromOffset(0,bodyY),UDim2.fromOffset(contentWidth,bodyHeight)
		local total=bodyY+bodyHeight
		scroll.CanvasSize=UDim2.fromOffset(0,total)
		-- Small categories collapse the storefront around their products.
		local available=if gui.AbsoluteSize.Y>0 then math.max(1,math.min(760,gui.AbsoluteSize.Y-16)) else 320
		panel.Size=UDim2.new(.96,0,0,math.min(available,header+total+10))
	end
	panel:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
	local function render()
		local economy=progress and progress.loaded and progress.economy
		amount.Text=if economy then tostring(economy.balance) else "—"
		for _,row in ipairs(rows) do
			local _,owned,equipped,missing,state,fraction=economyState(row.item)
			row.card.Visible=category.items==nil or table.find(category.items,row.item.category)~=nil
			row.state.Text=state
			row.state.TextColor3=if owned or missing==0 then Theme.teal else Theme.muted
			row.price.Visible=not owned
			row.track.Visible=not owned
			row.fill.Size=UDim2.fromScale(fraction,1)
			row.card.BackgroundColor3=if equipped then Theme.mintLight else Theme.paper
		end
		hero.Visible=category.items==nil
		local _,_,_,_,featuredStatus=economyState(featured)
		heroProgress.Text=featuredStatus
		for key,tab in pairs(tabButtons) do
			tab.BackgroundColor3=if key==category.key then Theme.purple else Theme.lavender
			tab.TextColor3=if key==category.key then Theme.paper else Theme.ink
		end
		if selected and detail then
			local _,owned,equipped,missing,state,fraction=economyState(selected)
			detailWalletText.Text=amount.Text
			detailPrice.Visible=not owned
			detailStatus.Text=state
			detailStatus.TextColor3=if owned or missing==0 then Theme.teal else Theme.muted
			detailTrack.Visible=not owned
			detailFill.Size=UDim2.fromScale(fraction,1)
			local saving=progress and progress.status=="saving"
			local available=economy and not saving and (if owned then not selected.collectionId else missing==0)
			detailAction.Text=if saving then "Saving…" elseif equipped then "Unequip" elseif owned then (if selected.collectionId then "Unlocked" else "Equip") elseif missing==0 then (if selected.collectionId then "Unlock" else "Unlock & equip") else "Not enough Drops"
			detailAction.BackgroundColor3=if available then Theme.purple else Theme.lavender
			detailAction.TextColor3=if available then Theme.paper else Theme.muted
			detailAction.AutoButtonColor=available==true
		end
		resize()
	end
	local function hideDetail()
		if stopPreview then stopPreview() stopPreview=nil end
		if detail then detail:Destroy() detail=nil selected=nil end
		detailLayout=nil
		panel.Visible=true
	end
	local function preview(item)
		hideDetail()
		selected=item
		detail=make("Frame",{Name="ProductPreview",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromScale(.96,.94),
			BackgroundColor3=Theme.cream,BorderSizePixel=0,Active=true},gui)
		Art.corner(detail,Theme.radius.panel)
		make("UISizeConstraint",{MaxSize=Vector2.new(850,680)},detail)
		make("UIStroke",{Color=Theme.shadow,Transparency=.77,Thickness=2},detail)
		local back=Art.button(detail,"‹ Back")
		back.Position,back.Size=UDim2.fromOffset(10,8),UDim2.fromOffset(76,44)
		back.Activated:Connect(hideDetail)
		local name=Art.text(detail,item.name,26,Theme.title)
		name.Position,name.Size=UDim2.fromOffset(94,8),UDim2.new(1,-197,0,44)
		local detailWallet,walletText=Drop.balance(detail,UDim2.new(1,-101,0,10),UDim2.fromOffset(90,35))
		detailWalletText=walletText
		name.TextScaled=true
		make("UITextSizeConstraint",{MaxTextSize=26},name)
		detailArt=make("Frame",{BackgroundColor3=item.tint:Lerp(Theme.cream,.36),ClipsDescendants=true,BorderSizePixel=0},detail)
		Art.corner(detailArt,Theme.radius.card)
		local sample=make("Frame",{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromScale(.97,.97),BackgroundTransparency=1},detailArt)
		make("UIAspectRatioConstraint",{AspectRatio=1},sample)
		if item.collectionId or item.category=="Artwork frames" then
			productArt(sample,item)
		else
			local live=make("Frame",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1},sample)
			local ok,cleanup=pcall(Preview.mount,live,item,reduced)
			if ok then stopPreview=cleanup else
				live:Destroy()
				productArt(sample,item)
				warn("Live shop preview unavailable:",cleanup)
			end
		end
		local description=Art.text(detail,item.description,15)
		description.TextWrapped=true
		description.TextTruncate=Enum.TextTruncate.None
		description.TextColor3=Theme.muted
		detailStatus=Art.text(detail,"",15,Theme.bold)
		detailStatus.TextScaled=true
		make("UITextSizeConstraint",{MaxTextSize=15},detailStatus)
		local price,priceText=Drop.balance(detail,UDim2.new(),UDim2.fromOffset(88,32))
		detailPrice=price
		priceText.Text=tostring(item.cost)
		detailTrack,detailFill=affordability(detail)
		detailAction=Art.button(detail,"Unlock",true)
		detailAction.TextSize,detailAction.TextScaled=17,true
		make("UITextSizeConstraint",{MaxTextSize=17},detailAction)
		detailAction.Activated:Connect(function()
			local economy,owned,equipped,missing=economyState(item)
			if not economy or progress.status=="saving" then return end
			if owned then
				if not item.collectionId then action(if equipped then "shopUnequip" else "shopEquip",item.id) end
			elseif missing==0 then action("shopBuy",item.id) end
		end)
		detailLayout=function()
			local w,h=detail.AbsoluteSize.X,detail.AbsoluteSize.Y
			if w<=0 or h<=0 then return end
			local compact=w<340
			local backWidth,walletWidth=if compact then 64 else 76,if compact then 78 else 90
			back.Size=UDim2.fromOffset(backWidth,44)
			name.Position,name.Size=UDim2.fromOffset(backWidth+18,8),UDim2.fromOffset(w-backWidth-walletWidth-39,44)
			detailWallet.Position,detailWallet.Size=UDim2.new(1,-walletWidth-10,0,10),UDim2.fromOffset(walletWidth,35)
			local wide=w>=540 or (w>=340 and h<430)
			local artWidth=if wide then math.floor(w*.55)-20 else w-24
			local x=if wide then artWidth+24 else 12
			local area=w-x-12
			local infoTop=if wide then 60 else math.max(110,h-155)
			detailArt.Position=UDim2.fromOffset(12,60)
			detailArt.Size=UDim2.fromOffset(artWidth,math.max(48,if wide then h-72 else infoTop-68))
			description.Position,description.Size=UDim2.fromOffset(x,infoTop),UDim2.fromOffset(area,math.max(20,math.min(58,h-infoTop-104)))
			local narrow=area<210
			detailStatus.Position,detailStatus.Size=UDim2.fromOffset(x,h-99),UDim2.fromOffset(if narrow then area else area-94,27)
			price.Position=if narrow then UDim2.fromOffset(math.max(12,artWidth-84),68) else UDim2.fromOffset(w-100,h-103)
			detailTrack.Position,detailTrack.Size=UDim2.fromOffset(x,h-67),UDim2.fromOffset(area,7)
			detailAction.Position,detailAction.Size=UDim2.fromOffset(x,h-53),UDim2.fromOffset(area,44)
		end
		detail:GetPropertyChangedSignal("AbsoluteSize"):Connect(detailLayout)
		detailLayout()
		render()
		panel.Visible=false
		if not reduced then Theme.enter(detail) end
	end
	heroButton.Activated:Connect(function() preview(featured) end)
	for index,entry in ipairs(categories) do
		local tab=Art.button(tabs,entry.label)
		tab.LayoutOrder=index
		tabButtons[entry.key]=tab
		tab.Activated:Connect(function() category=entry scroll.CanvasPosition=Vector2.zero render() end)
	end
	for index,item in ipairs(Items.list) do
		local card=make("Frame",{Name="Product_"..item.id,LayoutOrder=index,BackgroundColor3=Theme.paper,BorderSizePixel=0},body)
		Art.corner(card,Theme.radius.card)
		make("UIStroke",{Color=Theme.line,Thickness=1},card)
		local thumbnail=make("Frame",{Position=UDim2.fromOffset(6,6),Size=UDim2.new(1,-12,1,-112),BackgroundTransparency=1},card)
		productArt(thumbnail,item)
		local name=Art.text(card,item.name,17,Theme.title)
		name.Position,name.Size=UDim2.new(0,9,1,-104),UDim2.new(1,-18,0,23)
		name.TextScaled=true
		make("UITextSizeConstraint",{MaxTextSize=17},name)
		local state=Art.text(card,"",12,Theme.bold)
		state.Position,state.Size=UDim2.new(0,9,1,-78),UDim2.new(1,-78,0,22)
		state.TextScaled=true
		make("UITextSizeConstraint",{MaxTextSize=12},state)
		local price,priceText=Drop.balance(card,UDim2.new(1,-67,1,-80),UDim2.fromOffset(62,28))
		priceText.Text=tostring(item.cost)
		local track,fill=affordability(card)
		track.Position,track.Size=UDim2.new(0,8,1,-52),UDim2.new(1,-16,0,5)
		local view=Art.button(card,"Preview")
		view.Position,view.Size=UDim2.new(0,6,1,-47),UDim2.new(1,-12,0,44)
		view.Activated:Connect(function() preview(item) end)
		table.insert(rows,{item=item,card=card,state=state,price=price,track=track,fill=fill})
	end
	function api:setProgress(data)
		local was=progress and progress.economy
		progress=data
		render()
		if selected and detail and was and data.economy and not reduced then
			local purchased=not was.owned[selected.id] and data.economy.owned[selected.id]
			local equipped=was.equipped[selected.category]~=selected.id and data.economy.equipped[selected.category]==selected.id
			if purchased or equipped then
				local flash=make("Frame",{BackgroundColor3=if purchased then Theme.gold else Theme.mint,BackgroundTransparency=.55,Size=UDim2.fromScale(1,1),BorderSizePixel=0},detailArt)
				Art.corner(flash,Theme.radius.card)
				local tween=TweenService:Create(flash,TweenInfo.new(.35),{BackgroundTransparency=1})
				tween.Completed:Once(function() flash:Destroy() end)
				tween:Play()
			end
		end
	end
	function api:close() hideDetail() gui:Destroy() end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() resize() if detailLayout then detailLayout() end end)
	render()
	if not reduced then Theme.enter(panel) end
	return api
end
return Shop

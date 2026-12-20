local Shared = game:GetService("ReplicatedStorage").Shared
local Items = require(Shared.ShopCatalog)
local Catalog = require(Shared.PuzzleCatalog)
local Art = require(script.Parent.ArtworkUI)
local Shop = {}
function Shop.open(parent, progress, close, action)
	local make = Art.make
	local gui = make("ScreenGui", {Name = "MosaicShop", ResetOnSpawn = false, DisplayOrder = 9}, parent)
	local panel = make("Frame", {AnchorPoint = Vector2.new(.5,.5), Position = UDim2.fromScale(.5,.5), Size = UDim2.fromScale(.94,.94), BackgroundColor3 = Color3.fromRGB(255,250,241)}, gui)
	Art.corner(panel, 15)
	make("UISizeConstraint", {MaxSize = Vector2.new(680,560)}, panel)
	local title = Art.text(panel, "Artist's Pavilion", 20, Enum.Font.GothamBold)
	title.Position, title.Size = UDim2.fromOffset(14,5), UDim2.new(1,-65,0,32)
	local exit = Art.button(panel, "×")
	exit.Position, exit.Size = UDim2.new(1,-48,0,4), UDim2.fromOffset(44,40)
	exit.Activated:Connect(close)
	local balance = Art.text(panel, "", 14)
	balance.Position, balance.Size = UDim2.fromOffset(14,39), UDim2.new(1,-28,0,24)
	local scroll = make("ScrollingFrame", {Position = UDim2.fromOffset(10,69), Size = UDim2.new(1,-20,1,-79), BackgroundTransparency=1, BorderSizePixel=0, CanvasSize=UDim2.new(), AutomaticCanvasSize=Enum.AutomaticSize.Y, ScrollBarThickness=5}, panel)
	make("UIListLayout", {Padding=UDim.new(0,7), SortOrder=Enum.SortOrder.LayoutOrder}, scroll)
	local rows = {}
	local selected
	local api = {}
	local function render()
		local economy = progress and progress.economy
		balance.Text = if economy and progress.loaded then string.format("%d Paint Drops", economy.balance) else "Loading your inventory…"
		for _, row in ipairs(rows) do
			local item = row.item
			local owned = economy and economy.owned[item.id]
			local equipped = economy and economy.equipped[item.category] == item.id
			row.info.Text = if equipped then "Equipped" elseif owned then "Owned" else tostring(item.cost) .. " Paint Drops"
			row.buy.Visible = selected == item.id
			row.buy.Text = if progress and progress.status == "saving" then "Saving…" elseif equipped then "Unequip" elseif owned then (if item.collectionId then "Unlocked" else "Equip") elseif economy and economy.balance < item.cost then "Not enough Drops" else "Unlock"
			row.preview.Text = if selected == item.id then "Hide preview" else "Preview"
		end
	end
	local category
	for _, item in ipairs(Items.list) do
		if category ~= item.category then
			category = item.category
			local heading = Art.text(scroll, category, 15, Enum.Font.GothamBold)
			heading.Size = UDim2.new(1,-8,0,24)
		end
		local row = make("Frame", {Size=UDim2.new(1,-8,0,94), BackgroundColor3=Color3.fromRGB(240,239,231), BorderSizePixel=0}, scroll)
		Art.corner(row,10)
		local swatch = make("Frame", {Position=UDim2.fromOffset(7,7), Size=UDim2.fromOffset(78,78), BackgroundColor3=item.tint, BorderSizePixel=0}, row)
		Art.corner(swatch,8)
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
					local crown=make("Frame",{Position=UDim2.fromScale(.18*i,.24+(i%2)*.13),Size=UDim2.fromOffset(25,25),BackgroundColor3=item.tint:Lerp(Color3.new(1,1,1),.45),BorderSizePixel=0},swatch)
					Art.corner(crown,13)
				end
				make("Frame",{Position=UDim2.fromScale(.15,.65),Size=UDim2.fromScale(.7,.2),BackgroundColor3=Color3.fromRGB(255,244,213),BorderSizePixel=0},swatch)
			else
				for i=1,5 do
					local dot=make("Frame",{Position=UDim2.fromScale(.12+i*.12,.65-i*.085),Size=UDim2.fromOffset(6+i,6+i),BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=.12*i,BorderSizePixel=0,Rotation=45},swatch)
					Art.corner(dot,if item.category=="Player trails" then 10 else 2)
				end
			end
		end
		local name = Art.text(row,item.name,14,Enum.Font.GothamBold)
		name.Position,name.Size = UDim2.fromOffset(92,5),UDim2.new(1,-100,0,21)
		local info = Art.text(row,"",12)
		info.Position,info.Size = UDim2.fromOffset(92,26),UDim2.new(1,-100,0,19)
		local preview = Art.button(row,"Preview")
		preview.Position,preview.Size = UDim2.fromOffset(92,50),UDim2.new(.5,-50,0,37)
		local buy = Art.button(row,"Unlock")
		buy.Position,buy.Size = UDim2.new(.5,49,0,50),UDim2.new(.5,-55,0,37)
		preview.Activated:Connect(function()
			selected = if selected == item.id then nil else item.id
			swatch.BackgroundColor3 = if selected == item.id then item.tint:Lerp(Color3.new(1,1,1),.2) else item.tint
			render()
		end)
		buy.Activated:Connect(function()
			local economy = progress and progress.economy
			if not economy or not progress.loaded or progress.status == "saving" then return end
			if economy.owned[item.id] then
				if not item.collectionId then action(if economy.equipped[item.category] == item.id then "shopUnequip" else "shopEquip",item.id) end
			elseif economy.balance >= item.cost then action("shopBuy",item.id) end
		end)
		table.insert(rows,{item=item,info=info,preview=preview,buy=buy})
	end
	function api:setProgress(data) progress=data render() end
	function api:close() gui:Destroy() end
	render()
	return api
end
return Shop

-- Shared sizing for the two independently mounted lobby HUDs. All positions
-- and collision rectangles use the CoreUISafeInsets coordinate space.
local Layout = {}

function Layout.profile(width,height,touch)
	if not touch then return "desktop" end
	return if math.min(width,height)>=600 then "tablet" else "phone"
end

function Layout.rect(left,top,right,bottom)
	return {left=left,top=top,right=right,bottom=bottom}
end

function Layout.overlaps(a,b,padding)
	padding=padding or 0
	return a.left<b.right+padding and a.right>b.left-padding
		and a.top<b.bottom+padding and a.bottom>b.top-padding
end

function Layout.visibleRect(object)
	if not object or not object:IsA("GuiObject") then return nil end
	local ancestor=object
	while ancestor do
		if ancestor:IsA("GuiObject") and not ancestor.Visible then return nil end
		if ancestor:IsA("ScreenGui") and not ancestor.Enabled then return nil end
		ancestor=ancestor.Parent
	end
	local p,s=object.AbsolutePosition,object.AbsoluteSize
	if s.X<=0 or s.Y<=0 then return nil end
	return Layout.rect(p.X,p.Y,p.X+s.X,p.Y+s.Y)
end

-- Use the engine's visible touch controls when available. Conservative
-- corner reservations also cover the dynamic stick before it is displayed.
-- Visible stick artwork is useful for label culling but must not push the
-- navigation around as the player moves their thumb.
function Layout.touchBounds(playerGui,width,height,includeDynamicArtwork)
	local bounds={}
	local touchGui=playerGui and playerGui.FindFirstChild and playerGui:FindFirstChild("TouchGui")
	local left,right=false,false
	if touchGui then
		for _,name in ipairs({"JumpButton","ThumbstickFrame","ThumbpadFrame","DPadFrame"}) do
			local rect=Layout.visibleRect(touchGui:FindFirstChild(name,true))
			if rect then
				table.insert(bounds,rect)
				if (rect.left+rect.right)/2<width/2 then left=true else right=true end
			end
		end
		if includeDynamicArtwork then
			-- Reserve visible stick artwork, not its large transparent
			-- activation frame. It moves with the player's thumb.
			local dynamic=touchGui:FindFirstChild("DynamicThumbstickFrame",true)
			if dynamic then
				for _,image in ipairs(dynamic:GetChildren()) do
					if (image:IsA("ImageLabel") or image:IsA("ImageButton")) and image.ImageTransparency<.98 then
						local rect=Layout.visibleRect(image)
						if rect then table.insert(bounds,rect) end
					end
				end
			end
		end
	end
	local short=math.min(width,height)
	local cornerWidth=math.min(110,math.max(74,math.floor(short*.21)))
	local cornerHeight=math.min(108,math.max(80,math.floor(short*.22)))
	if not left then table.insert(bounds,Layout.rect(0,height-cornerHeight,cornerWidth,height)) end
	if not right then table.insert(bounds,Layout.rect(width-cornerWidth,height-cornerHeight,width,height)) end
	return bounds
end

function Layout.navigation(width,height,profile,controls)
	width,height=math.max(width,1),math.max(height,1)
	local desktop=profile=="desktop"
	local phone=profile=="phone"
	local baseNav=math.min(340,math.max(228,width-24))
	local basePlay=math.min(334,math.max(222,width-30))
	if desktop then
		return {navWidth=math.min(baseNav,math.max(1,width-16)),navHeight=58,playWidth=math.min(basePlay,math.max(1,width-16)),
			playHeight=50,playBottom=20,navBottom=78,iconSize=24,iconTop=6,textSize=12,playTextSize=20,busyTextSize=14,paddingBottom=6}
	end
	local scale=if phone then .78 else .82
	local minimum=4*(44+6)
	local cap=math.max(1,width-16)
	local navWidth=math.min(cap,math.max(minimum,math.floor(baseNav*scale+.5)))
	local playWidth=math.min(cap,math.max(minimum,math.floor(basePlay*scale+.5)))
	local navHeight,playHeight=if phone then 48 else 50,if phone then 44 else 46
	local gap,bottom=6,if phone then 12 else 14
	local stackHeight=navHeight+playHeight+gap
	local center=width/2
	local stack=Layout.rect(center-math.max(navWidth,playWidth)/2,height-bottom-stackHeight,center+math.max(navWidth,playWidth)/2,height-bottom)
	local clearance=center-8
	for _,control in ipairs(controls or {}) do
		if Layout.overlaps(stack,control,6) then
			if control.right<=center then clearance=math.min(clearance,center-control.right-6)
			elseif control.left>=center then clearance=math.min(clearance,control.left-center-6)
			else clearance=0 end
		end
	end
	local corridor=math.floor(2*clearance)
	if corridor>=minimum then
		navWidth,playWidth=math.min(navWidth,corridor),math.min(playWidth,corridor)
	else
		-- Narrow portrait screens cannot always fit four 44px buttons
		-- between the touch controls. Dock just above those controls.
		for _,control in ipairs(controls or {}) do
			if control.left<stack.right+6 and control.right>stack.left-6 then
				bottom=math.max(bottom,height-control.top+6)
			end
		end
		bottom=math.min(bottom,math.max(8,height-stackHeight-8))
	end
	return {navWidth=navWidth,navHeight=navHeight,playWidth=playWidth,playHeight=playHeight,
		playBottom=bottom,navBottom=bottom+playHeight+gap,iconSize=if phone then 20 else 22,iconTop=3,
		textSize=if phone then 11 else 12,playTextSize=if phone then 18 else 19,busyTextSize=13,paddingBottom=4}
end

function Layout.labelMetrics(profile,baseWidth,baseHeight,baseDistance)
	local scale=if profile=="phone" then .76 elseif profile=="tablet" then .83 else 1
	local range=if profile=="phone" then .80 elseif profile=="tablet" then .9 else 1
	return math.floor(baseWidth*scale+.5),math.floor(baseHeight*scale+.5),baseDistance*range
end

function Layout.labelRect(x,y,width,height)
	return Layout.rect(x-width/2,y-height/2,x+width/2,y+height/2)
end

function Layout.clearLabel(rect,width,height,protected)
	if rect.left<4 or rect.top<4 or rect.right>width-4 or rect.bottom>height-4 then return false end
	for _,reserved in ipairs(protected) do
		if Layout.overlaps(rect,reserved,5) then return false end
	end
	return true
end

return Layout

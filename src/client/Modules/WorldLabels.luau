-- Local presentation only. Each player sees the same destination signs,
-- sized and culled against their own screen and touch controls.
local CollectionService=game:GetService("CollectionService")
local RunService=game:GetService("RunService")
local UserInputService=game:GetService("UserInputService")
local GuiService=game:GetService("GuiService")
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Layout=require(Shared:WaitForChild("ResponsiveLobby"))

local WorldLabels={}
local TAG="MosaicWorldLabel"

function WorldLabels.new(playerGui)
	local labels={}
	local enabled=true
	local function track(gui)
		if not gui:IsA("BillboardGui") then return end
		local distance=gui:GetAttribute("MosaicLabelDistance") or gui.MaxDistance
		labels[gui]={
			baseWidth=if gui.Size.X.Offset>0 then gui.Size.X.Offset else 182,
			baseHeight=if gui.Size.Y.Offset>0 then gui.Size.Y.Offset else 55,
			baseDistance=if distance>0 and distance<math.huge then distance else 42,
		}
		gui.Enabled=false
	end
	for _,gui in ipairs(CollectionService:GetTagged(TAG)) do track(gui) end
	CollectionService:GetInstanceAddedSignal(TAG):Connect(track)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(gui) labels[gui]=nil end)

	local function hideAll()
		for gui in pairs(labels) do
			if gui.Enabled then gui.Enabled=false end
		end
	end
	local function addProtected(bounds,container,name)
		if not container then return end
		local rect=Layout.visibleRect(container:FindFirstChild(name))
		if rect then table.insert(bounds,rect) end
	end

	-- Seven destination billboards at most. Project them every rendered
	-- frame so fast camera turns cannot drag a label across the wallet.
	RunService.RenderStepped:Connect(function()
		if not enabled or not next(labels) then return end
		local camera=workspace.CurrentCamera
		if not camera then hideAll() return end
		local hud=playerGui:FindFirstChild("DuoMosaicHUD")
		local menu=playerGui:FindFirstChild("MosaicMatchmaking")
		local width,height
		if hud and hud.AbsoluteSize.X>0 and hud.AbsoluteSize.Y>0 then
			width,height=hud.AbsoluteSize.X,hud.AbsoluteSize.Y
		else
			local safe=GuiService:GetInsetArea(Enum.ScreenInsets.CoreUISafeInsets)
			width,height=safe.Width,safe.Height
		end
		if width<=0 or height<=0 then hideAll() return end
		local profile=Layout.profile(width,height,UserInputService.TouchEnabled)
		local protected=if profile=="desktop" then {} else Layout.touchBounds(playerGui,width,height,true)
		for _,name in ipairs({"PaintDropBalance","Settings","PaintingOptions","LobbyShortcuts","PuzzleGallery"}) do
			addProtected(protected,hud,name)
		end
		addProtected(protected,menu,"LobbyPlay")

		local candidates={}
		for gui,entry in pairs(labels) do
			if entry.profile~=profile then
				entry.profile=profile
				entry.width,entry.height,entry.range=Layout.labelMetrics(profile,entry.baseWidth,entry.baseHeight,entry.baseDistance)
				gui.Size=UDim2.fromOffset(entry.width,entry.height)
				gui.MaxDistance=entry.range
			end
			local anchor=gui.Adornee or gui.Parent
			local eligible=false
			if anchor and anchor:IsA("BasePart") then
				local distance=(anchor.Position-camera.CFrame.Position).Magnitude
				if distance<=entry.range then
					-- AbsolutePosition and WorldToScreenPoint share the
					-- core-safe origin, including device and top-bar insets.
					local point,onScreen=camera:WorldToScreenPoint(anchor.Position)
					local rect=Layout.labelRect(point.X,point.Y,entry.width,entry.height)
					if onScreen and point.Z>0 and Layout.clearLabel(rect,width,height,protected) then
						eligible=true
						table.insert(candidates,{gui=gui,rect=rect,distance=distance})
					end
				end
			end
			if not eligible and gui.Enabled then gui.Enabled=false end
		end
		-- On touch displays give nearer landmarks priority if two labels
		-- would overlap. Desktop retains its existing billboard sizes.
		table.sort(candidates,function(a,b) return a.distance<b.distance end)
		for _,candidate in ipairs(candidates) do
			local visible=Layout.clearLabel(candidate.rect,width,height,protected)
			if candidate.gui.Enabled~=visible then candidate.gui.Enabled=visible end
			if visible and profile~="desktop" then table.insert(protected,candidate.rect) end
		end
	end)

	return function(active)
		if active==enabled then return end
		enabled=active
		if not active then hideAll() end
	end
end

return WorldLabels

-- Small original 3D samples, created only for the open product preview.
local TweenService = game:GetService("TweenService")
local Theme = require(game:GetService("ReplicatedStorage").Shared.DesignTokens)
local Preview = {}
function Preview.mount(parent,item,reduced)
	local tweens={}
	local function animate(target,info,goal)
		local tween=TweenService:Create(target,info,goal)
		table.insert(tweens,tween)
		tween:Play()
	end
	local viewport=Instance.new("ViewportFrame")
	viewport.Size,viewport.BackgroundColor3=UDim2.fromScale(1,1),item.tint:Lerp(Theme.cream,.65)
	viewport.Ambient,viewport.LightColor,viewport.LightDirection=Theme.cream,Theme.paper,Vector3.new(-1,-1,-1)
	viewport.Parent=parent
	local camera=Instance.new("Camera")
	camera.FieldOfView=36
	camera.CFrame=CFrame.lookAt(Vector3.new(6,5,9),Vector3.new(0,1,0))
	camera.Parent=viewport
	viewport.CurrentCamera=camera
	local function part(size,position,color,shape)
		local object=Instance.new("Part")
		object.Size,object.CFrame,object.Color=size,position,color
		object.Shape,object.Anchored=shape or Enum.PartType.Block,true
		object.CanCollide,object.CanTouch,object.CanQuery=false,false,false
		object.Material,object.Parent=Enum.Material.SmoothPlastic,viewport
		return object
	end
	local base=part(Vector3.new(.35,5,5),CFrame.new(0,-.25,0)*CFrame.Angles(0,0,math.pi/2),Theme.cream,Enum.PartType.Cylinder)
	if item.category=="Painting effects" or item.category=="Victory effects" then
		local tile=part(Vector3.new(2,.25,2),CFrame.new(0,.12,0),item.tint)
		local sparks={}
		for i=1,9 do
			local angle=i*math.pi*2/9
			local start=CFrame.new(math.cos(angle)*.3,.5,math.sin(angle)*.3)
			local finish=CFrame.new(math.cos(angle)*2,.7+i*.14,math.sin(angle)*2)
			local sparkle=part(Vector3.new(.19,.19,.19),if reduced then finish else start,if i%3==0 then Theme.gold else item.tint,Enum.PartType.Ball)
			table.insert(sparks,{sparkle,start,finish})
		end
		if not reduced then
			animate(tile,TweenInfo.new(.6,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{CFrame=CFrame.new(0,.34,0)})
			for i,v in ipairs(sparks) do
				animate(v[1],TweenInfo.new(.9,Enum.EasingStyle.Quad,Enum.EasingDirection.Out,-1,true,i*.06),{CFrame=v[3]})
			end
		end
	elseif item.category=="Player trails" or item.category=="Brush skins" or item.category=="Companions" then
		-- Neutral sample avatar, no character assets/network requests.
		part(Vector3.new(1.2,1.2,.65),CFrame.new(0,1.55,0),Theme.lavender)
		part(Vector3.new(.85,.85,.85),CFrame.new(0,2.55,0),Theme.cream,Enum.PartType.Ball)
		for _,side in ipairs({-1,1}) do
			part(Vector3.new(.43,1.1,.48),CFrame.new(side*.32,.55,0),Theme.ink)
			part(Vector3.new(.35,1,.4),CFrame.new(side*.8,1.62,0),Theme.lavender)
		end
		if item.category=="Player trails" then
			for i=1,12 do
				local angle=i*.37
				local ribbon=part(Vector3.new(.4,.10,.25),CFrame.new(math.cos(angle)*1.7,.35+i*.13,math.sin(angle)*1.7)*CFrame.Angles(0,-angle,0),item.tint)
				ribbon.Transparency=i*.035
			end
		elseif item.category=="Brush skins" then
			local brush=CFrame.new(1.15,1.4,.35)*CFrame.Angles(0,0,-.35)
			part(Vector3.new(.18,1.4,.18),brush,item.tint)
			part(Vector3.new(.48,.48,.3),brush*CFrame.new(0,.88,0),Theme.gold)
			part(Vector3.new(.46,.43,.3),brush*CFrame.new(0,1.19,0),item.tint,Enum.PartType.Ball)
		else
			part(Vector3.new(.9,.95,.75),CFrame.new(1.5,1.4,.25),item.tint,Enum.PartType.Ball)
			part(Vector3.new(.4,.35,.3),CFrame.new(1.5,1.98,.25),Theme.gold,Enum.PartType.Ball)
			for _,side in ipairs({-1,1}) do part(Vector3.new(.1,.14,.08),CFrame.new(1.5+side*.15,1.45,.59),Theme.ink,Enum.PartType.Ball) end
		end
	elseif item.category=="Environments" then
		base.Color=item.tint
		part(Vector3.new(2,.24,2),CFrame.new(0,.13,0),Theme.cream)
		for _,x in ipairs({-1.6,1.6}) do
			part(Vector3.new(.3,1.1,.3),CFrame.new(x,.6,-.8),Theme.ink)
			part(Vector3.new(1.25,1.25,1.25),CFrame.new(x,1.65,-.8),item.tint,Enum.PartType.Ball)
		end
	end
	if not reduced then
		animate(camera,TweenInfo.new(2.5,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{CFrame=CFrame.lookAt(Vector3.new(-5,4.8,10),Vector3.new(0,1,0))})
	end
	return function() for _,tween in ipairs(tweens) do tween:Cancel() end end
end
return Preview

-- One live preview per open product. Static storefront illustrations are
-- intentionally lightweight. No avatar or marketplace asset requests.
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Theme = require(Shared.DesignTokens)
local Environments = require(Shared.PaintingEnvironments)
local Preview = {}

function Preview.mount(parent,item,reduced)
	local tweens={}
	local function animate(target,info,goal)
		local tween=TweenService:Create(target,info,goal)
		table.insert(tweens,tween)
	end
	local viewport=Instance.new("ViewportFrame")
	viewport.Name="LiveCosmeticPreview"
	viewport.Size,viewport.BackgroundColor3=UDim2.fromScale(1,1),item.tint:Lerp(Theme.cream,.48)
	viewport.BorderSizePixel=0
	viewport.Ambient=Color3.fromRGB(130,128,150)
	viewport.LightColor=Color3.fromRGB(236,225,211)
	viewport.LightDirection=Vector3.new(-1,-1,-.7)
	viewport.Parent=parent
	local camera=Instance.new("Camera")
	camera.FieldOfView=35
	local avatarPreview=item.category=="Player trails" or item.category=="Brush skins" or item.category=="Companions"
	local side=if avatarPreview then -1 else 1
	camera.CFrame=CFrame.lookAt(Vector3.new(5,4.5,side*9),Vector3.new(0,1.05,0))
	camera.Parent=viewport
	viewport.CurrentCamera=camera
	local function part(size,position,color,shape)
		local object=Instance.new("Part")
		object.Size,object.CFrame,object.Color=size,position,color
		object.Shape,object.Anchored=shape or Enum.PartType.Block,true
		object.CanCollide,object.CanTouch,object.CanQuery,object.CastShadow=false,false,false,false
		object.Material,object.Parent=Enum.Material.SmoothPlastic,viewport
		return object
	end
	local function disc(radius,height,y,color)
		return part(Vector3.new(height,radius,radius),CFrame.new(0,y,0)*CFrame.Angles(0,0,math.pi/2),color,Enum.PartType.Cylinder)
	end
	local function model(base)
		for _,piece in ipairs(item.model) do
			part(Vector3.new(table.unpack(piece.size)),base*CFrame.new(table.unpack(piece.offset))*CFrame.Angles(0,0,piece.angle or 0),
				if type(piece.color)=="string" then item[piece.color] else piece.color,Enum.PartType[piece.shape or "Block"])
		end
	end
	disc(5.4,.32,-.28,item.tint:Lerp(Theme.ink,.3))
	local base=disc(5.1,.16,-.04,Theme.cream)
	if item.category=="Painting effects" or item.category=="Victory effects" then
		-- Sample the same tile pop and the exact cosmetic colors and shapes.
		for x=-1,1 do
			for z=-1,1 do
				if x~=0 or z~=0 then
					part(Vector3.new(.96,.12,.96),CFrame.new(x,.13,z),if (x+z)%2==0 then Theme.lavender else Theme.mintLight)
				end
			end
		end
		local tile=part(Vector3.new(.96,.18,.96),CFrame.new(0,.17,0),item.tint)
		local petal=item.id=="petal_effect"
		local glass=item.id=="mint_effect"
		local sparks={}
		for i=1,10 do
			local angle=i*math.pi*2/10
			local start=CFrame.new(math.cos(angle)*.12,.35,math.sin(angle)*.12)
			local radius=if glass then .95 else 1.5
			local finish=CFrame.new(math.cos(angle)*radius,.65+i*.12,math.sin(angle)*radius)*CFrame.Angles(angle*.6,angle,.7)
			local bubble=item.visual=="bubbles"
			local lantern=item.visual=="lanterns"
			local shape=if petal or bubble or lantern then Enum.PartType.Ball else Enum.PartType.Block
			local size=if petal then Vector3.new(.35,.09,.46) elseif glass then Vector3.new(.15,.43,.15) elseif bubble then Vector3.new(.32,.32,.32) elseif lantern then Vector3.new(.32,.43,.32) else Vector3.new(.19,.19,.19)
			local tint=if i%3==0 then Theme.gold else item.tint:Lerp(Theme.paper,(i%3)*.22)
			local sparkle=part(size,if reduced then finish else start,tint,shape)
			if bubble then sparkle.Transparency=.38 end
			if lantern then sparkle.Color=if i%2==0 then item.tint else item.accent end
			table.insert(sparks,{sparkle,start,finish})
		end
		if not reduced then
			animate(tile,TweenInfo.new(.5,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{CFrame=CFrame.new(0,.34,0)})
			for i,v in ipairs(sparks) do
				animate(v[1],TweenInfo.new(.85,Enum.EasingStyle.Quad,Enum.EasingDirection.Out,-1,true,i*.045),{CFrame=v[3]})
			end
		end
	elseif item.category=="Player trails" or item.category=="Brush skins" or item.category=="Companions" then
		-- A neutral sample artist with a readable silhouette and real cosmetic
		-- proportions. Keep the neutral model distinct from the featured item.
		local shirt=Color3.fromRGB(99,89,150)
		local skin=Color3.fromRGB(246,210,175)
		part(Vector3.new(1.08,1.12,.63),CFrame.new(0,1.55,0),shirt)
		part(Vector3.new(.79,.83,.79),CFrame.new(0,2.5,0),skin,Enum.PartType.Ball)
		part(Vector3.new(.85,.35,.81),CFrame.new(0,2.79,.04),Theme.ink,Enum.PartType.Ball)
		for _,side in ipairs({-1,1}) do
			part(Vector3.new(.42,1.05,.47),CFrame.new(side*.31,.55,0),Theme.ink)
			part(Vector3.new(.43,.23,.68),CFrame.new(side*.31,.17,-.08),Theme.cream)
			part(Vector3.new(.35,.88,.38),CFrame.new(side*.77,1.58,0)*CFrame.Angles(0,0,-side*.15),shirt)
			part(Vector3.new(.28,.29,.3),CFrame.new(side*.84,1.07,0),skin,Enum.PartType.Ball)
			part(Vector3.new(.075,.115,.045),CFrame.new(side*.16,2.5,-.37),Theme.ink,Enum.PartType.Ball)
		end
		if item.category=="Player trails" then
			-- A single continuous curved ribbon, matching the equipped trail
			-- rather than isolated blocks. Taper and fade along its length.
			local function point(t)
				return Vector3.new(math.sin(t*math.pi*1.45)*1.8,.55+t*.65,-1.65+2.5*t)
			end
			local segments=if item.visual=="twinRibbon" then 12 else 16
			for i=0,segments-1 do
				local t=i/segments
				local a,b=point(t),point((i+1)/segments)
				local ribbon=part(Vector3.new(.10,.57-t*.288,(b-a).Magnitude+.06),CFrame.lookAt((a+b)/2,b),item.tint)
				ribbon.Transparency=.12+t*.56
				if item.visual=="twinRibbon" then
					ribbon.Color=item.tint:Lerp(item.accent,t)
					local offset=Vector3.new(.22,-.24,.12)
					local secondary=part(Vector3.new(.08,.25-t*.128,(b-a).Magnitude+.06),CFrame.lookAt((a+b)/2+offset,b+offset),item.accent:Lerp(item.tint,t))
					secondary.Transparency=ribbon.Transparency
				end
			end
			local light=part(Vector3.new(.12,.12,.12),CFrame.new(point(.35)),Theme.goldLight,Enum.PartType.Ball)
			if not reduced then animate(light,TweenInfo.new(.85,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{CFrame=CFrame.new(point(.80)),Transparency=.55}) end
		elseif item.category=="Brush skins" then
			local brush=CFrame.new(1.14,1.45,-.05)*CFrame.Angles(0,0,-.42)
			if item.model then
				model(brush)
			else
				part(Vector3.new(.18,1.15,.18),brush,item.tint)
				part(Vector3.new(.43,.42,.25),brush*CFrame.new(0,.73,0),Theme.gold)
				part(Vector3.new(.39,.35,.24),brush*CFrame.new(0,.97,0),item.tint,Enum.PartType.Ball)
			end
		else
			if item.model then
				model(CFrame.new(1.42,1.38,-.35))
			else
				local companion=part(Vector3.new(.8,.85,.66),CFrame.new(1.42,1.38,-.35),item.tint,Enum.PartType.Ball)
				part(Vector3.new(.4,.35,.3),companion.CFrame*CFrame.new(0,.5,0),Theme.gold,Enum.PartType.Ball)
				for _,side in ipairs({-1,1}) do
					part(Vector3.new(.10,.14,.08),companion.CFrame*CFrame.new(side*.15,.05,-.31),Theme.ink,Enum.PartType.Ball)
				end
			end
		end
	elseif item.category=="Environments" then
		local _,theme=Environments.resolve(item.id,false)
		base.Color=theme.ground
		part(Vector3.new(2.8,.18,2.55),CFrame.new(0,.16,0),theme.frame)
		for x=-1,1 do
			for z=-1,1 do
				part(Vector3.new(.75,.10,.75),CFrame.new(x*.8,.30,z*.8),if (x+z)%2==0 then theme.stone else theme.accent)
			end
		end
		for _,x in ipairs({-1.9,1.9}) do
			part(Vector3.new(.85,.2,.85),CFrame.new(x,.12,-1.25),theme.stone)
			part(Vector3.new(.25,1.15,.25),CFrame.new(x,.7,-1.25),Color3.fromRGB(168,123,104))
			part(Vector3.new(1.05,.9,1),CFrame.new(x,1.52,-1.25),theme.foliage,Enum.PartType.Ball)
			part(Vector3.new(.68,.65,.68),CFrame.new(x-.25,1.8,-1.3),theme.bloom,Enum.PartType.Ball)
			part(Vector3.new(.7,.16,.4),CFrame.new(x,.32,.85),theme.accent)
		end
	end
	if not reduced then
		animate(camera,TweenInfo.new(3.2,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{CFrame=CFrame.lookAt(Vector3.new(-4,4.3,side*9.5),Vector3.new(0,1.05,0))})
	end
	for _,tween in ipairs(tweens) do tween:Play() end
	return function() for _,tween in ipairs(tweens) do tween:Cancel() end end
end
return Preview

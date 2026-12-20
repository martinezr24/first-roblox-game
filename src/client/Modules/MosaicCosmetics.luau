local Players = game:GetService("Players")
local Shop = require(game:GetService("ReplicatedStorage").Shared.ShopCatalog)
local Cosmetics = {}
function Cosmetics.new()
	local enabled = true
	local visuals, watchers = {}, {}
	local function clear(player)
		for _, object in ipairs(visuals[player] or {}) do object:Destroy() end
		visuals[player] = nil
	end
	local function refresh(player)
		clear(player)
		local item = Shop.get(player:GetAttribute("MosaicPlayertrails"))
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if not enabled or not root then return end
		local objects = {}
		visuals[player] = objects
		local function remember(object) table.insert(objects,object) return object end
		if item then
			local top = remember(Instance.new("Attachment"))
			top.Position,top.Parent = Vector3.new(0,.25,.6),root
			local bottom = remember(Instance.new("Attachment"))
			bottom.Position,bottom.Parent = Vector3.new(0,-.65,.6),root
			local trail = remember(Instance.new("Trail"))
			trail.Attachment0,trail.Attachment1 = top,bottom
			trail.Color,trail.Lifetime = ColorSequence.new(item.tint),.36
			trail.Transparency = NumberSequence.new(.35,1)
			trail.LightEmission,trail.MinLength,trail.Parent = .1,.15,root
		end
		local function ornament(size, offset, tint, shape)
			local part = remember(Instance.new("Part"))
			part.Size, part.CFrame, part.Color, part.Shape = size, root.CFrame * offset, tint, shape
			part.Massless,part.CanCollide,part.CanTouch,part.CanQuery,part.CastShadow = true,false,false,false,false
			part.Parent = root
			local weld = Instance.new("WeldConstraint")
			weld.Part0,weld.Part1,weld.Parent = root,part,part
		end
		local brush = Shop.get(player:GetAttribute("MosaicBrushskins"))
		if brush then
			local base = CFrame.new(1.12,.15,.65) * CFrame.Angles(0,0,-.42)
			ornament(Vector3.new(.16,1.15,.16),base,brush.tint,Enum.PartType.Block)
			ornament(Vector3.new(.4,.42,.23),base*CFrame.new(0,.73,0),Color3.fromRGB(248,219,164),Enum.PartType.Block)
			ornament(Vector3.new(.38,.35,.21),base*CFrame.new(0,.97,0),brush.tint,Enum.PartType.Ball)
		end
		local companion = Shop.get(player:GetAttribute("MosaicCompanions"))
		if companion then
			local base = CFrame.new(2.1,1.3,.8)
			ornament(Vector3.new(.8,.85,.66),base,companion.tint,Enum.PartType.Ball)
			ornament(Vector3.new(.4,.35,.3),base*CFrame.new(0,.5,0),Color3.fromRGB(255,225,164),Enum.PartType.Ball)
			for _,side in ipairs({-1,1}) do
				ornament(Vector3.new(.1,.14,.08),base*CFrame.new(side*.15,.05,-.31),Color3.fromRGB(61,52,66),Enum.PartType.Ball)
			end
		end
	end
	local function connect(player)
		if watchers[player] then return end
		watchers[player] = {
			player.CharacterAdded:Connect(function(character)
				if character:WaitForChild("HumanoidRootPart",10) and character == player.Character then refresh(player) end
			end),
			player.CharacterRemoving:Connect(function() clear(player) end),
		}
		for _, attribute in ipairs({"MosaicPlayertrails","MosaicBrushskins","MosaicCompanions"}) do
			table.insert(watchers[player],player:GetAttributeChangedSignal(attribute):Connect(function() refresh(player) end))
		end
		refresh(player)
	end
	Players.PlayerAdded:Connect(connect)
	Players.PlayerRemoving:Connect(function(player)
		clear(player)
		for _, connection in ipairs(watchers[player] or {}) do connection:Disconnect() end
		watchers[player] = nil
	end)
	for _, player in ipairs(Players:GetPlayers()) do connect(player) end
	return function(active)
		if enabled == active then return end
		enabled = active
		for _, player in ipairs(Players:GetPlayers()) do refresh(player) end
	end
end
return Cosmetics

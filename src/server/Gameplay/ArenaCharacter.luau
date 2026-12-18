local Character = {}

function Character.seatPosition(center, index, count)
	return center + Vector3.new((index - (count + 1) / 2) * 8, 0, 0)
end

function Character.move(player, position)
	local model = player.Character
	local root = model and model:FindFirstChild("HumanoidRootPart")
	if not root then return end
	model:PivotTo(CFrame.lookAt(position, position + Vector3.new(0, 0, -1)))
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
end

return Character

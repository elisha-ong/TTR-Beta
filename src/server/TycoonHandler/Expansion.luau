local Expansion = {}

local function makePart(parent, name, size, pose, color)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = pose
	part.Color = color
	part.Anchored = true
	part.Parent = parent
	return part
end

function Expansion.FindHouseSite(template)
	local blocked = template.Plots:GetChildren()
	local spawn = template:FindFirstChild("PlayerSpawn")
	if spawn then table.insert(blocked, spawn) end
	for z = -template.Size.Z / 2 + 8, template.Size.Z / 2 - 8, 6 do
		for x = -template.Size.X / 2 + 8, template.Size.X / 2 - 8, 6 do
			local clear = true
			for _, part in blocked do
				if not part:IsA("BasePart") then continue end
				local localPose = template.CFrame:ToObjectSpace(part.CFrame)
				local halfX = (math.abs(localPose.RightVector.X) * part.Size.X + math.abs(localPose.LookVector.X) * part.Size.Z) / 2
				local halfZ = (math.abs(localPose.RightVector.Z) * part.Size.X + math.abs(localPose.LookVector.Z) * part.Size.Z) / 2
				if math.abs(x - localPose.X) < halfX + 7 and math.abs(z - localPose.Z) < halfZ + 7 then
					clear = false
					break
				end
			end
			if clear then return template.CFrame * CFrame.new(x, template.Size.Y / 2, z) end
		end
	end
end

function Expansion.MakeButton(templateButton, name, pose, cost, item, location)
	local model = templateButton:Clone()
	model.Name = string.format("%s: %d", name, cost)
	local head = model.Head
	head:SetAttribute("ItemCost", cost)
	head:SetAttribute("ItemUnlock", item)
	head:SetAttribute("Location", location)
	head:SetAttribute("Upgradeable", location ~= nil)
	head:SetAttribute("MaxUpgrade", if location then 4 else nil)
	model:PivotTo(pose * head.CFrame:ToObjectSpace(model:GetPivot()))
	return model
end

function Expansion.MakeHouse(site)
	local model = Instance.new("Model")
	model.Name = "House"
	model.WorldPivot = site
	local wall = Color3.fromRGB(242, 203, 146)
	local trim = Color3.fromRGB(109, 66, 47)
	local roof = Color3.fromRGB(143, 67, 46)
	local glass = Color3.fromRGB(158, 208, 208)
	makePart(model, "Foundation", Vector3.new(11, 1, 9), site * CFrame.new(0, 0.5, 0), trim)
	makePart(model, "Walls", Vector3.new(10, 6, 8), site * CFrame.new(0, 4, 0), wall)
	for floor = 1, 4 do
		makePart(model, "Gable", Vector3.new(10 - floor * 1.9, 0.5, 8),
			site * CFrame.new(0, 6.75 + floor * 0.5, 0), wall)
	end
	makePart(model, "Door", Vector3.new(2.5, 4, 0.25), site * CFrame.new(0, 3, -4.1), trim)
	for _, side in { -1, 1 } do
		makePart(model, "Roof", Vector3.new(6, 0.7, 9), site * CFrame.new(side * 2.6, 8, 0)
			* CFrame.Angles(0, 0, math.rad(-side * 28)), roof)
		makePart(model, "Window", Vector3.new(2, 2, 0.28), site * CFrame.new(side * 3.1, 4.2, -4.1), trim)
		makePart(model, "Glass", Vector3.new(1.5, 1.5, 0.3), site * CFrame.new(side * 3.1, 4.2, -4.15), glass)
	end
	makePart(model, "Step", Vector3.new(3.5, 0.5, 1.4), site * CFrame.new(0, 0.25, -4.7), trim)
	return model
end

return Expansion

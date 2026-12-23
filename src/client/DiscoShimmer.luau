local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DiscoShimmer = {}
local silver = Color3.fromRGB(242, 246, 252)
local bodySilver = Color3.fromRGB(238, 242, 250)
local glowDuration = 6
local colors = {
	Color3.fromRGB(232, 204, 249),
	Color3.fromRGB(183, 238, 226),
	Color3.fromRGB(252, 227, 172),
}

function DiscoShimmer.attach(pot, parent)
	-- Also polish the original mesh when the tiled visual is unavailable.
	pot.Material = Enum.Material.Metal
	pot.Reflectance = 0.18

	local template = ReplicatedStorage:FindFirstChild("DiscoShimmer")
	local function findMesh(node)
		if not node then return end
		if node:IsA("MeshPart") then return node end
		return node:FindFirstChildWhichIsA("MeshPart", true)
	end
	local body = findMesh(template and template:FindFirstChild("Disco"))
	if not body then return end

	local folder = Instance.new("Folder")
	folder.Name = "DiscoShimmerVisual"
	local parts, tiles = {}, {}
	local function addPart(source, tileIndex)
		local clone = source:Clone()
		clone.Anchored = true
		clone.CanCollide = false
		clone.CanTouch = false
		clone.CanQuery = false
		clone.CastShadow = false
		clone.Material = Enum.Material.Metal
		clone.Reflectance = if tileIndex then 0.52 else 0.18
		if tileIndex then
			local appearance = clone:FindFirstChildWhichIsA("SurfaceAppearance")
			if appearance then appearance:Destroy() end
			clone.TextureID = ""
			clone.Color = silver
			table.insert(tiles, clone)
		else
			clone.Color = bodySilver
		end
		clone.Parent = folder
		table.insert(parts, {
			part = clone,
			rest = body.CFrame:ToObjectSpace(source.CFrame),
			size = source.Size,
		})
	end

	addPart(body)
	for _, node in template:GetChildren() do
		local tileIndex = tonumber(node.Name:match("^ShimmerTile_(%d+)$") or node.Name:match("^ShimmerTile_(%d+)_Node$"))
		local part = tileIndex and findMesh(node)
		if part then addPart(part, tileIndex) end
	end
	if #parts == 1 then
		folder:Destroy()
		return
	end

	local initialTransparency = pot.LocalTransparencyModifier
	local random = Random.new()
	local activeTile, previousIndex, targetColor, startedAt, nextGlowAt
	local previousPose, previousSize, previousAngle
	local visual = {}
	function visual:update(animate, angle)
		local pose, size = pot.CFrame, pot.Size
		angle = angle or 0
		local geometryChanged = pose ~= previousPose or size ~= previousSize or angle ~= previousAngle
		local available = size / body.Size
		local scale = math.min(available.X, available.Y, available.Z)
		local basePose = pose * CFrame.Angles(0, angle, 0) * CFrame.new(0, (body.Size.Y * scale - size.Y) / 2, 0)
		for _, entry in parts do
			if geometryChanged then
				entry.part.Size = entry.size * scale
				entry.part.CFrame = basePose * CFrame.new(entry.rest.Position * scale) * entry.rest.Rotation
			end
		end
		previousPose, previousSize, previousAngle = pose, size, angle

		if not animate then
			if activeTile then activeTile.Color = silver end
			activeTile, nextGlowAt = nil, nil
			return
		end

		local now = workspace:GetServerTimeNow()
		nextGlowAt = nextGlowAt or now + random:NextNumber(0.25, 1.5)
		if activeTile then
			local progress = math.clamp((now - startedAt) / glowDuration, 0, 1)
			local strength = (1 - math.cos(progress * 2 * math.pi)) / 2
			activeTile.Color = silver:Lerp(targetColor, strength)
			if progress >= 1 then
				activeTile = nil
				nextGlowAt = now + random:NextNumber(0.6, 2.2)
			end
		elseif now >= nextGlowAt then
			local index
			if previousIndex and #tiles > 1 then
				index = random:NextInteger(1, #tiles - 1)
				if index >= previousIndex then index += 1 end
			else
				index = random:NextInteger(1, #tiles)
			end
			previousIndex = index
			activeTile = tiles[index]
			targetColor = colors[random:NextInteger(1, #colors)]
			startedAt = now
		end
	end

	function visual:destroy()
		folder:Destroy()
		if pot.Parent then pot.LocalTransparencyModifier = initialTransparency end
	end

	visual:update(false)
	folder.Parent = parent
	pot.LocalTransparencyModifier = 1
	return visual
end

return DiscoShimmer

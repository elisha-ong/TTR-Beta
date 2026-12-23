local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local template = ReplicatedStorage:WaitForChild("Teapots"):WaitForChild("StarPot")
local templateStar = template:WaitForChild("Star")
local restPose = template.CFrame:ToObjectSpace(templateStar.CFrame)
local templateSize = template.Size
local starSize = templateStar.Size
local secondsPerTurn = 12
local teapots = {}
local renderConnection

local function updateStars()
	local now = workspace:GetServerTimeNow()
	local angle = (now % secondsPerTurn) / secondsPerTurn * 2 * math.pi
	for teapot in teapots do
		local star = teapot:FindFirstChild("Star")
		if star and star:IsA("BasePart") then
			local scale = teapot.Size / templateSize
			local size = starSize * math.min(scale.X, scale.Y, scale.Z)
			if (star.Size - size).Magnitude > 0.001 then star.Size = size end
			star.CFrame = teapot.CFrame * CFrame.new(restPose.Position * scale)
				* CFrame.Angles(0, angle, 0) * restPose.Rotation
		end
	end
end

local function addTeapot(instance)
	if not instance:IsA("BasePart") or instance.Name ~= "StarPot" then return end
	teapots[instance] = true
	if not renderConnection then
		renderConnection = RunService.RenderStepped:Connect(updateStars)
	end
end

CollectionService:GetInstanceAddedSignal("Teapot"):Connect(addTeapot)
CollectionService:GetInstanceRemovedSignal("Teapot"):Connect(function(instance)
	teapots[instance] = nil
	if renderConnection and not next(teapots) then
		renderConnection:Disconnect()
		renderConnection = nil
	end
end)
for _, instance in CollectionService:GetTagged("Teapot") do addTeapot(instance) end

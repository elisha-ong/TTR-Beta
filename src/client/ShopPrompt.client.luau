local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local function attachCloseButton(frame)
	local screen = frame.Parent
	if not frame:IsA("Frame") or not frame:FindFirstChildWhichIsA("ScrollingFrame") or not screen
		or not screen:IsA("ScreenGui") or screen.Name ~= "ShopGui" or screen.Parent ~= playerGui then
		return
	end
	if frame:FindFirstChild("CloseShop") then return end

	local closeButton = Instance.new("TextButton")
	closeButton.Name = "CloseShop"
	closeButton.AnchorPoint = Vector2.new(1, 0)
	closeButton.Position = UDim2.new(1, -6, 0, 4)
	closeButton.Size = UDim2.fromOffset(36, 32)
	closeButton.BackgroundColor3 = Color3.fromRGB(70, 70, 70)
	closeButton.BorderSizePixel = 0
	closeButton.Text = "×"
	closeButton.TextColor3 = Color3.new(1, 1, 1)
	closeButton.TextSize = 24
	closeButton.Font = Enum.Font.SourceSansBold
	closeButton.Parent = frame
	closeButton.Activated:Connect(function()
		frame.Visible = false
	end)
end

local function hideLegacyToggle(instance)
	local parent = instance.Parent
	if instance:IsA("TextButton") and instance.Text == "Toggle Shop"
		and parent and parent:IsA("ScreenGui") and parent.Name == "ShopGui" then
		instance.Visible = false
	end
end

playerGui.DescendantAdded:Connect(function(instance)
	hideLegacyToggle(instance)
	if instance:IsA("ScrollingFrame") then
		attachCloseButton(instance.Parent)
	end
end)
for _, screen in playerGui:GetChildren() do
	if screen.Name == "ShopGui" then
		for _, child in screen:GetChildren() do
			hideLegacyToggle(child)
			attachCloseButton(child)
		end
	end
end

ProximityPromptService.PromptTriggered:Connect(function(prompt, triggeringPlayer)
	if triggeringPlayer and triggeringPlayer ~= player then return end
	local attachment = prompt.Parent
	if not attachment or not attachment:IsA("Attachment") then return end

	-- Walk the actual prompt's ancestors, even if there are multiple Shop instances.
	local shopkeeper = attachment:FindFirstAncestor("Soccerplayer25")
	if not shopkeeper or not shopkeeper:FindFirstAncestor("Shop") then return end

	for _, screen in playerGui:GetChildren() do
		if not screen:IsA("ScreenGui") or screen.Name ~= "ShopGui" or not screen.Enabled then continue end
		for _, frame in screen:GetChildren() do
			if frame:IsA("Frame") and frame:FindFirstChildWhichIsA("ScrollingFrame") then
				attachCloseButton(frame)
				frame.Visible = not frame.Visible
				return
			end
		end
	end
end)

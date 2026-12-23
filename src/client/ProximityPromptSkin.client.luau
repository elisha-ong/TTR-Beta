local Players = game:GetService("Players")
local Prompts = game:GetService("ProximityPromptService")
local TweenService = game:GetService("TweenService")
local Input = game:GetService("UserInputService")

local assets = require(script.Parent.ProximityPromptAssets)
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local visible = {}

local ink = Color3.fromRGB(53, 28, 19)
local wood = Color3.fromRGB(151, 78, 44)
local cream = Color3.fromRGB(255, 229, 178)
local moss = Color3.fromRGB(155, 191, 47)
local promptWidth = 208
local promptHeight = 76
local promptScale = 0.62
-- Horizontal bounds of the cream compartment in the divider artwork.
local keycapLeftEdge = 16.5
local dividerLeftEdge = 75.5
local keycapCenter = Vector2.new((keycapLeftEdge + dividerLeftEdge) / 2, 38)
local keycapSize = 44
-- Align the visible glyph to the cream face in each sprite.
local idleFaceCenter = keycapCenter + Vector2.new(1.5, -1.8)
local holdFaceCenter = keycapCenter + Vector2.new(1.5, -2)

local function block(parent, x, y, width, height, color, layer)
	local part = Instance.new("Frame")
	part.Position = UDim2.fromOffset(x, y)
	part.Size = UDim2.fromOffset(width, height)
	part.BackgroundColor3 = color
	part.BorderSizePixel = 0
	part.ZIndex = layer
	part.Parent = parent
	return part
end

local function art(parent, id, x, y, width, height, layer)
	if id == "" then return end
	local image = Instance.new("ImageLabel")
	image.BackgroundTransparency = 1
	image.Position = UDim2.fromOffset(x, y)
	image.Size = UDim2.fromOffset(width, height)
	image.ResampleMode = Enum.ResamplerMode.Pixelated
	image.Image = "rbxassetid://" .. id
	image.ZIndex = layer
	image.Parent = parent
	return image
end

local function makeHoldKeycap(panel)
	local size = keycapSize
	local half = size / 2
	local ring = block(panel, keycapCenter.X - half, keycapCenter.Y - half, size, size, ink, 5)
	ring.BackgroundTransparency = 1
	ring.Visible = false
	local track = art(ring, assets.HoldKeycap, 0, 0, size, size, 5)
	track.ImageColor3 = Color3.fromRGB(151, 119, 85)
	local faceInset = 9
	local faceSize = size - faceInset * 2
	local center = block(ring, faceInset, faceInset, faceSize, faceSize, cream, 6)
	center.BackgroundTransparency = 1
	center.ClipsDescendants = true
	art(center, assets.HoldKeycap, -faceInset, -faceInset, size, size, 6)
	local quadrants = {
		{half, 0, 1, 0},
		{half, half, 0, 1},
		{0, half, -1, 0},
		{0, 0, 0, -1},
	}
	local clips = {}
	for index = 1, #quadrants do
		local clip = block(ring, 0, 0, 0, 0, ink, 5)
		clip.BackgroundTransparency = 1
		clip.ClipsDescendants = true
		local image = art(clip, assets.ProgressRing, 0, 0, size, size, 6)
		clips[index] = { clip, image }
	end

	local progress = Instance.new("NumberValue")
	progress.Parent = ring
	local function update()
		for index, quadrant in quadrants do
			local x, y, dx, dy = table.unpack(quadrant)
			local extent = half * math.clamp(progress.Value * 4 - (index - 1), 0, 1)
			if dx < 0 then x += half - extent end
			if dy < 0 then y += half - extent end
			local clip, image = table.unpack(clips[index])
			clip.Visible = extent > 0
			clip.Position = UDim2.fromOffset(x, y)
			clip.Size = UDim2.fromOffset(if dx == 0 then half else extent, if dy == 0 then half else extent)
			image.Position = UDim2.fromOffset(-x, -y)
		end
	end
	progress.Changed:Connect(update)
	update()
	return progress, ring
end

local function label(parent, x, y, width, height, maxSize, alignment)
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.Position = UDim2.fromOffset(x, y)
	text.Size = UDim2.fromOffset(width, height)
	text.Font = Enum.Font.Arcade
	text.TextColor3 = ink
	text.TextXAlignment = alignment
	text.TextScaled = true
	text.ZIndex = 6
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = maxSize
	limit.Parent = text
	text.Parent = parent
	return text
end

local function steppedBox(parent, x, y, w, h, color, layer)
	block(parent, x + 4, y, w - 8, h, color, layer)
	block(parent, x, y + 4, w, h - 8, color, layer)
end

local function hide(prompt)
	local close = visible[prompt]
	if close then close() end
end

local function getPromptKind(prompt)
	local anchor = prompt.Parent
	if not anchor or not prompt:IsDescendantOf(workspace) then return end
	local shopkeeper = anchor:FindFirstAncestor("Soccerplayer25")
	if shopkeeper and shopkeeper:FindFirstAncestor("Shop") then return "Shop" end
	if anchor.Name == "HarvestPromptAnchor" then return "Harvest" end
	if prompt.ObjectText == "Portal" or prompt.ActionText == "Travel"
		or anchor.Name == "Portal" or anchor:FindFirstAncestor("Portal") then
		return "Portal"
	end
end

local function getAdornee(prompt)
	local anchor = prompt.Parent
	if anchor:IsA("Model") then
		anchor = anchor.PrimaryPart or anchor:FindFirstChildWhichIsA("BasePart", true)
	end
	if anchor and (anchor:IsA("BasePart") or anchor:IsA("Attachment")) then return anchor end
end

local function show(prompt, inputType)
	local kind = getPromptKind(prompt)
	if not kind then return end
	local anchor = getAdornee(prompt)
	if not anchor then return end
	hide(prompt)
	prompt.Style = Enum.ProximityPromptStyle.Custom

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "TeapotProximityPrompt"
	billboard.Adornee = anchor
	billboard.AlwaysOnTop = true
	billboard.Active = true
	billboard.ResetOnSpawn = false
	billboard.Size = UDim2.fromOffset(math.ceil(promptWidth * promptScale), math.ceil(promptHeight * promptScale))
	billboard.SizeOffset = Vector2.new(0, 0.45)

	local connections = {}
	local displayAnchor
	local teapot = anchor.Parent
	local field = teapot and teapot.Parent
	if kind == "Harvest" and anchor:IsA("Attachment") and teapot and teapot:IsA("BasePart")
		and field and field:IsA("BasePart") then
		-- Keep the billboard on the field while the pot moves. The native
		-- attachment still controls interaction range and hold events.
		local restPose = field.CFrame:ToObjectSpace(teapot.CFrame)
		displayAnchor = Instance.new("Attachment")
		displayAnchor.Name = "HarvestPromptDisplay"
		displayAnchor.Position = restPose:PointToWorldSpace(anchor.Position)
		displayAnchor.Parent = field
		billboard.Adornee = displayAnchor
		table.insert(connections, anchor:GetPropertyChangedSignal("Position"):Connect(function()
			displayAnchor.Position = restPose:PointToWorldSpace(anchor.Position)
		end))
	end

	local panel = Instance.new("Frame")
	panel.BackgroundTransparency = 1
	panel.Size = UDim2.fromOffset(promptWidth, promptHeight)
	panel.Parent = billboard
	local scale = Instance.new("UIScale")
	scale.Scale = promptScale
	scale.Parent = panel

	if not art(panel, assets.Panel, 0, 0, promptWidth, promptHeight, 1) then
		steppedBox(panel, 0, 0, promptWidth, promptHeight, ink, 1)
		steppedBox(panel, 3, 3, 202, 70, wood, 2)
		steppedBox(panel, 7, 7, 194, 62, cream, 3)
		for _, x in {4, 190} do
			for _, y in {4, 60} do
				steppedBox(panel, x, y, 14, 12, moss, 4)
			end
		end
		block(panel, 76, 22, 2, 37, wood, 4)
	end

	local touch = inputType == Enum.ProximityPromptInputType.Touch
	local gamepad = inputType == Enum.ProximityPromptInputType.Gamepad
	local hold = prompt.HoldDuration > 0
	local touchArt = touch and art(panel, assets.Touch, keycapCenter.X - 10, keycapCenter.Y - 13, 20, 26, 7)
	local idleKeycap
	local keyGlyph
	if not touchArt then
		local capSize = keycapSize
		local capX, capY = keycapCenter.X - capSize / 2, keycapCenter.Y - capSize / 2
		idleKeycap = art(panel, assets.Keycap, capX, capY, capSize, capSize, 6)
		if not idleKeycap then
			steppedBox(panel, capX, capY, capSize, capSize, ink, 4)
			steppedBox(panel, capX + 3, capY + 3, capSize - 6, capSize - 7, wood, 5)
			block(panel, capX + 6, capY + 6, capSize - 12, capSize - 14, cream, 5)
		end
		local code = if gamepad then prompt.GamepadKeyCode else prompt.KeyboardKeyCode
		local key = Input:GetStringForKeyCode(code)
		if key == "" then key = code.Name:gsub("^Button", "") end
		if not touch and not gamepad and key == "E" then
			keyGlyph = block(panel, idleFaceCenter.X, idleFaceCenter.Y, 10, 14, ink, 7)
			keyGlyph.AnchorPoint = Vector2.new(0.5, 0.5)
			keyGlyph.BackgroundTransparency = 1
			block(keyGlyph, 0, 0, 2, 14, ink, 7)
			block(keyGlyph, 2, 0, 8, 2, ink, 7)
			block(keyGlyph, 2, 6, 6, 2, ink, 7)
			block(keyGlyph, 2, 12, 8, 2, ink, 7)
		else
			local keyLabel = label(panel, capX + 3, capY + 2, capSize - 6, capSize - 6,
				if touch then 13 elseif hold then 17 else 21, Enum.TextXAlignment.Center)
			keyLabel.ZIndex = 7
			keyLabel.Text = if touch then "Tap" else key
		end
	end

	if kind == "Harvest" or kind == "Shop" then
		local action = label(panel, 83, 23, 108, 30, 17, Enum.TextXAlignment.Center)
		action.TextYAlignment = Enum.TextYAlignment.Center
		action.Text = if kind == "Shop" then "Shop" else prompt.ActionText
	else
		local title = label(panel, 86, 15, 104, 20, 17, Enum.TextXAlignment.Left)
		title.Text = if prompt.ObjectText ~= "" then prompt.ObjectText else kind
		local action = label(panel, 86, 35, 104, 18, 14, Enum.TextXAlignment.Left)
		action.Text = prompt.ActionText
	end
	local progress, holdKeycap
	if hold and assets.HoldKeycap ~= "" then
		progress, holdKeycap = makeHoldKeycap(panel)
	end

	local tween
	local pointer
	local function endPointer()
		if not pointer then return end
		pointer = nil
		prompt:InputHoldEnd()
	end
	local function resetProgress()
		if tween then
			tween:Cancel()
			tween = nil
		end
		if progress then
			progress.Value = 0
			holdKeycap.Visible = false
			if idleKeycap then idleKeycap.Visible = true end
			if keyGlyph then keyGlyph.Position = UDim2.fromOffset(idleFaceCenter.X, idleFaceCenter.Y) end
		end
	end

	visible[prompt] = function()
		visible[prompt] = nil
		for _, connection in connections do connection:Disconnect() end
		endPointer()
		resetProgress()
		billboard:Destroy()
		if displayAnchor then displayAnchor:Destroy() end
	end
	table.insert(connections, prompt.Destroying:Connect(function() hide(prompt) end))
	if progress then
		table.insert(connections, prompt.PromptButtonHoldBegan:Connect(function(who)
			if who ~= player then return end
			resetProgress()
			holdKeycap.Visible = true
			if idleKeycap then idleKeycap.Visible = false end
			if keyGlyph then keyGlyph.Position = UDim2.fromOffset(holdFaceCenter.X, holdFaceCenter.Y) end
			tween = TweenService:Create(progress, TweenInfo.new(prompt.HoldDuration, Enum.EasingStyle.Linear), {
				Value = 1,
			})
			tween:Play()
		end))
		table.insert(connections, prompt.PromptButtonHoldEnded:Connect(function(who)
			if who == player then resetProgress() end
		end))
	end
	if touch or prompt.ClickablePrompt then
		local button = Instance.new("TextButton")
		button.Text = ""
		button.BackgroundTransparency = 1
		button.Size = UDim2.fromScale(1, 1)
		button.ZIndex = 8
		button.Selectable = false
		button.Parent = panel
		table.insert(connections, button.InputBegan:Connect(function(input)
			if pointer then return end
			if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
				pointer = input
				prompt:InputHoldBegin()
			end
		end))
		table.insert(connections, Input.InputEnded:Connect(function(input)
			if input == pointer then endPointer() end
		end))
	end
	billboard.Parent = playerGui
end

Prompts.PromptShown:Connect(show)
Prompts.PromptHidden:Connect(hide)

local function applyStyle(instance)
	if instance:IsA("ProximityPrompt") and getPromptKind(instance) and getAdornee(instance) then
		instance.Style = Enum.ProximityPromptStyle.Custom
	end
end

workspace.DescendantAdded:Connect(applyStyle)
for _, instance in workspace:GetDescendants() do
	applyStyle(instance)
end

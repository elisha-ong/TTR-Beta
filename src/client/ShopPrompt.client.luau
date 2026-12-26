local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local catalog = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("SeedCatalog"))
local discoPalette = require(ReplicatedStorage.Shared:WaitForChild("DiscoPalette"))
local getUtahSize = require(ReplicatedStorage.Shared:WaitForChild("SmallTeapotSizing"))
local DiscoShimmer = require(script.Parent:WaitForChild("DiscoShimmer"))
local drawCozy = require(script.Parent:WaitForChild("CozyHudArt"))
local shopLayout = require(script.Parent:WaitForChild("ShopHudLayout"))
local seedTypes = require(ReplicatedStorage.Shared.Enums).seedTypes
local buySeeds = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("BuySeeds")
local teapots = ReplicatedStorage:WaitForChild("Teapots")

local ink = Color3.fromRGB(59, 29, 22)
local wood = Color3.fromRGB(151, 71, 38)
local trim = Color3.fromRGB(215, 142, 74)
local cream = Color3.fromRGB(235, 202, 159)
local gold = Color3.fromRGB(246, 191, 89)
local parchment = Color3.fromRGB(246, 220, 181)

local function frame(parent, position, size, color)
	local result = Instance.new("Frame")
	result.BorderSizePixel = 0
	result.BackgroundColor3 = color
	result.Position = position
	result.Size = size
	result.Parent = parent
	return result
end

local function buttonArt(parent, sprite, position, size, width, height)
	local artwork = frame(parent, position, size, cream)
	artwork.BackgroundTransparency = 1
	drawCozy(artwork, sprite, width, height)
	return artwork
end

local function inset(parent, fill)
	local top = frame(parent, UDim2.fromOffset(4, 0), UDim2.new(1, -8, 1, 0), ink)
	frame(parent, UDim2.fromOffset(0, 4), UDim2.new(1, 0, 1, -8), ink)
	top.Name = "SteppedEdge"
	frame(parent, UDim2.fromOffset(3, 3), UDim2.new(1, -6, 1, -6), trim)
	return frame(parent, UDim2.fromOffset(5, 5), UDim2.new(1, -10, 1, -11), fill)
end

local function addTeapotPreview(parent, name)
	local source = teapots:FindFirstChild(name)
	if not source or not (source:IsA("BasePart") or source:IsA("Model")) then return end

	local viewport = Instance.new("ViewportFrame")
	viewport.Name = "TeapotPreview"
	viewport.BackgroundTransparency = 1
	viewport.Size = UDim2.fromScale(1, 1)
	viewport.Ambient = Color3.fromRGB(202, 185, 162)
	viewport.LightColor = Color3.fromRGB(255, 244, 219)
	viewport.LightDirection = Vector3.new(-1, -1, -0.6)
	viewport.Parent = parent

	local preview = source:Clone()
	if not preview then return end
	if preview:IsA("BasePart") then
		local utahSize = getUtahSize(preview.Size, name)
		if utahSize then preview.Size = utahSize end
	end
	for _, descendant in preview:GetDescendants() do
		if descendant:IsA("LuaSourceContainer") or descendant:IsA("ProximityPrompt")
			or descendant:IsA("ParticleEmitter") or descendant:IsA("LayerCollector") then
			descendant:Destroy()
		end
	end
	preview.Parent = viewport
	local bounds, size
	if preview:IsA("Model") then
		bounds, size = preview:GetBoundingBox()
	else
		bounds, size = preview.CFrame, preview.Size
	end
	local distance = math.max(size.Magnitude, 0.1) * 1.7
	local camera = Instance.new("Camera")
	camera.FieldOfView = 34
	camera.CFrame = CFrame.lookAt(bounds.Position + Vector3.new(0.85, 0.48, 1).Unit * distance, bounds.Position)
	camera.Parent = viewport
	viewport.CurrentCamera = camera
	local initialOffset = camera.CFrame.Position - bounds.Position
	local disco = if name == "Disco" and preview:IsA("BasePart") then preview else nil
	local shimmer = disco and DiscoShimmer.attach(disco, viewport)
	local originalColor = disco and disco.Color
	local random = disco and Random.new()
	local previousColor = originalColor
	local targetIndex
	local completedFades = 0
	return function(angle, elapsed)
		local offset = CFrame.Angles(0, angle, 0):VectorToWorldSpace(initialOffset)
		camera.CFrame = CFrame.lookAt(bounds.Position + offset, bounds.Position)
		if disco then
			if shimmer then
				shimmer:update(elapsed ~= nil and not GuiService.ReducedMotionEnabled)
				return
			end
			if not elapsed or GuiService.ReducedMotionEnabled then
				disco.Color = originalColor
				targetIndex = nil
				return
			end
			local progress = elapsed / discoPalette.FadeSeconds
			local currentFade = math.floor(progress)
			local colors = discoPalette.Colors
			if not targetIndex then
				previousColor = originalColor
				targetIndex = discoPalette.NextIndex(random)
				completedFades = currentFade
			elseif completedFades ~= currentFade then
				previousColor = colors[targetIndex]
				targetIndex = discoPalette.NextIndex(random, targetIndex)
				completedFades = currentFade
			end
			local alpha = (1 - math.cos((progress - currentFade) * math.pi)) / 2
			disco.Color = previousColor:Lerp(colors[targetIndex], alpha)
		end
	end
end

local function text(parent, class, value, size, position, bounds, bold)
	local result = Instance.new(class)
	result.BackgroundTransparency = 1
	result.BorderSizePixel = 0
	result.Font = if class == "TextButton" or bold then Enum.Font.FredokaOne else Enum.Font.BuilderSansMedium
	result.Text = value
	result.TextColor3 = ink
	result.TextSize = size
	result.Position = position
	result.Size = bounds
	result.Parent = parent
	return result
end

local screen = Instance.new("ScreenGui")
screen.Name = "ShopGui"
screen.ResetOnSpawn = false
screen.DisplayOrder = 2
screen.Enabled = false

local function hideOldShop(instance)
	if instance ~= screen and instance:IsA("ScreenGui") and instance.Name == "ShopGui" then
		instance.Enabled = false
	end
end
playerGui.ChildAdded:Connect(hideOldShop)
for _, child in playerGui:GetChildren() do hideOldShop(child) end

local panel = frame(screen, UDim2.new(0.5, 0, 0, 20), UDim2.new(1, -24, 1, -40), ink)
panel.Name = "SeedCatalogPanel"
panel.AnchorPoint = Vector2.new(0.5, 0)
panel.Active = true
panel.BackgroundTransparency = 1
local panelSize = Instance.new("UISizeConstraint")
panelSize.MaxSize = Vector2.new(780, 720)
panelSize.Parent = panel

frame(panel, UDim2.fromOffset(6, 6), UDim2.new(1, -12, 1, -12), cream)
drawCozy(panel, "hotbar", nil, nil, 12)

text(panel, "TextLabel", "Teapot Seed Shop", 21, UDim2.fromOffset(18, 11), UDim2.new(1, -72, 0, 36), true)
local closeArt = buttonArt(panel, "shopClose", UDim2.new(1, -49, 0, 13), UDim2.fromOffset(30, 32), 30, 32)
local close = text(closeArt, "TextButton", "", 18, UDim2.fromOffset(0, 0), UDim2.fromScale(1, 1))
close.Name = "CloseShop"
close.Activated:Connect(function() screen.Enabled = false end)

local list = Instance.new("ScrollingFrame")
list.Name = "SeedCards"
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.Position = UDim2.fromOffset(20, 88)
list.Size = UDim2.new(1, -40, 1, -102)
list.CanvasSize = UDim2.fromOffset(0, 0)
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.ScrollingDirection = Enum.ScrollingDirection.Y
list.ScrollingEnabled = true
list.ScrollBarThickness = 6
list.ScrollBarImageColor3 = Color3.fromRGB(121, 61, 36)
list.VerticalScrollBarInset = Enum.ScrollBarInset.Always
list.Parent = panel
frame(panel, UDim2.fromOffset(18, 83), UDim2.new(1, -36, 0, 2), wood)

local grid = Instance.new("UIGridLayout")
grid.CellPadding = UDim2.fromOffset(12, 10)
grid.SortOrder = Enum.SortOrder.LayoutOrder
grid.Parent = list

local order = {}
for name, item in catalog.Items do
	table.insert(order, { name = name, data = item })
end
table.sort(order, function(a, b)
	if a.data.Cost == b.data.Cost then return a.name < b.name end
	return a.data.Cost < b.data.Cost
end)

local cards = {}
local hoveredCard
local hoverConnection
local function stopPreview()
	if hoverConnection then
		hoverConnection:Disconnect()
		hoverConnection = nil
	end
	if hoveredCard then
		hoveredCard.rotate(0)
		hoveredCard = nil
	end
end

screen:GetPropertyChangedSignal("Enabled"):Connect(function()
	if not screen.Enabled then stopPreview() end
end)
local function refreshBuy(card)
	local cash = player:GetAttribute("Cash")
	local locked = (player:GetAttribute("MaxPlotOrder") or 0) < card.requiredOrder
	local affordable = not locked and type(cash) == "number" and cash >= card.cost
	card.lock.Visible = locked
	card.buttonFace.Visible = affordable and not card.pending
	card.disabledFace.Visible = not card.buttonFace.Visible
	card.buy.AutoButtonColor = affordable and not card.pending
	card.buy.Text = if locked then "Locked" else card.message or (if card.pending then "Buying..."
		else string.format("Buy %d", catalog.PackSize))
end

for index, entry in ipairs(order) do
	local card = frame(list, UDim2.fromOffset(0, 0), UDim2.fromOffset(0, 0), cream)
	card.BackgroundTransparency = 1
	card.Name = entry.name
	card.LayoutOrder = index
	local face = inset(card, parchment)
	local tile = frame(face, UDim2.fromOffset(8, 10), UDim2.fromOffset(56, 60), trim)
	local preview = frame(tile, UDim2.fromOffset(2, 2), UDim2.new(1, -4, 1, -4), cream)
	local rotate = addTeapotPreview(preview, entry.name)
	local lock = frame(tile, UDim2.fromOffset(2, 2), UDim2.new(1, -4, 1, -4), ink)
	lock.BackgroundTransparency = 0.35
	local lockIcon = frame(lock, UDim2.new(0.5, -9, 0.5, -10), UDim2.fromOffset(18, 22), ink)
	lockIcon.BackgroundTransparency = 1
	frame(lockIcon, UDim2.fromOffset(4, 0), UDim2.fromOffset(10, 9), gold)
	frame(lockIcon, UDim2.fromOffset(7, 3), UDim2.fromOffset(4, 6), ink)
	frame(lockIcon, UDim2.fromOffset(0, 8), UDim2.fromOffset(18, 13), gold)
	frame(lockIcon, UDim2.fromOffset(8, 12), UDim2.fromOffset(2, 5), ink)
	frame(face, UDim2.fromOffset(70, 8), UDim2.new(0, 2, 1, -16), trim)

	local nameLabel = text(face, "TextLabel", entry.name, 18, UDim2.fromOffset(80, 7), UDim2.new(1, -86, 0, 25), true)
	nameLabel.TextXAlignment = Enum.TextXAlignment.Left
	local plotLabel = if entry.data.Type == "ExtraLarge" then "X-Large" else entry.data.Type
	local sizeLabel = text(face, "TextLabel", plotLabel .. " plot", 14, UDim2.fromOffset(80, 31), UDim2.new(1, -86, 0, 21))
	sizeLabel.TextXAlignment = Enum.TextXAlignment.Left
	local coin = Instance.new("ImageLabel")
	coin.BackgroundTransparency = 1
	coin.Position = UDim2.fromOffset(79, 60)
	coin.Size = UDim2.fromOffset(17, 17)
	coin.Image = "rbxassetid://80837619307808"
	coin.ResampleMode = Enum.ResamplerMode.Pixelated
	coin.Parent = face
	local price = text(face, "TextLabel", "$" .. entry.data.Cost, 14, UDim2.fromOffset(100, 58), UDim2.fromOffset(60, 22))
	price.TextXAlignment = Enum.TextXAlignment.Left

	local buttonPosition = UDim2.new(1, -90, 1, -33)
	local buttonSize = UDim2.fromOffset(86, 28)
	local buttonFace = buttonArt(face, "shopActive", buttonPosition, buttonSize)
	local disabledFace = buttonArt(face, "shopTab", buttonPosition, buttonSize)
	local buy = text(face, "TextButton", "", 13, buttonPosition, buttonSize)
	buy.TextTruncate = Enum.TextTruncate.AtEnd

	local function fitPurchaseRow()
		local spaceAfterPrice = face.AbsoluteSize.X - 147
		local stacked = spaceAfterPrice < 58
		local width = if stacked then 68 else math.min(86, spaceAfterPrice)
		local height = if stacked then 21 else 28
		local position = UDim2.new(1, -width - 4, 1, -height - 5)
		local size = UDim2.fromOffset(width, height)
		coin.Position = UDim2.fromOffset(79, if stacked then 50 else 60)
		price.Position = UDim2.fromOffset(100, if stacked then 48 else 58)
		price.Size = UDim2.fromOffset(43, if stacked then 19 else 22)
		for _, button in { buttonFace, disabledFace, buy } do
			button.Position = position
			button.Size = size
		end
	end
	face:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitPurchaseRow)
	fitPurchaseRow()

	local state = {
		root = card, buy = buy, buttonFace = buttonFace, disabledFace = disabledFace, lock = lock,
		cost = entry.data.Cost, size = entry.data.Type, requiredOrder = seedTypes[entry.data.Type].Order,
	}
	cards[entry.name] = state
	if rotate then
		state.rotate = rotate
		card.MouseEnter:Connect(function()
			if not screen.Enabled then return end
			stopPreview()
			hoveredCard = state
			local elapsed = 0
			hoverConnection = RunService.RenderStepped:Connect(function(delta)
				elapsed += delta
				rotate(elapsed * math.pi * 0.55, elapsed)
			end)
		end)
		card.MouseLeave:Connect(function()
			if hoveredCard == state then stopPreview() end
		end)
	end
	refreshBuy(state)
	buy.Activated:Connect(function()
		if (player:GetAttribute("MaxPlotOrder") or 0) < state.requiredOrder then return end
		local cash = player:GetAttribute("Cash")
		if state.pending or type(cash) ~= "number" or cash < state.cost then return end
		state.pending = true
		state.message = nil
		local request = {}
		state.request = request
		refreshBuy(state)
		buySeeds:FireServer(entry.name)
		task.delay(5, function()
			if state.request ~= request then return end
			state.pending = false
			state.request = nil
			refreshBuy(state)
		end)
	end)
end

buySeeds.OnClientEvent:Connect(function(name, success, result)
	local card = cards[name]
	if not card then return end
	card.pending = false
	card.request = nil
	local message = if success then "+" .. tostring(result) .. " seeds" else tostring(result)
	local receipt = {}
	card.receipt = receipt
	card.message = message
	refreshBuy(card)
	task.delay(1.2, function()
		if card.receipt ~= receipt or card.request then return end
		card.message = nil
		refreshBuy(card)
	end)
end)
local function refreshCards()
	for _, card in cards do refreshBuy(card) end
end
player:GetAttributeChangedSignal("Cash"):Connect(refreshCards)
player:GetAttributeChangedSignal("MaxPlotOrder"):Connect(refreshCards)

local activeFilter = "All"
local filters = {}
for index, size in ipairs({ "All", "Small", "Medium", "Large", "ExtraLarge" }) do
	local tabCase = frame(panel, UDim2.new((index - 1) * 0.2, 20 - (index - 1) * 8, 0, 50),
		UDim2.new(0.2, -14, 0, 29), cream)
	tabCase.BackgroundTransparency = 1
	local inactive = buttonArt(tabCase, "shopTab", UDim2.fromOffset(0, 0), UDim2.fromScale(1, 1), nil, 29)
	local active = buttonArt(tabCase, "shopActive", UDim2.fromOffset(0, 0), UDim2.fromScale(1, 1), nil, 29)
	active.Visible = size == activeFilter
	inactive.Visible = size ~= activeFilter
	filters[size] = { active = active, inactive = inactive }
	local label = if size == "ExtraLarge" then "X-Large" else size
	local tab = text(tabCase, "TextButton", label, 14, UDim2.fromOffset(4, 2), UDim2.new(1, -8, 1, -4))
	tab.TextScaled = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 14
	limit.Parent = tab
	tab.Activated:Connect(function()
		stopPreview()
		activeFilter = size
		for filter, artwork in filters do
			artwork.active.Visible = filter == activeFilter
			artwork.inactive.Visible = filter ~= activeFilter
		end
		for _, card in cards do
			card.root.Visible = activeFilter == "All" or card.size == activeFilter
		end
		list.CanvasPosition = Vector2.zero
	end)
end

local function updateLayout()
	local width = screen.AbsoluteSize.X
	local compact = width < shopLayout.CompactWidth
	local top = shopLayout.ShopTop(width)
	local bottom = if compact then 16 else 8
	panel.Position = UDim2.new(0.5, 0, 0, top)
	panel.Size = UDim2.new(1, -24, 1, -(top + bottom))
	local columns = if list.AbsoluteSize.X >= 540 then 2 else 1
	grid.FillDirectionMaxCells = columns
	grid.CellSize = UDim2.new(1 / columns, if columns == 2 then -12 else -7, 0, 102)
end
screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateLayout)
list:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateLayout)
screen.Parent = playerGui
updateLayout()

UserInputService.InputBegan:Connect(function(input, processed)
	if screen.Enabled and not processed and input.KeyCode == Enum.KeyCode.Escape then
		screen.Enabled = false
	end
end)

ProximityPromptService.PromptTriggered:Connect(function(prompt, triggeringPlayer)
	if triggeringPlayer and triggeringPlayer ~= player then return end
	local attachment = prompt.Parent
	if not attachment or not attachment:IsA("Attachment") then return end
	local shopkeeper = attachment:FindFirstAncestor("Soccerplayer25")
	if not shopkeeper or not shopkeeper:FindFirstAncestor("Shop") then return end

	screen.Enabled = not screen.Enabled
end)

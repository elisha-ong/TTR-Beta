local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local drawCozy = require(script.Parent:WaitForChild("CozyHudArt"))
local setAudioVolume = require(script.Parent:WaitForChild("AudioMixer"))
local shopLayout = require(script.Parent:WaitForChild("ShopHudLayout"))
local mountEncyclopedia = require(script.Parent:WaitForChild("TeapotEncyclopedia"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local backpack = player:WaitForChild("Backpack")
local slotsPerPage = 8
local ink = Color3.fromRGB(59, 29, 22)
local wood = Color3.fromRGB(151, 71, 38)
local edge = Color3.fromRGB(222, 145, 75)
local cream = Color3.fromRGB(255, 229, 177)

local gui = Instance.new("ScreenGui")
gui.Name = "TycoonHud"
gui.ResetOnSpawn = false
gui.DisplayOrder = 3
gui.Parent = playerGui

local function box(parent, x, y, width, height, color)
	local frame = Instance.new("Frame")
	frame.BorderSizePixel = 0
	frame.Position = UDim2.fromOffset(x, y)
	frame.Size = UDim2.fromOffset(width, height)
	frame.BackgroundColor3 = color or cream
	frame.BackgroundTransparency = color and 0 or 1
	frame.Parent = parent
	return frame
end

local function textLabel(parent, x, y, width, height, size, value, clickable, bold)
	local label = Instance.new(if clickable then "TextButton" else "TextLabel")
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromOffset(x, y)
	label.Size = UDim2.fromOffset(width, height)
	label.Font = if clickable or bold then Enum.Font.FredokaOne else Enum.Font.BuilderSansMedium
	label.TextSize = size
	label.TextColor3 = ink
	label.Text = value
	label.Parent = parent
	return label
end

local colors = {
	k = ink, y = Color3.fromRGB(255, 193, 39), s = Color3.fromRGB(138, 133, 130), o = edge,
}
local art = {
	tool = { ".....kk.", "....kssk", "...ksssk", "..ksssk.", "..kssk..", ".kokk...", "kok.....", "kk......" },
	basket = { "..kkkk..", ".ko..ok.", "ko....ok", "kkkkkkkk", "kooyoook", "koyoyook", ".kooook.", "..kkkk.." },
}

local function draw(parent, kind, pixels)
	for y, row in ipairs(art[kind]) do
		for x = 1, #row do
			local color = colors[row:sub(x, x)]
			if color then box(parent, (x - 1) * pixels, (y - 1) * pixels, pixels, pixels, color) end
		end
	end
end

local assets = {
	sun = "139483485177839",
	moon = "85005036732877",
	can = "86163280554251",
	seed = "102927723132754",
	teapot = "106771762395059",
	trowel = "133715443786174",
}

local function imageAsset(parent, assetId)
	local image = Instance.new("ImageLabel")
	image.BackgroundTransparency = 1
	image.Size = UDim2.fromScale(1, 1)
	image.ResampleMode = Enum.ResamplerMode.Pixelated
	image.Image = "rbxassetid://" .. assetId
	image.Parent = parent
	return image
end

local function cozySign(parent, width, height, sprite)
	local container = box(parent, 0, 0, width, height)
	drawCozy(container, sprite, width, height, 12)
	return container
end

local function woodenPanel(parent, width, height, fill)
	local container = box(parent, 0, 0, width, height)
	box(container, 6, 6, width - 12, height - 12, fill)
	drawCozy(container, "hotbar", width, height, 12)
	return container
end

local signs = box(gui, 0, 0, 244, 156)
signs.AnchorPoint = Vector2.new(1, 0)
signs.Position = UDim2.new(1, -12, 0, 12)
local connectors = box(signs, 0, 0, 244, 156)
for _, x in { 49, 183 } do
	box(connectors, x, 76, 12, 29, ink)
	box(connectors, x + 3, 76, 6, 29, wood)
	box(connectors, x + 4, 76, 2, 29, edge)
end

local signFill = Color3.fromRGB(235, 202, 159)
local cashWidth = 180
local cash = woodenPanel(signs, cashWidth, shopLayout.CashHeight, signFill)
local cashScale = Instance.new("UIScale", cash)
cash.Position = UDim2.fromOffset(32, 96)
local cashCoin = box(cash, 16, 15, 30, 30)
drawCozy(cashCoin, "coin", 30, 30)
local cashText = textLabel(cash, 52, 7, 116, 46, 24, "—")
cashText.TextXAlignment = Enum.TextXAlignment.Center
cashText.TextScaled = true
local cashTextSize = Instance.new("UITextSizeConstraint")
cashTextSize.MaxTextSize = 24
cashTextSize.Parent = cashText
local function updateCash()
	local balance = player:GetAttribute("Cash")
	if type(balance) ~= "number" then
		cashText.Text = "—"
		return
	end
	local digits = tostring(math.floor(balance))
	cashText.Text = "$" .. digits:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,","")
end
player:GetAttributeChangedSignal("Cash"):Connect(updateCash)
updateCash()

local clock = woodenPanel(signs, 244, 82, signFill)
box(clock, 86, 16, 2, 50, wood)
-- The divider ends at x=88 and the frame's inner edge is at x=234.
local clockTextX, clockTextWidth = 95, 132
box(clock, clockTextX, 41, clockTextWidth, 2, wood)
local clockText = textLabel(clock, clockTextX, 12, clockTextWidth, 28, 23, "--:--")
local seasonText = textLabel(clock, clockTextX, 41, clockTextWidth, 27, 14, "")
seasonText.TextXAlignment = Enum.TextXAlignment.Center
seasonText.TextYAlignment = Enum.TextYAlignment.Center
local dayBadge = box(clock, 15, 13, 67, 56)
imageAsset(dayBadge, assets.sun).ScaleType = Enum.ScaleType.Fit
local nightBadge = box(clock, 15, 13, 67, 56)
nightBadge.Name = "NightBadge"
nightBadge.ZIndex = 2
nightBadge.Visible = false
imageAsset(nightBadge, assets.moon).ScaleType = Enum.ScaleType.Fit
local seasonNames = { SPRING = "Spring", SUMMER = "Summer", FALL = "Fall", WINTER = "Winter" }
local season
local function updateSeasonLabel()
	local name = seasonNames[season or ReplicatedStorage:GetAttribute("CurrentSeason")]
	local day = ReplicatedStorage:GetAttribute("CalendarDay")
	seasonText.Text = if name and day then string.format("%s / Day %s", name, tostring(day)) else name or ""
end
local function updateClock()
	local minutes = ReplicatedStorage:GetAttribute("CalendarMinutes")
	if type(minutes) ~= "number" then return end
	local hour = math.floor(minutes / 60)
	clockText.Text = string.format("%d:%02d %s", (hour - 1) % 12 + 1, minutes % 60, if hour < 12 then "AM" else "PM")
	nightBadge.Visible = hour < 6 or hour >= 18
	dayBadge.Visible = not nightBadge.Visible
end
ReplicatedStorage:GetAttributeChangedSignal("CurrentSeason"):Connect(function()
	season = ReplicatedStorage:GetAttribute("CurrentSeason")
	updateSeasonLabel()
end)
ReplicatedStorage:GetAttributeChangedSignal("CalendarDay"):Connect(updateSeasonLabel)
ReplicatedStorage:GetAttributeChangedSignal("CalendarMinutes"):Connect(updateClock)
task.spawn(function()
	ReplicatedStorage:WaitForChild("SeasonChanged").OnClientEvent:Connect(function(value)
		season = value
		updateSeasonLabel()
	end)
end)
updateSeasonLabel()
updateClock()

local bottom = Instance.new("Frame")
bottom.Name = "BottomHud"
bottom.Size = UDim2.fromScale(1, 1)
bottom.BackgroundTransparency = 1
bottom.Parent = gui
local bar = woodenPanel(bottom, 553, 83, Color3.fromRGB(108, 60, 42))
bar.AnchorPoint = Vector2.new(0.5, 1)
bar.Position = UDim2.new(0.5, 0, 1, -14)
local travel = box(bottom, 0, 0, 174, 66)
drawCozy(travel, "travel", nil, nil, 12)
local audioButton = cozySign(bottom, 44, 44, "travel")
audioButton.AnchorPoint = Vector2.new(0, 1)
drawCozy(box(audioButton, 9, 9, 26, 26), "gear", 26, 26)
local audioPanel = woodenPanel(bottom, 292, 180, signFill)
audioPanel.Name = "AudioSettings"
audioPanel.AnchorPoint = Vector2.new(0, 1)
audioPanel.Visible = false
local audioToggle = textLabel(audioButton, 0, 0, 44, 44, 16, "", true)
audioToggle.Name = "AudioSettingsToggle"
audioToggle.Activated:Connect(function()
	audioPanel.Visible = not audioPanel.Visible
end)
local audioPanelScale = Instance.new("UIScale", audioPanel)
textLabel(audioPanel, 20, 12, 252, 30, 20, "Audio", false, true)
local audioClose = box(audioPanel, 250, 10, 28, 30)
drawCozy(audioClose, "shopClose", 28, 30)
textLabel(audioClose, 0, 0, 28, 30, 14, "", true).Activated:Connect(function()
	audioPanel.Visible = false
end)

local function addVolumeSlider(category, caption, y)
	local percent = 100
	local rowLabel = textLabel(audioPanel, 22, y, 155, 21, 15, caption)
	rowLabel.TextXAlignment = Enum.TextXAlignment.Left
	local valueLabel = textLabel(audioPanel, 211, y, 59, 21, 15, "100%")
	valueLabel.TextXAlignment = Enum.TextXAlignment.Right
	local track = box(audioPanel, 59, y + 29, 174, 10, wood)
	local fill = box(track, 0, 0, 174, 10, Color3.fromRGB(115, 154, 63))
	local knob = box(track, 174, -5, 12, 20, edge)
	knob.AnchorPoint = Vector2.new(0.5, 0)
	local dragArea = textLabel(audioPanel, 59, y + 20, 174, 28, 12, "", true)
	dragArea.Selectable = false

	local function update(value)
		percent = math.clamp(math.round(value), 0, 100)
		valueLabel.Text = percent .. "%"
		fill.Size = UDim2.new(percent / 100, 0, 1, 0)
		knob.Position = UDim2.new(percent / 100, 0, 0, -5)
		setAudioVolume(category, percent / 100)
	end

	for _, direction in { -1, 1 } do
		local step = cozySign(audioPanel, 29, 27, "travel")
		step.Position = UDim2.fromOffset(if direction < 0 then 21 else 242, y + 21)
		local button = textLabel(step, 0, 0, 29, 27, 18, if direction < 0 then "−" else "+", true)
		button.Activated:Connect(function() update(percent + direction * 10) end)
	end

	local pointer
	local function updateFromX(x)
		update(100 * (x - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X))
	end
	dragArea.InputBegan:Connect(function(input)
		if pointer then return end
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			pointer = input
			updateFromX(input.Position.X)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if pointer and (input == pointer or (pointer.UserInputType == Enum.UserInputType.MouseButton1
			and input.UserInputType == Enum.UserInputType.MouseMovement)) then
			updateFromX(input.Position.X)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input == pointer then pointer = nil end
	end)
	audioPanel:GetPropertyChangedSignal("Visible"):Connect(function()
		if not audioPanel.Visible then pointer = nil end
	end)
end

addVolumeSlider("Music", "Music", 48)
addVolumeSlider("Effects", "Sound effects", 109)

local bookButton, encyclopedia = mountEncyclopedia(gui, bottom, box, textLabel, cozySign)
audioPanel:GetPropertyChangedSignal("Visible"):Connect(function()
	if audioPanel.Visible then encyclopedia.Visible = false end
end)
encyclopedia:GetPropertyChangedSignal("Visible"):Connect(function()
	if encyclopedia.Visible then audioPanel.Visible = false end
end)

local signsScale = Instance.new("UIScale", signs)
local shopPanels = {}
local function updateShopVisibility()
	local openPanel
	for panel in shopPanels do
		local screen = panel.Parent
		if screen and screen.Parent == playerGui and screen.Enabled and panel.Visible then
			openPanel = panel
			break
		end
	end
	local open = openPanel ~= nil
	local compactShop = open and gui.AbsoluteSize.X < shopLayout.CompactWidth
	bar.Visible = not open and not encyclopedia.Visible
	clock.Visible = not open
	connectors.Visible = not open
	travel.Visible = not open
	audioButton.Visible = not open
	bookButton.Visible = not open
	if open then
		audioPanel.Visible = false
		encyclopedia.Visible = false
	end
	cashScale.Scale = 1
	if compactShop then
		cash.Position = UDim2.fromOffset(64, (shopLayout.CompactCashTop - 12) / signsScale.Scale)
	elseif openPanel and openPanel.AbsoluteSize.X > 0 then
		local shopRight = openPanel.AbsolutePosition.X + openPanel.AbsoluteSize.X
		local available = signs.AbsolutePosition.X + signs.AbsoluteSize.X - shopRight
		local gap = math.clamp(available - cashWidth, 12, 32)
		cashScale.Scale = math.clamp((available - gap) / cashWidth, 0.5, 1)
		local position = Vector2.new(shopRight + gap, openPanel.AbsolutePosition.Y + 6)
		local offset = (position - signs.AbsolutePosition) / signsScale.Scale
		cash.Position = UDim2.fromOffset(offset.X, offset.Y)
	else
		cash.Position = UDim2.fromOffset(32, 96)
	end
end
encyclopedia:GetPropertyChangedSignal("Visible"):Connect(updateShopVisibility)
signs:GetPropertyChangedSignal("AbsolutePosition"):Connect(updateShopVisibility)

local function watchShopPanel(instance)
	if not instance:IsA("ScrollingFrame") then return end
	local panel = instance.Parent
	local screen = panel and panel.Parent
	if not panel or not panel:IsA("Frame") or not screen or not screen:IsA("ScreenGui")
		or screen.Name ~= "ShopGui" or screen.Parent ~= playerGui or shopPanels[panel] then
		return
	end

	local visibility = panel:GetPropertyChangedSignal("Visible"):Connect(updateShopVisibility)
	local enabled = screen:GetPropertyChangedSignal("Enabled"):Connect(updateShopVisibility)
	local position = panel:GetPropertyChangedSignal("AbsolutePosition"):Connect(updateShopVisibility)
	local size = panel:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateShopVisibility)
	shopPanels[panel] = true
	panel.AncestryChanged:Connect(function()
		if panel.Parent ~= screen or screen.Parent ~= playerGui then
			visibility:Disconnect()
			enabled:Disconnect()
			position:Disconnect()
			size:Disconnect()
			shopPanels[panel] = nil
			updateShopVisibility()
		end
	end)
	updateShopVisibility()
end

playerGui.DescendantAdded:Connect(watchShopPanel)
for _, instance in playerGui:GetDescendants() do watchShopPanel(instance) end

local activeName = textLabel(bar, 0, -30, 553, 27, 17, "")
activeName.TextStrokeColor3 = cream
activeName.TextStrokeTransparency = 0
travel.AnchorPoint = Vector2.new(1, 1)
travel.Position = UDim2.new(1, -12, 1, -14)
local travelButton = textLabel(travel, 10, 14, 154, 38, 16, "Teleport to Shop", false, true)
travelButton.TextWrapped = false
travelButton.Position = UDim2.fromOffset(8, 0)
travelButton.Size = UDim2.new(1, -16, 1, 0)
local travelHitArea = textLabel(travel, 0, 0, 174, 66, 14, "", true)
travelHitArea.Size = UDim2.fromScale(1, 1)
local function updateTravelLabel()
	local character = player.Character
	local destination = if character and character:GetAttribute("AtShop") then "Tycoon" else "Shop"
	travelButton.Text = if gui.AbsoluteSize.X < 940 then destination else "Teleport to " .. destination
end
local remotes = ReplicatedStorage:WaitForChild("RemoteEvents")
travelHitArea.Activated:Connect(function()
	local remote = remotes:FindFirstChild("ShopTravel")
	if remote and remote:IsA("RemoteEvent") then remote:FireServer() end
end)

local barScale = Instance.new("UIScale", bar)
local function updateLayout()
	local width = gui.AbsoluteSize.X
	signsScale.Scale = shopLayout.SignScale(width)
	barScale.Scale = math.clamp((width - 26) / 553, 0.5, 1)
	travel.Size = if width < 940 then UDim2.fromOffset(82, 44) else UDim2.fromOffset(174, 66)
	travel.Position = UDim2.new(1, -12, 1, if width < 940 then -110 else -14)
	updateTravelLabel()
	audioButton.Position = UDim2.new(0, 12, 1, if width < 940 then -110 else -14)
	bookButton.Position = UDim2.new(0, 64, 1, if width < 940 then -110 else -14)
	audioPanel.Position = UDim2.new(0, 12, 1, if width < 940 then -162 else -105)
	audioPanelScale.Scale = math.clamp((width - 24) / 292, 0.65, 1)
	updateShopVisibility()
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateLayout)
updateLayout()

local character
local connections = {}
local inventory = {}
local slots = {}
local selectedSlot = box(bar, 0, 0, 60, 56)
drawCozy(selectedSlot, "selected", 60, 56)
selectedSlot.Visible = false
local page = 1
local function selectSlot(index)
	local tool = inventory[(page - 1) * slotsPerPage + index]
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not tool or not humanoid or humanoid.Health <= 0 then return end
	if tool.Parent == character then
		humanoid:UnequipTools()
	elseif tool.Parent == backpack then
		humanoid:EquipTool(tool)
	end
end
for index = 1, slotsPerPage do
	local slotCenter = 45.5 + (index - 1) * 66
	local tile = box(bar, slotCenter - 30, 14, 60, 56)
	local slotArt = box(tile, 0, 0, 60, 56)
	drawCozy(slotArt, "slot", 60, 56)
	local icon = box(tile, 0, 0, 36, 36)
	icon.ZIndex = 2
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.5)
	local number = textLabel(tile, 5, 44, 17, 14, 12, tostring(index))
	number.ZIndex = 2
	number.TextXAlignment = Enum.TextXAlignment.Left
	local button = textLabel(tile, 0, 0, 60, 56, 12, "", true)
	button.ZIndex = 3
	button.Activated:Connect(function() selectSlot(index) end)
	slots[index] = { root = tile, artwork = slotArt, icon = icon, tool = false }
end
local nextPage = textLabel(bar, 465, -28, 76, 25, 14, "", true)
nextPage.BackgroundColor3 = cream

local function refreshInventory()
	for i = #inventory, 1, -1 do
		local parent = inventory[i].Parent
		if parent ~= backpack and (not character or parent ~= character) then table.remove(inventory, i) end
	end
	for _, container in { backpack, character } do
		for _, tool in container:GetChildren() do
			if tool:IsA("Tool") and not table.find(inventory, tool) then table.insert(inventory, tool) end
		end
	end
	local pages = math.max(1, math.ceil(#inventory / slotsPerPage))
	page = math.min(page, pages)
	nextPage.Visible = pages > 1
	nextPage.BackgroundTransparency = if pages > 1 then 0 else 1
	nextPage.Text = page .. "/" .. pages .. " >"
	activeName.Text = ""
	selectedSlot.Visible = false
	for index, slot in ipairs(slots) do
		local tool = inventory[(page - 1) * slotsPerPage + index]
		if tool ~= slot.tool then
			if slot.quantityConnection then
				slot.quantityConnection:Disconnect()
				slot.quantityConnection = nil
			end
			slot.tool = tool
			slot.icon:ClearAllChildren()
			if tool then
				slot.quantityConnection = tool:GetAttributeChangedSignal("Quantity"):Connect(refreshInventory)
				local name = tool.Name:lower()
				local kind = if tool:GetAttribute("IsWateringCan") or name:find("watering", 1, true) then "can"
					elseif tool:GetAttribute("SeedName") or name:find("seed", 1, true) then "seed"
					elseif name:find("teapot", 1, true) then "teapot"
					elseif name:find("basket", 1, true) then "basket"
					elseif name:find("trowel", 1, true) then "trowel"
					else "tool"
				if assets[kind] then
					local image = imageAsset(slot.icon, assets[kind])
					image.ScaleType = Enum.ScaleType.Fit
					if kind == "seed" then
						-- Compensate for the seed artwork's uneven transparent margins.
						image.Position = UDim2.fromOffset(4, 0)
					end
				elseif tool.TextureId ~= "" then
					local image = Instance.new("ImageLabel")
					image.BackgroundTransparency = 1
					image.Size = UDim2.fromScale(1, 1)
					image.ScaleType = Enum.ScaleType.Fit
					image.Image = tool.TextureId
					image.Parent = slot.icon
				else
					draw(box(slot.icon, 2, 2, 32, 32), kind, 4)
				end
				for _, artwork in slot.icon:GetDescendants() do
					if artwork:IsA("GuiObject") then
						artwork.ZIndex = slot.icon.ZIndex
					end
				end
			end
		end
		local equipped = tool and tool.Parent == character
		slot.artwork.Visible = not equipped
		if equipped then
			selectedSlot.Parent = slot.root
			selectedSlot.Visible = true
			local quantity = tool:GetAttribute("Quantity")
			local seedName = tool:GetAttribute("SeedName")
			local label = if type(quantity) == "number" and type(seedName) == "string"
				then string.format("%s x%d", seedName, quantity) else tool.Name
			activeName.Text = index .. " / " .. label
		end
	end
end

nextPage.Activated:Connect(function()
	page = page % math.max(1, math.ceil(#inventory / slotsPerPage)) + 1
	refreshInventory()
end)
local refreshPending = false
local function queueRefresh()
	if refreshPending then return end
	refreshPending = true
	task.defer(function()
		refreshPending = false
		refreshInventory()
	end)
end
local function bindCharacter(newCharacter)
	for _, connection in connections do connection:Disconnect() end
	table.clear(connections)
	character = newCharacter
	table.insert(connections, character:GetAttributeChangedSignal("AtShop"):Connect(updateTravelLabel))
	table.insert(connections, character.ChildAdded:Connect(queueRefresh))
	table.insert(connections, character.ChildRemoved:Connect(queueRefresh))
	updateTravelLabel()
	queueRefresh()
end
local backpackConnections = {}
local function bindBackpack(newBackpack)
	for _, connection in backpackConnections do connection:Disconnect() end
	backpack = newBackpack
	backpackConnections = {
		backpack.ChildAdded:Connect(queueRefresh),
		backpack.ChildRemoved:Connect(queueRefresh),
	}
	queueRefresh()
end
player.ChildAdded:Connect(function(child)
	if child:IsA("Backpack") then bindBackpack(child) end
end)
bindBackpack(backpack)
player.CharacterAdded:Connect(bindCharacter)
if player.Character then bindCharacter(player.Character) end
local keys = { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four,
	Enum.KeyCode.Five, Enum.KeyCode.Six, Enum.KeyCode.Seven, Enum.KeyCode.Eight }
UserInputService.InputBegan:Connect(function(input, processed)
	if processed or not bar.Visible or UserInputService:GetFocusedTextBox() then return end
	local index = table.find(keys, input.KeyCode)
	if index then selectSlot(index) end
end)
refreshInventory()
task.spawn(function()
	for _ = 1, 10 do
		if pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.Backpack, false) then return end
		task.wait(0.25)
	end
end)

local function hideLegacy(instance)
	if instance:IsA("ScreenGui") and (instance.Name == "PlayerCash" or instance.Name == "SeasonClock"
		or instance.Name == "ShopTravelGui") then
		instance.Enabled = false
	elseif instance:IsA("GuiObject") and instance.Name == "Cash" and instance.Parent.Name == "PlayerUI" then
		instance.Visible = false
	end
end
playerGui.DescendantAdded:Connect(hideLegacy)
for _, instance in playerGui:GetDescendants() do hideLegacy(instance) end

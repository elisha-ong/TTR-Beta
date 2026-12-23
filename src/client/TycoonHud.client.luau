local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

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

local function textLabel(parent, x, y, width, height, size, value, clickable)
	local label = Instance.new(if clickable then "TextButton" else "TextLabel")
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromOffset(x, y)
	label.Size = UDim2.fromOffset(width, height)
	label.Font = Enum.Font.Arcade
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
	cash = "80779697269426",
	clock = "114597476509296",
	hotbar = "103184559249588",
	teleport = "104637251947502",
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

local function signArtwork(parent, width, height, assetId)
	local container = box(parent, 0, 0, width, height)
	local artwork = imageAsset(container, assetId)
	artwork.Name = "SignArtwork"
	return container, artwork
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

local cash = signArtwork(signs, 180, 60, assets.cash)
cash.Position = UDim2.fromOffset(32, 96)
local cashText = textLabel(cash, 55, 9, 111, 42, 24, "$0")
cashText.TextScaled = true
local cashTextSize = Instance.new("UITextSizeConstraint")
cashTextSize.MaxTextSize = 24
cashTextSize.Parent = cashText
local function updateCash()
	local digits = tostring(math.floor(tonumber(player:GetAttribute("Cash")) or 0))
	cashText.Text = "$" .. digits:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,","")
end
player:GetAttributeChangedSignal("Cash"):Connect(updateCash)
updateCash()

local clock = signArtwork(signs, 244, 82, assets.clock)
local clockText = textLabel(clock, 92, 10, 137, 30, 23, "--:--")
local seasonText = textLabel(clock, 92, 45, 137, 24, 14, "")
local nightBadge = box(clock, 15, 13, 67, 56, cream)
nightBadge.Name = "NightBadge"
nightBadge.ZIndex = 2
nightBadge.Visible = false
local fallbackMoon = box(nightBadge, 10, 4, 48, 48, Color3.fromRGB(39, 58, 105))
local moonPixels = {
	"..mmm...",
	".mmm....",
	"mmm.....",
	"mmm....m",
	"mmm...mm",
	".mmmmmm.",
	"..mmmm..",
}
for y, row in ipairs(moonPixels) do
	for x = 1, #row do
		if row:sub(x, x) == "m" then
			box(fallbackMoon, (x - 1) * 5 + 4, (y - 1) * 5 + 6, 5, 5, cream)
		end
	end
end
local nightArtwork = imageAsset(nightBadge, assets.moon)
nightArtwork.ScaleType = Enum.ScaleType.Fit
nightArtwork.ZIndex = fallbackMoon.ZIndex + 1
local seasonNames = { SPRING = "Spring", SUMMER = "Summer", FALL = "Fall", WINTER = "Winter" }
local season
local function updateSeasonLabel()
	local name = seasonNames[season or ReplicatedStorage:GetAttribute("CurrentSeason")]
	local day = ReplicatedStorage:GetAttribute("CalendarDay")
	seasonText.Text = if name and day then name .. " / Day " .. day else name or ""
end
local function updateClock()
	local minutes = ReplicatedStorage:GetAttribute("CalendarMinutes")
	if type(minutes) ~= "number" then return end
	local hour = math.floor(minutes / 60)
	clockText.Text = string.format("%d:%02d %s", (hour - 1) % 12 + 1, minutes % 60, if hour < 12 then "AM" else "PM")
	nightBadge.Visible = hour < 6 or hour >= 18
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
local bar = signArtwork(bottom, 553, 83, assets.hotbar)
bar.AnchorPoint = Vector2.new(0.5, 1)
bar.Position = UDim2.new(0.5, 0, 1, -14)
local travel = signArtwork(bottom, 174, 66, assets.teleport)
local signsScale = Instance.new("UIScale", signs)
local shopPanels = {}
local function updateShopVisibility()
	local open = false
	for panel in shopPanels do
		local screen = panel.Parent
		if screen and screen.Parent == playerGui and screen.Enabled and panel.Visible then
			open = true
			break
		end
	end
	local compactShop = open and gui.AbsoluteSize.X < 1080
	bar.Visible = not open
	clock.Visible = not compactShop
	connectors.Visible = not compactShop
	travel.Visible = not compactShop
	if compactShop and RunService:IsStudio() then
		cash.Position = UDim2.fromOffset(64, 102 / signsScale.Scale)
	else
		cash.Position = UDim2.fromOffset(32, 96)
	end
end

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
	shopPanels[panel] = true
	panel.AncestryChanged:Connect(function()
		if panel.Parent ~= screen or screen.Parent ~= playerGui then
			visibility:Disconnect()
			enabled:Disconnect()
			shopPanels[panel] = nil
			updateShopVisibility()
		end
	end)
	updateShopVisibility()
end

playerGui.DescendantAdded:Connect(watchShopPanel)
for _, instance in playerGui:GetDescendants() do watchShopPanel(instance) end

local activeName = textLabel(bar, 0, -28, 553, 25, 17, "")
activeName.TextStrokeColor3 = cream
activeName.TextStrokeTransparency = 0
travel.AnchorPoint = Vector2.new(1, 1)
travel.Position = UDim2.new(1, -12, 1, -14)
local travelButton = textLabel(travel, 67, 9, 93, 48, 14, "Teleport")
travelButton.TextScaled = true
local travelTextSize = Instance.new("UITextSizeConstraint")
travelTextSize.MaxTextSize = 14
travelTextSize.Parent = travelButton
local travelHitArea = textLabel(travel, 0, 0, 174, 66, 14, "", true)
local remotes = ReplicatedStorage:WaitForChild("RemoteEvents")
travelHitArea.Activated:Connect(function()
	local remote = remotes:FindFirstChild("ShopTravel")
	if remote and remote:IsA("RemoteEvent") then remote:FireServer() end
end)

local barScale, travelScale = Instance.new("UIScale", bar), Instance.new("UIScale", travel)
local function updateLayout()
	local width = gui.AbsoluteSize.X
	signsScale.Scale = math.clamp((width - 24) / 430, 0.6, 1)
	barScale.Scale = math.clamp((width - 26) / 553, 0.5, 1)
	travelScale.Scale = if width < 940 then 0.8 else 1
	travel.Position = UDim2.new(1, -12, 1, if width < 940 then -110 else -14)
	updateShopVisibility()
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateLayout)
updateLayout()

local character
local connections = {}
local inventory = {}
local slots = {}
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
	-- Centers measured from the uploaded eight-slot frame.
	local slotCenter = 52 + (index - 1) * 64.3
	local tile = box(bar, slotCenter - 30, 14, 60, 56)
	local selected = box(tile, 0, 0, 20, 5)
	selected.AnchorPoint = Vector2.new(0.5, 0.5)
	selected.Position = UDim2.new(0.5, 3, 1, -7)
	box(selected, 0, 1, 20, 3, wood)
	box(selected, 2, 0, 16, 5, wood)
	box(selected, 3, 1, 14, 3, Color3.fromRGB(237, 157, 43))
	selected.Visible = false
	local icon = box(tile, 0, 0, 36, 36)
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.5)
	local number = textLabel(tile, 5, 44, 17, 14, 12, tostring(index))
	number.TextXAlignment = Enum.TextXAlignment.Left
	local button = textLabel(tile, 0, 0, 60, 56, 12, "", true)
	button.Activated:Connect(function() selectSlot(index) end)
	slots[index] = { selected = selected, icon = icon, tool = false }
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
			end
		end
		local equipped = tool and tool.Parent == character
		slot.selected.Visible = equipped == true
		if equipped then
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
	local function updateTravel()
		travelButton.Text = if character:GetAttribute("AtShop") then "Back to Tycoon" else "Teleport"
	end
	table.insert(connections, character:GetAttributeChangedSignal("AtShop"):Connect(updateTravel))
	table.insert(connections, character.ChildAdded:Connect(queueRefresh))
	table.insert(connections, character.ChildRemoved:Connect(queueRefresh))
	updateTravel()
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

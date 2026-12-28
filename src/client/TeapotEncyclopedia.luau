local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local catalog = require(ReplicatedStorage.Shared.SeedCatalog)
local fieldTypes = require(ReplicatedStorage.Shared.Enums).fieldTypes
local getUtahSize = require(ReplicatedStorage.Shared.SmallTeapotSizing)
local originalVariants = require(ReplicatedStorage.Shared.OriginalVariants)
local drawCozy = require(script.Parent.CozyHudArt)
local teapots = ReplicatedStorage:WaitForChild("Teapots")

local ink = Color3.fromRGB(59, 29, 22)
local cream = Color3.fromRGB(235, 202, 159)
local paper = Color3.fromRGB(250, 225, 188)
local bookmark = Color3.fromRGB(164, 69, 50)

local entries = {}
local categoryCounts = {}
for name, item in catalog.Items do
	table.insert(entries, { name = name, size = item.Type, cost = item.Cost })
	categoryCounts[item.Type] = (categoryCounts[item.Type] or 0) + 1
end
table.sort(entries, function(a, b)
	if a.size ~= b.size then return fieldTypes[a.size].Order < fieldTypes[b.size].Order end
	if a.cost ~= b.cost then return a.cost < b.cost end
	return a.name < b.name
end)

local function renderPreview(viewport, name, discovered, variantColor)
	viewport.CurrentCamera = nil
	viewport:ClearAllChildren()
	local template = teapots:FindFirstChild(name)
	if not template then return end
	local preview = template:Clone()
	if preview:IsA("BasePart") then
		preview.Size = getUtahSize(preview.Size, name) or preview.Size
		if variantColor then preview.Color = variantColor end
	end
	local model = Instance.new("Model")
	preview.Parent = model
	for _, item in model:GetDescendants() do
		if item:IsA("LuaSourceContainer") or item:IsA("ParticleEmitter") or item:IsA("LayerCollector")
			or item:IsA("ProximityPrompt") or item:IsA("Sound") or item:IsA("Light")
			or (not discovered and (item:IsA("SurfaceAppearance") or item:IsA("Decal") or item:IsA("Texture")
				or item:IsA("Highlight"))) then
			item:Destroy()
		elseif item:IsA("BasePart") then
			item.Anchored = true
			if not discovered then
				item.Color = Color3.new()
				item.Material = Enum.Material.SmoothPlastic
				item.MaterialVariant = ""
				item.Reflectance = 0
				item.Transparency = 0
				if item:IsA("MeshPart") then item.TextureID = "" end
			end
		elseif not discovered and item:IsA("SpecialMesh") then
			item.TextureId = ""
		end
	end
	model.Parent = viewport
	local bounds, size = model:GetBoundingBox()
	local camera = Instance.new("Camera")
	camera.FieldOfView = 35
	camera.CFrame = CFrame.lookAt(bounds.Position + Vector3.new(0.8, 0.38, 1).Unit * math.max(size.Magnitude * 1.55, 0.1), bounds.Position)
	camera.Focus = CFrame.new(bounds.Position)
	camera.Parent = viewport
	viewport.CurrentCamera = camera
	viewport.Ambient = if discovered then Color3.fromRGB(210, 195, 179) else Color3.new()
	viewport.LightColor = if discovered then Color3.fromRGB(255, 244, 219) else Color3.new()
end

return function(gui, bottom, box, textLabel, cozySign)
	local player = Players.LocalPlayer
	local toggle = cozySign(bottom, 44, 44, "travel")
	toggle.AnchorPoint = Vector2.new(0, 1)
	-- A small open book, drawn at the same scale as the gear.
	box(toggle, 9, 13, 26, 19, ink)
	box(toggle, 11, 12, 10, 17, paper)
	box(toggle, 23, 12, 10, 17, paper)
	box(toggle, 14, 17, 5, 2, bookmark)
	box(toggle, 14, 22, 5, 2, bookmark)
	box(toggle, 25, 17, 5, 2, bookmark)
	box(toggle, 25, 22, 5, 2, bookmark)
	local toggleButton = textLabel(toggle, 0, 0, 44, 44, 16, "", true)
	toggleButton.Name = "OpenTeapotEncyclopedia"

	local bookWidth, bookHeight, foldedWidth = 552, 368, 278
	local screen = Instance.new("ScreenGui")
	screen.Name = "TeapotEncyclopediaScreen"
	screen.ResetOnSpawn = false
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screen.DisplayOrder = gui.DisplayOrder + 1
	screen.Parent = gui.Parent
	local panel = box(screen, 0, 0, bookWidth, bookHeight)
	panel.Name = "TeapotEncyclopedia"
	panel.Active = true
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Visible = false
	local rotations = {}
	local function endPreviewRotation()
		for _, stop in rotations do stop() end
	end
	local function bindHover(target, viewport)
		local coastDuration = 0.32
		local angularSpeed = math.pi * 0.55
		local coastRemaining
		target.MouseEnter:Connect(function()
			coastRemaining = nil
			if rotations[viewport] then return end
			local camera = viewport.CurrentCamera
			if not panel.Visible or not camera then return end
			local start = camera.CFrame
			local center = camera.Focus.Position
			local offset = start.Position - center
			local angle = 0
			local rotating = RunService.RenderStepped:Connect(function(delta)
				if viewport.CurrentCamera ~= camera then
					rotations[viewport]()
					return
				end
				local rotationTime = delta
				if coastRemaining then
					local step = math.min(delta, coastRemaining)
					rotationTime = step * (coastRemaining - step / 2) / coastDuration
					coastRemaining -= step
				end
				angle += rotationTime * angularSpeed
				local orbit = CFrame.Angles(0, angle, 0)
				camera.CFrame = CFrame.lookAt(center + orbit:VectorToWorldSpace(offset), center)
				if coastRemaining == 0 then rotations[viewport]() end
			end)
			rotations[viewport] = function()
				rotating:Disconnect()
				rotations[viewport] = nil
			end
		end)
		target.MouseLeave:Connect(function()
			if rotations[viewport] then coastRemaining = coastDuration end
		end)
	end
	panel:GetPropertyChangedSignal("Visible"):Connect(function()
		if not panel.Visible then endPreviewRotation() end
	end)
	local scale = Instance.new("UIScale", panel)

	local leather = Color3.fromRGB(111, 61, 43)
	local pageEdge = Color3.fromRGB(177, 117, 74)
	local ruling = Color3.fromRGB(211, 158, 107)
	local pages = {}
	local pageArt = {}
	for index, x in {0, 274} do
		local surface = box(panel, x, 0, foldedWidth, bookHeight)
		pageArt[index] = surface
		local cover = box(surface, 0, 4, 278, 364)
		drawCozy(cover, "bookCover", 278, 364, 12)
		local note = box(surface, 8, 9, 262, 343)
		drawCozy(note, "bookNote", 262, 343, 6)
		box(surface, 17, 49, 241, 2, ruling)
		box(surface, 12, 347, 251, 2, ruling)

		local list = Instance.new("ScrollingFrame")
		list.Position = UDim2.fromOffset(18, 59)
		list.Size = UDim2.fromOffset(243, 260)
		list.BackgroundTransparency = 1
		list.BorderSizePixel = 0
		list.ScrollBarThickness = 4
		list.ScrollBarImageColor3 = leather
		list.CanvasSize = UDim2.fromOffset(0, 0)
		list.AutomaticCanvasSize = Enum.AutomaticSize.Y
		list.ScrollingDirection = Enum.ScrollingDirection.Y
		list.Parent = surface
		local sections = Instance.new("UIListLayout")
		sections.Padding = UDim.new(0, 12)
		sections.SortOrder = Enum.SortOrder.LayoutOrder
		sections.Parent = list
		pages[index] = list
	end
	-- Dark gutter with a warm edge on each facing page.
	local spine = box(panel, 267, 0, 18, bookHeight)
	box(spine, 0, 11, 18, 339, pageEdge)
	box(spine, 5, 14, 8, 346, leather)
	box(spine, 8, 17, 2, 337, ink)

	local title = textLabel(panel, 13, 13, 248, 32, 21, "Teapot Encyclopedia", false, true)
	local count = textLabel(panel, 293, 14, 206, 30, 16, "")
	local closeArt = box(panel, 503, 10, 31, 34)
	drawCozy(closeArt, "shopClose", 31, 34)
	textLabel(closeArt, 0, 0, 31, 34, 14, "", true).Activated:Connect(function()
		panel.Visible = false
	end)

	local cards = {}
	local categorySections = {}
	local details = box(panel, 0, 0, bookWidth, bookHeight)
	details.Size = UDim2.fromScale(1, 1)
	details.Visible = false
	local detailName = textLabel(details, 17, 61, 240, 25, 19, "Original", false, true)
	local detailPreview = Instance.new("ViewportFrame")
	detailPreview.BackgroundTransparency = 1
	detailPreview.Parent = details
	bindHover(detailPreview, detailPreview)
	local variantsPanel = box(details, 0, 0, 239, 140)
	local variantCounter = textLabel(variantsPanel, 0, 0, 239, 25, 19, "", false, true)
	local swatches = {}
	for index, variant in originalVariants do
		local x = 9 + ((index - 1) % 3) * 76
		local y = 30 + math.floor((index - 1) / 3) * 51
		local swatch = box(variantsPanel, x + 17, y, 30, 32)
		drawCozy(swatch, "variantSlot", 30, 32)
		local chip = box(swatch, 6, 6, 18, 18, pageEdge)
		local button = textLabel(swatch, 0, 0, 30, 32, 16, "?", true)
		local caption = textLabel(variantsPanel, x - 3, y + 33, 70, 16, 11, "")
		swatches[index] = { chip = chip, button = button, caption = caption }
		button.Activated:Connect(function()
			if player:GetAttribute("DiscoveredOriginalVariant_" .. variant.Id) then
				detailName.Text = "Original · " .. variant.Label
				renderPreview(detailPreview, "Original", true, variant.Color)
			end
		end)
	end
	local function updateSwatches()
		local discoveredCount = 0
		for index, variant in originalVariants do
			local discovered = player:GetAttribute("DiscoveredOriginalVariant_" .. variant.Id) == true
			if discovered then discoveredCount += 1 end
			local swatch = swatches[index]
			swatch.chip.BackgroundColor3 = variant.Color
			swatch.chip.Visible = discovered
			swatch.button.Text = if discovered then "" else "?"
			swatch.button.Selectable = discovered
			swatch.caption.Text = if discovered then variant.Label else "Undiscovered"
		end
		variantCounter.Text = string.format("Variants %d / %d", discoveredCount, #originalVariants)
	end
	local function layoutDetails(folded)
		detailPreview.Position = UDim2.fromOffset(25, 90)
		detailPreview.Size = UDim2.fromOffset(224, if folded then 89 else 185)
		variantsPanel.Position = if folded then UDim2.fromOffset(19, 182) else UDim2.fromOffset(293, 61)
	end
	layoutDetails(false)
	local firstPage = 1
	local folded = false
	local categoryTotal = 4
	local previous = textLabel(panel, 22, 321, 88, 25, 15, "< Previous", true)
	local nextPage = textLabel(panel, 443, 321, 88, 25, 15, "Next >", true)
	local pageNumber = textLabel(panel, 298, 321, 130, 25, 14, "")
	local back = textLabel(details, 20, 322, 97, 25, 15, "< Index", true)
	local function showPage(index)
		endPreviewRotation()
		details.Visible = false
		pages[1].Visible = true
		pages[2].Visible = not folded
		pageNumber.Visible = true
		firstPage = math.clamp(index, 1, categoryTotal)
		if not folded then firstPage = math.floor((firstPage - 1) / 2) * 2 + 1 end
		local lastPage = if folded then firstPage else firstPage + 1
		for sectionIndex, section in categorySections do
			section.Parent = pages[if folded then 1 else (sectionIndex - 1) % 2 + 1]
			section.Visible = sectionIndex >= firstPage and sectionIndex <= lastPage
		end
		for _, page in pages do page.CanvasPosition = Vector2.zero end
		previous.Visible = firstPage > 1
		nextPage.Visible = lastPage < categoryTotal
		pageNumber.Text = if folded then string.format("%d / %d", firstPage, categoryTotal)
			else string.format("Pages %d–%d of %d", firstPage, lastPage, categoryTotal)
	end
	back.Activated:Connect(function() showPage(firstPage) end)
	previous.Activated:Connect(function() showPage(firstPage - (if folded then 1 else 2)) end)
	nextPage.Activated:Connect(function() showPage(firstPage + (if folded then 1 else 2)) end)

	local function resize()
		local available = gui.AbsoluteSize
		local shouldFold = available.X < 600
		local width = if shouldFold then foldedWidth else bookWidth
		panel.Size = UDim2.fromOffset(width, bookHeight)
		scale.Scale = math.min(1, math.max(0.1, (available.X - 24) / width),
			math.max(0.1, (available.Y - 24) / bookHeight))
		if folded == shouldFold then return end
		folded = shouldFold
		local restoreDetails = details.Visible
		pageArt[2].Visible = not folded
		spine.Visible = not folded
		title.Size = UDim2.fromOffset(if folded then 218 else 248, 32)
		title.TextSize = if folded then 18 else 21
		count.Position = if folded then UDim2.fromOffset(36, 53) else UDim2.fromOffset(293, 14)
		count.Size = UDim2.fromOffset(206, if folded then 21 else 30)
		closeArt.Position = UDim2.fromOffset(if folded then 233 else 503, 10)
		pages[1].Position = UDim2.fromOffset(18, if folded then 80 else 59)
		pages[1].Size = UDim2.fromOffset(243, if folded then 239 else 260)
		previous.Position = UDim2.fromOffset(if folded then 13 else 22, 321)
		nextPage.Position = UDim2.fromOffset(if folded then 174 else 443, 321)
		pageNumber.Position = UDim2.fromOffset(if folded then 74 else 298, 321)
		showPage(firstPage)
		layoutDetails(folded)
		if restoreDetails then
			details.Visible = true
			pages[1].Visible, pages[2].Visible = false, false
			previous.Visible, nextPage.Visible, pageNumber.Visible = false, false, false
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
	resize()

	local function refresh()
		local discoveredCount = 0
		for index, entry in entries do
			local discovered = player:GetAttribute("DiscoveredTeapot_" .. entry.name) == true
			if discovered then discoveredCount += 1 end
			local card = cards[index]
			if card and card.discovered ~= discovered then
				card.discovered = discovered
				card.label.Text = if discovered then (if entry.name == "StarPot" then "Star Pot" else entry.name) else "Undiscovered"
				card.label.TextSize = if discovered then 12 else 11
				renderPreview(card.viewport, entry.name, discovered)
			end
			if card and card.detailsButton then
				card.detailsButton.Visible = discovered
				card.detailsHint.Visible = discovered
			end
		end
		count.Text = string.format("%d / %d discovered", discoveredCount, #entries)
	end

	local function open()
		if #cards == 0 then
			local categoryGrids = {}
			for index, size in { "Small", "Medium", "Large", "ExtraLarge" } do
				local page = pages[(index - 1) % 2 + 1]
				local rows = math.ceil((categoryCounts[size] or 0) / 3)
				local gridHeight = rows * 86 + math.max(0, rows - 1) * 8
				local section = box(page, 0, 0, 236, 25 + gridHeight)
				section.LayoutOrder = index
				categorySections[index] = section
				local heading = textLabel(section, 0, 0, 236, 22, 17,
					if size == "ExtraLarge" then "Extra Large" else size, false, true)
				heading.TextXAlignment = Enum.TextXAlignment.Left
				local cells = box(section, 0, 25, 236, gridHeight)
				local grid = Instance.new("UIGridLayout")
				grid.CellSize = UDim2.fromOffset(74, 86)
				grid.CellPadding = UDim2.fromOffset(7, 8)
				grid.FillDirectionMaxCells = 3
				grid.SortOrder = Enum.SortOrder.LayoutOrder
				grid.Parent = cells
				categoryGrids[size] = cells
			end
			for index, entry in entries do
				local card = box(categoryGrids[entry.size], 0, 0, 74, 86, ruling)
				card.LayoutOrder = index
				box(card, 2, 2, 70, 82, cream)
				local viewport = Instance.new("ViewportFrame")
				viewport.BackgroundTransparency = 1
				viewport.Position = UDim2.fromOffset(4, 5)
				viewport.Size = UDim2.fromOffset(66, 56)
				viewport.Parent = card
				bindHover(card, viewport)
				local label = textLabel(card, 3, 61, 68, 20, 12, "", false, true)
				cards[index] = { label = label, viewport = viewport }
				if entry.name == "Original" then
					label.Position = UDim2.fromOffset(3, 55)
					local hint = textLabel(card, 3, 72, 68, 13, 10, "Variants >", false, true)
					cards[index].detailsHint = hint
					local button = textLabel(card, 0, 0, 74, 86, 12, "", true)
					button.Name = "OpenOriginalVariants"
					cards[index].detailsButton = button
					button.Activated:Connect(function()
						endPreviewRotation()
						detailName.Text = "Original"
						renderPreview(detailPreview, "Original", true)
						updateSwatches()
						details.Visible = true
						pages[1].Visible, pages[2].Visible = false, false
						previous.Visible, nextPage.Visible, pageNumber.Visible = false, false, false
					end)
				end
			end
			showPage(firstPage)
		end
		refresh()
		panel.Visible = true
	end
	for _, variant in originalVariants do
		player:GetAttributeChangedSignal("DiscoveredOriginalVariant_" .. variant.Id):Connect(updateSwatches)
	end
	for _, entry in entries do
		player:GetAttributeChangedSignal("DiscoveredTeapot_" .. entry.name):Connect(function()
			if panel.Visible then refresh() end
		end)
	end
	toggleButton.Activated:Connect(function()
		if panel.Visible then panel.Visible = false else open() end
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == Enum.KeyCode.Escape then panel.Visible = false end
	end)
	return toggle, panel
end

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Button = require(script.Parent.Button)
local Expansion = require(script.Parent.Expansion)
local Plot = require(script.Parent.Plot)
local fieldTypes = require(ReplicatedStorage.Shared.Enums).fieldTypes

local PlantSeed = ReplicatedStorage.RemoteEvents.PlantSeed
local WaterField = ReplicatedStorage.RemoteEvents.WaterField
local HarvestPot = ReplicatedStorage.RemoteEvents.HarvestPot

local SpawnTag = "PlayerSpawn"

local Tycoon = {}
Tycoon.__index = Tycoon

local TemplatePlot = game.Workspace.TemplatePlot --replace
local templateItemsFolder = TemplatePlot.Items
local templatePlotsFolder = TemplatePlot.Plots
local templateButtonsFolder = TemplatePlot.Buttons
local houseSite = Expansion.FindHouseSite(TemplatePlot)

--Contains non-serialized data (plot, field, and teapot instances)
Tycoon.PlayerTycoons = {}

function Tycoon:GetMaxPlotOrder()
	local maxOrder = 0
	for _, plot in self.Plots do
		local size = plot.PlotInstance and fieldTypes[plot.Type:match("^Plot_(.+)$")]
		if size then maxOrder = math.max(maxOrder, size.Order) end
	end
	return maxOrder
end

function Tycoon:UpdateMaxPlotOrder()
	self.Owner:SetAttribute("MaxPlotOrder", self:GetMaxPlotOrder())
end

function Tycoon:RefreshPurchaseLocks()
	for _, button in self.Buttons do button:RefreshLock() end
end

function Tycoon:ApplySavedData(data)
	-- Load unlocked items
	self.Unlocked = data and data.Unlocked or {}
	for _, unlocked in ipairs(self.Unlocked) do
		self:CloneItem(unlocked)
	end

	-- Turn serialized plot data into Plot objects
	--self.Plots = {}
	if data and data.Plots and next(data.Plots) then
		for plotName, plotTable in pairs(data.Plots) do
			-- Construct the Plot object with the saved type
			local plot = Plot.new(self.Owner, plotName, self.Instance, plotTable.Type)
			self.Plots[plotName] = plot

			-- Apply saved field data to the plot
			if plotTable.Fields then
				plot:ApplySavedData(plotTable.Fields)
			end
		end
	else
		-- Create initial plot for new players
		self:CreateInitialPlot()
	end
	self:UpdateMaxPlotOrder()

	-- Restore player attributes like Cash
	if data and type(data.Cash) == "number" then
		self.Owner:SetAttribute("Cash", data.Cash)
	end

	for _, button in ipairs(self.Buttons) do
		local item = button["Item"]
		local upgradeable = button["Upgradeable"]

		if table.find(self.Unlocked, item) then
			button:Destroy()
			continue
		end

		if upgradeable then
			local location = button.Instance:GetAttribute("Location")
			if self.Plots[location] then
                button:UpdateButtonForUpgrade(self.Plots[location]["Type"])
			end
		end
	end
	self:RefreshPurchaseLocks()
end

function Tycoon:CreateInitialPlot()
	-- Create the first plot (PlotA) with a small plot type
	local initialPlot = Plot.new(self.Owner, "PlotA", self.Instance, "Plot_Small")
	self.Plots["PlotA"] = initialPlot
	print("Created initial plot for player: " .. self.Owner.Name)
end

function Tycoon.new(player, tycoonInstance, playerData)
	playerData = playerData or nil

	local self = setmetatable({}, Tycoon)
	self.Owner = player
	self.Unlocked = {} --Saved
	self.Plots = {} --Saved
	self.Instance = tycoonInstance --Not Saved
	self.Buttons = {} --Not Saved

	return self
end

function Tycoon:Init()
	local buttonsFolder = Instance.new("Folder")
	buttonsFolder.Name = "Buttons"
	buttonsFolder.Parent = self.Instance

	local itemsFolder = Instance.new("Folder")
	itemsFolder.Name = "Items"
	itemsFolder.Parent = self.Instance

	local plotsFolder = Instance.new("Folder")
	plotsFolder.Name = "Plots"
	plotsFolder.Parent = self.Instance

	--Initialize Plot Locations--
	local tycoonPlots = templatePlotsFolder:Clone()
	for _, plotBase in tycoonPlots:GetChildren() do
		self:ClonePart(plotBase)
		plotBase.Transparency = 1
		plotBase.Parent = plotsFolder
	end

	--Buttons from the template tycoon are cloned and transferred onto the player's tycoon--
	local tycoonButtons = templateButtonsFolder:Clone()
	local starterButton
	local mainPathButton, woodenPathsButton, frontLampButton
	local hasHouseButton = false
	for _, button in tycoonButtons:GetChildren() do
		local head = button:FindFirstChild("Head")
		if not head or not head:IsA("BasePart") or type(head:GetAttribute("ItemCost")) ~= "number" then continue end
		local location = head:GetAttribute("Location")
		local item = head:GetAttribute("ItemUnlock")
		if location == "PlotB" then starterButton = button end
		if item == "House" then hasHouseButton = true end
		if item == "PathA" then mainPathButton = button end
		if item == "PathB" then woodenPathsButton = button end
		if item == "LampA" then frontLampButton = button end
	end
	if mainPathButton then
		local head = mainPathButton.Head
		local spacing = head.Size.X + 4
		if not frontLampButton and templateItemsFolder:FindFirstChild("LampA") then
			Expansion.MakeButton(mainPathButton, "Lamps", head.CFrame * CFrame.new(spacing, 0, 0), 500, "LampA").Parent = tycoonButtons
		end
		if woodenPathsButton then
			local relativePivot = woodenPathsButton.Head.CFrame:ToObjectSpace(woodenPathsButton:GetPivot())
			woodenPathsButton:PivotTo(head.CFrame * CFrame.new(-spacing, 0, 0) * relativePivot)
		end
	end
	if starterButton and houseSite and not hasHouseButton then
		local pose = houseSite * CFrame.new(0, starterButton.Head.Size.Y / 2, -6)
		Expansion.MakeButton(starterButton, "House", pose, 5000, "House").Parent = tycoonButtons
	end
	for _, button in tycoonButtons:GetChildren() do
		local head = button:FindFirstChild("Head")
		if not head or not head:IsA("BasePart") then continue end
		local item, cost = head:GetAttribute("ItemUnlock"), head:GetAttribute("ItemCost")
		if button.Name:match("^More Land") or (item == "Plot_Small" and head:GetAttribute("Location") == "PlotI") then
			continue
		end
		if type(item) ~= "string" or type(cost) ~= "number" or cost < 0 then
			continue
		end

		self:CloneModel(button)
		button.Parent = nil

		local b = Button.new(self, button)
		table.insert(self.Buttons, b)
	end
	tycoonButtons:Destroy()

	--Owner Sign
	local ownerSign = TemplatePlot:WaitForChild("Sign")
	local ownerClone = ownerSign:Clone()
	local label = ownerClone.Part.SurfaceGui.Background.OwnerLabel
	label.Text = self.Owner.Name .. "'s Tycoon"
	self:CloneModel(ownerClone)
	ownerClone.Parent = self.Instance

	--Player Spawn
	local playerSpawn = TemplatePlot:WaitForChild("PlayerSpawn")
	local playerSpawnClone = playerSpawn:Clone()
	self:ClonePart(playerSpawnClone)
	CollectionService:AddTag(playerSpawnClone, SpawnTag)
	playerSpawnClone:SetAttribute("Owner", self.Owner.UserId)
	playerSpawnClone.Parent = self.Instance
end

function Tycoon:CloneModel(model)
	local modelCFrame = model:GetPivot()
	local relativeCFrame = TemplatePlot.CFrame:ToObjectSpace(modelCFrame)
	model:PivotTo(self.Instance.CFrame:ToWorldSpace(relativeCFrame))
end

function Tycoon:ClonePart(part)
	local relativeCFrame = TemplatePlot.CFrame:ToObjectSpace(part.CFrame)
	part.CFrame = self.Instance.CFrame:ToWorldSpace(relativeCFrame)
end

function Tycoon:CloneItem(item)
	local template = templateItemsFolder:FindFirstChild(item)
	local itemClone = if template then template:Clone()
		elseif item == "House" and houseSite then Expansion.MakeHouse(houseSite) else nil
	if not itemClone then
		warn("Missing tycoon item template: " .. item)
		return false
	end

	if itemClone:IsA("Model") then
		self:CloneModel(itemClone)
	else
		self:ClonePart(itemClone)
	end

	itemClone.Parent = self.Instance.Items
	return true
end

function Tycoon.GetSerializedData(player)
	if not Tycoon.PlayerTycoons[player.UserId] then
		return nil
	end
	local playerTycoon = Tycoon.PlayerTycoons[player.UserId]

	--Should have the fields and teapot tables
	local serializedPlots = {}

	for plotName, plotTable in pairs(playerTycoon.Plots) do
		if not playerTycoon.Plots[plotName] then
			continue
		end

		serializedPlots[plotName] = playerTycoon.Plots[plotName]:GetSerializedData()
	end

	local serializedTable = {
		Unlocked = playerTycoon.Unlocked,
		Plots = serializedPlots,
		Cash = player:GetAttribute("Cash"),
	}

	print(serializedTable)

	return serializedTable
end

function Tycoon:CleanUp()
	self.Instance:SetAttribute("Taken", false)
	self.Instance:SetAttribute("Owner", nil)
	for _, button in self.Buttons do button:Destroy() end
	self.Instance.Buttons:Destroy()
	self.Instance.Items:Destroy()

	for plotName, plotTable in pairs(self.Plots) do
		self.Plots[plotName]:CleanUp()
	end

	self.Instance:Destroy()

	self = nil
end

local function getFieldTable(player, fieldName)
	local tycoon = Tycoon.PlayerTycoons[player.UserId]
	if not tycoon then return nil end
	for _, plot in tycoon.Plots do
		local field = plot.Fields and plot.Fields[fieldName]
		if field then return field end
	end
	return nil
end

function getPlayerTycoon(player)
	if Tycoon.PlayerTycoons[player.UserId] then
		return Tycoon.PlayerTycoons[player.UserId]
	end

	warn("Player data for " .. player.Name .. " was not found")

	return nil
end

function setPlayerTycoon(player, key, value)
	if Tycoon.PlayerTycoons[player.UserId] then
		Tycoon.PlayerTycoons[player.UserId][key] = value
	end

	warn("Failed to update data for " .. player.Name)
end

PlantSeed.OnServerEvent:Connect(function(player, fieldInstance, seed, _seedType, tool)
	if typeof(fieldInstance) ~= "Instance" or not fieldInstance:IsA("BasePart")
		or typeof(tool) ~= "Instance" or not tool:IsA("Tool")
		or not player.Character or tool.Parent ~= player.Character
		or tool:GetAttribute("SeedName") ~= seed then
		return
	end
	local toolQty = tool:GetAttribute("Quantity")
	if typeof(toolQty) ~= "number" or toolQty < 1 then
		return
	end

	local fieldTable = getFieldTable(player, fieldInstance.Name)
	if fieldTable and fieldTable.Instance == fieldInstance and not fieldInstance:GetAttribute("Taken") then
		local success = fieldTable:Plant(seed)

		if not success then
			warn("Failed to plant seed: " .. tostring(seed) .. " on field: " .. fieldInstance.Name)
			return
		end

		toolQty -= 1
		tool:SetAttribute("Quantity", toolQty)
	else
		warn("Field table not found for: " .. fieldInstance.Name)
	end
end)

WaterField.OnServerEvent:Connect(function(player, fieldInstance, tool)
	if typeof(fieldInstance) ~= "Instance" or not fieldInstance:IsA("BasePart")
		or typeof(tool) ~= "Instance" or not tool:IsA("Tool")
		or not player.Character or tool.Parent ~= player.Character
		or tool:GetAttribute("IsWateringCan") ~= true then
		return
	end

	local fieldTable = getFieldTable(player, fieldInstance.Name)
	if fieldTable and fieldTable.Instance == fieldInstance then
		fieldTable:Water()
	end
end)

HarvestPot.OnServerEvent:Connect(function(player, teapot)
	print("HarvestPot event received for teapot at location: " .. teapot:GetAttribute("Location"))
	local fieldTable = getFieldTable(player, teapot:GetAttribute("Location"))
	if fieldTable then
		fieldTable:Harvest()
	else
		warn("Field table not found for teapot location: " .. teapot:GetAttribute("Location"))
	end
end)

return Tycoon

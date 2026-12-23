--[[
    Handles player join: loading player data, tycoon setup
    Handles player leave: saving player data, tycoon cleanup
]]
local CollectionService = game:GetService("CollectionService")
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Tycoon = require(script.Tycoon)
local SeedTool = require(ReplicatedStorage.Shared.Tool)
local seedCatalog = require(script.Parent.ShopHandler.seedData)

local TycoonDataStore = DataStoreService:GetDataStore("TycoonData")

local PLOTS_FOLDER = workspace.Plots

local SpawnTag = "PlayerSpawn"

local STARTING_CASH = 50
local SHOP_TEST_CASH = 1_000_000
local pendingSeeds = {}
local shopTestPlayers = {}

local shopTravel = Instance.new("RemoteEvent")
shopTravel.Name = "ShopTravel"
shopTravel.Parent = ReplicatedStorage:WaitForChild("RemoteEvents")

shopTravel.OnServerEvent:Connect(function(player)
	local tycoon = Tycoon.PlayerTycoons[player.UserId]
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not tycoon or not root or not humanoid or humanoid.Health <= 0 or humanoid.SeatPart then return end

	if character:GetAttribute("AtShop") then
		local spawn = tycoon.Instance:FindFirstChild("PlayerSpawn")
		if not spawn or not spawn:IsA("BasePart") or spawn:GetAttribute("Owner") ~= player.UserId then return end
		root.CFrame = spawn.CFrame
		character:SetAttribute("AtShop", false)
	else
		for _, shop in workspace:GetChildren() do
			if shop.Name ~= "Shop" then continue end
			local waypoint = shop:FindFirstChild("ShopWaypoint", true)
			if not waypoint then continue end
			local destination
			if waypoint:IsA("Attachment") then
				destination = waypoint.WorldCFrame + Vector3.new(0, 3, 0)
			elseif waypoint:IsA("BasePart") then
				destination = waypoint.CFrame + Vector3.new(0, waypoint.Size.Y / 2 + 3, 0)
			end
			if destination then
				root.CFrame = destination
				character:SetAttribute("AtShop", true)
				break
			end
		end
	end
end)

function LoadPlayerTycoonData(userId)
	local success, playerData = pcall(function()
		return TycoonDataStore:GetAsync(tostring(userId))
	end)

	if success then
		return playerData
	end
end

function createTycoon(player, playerData)
	playerData = playerData or nil

	--create tycoon instance
	for _, plotBase in ipairs(PLOTS_FOLDER:GetChildren()) do
		if not plotBase:GetAttribute("Taken") then
			plotBase:SetAttribute("Taken", true)
			plotBase:SetAttribute("Owner", player.UserId)

			local tycoonObject = Tycoon.new(player, plotBase, playerData)
			Tycoon.PlayerTycoons[player.UserId] = tycoonObject
			tycoonObject:Init()

			tycoonObject:ApplySavedData(playerData)

			return
		end
	end
end

function removeTycoon(player)
	if Tycoon.PlayerTycoons[player.UserId] then
		Tycoon.PlayerTycoons[player.UserId]:CleanUp()
		Tycoon.PlayerTycoons[player.UserId] = nil
	end
end

function onPlayerAdded(player)
	--Initialize Player Stats and Spawn them in their tycoon
	if player.Name == "seydou_x" or player.Name == "KaretaHana5734" then
		player:SetAttribute("Cash", 1000000)
	end

	local isShopTest = RunService:IsStudio() and player.Name:lower() == "seydou_x"
	if isShopTest then shopTestPlayers[player] = true end
	local playerData = if isShopTest then { Cash = SHOP_TEST_CASH } else LoadPlayerTycoonData(player.UserId)
	local savedSeeds = playerData and (playerData.Seeds or playerData.Inventory)
	pendingSeeds[player] = if type(savedSeeds) == "table" then savedSeeds else {}

	if playerData then
		--TycoonHandler.ApplySavedData(player, playerData)
		player:SetAttribute("Cash", playerData["Cash"])
	else
		player:SetAttribute("Cash", STARTING_CASH)
	end

	createTycoon(player, playerData)

	player.CharacterAdded:Connect(function(char)
		if char then
			wait()

			local wateringCan = Instance.new("Tool")
			wateringCan.RequiresHandle = false
			wateringCan.Name = "Watering Can"
			wateringCan:SetAttribute("IsWateringCan", true)

			local wateringCanHandler = ReplicatedStorage.Shared:WaitForChild("WateringCanHandler"):Clone()
			wateringCanHandler.Parent = wateringCan
			
			local backpack = player:WaitForChild("Backpack")
			if player.Character ~= char then return end
			wateringCan.Parent = backpack

			for name, quantity in (pendingSeeds[player] or {}) do
				local seed = seedCatalog[name]
				if seed and type(quantity) == "number" and quantity >= 1 and quantity % 1 == 0 then
					SeedTool.new(player, name, seed.Type, quantity):CreateToolInstance()
				end
			end
			pendingSeeds[player] = nil

			for _, spawn in pairs(CollectionService:GetTagged(SpawnTag)) do
				if spawn:GetAttribute("Owner") == player.UserId then
					local humanoidRootPart = char:WaitForChild("HumanoidRootPart")
					humanoidRootPart.CFrame = spawn.CFrame
					break
				end
			end
		end

		char.Humanoid.Died:Connect(function()
			pendingSeeds[player] = SeedTool.GetSeedInventory(player)
			wait(3)
			if player.Parent == Players then player:LoadCharacter() end
		end)
	end)

	player:LoadCharacter()
end

function onPlayerRemoving(player)
	local isShopTest = shopTestPlayers[player]
	shopTestPlayers[player] = nil
	if isShopTest then
		pendingSeeds[player] = nil
		removeTycoon(player)
		return
	end

	local playerSaveData = Tycoon.GetSerializedData(player)
	local seeds = pendingSeeds[player] or SeedTool.GetSeedInventory(player)
	pendingSeeds[player] = nil
	if playerSaveData then
		playerSaveData.Seeds = seeds
		--Save data
		local success, err = pcall(function()
			print(playerSaveData)
			SavePlayerTycoonData(player.UserId, playerSaveData)
		end)

		if not success then
			warn("Failed to save tycoon data for " .. player.Name .. ": " .. err)
		end

		-- Clean up tycoon instance
		removeTycoon(player)
		--Tycoon.PlayerTycoons[player.UserId]:CleanUp()
	end
end

function SavePlayerTycoonData(userId, data)
	-- Convert to JSON-safe format if necessary
	-- (e.g., avoid instances or userdata inside `data`)

	local success, result = pcall(function()
		TycoonDataStore:SetAsync(tostring(userId), data)
	end)

	if not success then
		warn("Failed to save data for userId " .. userId .. ": " .. result)
		return false
	end

	print("Save success!")

	return true
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local catalog = require(ReplicatedStorage.Shared.SeedCatalog)
local Tool = require(ReplicatedStorage.Shared.Tool)
local seedTypes = require(ReplicatedStorage.Shared.Enums).seedTypes
local Tycoon = require(script.Parent.TycoonHandler.Tycoon)
local buySeedEvent = ReplicatedStorage.RemoteEvents.BuySeeds

buySeedEvent.OnServerEvent:Connect(function(player, seedName)
	if type(seedName) ~= "string" then return end
	local seed = catalog.Items[seedName]
	local cash = player:GetAttribute("Cash")
	if not seed or type(cash) ~= "number" then return end

	local tycoon = Tycoon.PlayerTycoons[player.UserId]
	local requiredSize = seedTypes[seed.Type]
	if not tycoon or not requiredSize or tycoon:GetMaxPlotOrder() < requiredSize.Order then
		buySeedEvent:FireClient(player, seedName, false, "Plot locked")
		return
	end

	if cash < seed.Cost then
		buySeedEvent:FireClient(player, seedName, false, "Not enough cash")
		return
	end

	local tool = Tool.new(player, seedName, seed.Type, catalog.PackSize):CreateToolInstance()
	if not tool then
		buySeedEvent:FireClient(player, seedName, false, "Try again")
		return
	end

	player:SetAttribute("Cash", cash - seed.Cost)
	buySeedEvent:FireClient(player, seedName, true, catalog.PackSize)
end)

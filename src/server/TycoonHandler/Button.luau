local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Plot = require(script.Parent.Plot)
local getRequirement = require(script.Parent.Progression)

local playSound = ReplicatedStorage.RemoteEvents.PlaySound

local Button = {}
Button.__index = Button

local DEBOUNCE_COOLDOWN = 1.75

local PLOT_UPGRADES = {
    Plot_Small = { next = "Plot_Medium", label = "Medium Plot: ", color = Color3.fromRGB(204, 142, 105) },
    Plot_Medium = { next = "Plot_Large", label = "Large Plot: ", color = Color3.fromRGB(245, 205, 48) },
    Plot_Large = { next = "Plot_ExtraLarge", label = "Extra Large Plot: ", color = Color3.fromRGB(13, 105, 172) },
}

function Button.new(tycoon, instance)
    local self = setmetatable({}, Button)
    self.Tycoon = tycoon
    self.Model = instance
    self.Instance = instance.Head
    self.Debounce = false
    self.Upgradeable = instance.Head:GetAttribute("Upgradeable") and instance.Head:GetAttribute("Upgradeable") or false
    self.MaxUpgrade = instance.Head:GetAttribute("MaxUpgrade") or 4
    self.Cost = instance.Head:GetAttribute("ItemCost")
    self.Item = instance.Head:GetAttribute("ItemUnlock")
    self.Location = self.Instance:GetAttribute("Location")
    self.TouchConnection = self.Instance.Touched:Connect(function(hit)
        self:OnTouch(hit)
    end)
    return self
end

function Button:OnTouch(hit)
    if self.Debounce or self.Destroyed then return end

    local character = hit.Parent
    local player = Players:GetPlayerFromCharacter(character)
    if not player then return end

    local owner = self.Tycoon.Owner
    if player.UserId ~= owner.UserId then return end
    if getRequirement(self.Tycoon, self.Item, self.Location) then return end

    self.Debounce = true

    local function resetDebounce()
        task.wait(DEBOUNCE_COOLDOWN)
        self.Debounce = false
    end

    local playerCash = player:GetAttribute("Cash")
    if type(playerCash) ~= "number" or playerCash < self.Cost then
        playSound:FireClient(owner, "Error")
        resetDebounce()
        return
    end

    local success, reason = self:UnlockItem()
    if success then
        player:SetAttribute("Cash", playerCash - self.Cost)
        playSound:FireClient(owner, "Buy")
        if not self.Destroyed then self:UpdateButtonForUpgrade() end
        self.Tycoon:RefreshPurchaseLocks()
    else
        playSound:FireClient(owner, "Error")
        if reason then
            local model = self.Model
            local normalLabel = model.Name
            model.Name = reason
            resetDebounce()
            if not self.Destroyed and self.Instance.Parent == model then model.Name = normalLabel end
            return
        end
    end

    resetDebounce()
end

function Button:UnlockItem()
    if self.Upgradeable then
        --Plots are the only items that can be upgraded for now
        if string.sub(self.Item, 1, 4) == "Plot" then
            local success, reason = self:UpgradePlot()
            if not success then
                return false, reason
            end
        end
    else
        if not self:UnlockTycoonItem() then return false end
        self:Destroy()
    end

    return true
end

function Button:UnlockTycoonItem()
    if not self.Tycoon:CloneItem(self.Item) then return false end
    table.insert(self.Tycoon.Unlocked, self.Item)
    return true
end

function Button:UpgradePlot()
    if not self.Location or not self.Tycoon.Instance.Plots:FindFirstChild(self.Location) then return false end
    if self.Tycoon.Plots[self.Location] then
        local success, reason = self.Tycoon.Plots[self.Location]:Upgrade(self.Item)
        if not success then return false, reason end
    else
        local plot = Plot.new(self.Tycoon.Owner, self.Location, self.Tycoon.Instance, self.Item)
        if not plot.PlotInstance then return false end
        self.Tycoon.Plots[self.Location] = plot
    end

    self.Tycoon:UpdateMaxPlotOrder()
    return true
end

-- self.Cost = currentIndex * 75 + (2 * self.Cost) -- new cost
function Button:UpdateButtonForUpgrade(currentProgression)
    currentProgression = currentProgression or nil 
    if currentProgression then
       self.Item = currentProgression
    end

    local upgradeInfo = PLOT_UPGRADES[self.Item]
    local buttonModel = self.Model

    if not upgradeInfo then
        if self.Item == "Plot_ExtraLarge" then
            self:Destroy()
        end
        return
    end

    local plotOrder = { "Plot_Small", "Plot_Medium", "Plot_Large", "Plot_ExtraLarge" }
    local currentIndex = table.find(plotOrder, self.Item)

    if currentIndex then
        self.Cost = currentIndex * 75 + (2 * self.Cost)
    end

    self.Item = upgradeInfo.next
    self.Instance:SetAttribute("ItemUnlock", self.Item)
    self.Instance:SetAttribute("ItemCost", self.Cost)
    self.Instance:SetAttribute("Cost", self.Cost)

    self:UpdateButtonLabel(buttonModel, upgradeInfo.label, self.Cost)

    local tweenInfo = TweenInfo.new(1.5, Enum.EasingStyle.Bounce)
    local changeColor = TweenService:Create(self.Instance, tweenInfo, { Color = upgradeInfo.color })

    changeColor:Play()

    if currentIndex >= self.MaxUpgrade then
        self:Destroy()
    end
end

function Button:UpdateButtonLabel(buttonModel, label, cost)
    buttonModel.Name = label .. tostring(cost)
end

function Button:RefreshLock()
    if self.Destroyed then return end
    if self.Instance.Parent ~= self.Model then
        self:Destroy()
        return
    end
    local reason = getRequirement(self.Tycoon, self.Item, self.Location)
    self.Instance:SetAttribute("LockedReason", reason)
    self.Model.Parent = if reason then nil else self.Tycoon.Instance.Buttons
end

function Button:Destroy()
    if self.Destroyed then return end
    self.Destroyed = true
    self.TouchConnection:Disconnect()
    self.Model:Destroy()
end

return Button

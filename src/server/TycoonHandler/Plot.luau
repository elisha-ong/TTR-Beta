local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Field = require(script.Parent.Field)

local Plot = {}
Plot.__index = Plot

function Plot.new(player, location, tycoonInstance, plotType)
    local self = setmetatable({}, Plot)
    self.Owner = player
    self.Location = location
    self.Tycoon = tycoonInstance
    self.Type = plotType
    self.Fields = {}

    self:Init()

    return self
end

function Plot:Init()
	local placeHolder = self.Tycoon.Plots:WaitForChild(self.Location)
	if not placeHolder then
		warn("PlaceHolder not found for: " .. self.Location)
		return
	end

    local plotModel = ReplicatedStorage.Assets:FindFirstChild(self.Type)
    if not plotModel then
        warn("Plot model not found: " .. self.Type)
        return
    end

	local plotClone = plotModel:Clone()
	if not plotClone then
		warn("Plot clone not found: " .. self.Type)
		return
	end
    self.PlotInstance = plotClone
    self.PlotInstance.Parent = placeHolder
    self.PlotInstance:PivotTo(placeHolder.CFrame)
    placeHolder:SetAttribute("Owner", self.Owner.UserId)

    --Initialize Fields--
    local locationSuffix = string.sub(self.Location, 5, 6)
    local fieldType = string.sub(self.Type, 6)
    for _, field in plotClone:GetChildren() do
        if field.Name ~= "Base" then
            field.Name = locationSuffix .. field.Name

            local newFieldObject = Field.new(self.Owner, field, fieldType)
            self.Fields[field.Name] = newFieldObject
        end
    end
end

local function findFirstChildWithTag(parent, tag)
    if not parent then return nil end

    for _, child in ipairs(parent:GetChildren()) do
        if child:HasTag(tag) then
            return child
        end
    end
end

function Plot:Upgrade(newPlotName)
    -- Safety check: Ensure no teapots exist before upgrading
    for _, field in pairs(self.Fields) do
        local teapot = field:GetTeapotInstance()
        if teapot and teapot.Parent == field.Instance then
            return false, "Harvest the teapots on this plot first"
        end
    end

    -- Store reference to placeholder
    local placeHolder = self.Tycoon.Plots:FindFirstChild(self.Location)
    if not placeHolder then
        warn("Placeholder not found at location: " .. self.Location)
        return false, "Plot location unavailable"
    end

    local newPlotModel = ReplicatedStorage.Assets:FindFirstChild(newPlotName)
    if not newPlotModel then
        warn("New plot model not found: " .. newPlotName)
        return false, "Upgrade unavailable"
    end
    local newClone = newPlotModel:Clone()

    -- Clean up old plot instance and fields
    if self.PlotInstance then
        self.PlotInstance:Destroy()
        self.PlotInstance = nil
    end
    self.Fields = {}

    -- Place the replacement plot.
    self.PlotInstance = newClone
    self.PlotInstance.Parent = placeHolder
    self.PlotInstance:PivotTo(placeHolder.CFrame)
    placeHolder:SetAttribute("Owner", self.Owner.UserId)

    -- Update type
    self.Type = newPlotName

    -- Reinitialize Fields
    local locationSuffix = string.sub(self.Location, 5, 6)
    local fieldType = string.sub(self.Type, 6)
    for _, field in newClone:GetChildren() do
        if field.Name ~= "Base" then
            field.Name = locationSuffix .. field.Name
            self.Fields[field.Name] = Field.new(self.Owner, field, fieldType)
        end
    end

    return true
end

function Plot:CleanUp()
    if self.PlotInstance then
        self.PlotInstance:Destroy()
    end

    for fieldName, fieldTable in pairs(self.Fields) do
        self.Fields[fieldName]:CleanUp()
        print("Cleaned")
    end
    
    self = {}
end

function Plot:ApplySavedData(savedFields)
    -- Apply saved data to each field
    for fieldName, fieldData in pairs(savedFields) do
        if self.Fields[fieldName] then
            self.Fields[fieldName]:ApplySavedData(fieldData)
        end
    end
end

--TODO:
--Iterate through the plot, field, and teapot tables to retrieve
---Serializable data
function Plot:GetSerializedData()
    local saveData = {
        Type = self.Type,
        Fields = {},
    }

    for fieldName, fieldTable in pairs(self.Fields) do
        saveData.Fields[fieldName] = fieldTable:GetSerializedData()
    end
    
    return saveData
end


return Plot

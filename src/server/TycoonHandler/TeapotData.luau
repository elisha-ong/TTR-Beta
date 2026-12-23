
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local seedTypes = require(ReplicatedStorage.Shared.Enums).seedTypes
local catalog = require(ReplicatedStorage.Shared:WaitForChild("SeedCatalog"))

local teapotData = {
    ["Adurite"] = { MaxSize = Vector3.new(5,4,10), MaxValue = 50 },
    ["Amazonite"] = { MaxSize = Vector3.new(9,8,14), MaxValue = 70 },
    ["Original"] = { MaxSize = Vector3.new(4,3,7), MaxValue = 10 },
    ["Amethyst"] = { MaxSize = Vector3.new(12,11,17), MaxValue = 200 },
    ["Disco"] = { MaxSize = Vector3.new(15,14,20), MaxValue = 300 },
    ["Golden"] = { MaxSize = Vector3.new(10,9,15), MaxValue = 100 },
    ["Diamond"] = { MaxSize = Vector3.new(38,37,59), MaxValue = 1500 },
    ["Emerald"] = { MaxSize = Vector3.new(40,39,61), MaxValue = 2000 },
    ["Heavenly"] = { MaxSize = Vector3.new(46,45,75), MaxValue = 3000 },
    ["Lilypad"] = { MaxSize = Vector3.new(70,71,101), MaxValue = 20000 },
    ["Rainbow"] = { MaxSize = Vector3.new(60,61,91), MaxValue = 10000 },
    ["StarPot"] = { MaxSize = Vector3.new(80,81,111), MaxValue = 30000 },
}

for name, data in teapotData do
    data.Type = seedTypes[catalog.Items[name].Type]
end

return teapotData

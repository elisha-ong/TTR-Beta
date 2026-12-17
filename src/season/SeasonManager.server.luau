local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local seasonChanged = ReplicatedStorage:WaitForChild("SeasonChanged")
local seasons = { "WINTER", "SPRING", "SUMMER", "FALL" }
local seasonDuration = 5 * 60
local seasonIndex = 3

while true do
	local season = seasons[seasonIndex]
	local startsAt = workspace:GetServerTimeNow()
	ReplicatedStorage:SetAttribute("SeasonStartsAt", startsAt)
	ReplicatedStorage:SetAttribute("SeasonEndsAt", startsAt + seasonDuration)
	ReplicatedStorage:SetAttribute("CurrentSeason", season)
	seasonChanged:FireAllClients(season)
	if RunService:IsStudio() then
		print(string.format("[TTR SeasonManager] %s (%d seconds)", season, seasonDuration))
	end
	task.wait(seasonDuration)
	seasonIndex = seasonIndex % #seasons + 1
end

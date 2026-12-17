local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local seasonChanged = ReplicatedStorage:WaitForChild("SeasonChanged")

local ink = Color3.fromRGB(48, 31, 36)
local cream = Color3.fromRGB(255, 232, 187)
local gold = Color3.fromRGB(204, 134, 75)
local paper = Color3.fromRGB(247, 206, 152)

local seasons = {
	SPRING = { "Spring", Color3.fromRGB(235, 135, 162),
		{ "..p.p..", ".ppppp.", "..pwp..", ".ppppp.", "...g...", ".ggg...", "...ggg." } },
	SUMMER = { "Summer", Color3.fromRGB(255, 194, 76),
		{ "...p...", ".p...p.", "..ppp..", "p.ppp.p", "..ppp..", ".p...p.", "...p..." } },
	FALL = { "Fall", Color3.fromRGB(226, 113, 65),
		{ ".....pp", "...pppp", "..ppwpp", ".ppwpp.", ".pwpp..", ".wp....", "g......" } },
	WINTER = { "Winter", Color3.fromRGB(155, 220, 245),
		{ "p..p..p", ".p.p.p.", "..ppp..", "ppppppp", "..ppp..", ".p.p.p.", "p..p..p" } },
}

local gui = Instance.new("ScreenGui")
gui.Name = "SeasonClock"
gui.ResetOnSpawn = false
gui.DisplayOrder = 3
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local function block(parent, name, x, y, width, height, color)
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BorderSizePixel = 0
	frame.Position = UDim2.fromOffset(x, y)
	frame.Size = UDim2.fromOffset(width, height)
	frame.BackgroundColor3 = color
	frame.Parent = parent
	return frame
end

local function label(parent, name, x, y, width, height, size, color)
	local text = Instance.new("TextLabel")
	text.Name = name
	text.BackgroundTransparency = 1
	text.Position = UDim2.fromOffset(x, y)
	text.Size = UDim2.fromOffset(width, height)
	text.Font = Enum.Font.Arcade
	text.TextSize = size
	text.TextColor3 = color
	text.Text = ""
	text.Parent = parent
	return text
end

local panel = block(gui, "ClockCase", -16, 16, 172, 68, ink)
panel.AnchorPoint = Vector2.new(1, 0)
panel.Position = UDim2.new(1, -16, 0, 16)
block(panel, "BrassRim", 3, 3, 166, 62, gold)
local badge = block(panel, "SeasonBadge", 8, 8, 48, 52, Color3.fromRGB(72, 60, 84))
local sprite = block(badge, "PixelIcon", 10, 12, 28, 28, ink)
sprite.BackgroundTransparency = 1
block(panel, "ClockFace", 61, 8, 103, 52, paper)
block(panel, "Divider", 66, 33, 93, 2, gold)
local seasonLabel = label(panel, "Season", 61, 8, 103, 25, 16, ink)
local timeLabel = label(panel, "Time", 61, 35, 103, 25, 15, ink)

local function updateSeason(seasonName)
	local season = seasons[seasonName]
	sprite:ClearAllChildren()
	seasonLabel.Text = season and season[1] or "Season"
	if not season then
		return
	end
	local colors = { p = season[2], w = cream, g = Color3.fromRGB(123, 173, 92) }
	for y, row in ipairs(season[3]) do
		for x = 1, #row do
			local color = colors[row:sub(x, x)]
			if color then
				block(sprite, "Pixel", (x - 1) * 4, (y - 1) * 4, 4, 4, color)
			end
		end
	end
end

local function updateClock()
	local minutes = ReplicatedStorage:GetAttribute("CalendarMinutes")
	if typeof(minutes) ~= "number" then
		timeLabel.Text = "--:--"
		return
	end
	local hour = math.floor(minutes / 60)
	timeLabel.Text = string.format("%d:%02d %s", (hour - 1) % 12 + 1, minutes % 60, hour < 12 and "AM" or "PM")
	badge.BackgroundColor3 = (hour < 6 or hour >= 18)
		and Color3.fromRGB(47, 46, 83) or Color3.fromRGB(68, 105, 112)
end

-- The event also supports places still running the original season manager.
seasonChanged.OnClientEvent:Connect(updateSeason)
ReplicatedStorage:GetAttributeChangedSignal("CalendarMinutes"):Connect(updateClock)
updateSeason(ReplicatedStorage:GetAttribute("CurrentSeason"))
updateClock()

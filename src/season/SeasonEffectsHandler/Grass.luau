local TweenService = game:GetService("TweenService")

local Grass = {}
Grass.__index = Grass

local ColorPalettes = {
	SPRING = {
		Color3.fromRGB(60, 179, 113),
		Color3.fromRGB(34, 139, 34),
		Color3.fromRGB(50, 205, 50),
	},
	SUMMER = {
		Color3.fromRGB(0, 128, 0),
		Color3.fromRGB(46, 139, 87),
		Color3.fromRGB(60, 179, 113),
	},
	FALL = {
		Color3.fromRGB(255, 165, 0),
		Color3.fromRGB(255, 69, 0),
		Color3.fromRGB(210, 105, 30),
		Color3.fromRGB(184, 134, 11),
	},
	WINTER = {
		Color3.fromRGB(255, 255, 255),
		Color3.fromRGB(230, 230, 250),
		Color3.fromRGB(200, 200, 200),
	},
}

local function getRandomColor(season: string)
	local palette = ColorPalettes[season]
	return palette[math.random(1, #palette)]
end

function Grass.new(instance: BasePart)
	local self = setmetatable({}, Grass)
	self.Instance = instance
	return self
end
--Apply color based on new season
function Grass:ApplySeason(currentSeason: string, duration: number?)
	local grass = self.Instance
	local randomColor = getRandomColor(currentSeason)
	local randomDuration = duration or math.random(5, 20)

	local tween = TweenService:Create(
		grass,
		TweenInfo.new(randomDuration, Enum.EasingStyle.Linear),
		{Color = randomColor}
	)

	tween:Play()
end

return Grass

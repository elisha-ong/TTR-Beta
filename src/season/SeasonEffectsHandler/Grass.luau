local TweenService = game:GetService("TweenService")

local Grass = {}
Grass.__index = Grass

local ColorPalettes = {
	SPRING = {
		Color3.fromRGB(78, 148, 77),
		Color3.fromRGB(82, 153, 80),
		Color3.fromRGB(75, 145, 74),
	},
	SUMMER = {
		Color3.fromRGB(66, 135, 68),
		Color3.fromRGB(70, 139, 71),
		Color3.fromRGB(63, 132, 66),
	},
	FALL = {
		Color3.fromRGB(119, 132, 68),
		Color3.fromRGB(124, 136, 71),
		Color3.fromRGB(115, 129, 66),
	},
	WINTER = {
		Color3.fromRGB(113, 139, 122),
		Color3.fromRGB(117, 143, 126),
		Color3.fromRGB(109, 136, 119),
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
	self:Stop()
	local grass = self.Instance
	local randomColor = getRandomColor(currentSeason)
	local randomDuration = duration or math.random(5, 20)

	self.Tween = TweenService:Create(
		grass,
		TweenInfo.new(randomDuration, Enum.EasingStyle.Linear),
		{Color = randomColor}
	)

	self.Tween:Play()
end

function Grass:Stop()
	if self.Tween then
		self.Tween:Cancel()
		self.Tween = nil
	end
end

return Grass

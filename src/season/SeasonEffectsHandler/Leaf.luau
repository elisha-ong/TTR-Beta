local TweenService = game:GetService("TweenService")

local Leaf = {}
Leaf.__index = Leaf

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

function Leaf.new(part)
	local self = setmetatable({}, Leaf)
	self.Instance = part
	self.Season = "SUMMER"

	return self
end

function Leaf:GetRandomColor(season)
	local palette = ColorPalettes[season]
	if not palette then return self.Instance.Color end
	return palette[math.random(1, #palette)]
end

function Leaf:ApplySeason(season)
	if self.FadeTween then
		self.FadeTween:Cancel()
		self.FadeTween = nil
	end
	self.Season = season
	local leaf = self.Instance
	local randomColor = self:GetRandomColor(season)

	if season == "WINTER" then
		leaf.Transparency = 1
	elseif season == "SPRING" then
		self:Grow()
	elseif season == "SUMMER" then
		self:ChangeLeafColor(randomColor)
	elseif season == "FALL" then
		self:ChangeLeafColor(randomColor)
	end
end

function Leaf:Grow()
	local leaf = self.Instance
	local currentSize = leaf.Size
	local randomDuration = math.random(5,15)

	leaf.Size = Vector3.new(0, 0, 0)
	leaf.Color = self:GetRandomColor("SPRING")
	leaf.Transparency = 0

	local growTween = TweenService:Create(
		leaf,
		TweenInfo.new(randomDuration, Enum.EasingStyle.Linear),
		{Size = currentSize}
	)
	growTween:Play()
end

function Leaf:ChangeLeafColor(randomColor, duration)
	local leaf = self.Instance
	--leaf.Color = randomColor

	local randomDuration = duration or math.random(5, 20)

	local tween = TweenService:Create(
		leaf,
		TweenInfo.new(randomDuration, Enum.EasingStyle.Linear),
		{Color = randomColor}
	)

	tween:Play()
end

function Leaf:Fade(duration)
	if self.FadeTween then self.FadeTween:Cancel() end
	if self.Instance.Transparency >= 1 then return end
	self.FadeTween = TweenService:Create(self.Instance, TweenInfo.new(duration), { Transparency = 1 })
	self.FadeTween:Play()
end

return Leaf

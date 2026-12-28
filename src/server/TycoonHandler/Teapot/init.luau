local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local ProximityPromptService = game:GetService("ProximityPromptService")

local TeapotData = require(script.Parent.TeapotData)
local TeapotEffects = require(script.TeapotEffects)
local discoPalette = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("DiscoPalette"))
local getUtahSize = require(ReplicatedStorage.Shared:WaitForChild("SmallTeapotSizing"))
local seedTypes = require(ReplicatedStorage.Shared.Enums).seedTypes
local extraLargeOrder = seedTypes.ExtraLarge.Order
local variantColors = {}
for _, variant in require(ReplicatedStorage.Shared.OriginalVariants) do
	variantColors[variant.Id] = variant.Color
end

local Teapot = {}
Teapot.__index = Teapot

local random = Random.new()

-- Add this near the top of your module
local MUTATION_CHANCE = 0.15 -- 15% chance
local MUTATION_VALUE_MULTIPLIER_RANGE = { 1.2, 1.5 } -- between +20% and +50%

-- Optional: a table of visual indicators for mutations
local MutationVisuals = {
	Color = Color3.fromRGB(255, 223, 0), -- golden glow
	ParticleEffect = "MutationParticles", -- name of particle in ReplicatedStorage
}

local MUTATION_CHANCE = 0.15 -- 15% chance overall
local MutationTypes = {
	Golden = {
		ValueMultiplier = function()
			return random:NextNumber(1.3, 1.7)
		end,
		ApplyVisual = function(teapot)
			local color = variantColors.Golden
			local basePart = teapot.Instance:IsA("BasePart") and teapot.Instance
				or teapot.Instance:FindFirstChildWhichIsA("BasePart")
			if basePart then
				basePart.Color = color
			end
			local particles = ReplicatedStorage:FindFirstChild("GoldenParticles")
			if particles then
				local p = particles:Clone()
				p.Parent = teapot.Instance
				p.Enabled = true
			end
		end,
	},
	Giant = {
		SizeMultiplier = function()
			return random:NextNumber(1.2, 1.5)
		end,
		ValueMultiplier = function()
			return random:NextNumber(1.1, 1.3)
		end,
		ApplyVisual = function(teapot)
			local basePart = teapot.Instance:IsA("BasePart") and teapot.Instance
				or teapot.Instance:FindFirstChildWhichIsA("BasePart")
			if basePart then
				basePart.Color = variantColors.Giant
			end
		end,
	},
	FastGrower = {
		GrowthRateMultiplier = function()
			return random:NextNumber(0.5, 0.75)
		end, -- lower = faster
		ApplyVisual = function(teapot)
			local basePart = teapot.Instance:IsA("BasePart") and teapot.Instance
				or teapot.Instance:FindFirstChildWhichIsA("BasePart")
			if basePart then
				basePart.Color = variantColors.FastGrower
			end
		end,
	},
	DoubleValue = {
		ValueMultiplier = function()
			return 2
		end,
		ApplyVisual = function(teapot)
			local basePart = teapot.Instance:IsA("BasePart") and teapot.Instance
				or teapot.Instance:FindFirstChildWhichIsA("BasePart")
			if basePart then
				basePart.Color = variantColors.DoubleValue
			end
		end,
	},
	Miniature = {
		SizeMultiplier = function()
			return random:NextNumber(0.5, 0.7)
		end,
		ValueMultiplier = function()
			return random:NextNumber(1.8, 2.2)
		end,
		ApplyVisual = function(teapot)
			local basePart = teapot.Instance:IsA("BasePart") and teapot.Instance
				or teapot.Instance:FindFirstChildWhichIsA("BasePart")
			if basePart then
				basePart.Color = variantColors.Miniature
			end
		end,
	},
	Radiant = {
		ValueMultiplier = function()
			return random:NextNumber(1.15, 1.3)
		end,
		ApplyVisual = function(teapot)
			local glow = ReplicatedStorage:FindFirstChild("RadiantParticles")
			if glow then
				local g = glow:Clone()
				g.Parent = teapot.Instance
				g.Enabled = true
			end
		end,
	},
}

local function addVariantSparkles(teapot)
	local color = teapot.Name == "Original" and variantColors[teapot.MutationType]
	if not color then return end

	local sparkles = Instance.new("ParticleEmitter")
	sparkles.Name = "VariantSparkles"
	sparkles.Texture = "rbxasset://textures/sparkle.png"
	sparkles.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.55), Color3.new(1, 1, 1))
	sparkles.Shape = Enum.ParticleEmitterShape.Sphere
	sparkles.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	sparkles.Rate = 3
	sparkles.Lifetime = NumberRange.new(0.65, 1)
	sparkles.Speed = NumberRange.new(0.2, 0.5)
	sparkles.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.10),
		NumberSequenceKeypoint.new(0.28, 0.28),
		NumberSequenceKeypoint.new(1, 0.08),
	})
	sparkles.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.24, 0.15),
		NumberSequenceKeypoint.new(1, 1),
	})
	sparkles.LightEmission = 0.65
	sparkles.Parent = teapot.Instance
end

local function applyRandomMutation(self)
	if random:NextNumber() > MUTATION_CHANCE then
		self.IsMutated = false
		self.MutationType = nil
		self.MutationEffects = {}
		return
	end

	-- Pick random mutation type
	local keys = {}
	for k in pairs(MutationTypes) do
		table.insert(keys, k)
	end
	local mutationName = keys[random:NextInteger(1, #keys)]
	local mutation = MutationTypes[mutationName]

	self.IsMutated = true
	self.MutationType = mutationName
	self.MutationEffects = {}

	-- Apply numerical effects
	if mutation.ValueMultiplier then
		local mult = mutation.ValueMultiplier()
		self.MutationEffects.ValueMultiplier = mult
		self.MaxValue = math.floor(self.MaxValue * mult)
	end
	if mutation.SizeMultiplier then
		local mult = mutation.SizeMultiplier()
		self.MutationEffects.SizeMultiplier = mult
		self.Instance.Size *= mult
		self.CurrentSize = self.Instance.Size
	end
	if mutation.GrowthRateMultiplier then
		local mult = mutation.GrowthRateMultiplier()
		self.MutationEffects.GrowthRateMultiplier = mult
		self.Type = table.clone(self.Type)
		self.Type.GrowthRate = self.Type.GrowthRate * mult
	end

	-- Apply visuals
	if mutation.ApplyVisual then
		mutation.ApplyVisual(self)
	end
	addVariantSparkles(self)
end

local function getRandomizedAngle()
	local angle = random:NextInteger(0, 180)
	return CFrame.fromEulerAngles(0, angle, 0)
end

function Teapot:PositionOnField(heightOffset)
	local field = self.FieldInstance
	local position = field.Position + Vector3.new(0, 0.5 + heightOffset, 0)
	if self.ExtraLargeRotation then
		self.Instance.CFrame = CFrame.new(position) * self.ExtraLargeRotation
	else
		self.Instance:PivotTo(CFrame.new(position) * getRandomizedAngle())
	end
end

local function createProximityPrompt(teapotInstance, teapotObject)
	local anchor = Instance.new("Attachment")
	anchor.Name = "HarvestPromptAnchor"
	anchor.Parent = teapotInstance

	local proximityPrompt = Instance.new("ProximityPrompt")
	proximityPrompt.ActionText = "Harvest"
	proximityPrompt.Enabled = false
	proximityPrompt.HoldDuration = 1.5
	proximityPrompt.RequiresLineOfSight = false
	proximityPrompt.Parent = anchor

	local function updateReach()
		local size = teapotInstance.Size
		anchor.Position = Vector3.new(0, -math.max(0, size.Y / 2 - 3), 0)
		local horizontalRadius = Vector2.new(size.X, size.Z).Magnitude / 2
		proximityPrompt.MaxActivationDistance = 10 + math.ceil(horizontalRadius)
	end
	updateReach()

	-- Connect the proximity prompt trigger to the harvest function
	proximityPrompt.Triggered:Connect(function(player)
		if player.UserId == teapotInstance:GetAttribute("Owner") then
			teapotObject:Harvest()
		end
	end)

	return proximityPrompt, updateReach
end

function Teapot.FromSerializedData(owner, savedData, fieldInstance)
	local self = setmetatable({}, Teapot)

	self.Owner = owner
	self.Name = savedData.Name
	self.FieldInstance = fieldInstance
	self.CurrentSize = savedData.CurrentSize or 0
	self.CurrentValue = savedData.CurrentValue or 0
	self.MaxValue = TeapotData[self.Name].MaxValue
	self.Type = TeapotData[self.Name].Type
	self.Instance = nil

	self:Init()

	-- If mutation data is saved, restore it; otherwise possibly apply new one
	if savedData.IsMutated and savedData.MutationType then
		local mutation = MutationTypes[savedData.MutationType]
		if mutation then
			self.IsMutated = true
			self.MutationType = savedData.MutationType
			self.MutationEffects = savedData.MutationEffects or {}

			if self.MutationEffects.ValueMultiplier then
				self.MaxValue = math.floor(self.MaxValue * self.MutationEffects.ValueMultiplier)
			end
			if self.MutationEffects.SizeMultiplier then
				self.Instance.Size *= self.MutationEffects.SizeMultiplier
				self.CurrentSize = self.Instance.Size
			end
			if self.MutationEffects.GrowthRateMultiplier then
				self.Type = table.clone(self.Type)
				self.Type.GrowthRate = self.Type.GrowthRate * self.MutationEffects.GrowthRateMultiplier
			end

			if mutation.ApplyVisual then
				mutation.ApplyVisual(self)
			end
			addVariantSparkles(self)
		end
	end

	-- Position the teapot at the field instance first
	self:PositionOnField(0)
	self.OriginalCFrame = self.Instance.CFrame

	self:ApplySavedData(savedData)
	if self.Type.Order >= seedTypes.Large.Order then TeapotEffects.SoftenParticles(self.Instance) end

	return self
end

function Teapot.new(owner, name, fieldInstance)
	local self = setmetatable({}, Teapot)
	self.Owner = owner
	self.Name = name --Saved
	self.FieldInstance = fieldInstance
	self.CurrentSize = 0 --Saved
	self.CurrentValue = 0 --Saved
	self.MaxValue = TeapotData[self.Name].MaxValue
	self.Type = TeapotData[self.Name].Type
	self.Instance = nil
	self:Init()
	applyRandomMutation(self)
	if self.Type.Order >= seedTypes.Large.Order then TeapotEffects.SoftenParticles(self.Instance) end
	return self
end

function Teapot:Init()
	local teapot = ReplicatedStorage.Teapots:FindFirstChild(self.Name)
	self.Instance = teapot:Clone()
	local templateSize = self.Instance.Size
	local sizeLimit = TeapotData[self.Name].MaxSize
	local templateScaleLimit = sizeLimit / templateSize
	self.LegacyBaseDepth = templateSize.Z
	self.LegacyProportionalDepth = templateSize.Z
		* math.max(1, math.min(templateScaleLimit.X, templateScaleLimit.Y, templateScaleLimit.Z))
	local utahSize = getUtahSize(templateSize, self.Name)
	self.UsesUtahProportions = utahSize ~= nil
	self.BaseSize = utahSize or templateSize
	local scaleLimit = sizeLimit / self.BaseSize
	local maxScale = math.max(1, math.min(scaleLimit.X, scaleLimit.Y, scaleLimit.Z))
	if self.Type.Order == extraLargeOrder then
		local field = self.FieldInstance
		local width = field.Size.X * 0.94
		local depth = field.Size.Z * 0.94
		local straight = math.min(width / self.BaseSize.X, depth / self.BaseSize.Z)
		local sideways = math.min(width / self.BaseSize.Z, depth / self.BaseSize.X)
		local angle = if sideways > straight then math.pi / 2 else 0
		self.ExtraLargeRotation = field.CFrame.Rotation * CFrame.Angles(0, angle, 0)
		maxScale = math.min(maxScale * 0.75, math.max(straight, sideways))
	end
	self.MaxSize = self.BaseSize * maxScale
	if maxScale < 1 then self.BaseSize = self.MaxSize end
	self.Instance.Size = self.BaseSize
	local sourceGrowth = math.max(0, sizeLimit.Z - templateSize.Z)
	local proportionalGrowth = self.MaxSize.Z - self.BaseSize.Z
	self.GrowthDepthMultiplier = if proportionalGrowth > 0 then sourceGrowth / proportionalGrowth else 1
	if self.Name == "Disco" then
		self.Instance.Color = discoPalette.Colors[discoPalette.NextIndex(random)]
	end
	self:PositionOnField((self.BaseSize.Y - templateSize.Y) / 2)
	if self.Name == "StarPot" then
		local star = self.Instance:FindFirstChild("Star")
		if star and star:IsA("BasePart") then
			star.Anchored = true
			star.CanCollide = false
			star.CanTouch = false
			star.CanQuery = false
		end
	end
	self.OriginalCFrame = self.Instance.CFrame
	self.Instance.Anchored = true
	self.Instance.Parent = self.FieldInstance

	--Initialize Teapot Attributes--
	self.Instance:SetAttribute("Owner", self.Owner.UserId)
	self.Instance:SetAttribute("Location", self.FieldInstance.Name)
	self.Instance:SetAttribute("Growing", false)

	local currentValue = Instance.new("IntValue")
	currentValue.Name = "CurrentValue"
	currentValue.Value = 0
	currentValue.Parent = self.Instance
	currentValue.Changed:Connect(function(value)
		self.CurrentValue = value
	end)

	-- Add proximity prompt for harvesting
	local prompt, updatePromptReach = createProximityPrompt(self.Instance, self)
	self.ProximityPrompt = prompt

	--Instance Size Change Signal
	self.Instance:GetPropertyChangedSignal("Size"):Connect(function()
		self.CurrentSize = self.Instance.Size
		if prompt.Parent then updatePromptReach() end
	end)

	CollectionService:AddTag(self.Instance, "Teapot")
	if self.Name == "Disco" then
		CollectionService:AddTag(self.Instance, "DiscoTeapot")
	end
	self:ConnectPromptEvents()
end

local function hasReachedMaxSize(size, maxSize)
	local tolerance = 0.001
	return size.X >= maxSize.X - tolerance and size.Y >= maxSize.Y - tolerance and size.Z >= maxSize.Z - tolerance
end

function Teapot:MarkMature()
	self.IsMature = true
	self.Instance:SetAttribute("HarvestReadyAt", nil)
	self.Instance:SetAttribute("Growing", false)
	self.ProximityPrompt.Enabled = true
end

function Teapot:CreateGrowTween()
	-- Clamp the target size so it never exceeds MaxSize
	local currentSize = self.Instance.Size
	local maxSize = self.MaxSize

	-- If already at or above max size, do not grow further
	if hasReachedMaxSize(currentSize, maxSize) then
		self.GrowTween = nil
		self.GrowValueTween = nil
		return
	end

	-- Tween to MaxSize, not current + MaxSize
	local tweenGoal = {}
	tweenGoal.Size = maxSize

	local heightDiff = (maxSize.Y - currentSize.Y) / 2
	tweenGoal.Position =
		Vector3.new(self.Instance.Position.X, self.Instance.Position.Y + heightDiff, self.Instance.Position.Z)

	local growTime = (maxSize.Z - currentSize.Z) * self.GrowthDepthMultiplier * self.Type.GrowthRate
	local tweenInfo =
		TweenInfo.new(math.max(growTime, 0.1), Enum.EasingStyle.Sine, Enum.EasingDirection.In, 0, false, 0)

	self.GrowTween = TweenService:Create(self.Instance, tweenInfo, tweenGoal)

	local currentValue = self.Instance:FindFirstChild("CurrentValue")

	if currentValue then
		self.GrowValueTween = TweenService:Create(currentValue, tweenInfo, { Value = self.MaxValue })
	else
		self.GrowValueTween = nil
	end
	return tweenInfo.Time
end

function Teapot:Grow()
	if self.IsMature or self.Instance:GetAttribute("Growing") then return end
	local duration = self:CreateGrowTween()
	local currentValue = self.Instance:FindFirstChild("CurrentValue")
	local growTween = self.GrowTween

	local function finishGrowth()
		self.CurrentValue = self.MaxValue
		if currentValue then currentValue.Value = self.MaxValue end
		self:MarkMature()
	end

	if not growTween then
		finishGrowth()
		return
	end
	self.Instance:SetAttribute("Growing", true)
	self.Instance:SetAttribute("HarvestReadyAt", workspace:GetServerTimeNow() + duration)
	growTween.Completed:Once(function(state)
		if state == Enum.PlaybackState.Completed and self.GrowTween == growTween and self.Instance.Parent then
			finishGrowth()
		end
	end)
	growTween:Play()
	if self.GrowValueTween then self.GrowValueTween:Play() end
end

function Teapot:PauseGrowTween()
	if self.GrowTween and self.GrowTween.PlaybackState == Enum.PlaybackState.Playing then
		self.GrowTween:Pause()
		local readyAt = self.Instance:GetAttribute("HarvestReadyAt")
		if readyAt then
			self.PausedGrowthRemaining = math.max(0, readyAt - workspace:GetServerTimeNow())
			self.Instance:SetAttribute("HarvestReadyAt", nil)
		end
	end

	if self.GrowValueTween and self.GrowValueTween.PlaybackState == Enum.PlaybackState.Playing then
		self.GrowValueTween:Pause()
	end
end

function Teapot:ResumeGrowTween()
	if self.GrowTween and self.GrowTween.PlaybackState == Enum.PlaybackState.Paused then
		if self.PausedGrowthRemaining then
			self.Instance:SetAttribute("HarvestReadyAt", workspace:GetServerTimeNow() + self.PausedGrowthRemaining)
			self.PausedGrowthRemaining = nil
		end
		self.GrowTween:Play()
	end

	if self.GrowValueTween and self.GrowValueTween.PlaybackState == Enum.PlaybackState.Paused then
		self.GrowValueTween:Play()
	end
end

-- Hook up ProximityPrompt hold events for this teapot
function Teapot:ConnectPromptEvents()
	if not self.ProximityPrompt then
		return
	end
	if self._promptConnections then
		for _, conn in ipairs(self._promptConnections) do
			conn:Disconnect()
		end
	end

	self._promptConnections = {}

	local function isOwner(player)
		return player and player.UserId == self.Instance:GetAttribute("Owner")
	end
	table.insert(
		self._promptConnections,
		ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt, player)
			if prompt == self.ProximityPrompt and isOwner(player) then
				self:PauseGrowTween()
				TeapotEffects.AttachParticles(self.Instance, self.Type.Order >= seedTypes.Large.Order)
				TeapotEffects.PlayEffect(self.Instance)
				TeapotEffects.StartShaking(self.Instance)
			end
		end)
	)
	table.insert(
		self._promptConnections,
		ProximityPromptService.PromptButtonHoldEnded:Connect(function(prompt, player)
			if prompt == self.ProximityPrompt and isOwner(player) then
				self:ResumeGrowTween()
				TeapotEffects.StopEffect(self.Instance)
				TeapotEffects.StopShaking(self.Instance)
			end
		end)
	)
end

function Teapot:ApplySavedData(data)
	if not data then
		return
	end

	local heightCorrection = 0
	if data.CurrentSize then
		local savedSize = data.CurrentSize
		local depth = savedSize.Z
		local extraLarge = self.ExtraLargeRotation ~= nil
		if extraLarge or not data.ProportionalSize or (self.UsesUtahProportions and not data.UtahProportions) then
			local oldMaxDepth = data.ExtraLargeMaxDepth
				or (if data.ProportionalSize then self.LegacyProportionalDepth else TeapotData[self.Name].MaxSize.Z)
			local oldBaseDepth = data.ExtraLargeBaseDepth or self.LegacyBaseDepth
			local oldGrowth = oldMaxDepth - oldBaseDepth
			if oldGrowth > 0 then
				local progress = math.clamp((depth - oldBaseDepth) / oldGrowth, 0, 1)
				depth = self.BaseSize.Z + progress * (self.MaxSize.Z - self.BaseSize.Z)
			end
		end
		if extraLarge then depth = math.clamp(depth, self.BaseSize.Z, self.MaxSize.Z) end
		local sizeVector = self.BaseSize * (depth / self.BaseSize.Z)
		heightCorrection = (sizeVector.Y - savedSize.Y) / 2
		self.Instance.Size = sizeVector
		self.CurrentSize = sizeVector
	end

	-- Apply saved Y offset position
	if data.YOffset then
		local newPosition = Vector3.new(
			self.FieldInstance.Position.X,
			self.FieldInstance.Position.Y + data.YOffset + heightCorrection,
			self.FieldInstance.Position.Z
		)
		self.Instance.Position = newPosition
	end

	-- Apply saved value
	local currentValue = self.Instance:FindFirstChild("CurrentValue")
	if currentValue and data.CurrentValue then
		currentValue.Value = data.CurrentValue
		self.CurrentValue = data.CurrentValue
	end
	if self.CurrentValue >= self.MaxValue and hasReachedMaxSize(self.Instance.Size, self.MaxSize) then
		self:MarkMature()
	end
end

function Teapot:GetSerializedData()
	-- Save the current size and relative position
	local serializableData = {
		Name = self.Name,
		ProportionalSize = true,
		UtahProportions = self.UsesUtahProportions or nil,
		ExtraLargeBaseDepth = if self.ExtraLargeRotation then self.BaseSize.Z else nil,
		ExtraLargeMaxDepth = if self.ExtraLargeRotation then self.MaxSize.Z else nil,
		CurrentSize = {
			X = self.Instance.Size.X,
			Y = self.Instance.Size.Y,
			Z = self.Instance.Size.Z,
		},
		CurrentValue = self.CurrentValue,
		-- Save the relative Y offset from the field
		YOffset = self.Instance.Position.Y - self.FieldInstance.Position.Y,

		-- Save mutation data
		IsMutated = self.IsMutated,
		MutationType = self.MutationType,
		MutationEffects = self.MutationEffects,
	}

	return serializableData
end

function Teapot:Harvest()
	-- Find the field that contains this teapot and call its harvest method
	local fieldName = self.Instance:GetAttribute("Location")
	if fieldName then
		-- Get the field instance
		local fieldInstance = self.FieldInstance
		if fieldInstance then
			-- Find the field table by searching through the player's tycoon
			local playerTycoon = require(script.Parent.Tycoon).PlayerTycoons[self.Owner.UserId]
			if playerTycoon then
				for plotName, plot in pairs(playerTycoon.Plots) do
					if plot.Fields and plot.Fields[fieldName] then
						plot.Fields[fieldName]:Harvest()
						return
					end
				end
			end
		end
	end
end

function Teapot:CleanUp()
	if self.ProximityPrompt then
		self.ProximityPrompt:Destroy()
		self.ProximityPrompt = nil
	end

	if self.Instance then
		TeapotEffects.Cleanup(self.Instance)
		self.Instance:Destroy()
	end

	self = nil
end

return Teapot

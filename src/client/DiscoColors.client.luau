local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local discoPalette = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("DiscoPalette"))
local DiscoShimmer = require(script.Parent:WaitForChild("DiscoShimmer"))
local palette = discoPalette.Colors
local fade = TweenInfo.new(discoPalette.FadeSeconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
local activePots = {}
local spotlightLimit = 4
local effectDistance = 75
local spotlightDistance = 48
local spinSecondsPerTurn = 32

local function updateOriginalSpin(pot, state, angle)
	if not angle then
		if state.spinMesh then
			state.spinMesh:Destroy()
			state.spinMesh = nil
			pot.LocalTransparencyModifier = state.originalTransparency
		end
		return
	end

	if not state.spinMesh then
		local mesh = pot:Clone()
		if not mesh then return end
		for _, child in mesh:GetChildren() do
			if not child:IsA("SurfaceAppearance") and not child:IsA("Decal") and not child:IsA("Texture") then
				child:Destroy()
			end
		end
		CollectionService:RemoveTag(mesh, "Teapot")
		CollectionService:RemoveTag(mesh, "DiscoTeapot")
		mesh.Name = "DiscoSpinVisual"
		mesh.Anchored = true
		mesh.CanCollide = false
		mesh.CanTouch = false
		mesh.CanQuery = false
		mesh.LocalTransparencyModifier = 0
		mesh.Parent = pot
		state.spinMesh = mesh
		state.originalTransparency = pot.LocalTransparencyModifier
		pot.LocalTransparencyModifier = 1
	end

	state.spinMesh.Size = pot.Size
	state.spinMesh.Color = pot.Color
	state.spinMesh.CFrame = pot.CFrame * CFrame.Angles(0, angle, 0)
end

local function updateSpotlight(pot, state, enabled, delta)
	local level = state.lightLevel or 0
	level = math.clamp(level + (if enabled then delta / 0.8 else -delta / 1.2), 0, 1)
	state.lightLevel = level
	if level == 0 then
		if state.spotlight then state.spotlight.Enabled = false end
		return false
	end

	if not state.spotlight then
		local anchor = Instance.new("Attachment")
		anchor.Name = "DiscoSpotlightAnchor"
		anchor.Parent = pot
		local spotlight = Instance.new("SpotLight")
		spotlight.Name = "DiscoSpotlight"
		spotlight.Face = Enum.NormalId.Front
		spotlight.Angle = 85
		spotlight.Color = Color3.fromRGB(248, 244, 255)
		spotlight.Brightness = 0
		spotlight.Shadows = false
		spotlight.Parent = anchor
		state.spotlight = spotlight
		state.lightAnchor = anchor
	end

	local width = math.max(pot.Size.X, pot.Size.Z)
	local height = math.clamp(width * 0.45, 1.4, 24)
	local smallPotBoost = 1 - math.clamp((width - 2) / 6, 0, 1)
	-- Aim from one side so the tiles cross the highlight as the visual spins.
	local lightPosition = Vector3.new(math.min(width * 0.38, 15), pot.Size.Y / 2 + height, 0)
	state.lightAnchor.CFrame = CFrame.lookAt(lightPosition, Vector3.zero)
	state.spotlight.Range = math.min(54, lightPosition.Magnitude + pot.Size.Y / 2 + 4)
	local fade = (1 - math.cos(level * math.pi)) / 2
	state.spotlight.Brightness = (1.7 + 0.85 * smallPotBoost) * fade
	state.spotlight.Angle = 85 + 15 * smallPotBoost
	state.spotlight.Enabled = true
	return true
end

local function cycle(pot, state)
	if activePots[pot] ~= state then return end
	if GuiService.ReducedMotionEnabled then
		pot.Color = state.initialColor
		return
	end

	local tween = TweenService:Create(pot, fade, { Color = palette[state.index] })
	state.tween = tween
	tween.Completed:Once(function(playbackState)
		if activePots[pot] ~= state or state.tween ~= tween then return end
		state.tween = nil
		if playbackState == Enum.PlaybackState.Completed then
			state.index = discoPalette.NextIndex(state.random, state.index)
			cycle(pot, state)
		end
	end)
	tween:Play()
end

local function stop(state)
	local tween = state.tween
	state.tween = nil
	if tween then tween:Cancel() end
end

local function addPot(pot)
	if not pot:IsA("BasePart") or activePots[pot] then return end
	if pot.Name ~= "Disco" and not CollectionService:HasTag(pot, "DiscoTeapot") then return end
	local random = Random.new()
	local initialColor = pot.Color
	local state = {
		random = random,
		initialColor = initialColor,
		index = discoPalette.NextIndex(random, table.find(palette, initialColor)),
	}
	activePots[pot] = state
	state.shimmer = DiscoShimmer.attach(pot, pot)
	cycle(pot, state)
end

CollectionService:GetInstanceAddedSignal("Teapot"):Connect(addPot)
CollectionService:GetInstanceAddedSignal("DiscoTeapot"):Connect(addPot)
local function removePot(pot)
	local state = activePots[pot]
	if not state then return end
	activePots[pot] = nil
	stop(state)
	if state.shimmer then state.shimmer:destroy() end
	updateOriginalSpin(pot, state, nil)
	if state.lightAnchor then state.lightAnchor:Destroy() end
end
CollectionService:GetInstanceRemovedSignal("Teapot"):Connect(removePot)
CollectionService:GetInstanceRemovedSignal("DiscoTeapot"):Connect(removePot)
GuiService:GetPropertyChangedSignal("ReducedMotionEnabled"):Connect(function()
	for pot, state in activePots do
		stop(state)
		cycle(pot, state)
	end
end)
for _, pot in CollectionService:GetTagged("Teapot") do addPot(pot) end
for _, pot in CollectionService:GetTagged("DiscoTeapot") do addPot(pot) end

while true do
	local delta = task.wait(0.1)
	if not next(activePots) then continue end
	local camera = workspace.CurrentCamera
	local character = Players.LocalPlayer.Character
	local playerRoot = character and character:FindFirstChild("HumanoidRootPart")
	local minutes = ReplicatedStorage:GetAttribute("CalendarMinutes")
	local isNight = if type(minutes) == "number" then minutes < 360 or minutes >= 1080
		else Lighting:GetAttribute("isDay") == false
	local candidates = {}
	for pot in activePots do
		if isNight and playerRoot then
			local offset = playerRoot.Position - pot.Position
			local playerDistance = Vector2.new(offset.X, offset.Z).Magnitude
			if playerDistance <= spotlightDistance then
				table.insert(candidates, { pot = pot, distance = playerDistance })
			end
		end
	end

	table.sort(candidates, function(a, b) return a.distance < b.distance end)
	local litPots = {}
	for index = 1, math.min(spotlightLimit, #candidates) do
		litPots[candidates[index].pot] = true
	end
	for pot, state in activePots do
		local lit = litPots[pot] == true
		local reducedMotion = GuiService.ReducedMotionEnabled
		local lightVisible = updateSpotlight(pot, state, lit, delta)
		if lightVisible and not reducedMotion then
			state.angle = ((state.angle or 0) + delta / spinSecondsPerTurn * 2 * math.pi) % (2 * math.pi)
		end
		if state.shimmer then
			local nearby = camera and (camera.CFrame.Position - pot.Position).Magnitude <= effectDistance
			state.shimmer:update(nearby and not reducedMotion, state.angle)
		else
			updateOriginalSpin(pot, state, lightVisible and not reducedMotion and state.angle or nil)
		end
	end
end

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local discoPalette = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("DiscoPalette"))
local DiscoShimmer = require(script.Parent:WaitForChild("DiscoShimmer"))
local palette = discoPalette.Colors
local fade = TweenInfo.new(discoPalette.FadeSeconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
local activePots = {}
local spotlightLimit = 3
local effectDistance = 75
local spotlightDistance = 32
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
		for _, child in mesh:GetChildren() do
			if not child:IsA("SurfaceAppearance") and not child:IsA("Decal") and not child:IsA("Texture") then
				child:Destroy()
			end
		end
		CollectionService:RemoveTag(mesh, "Teapot")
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

local function updateSpotlight(pot, state, enabled)
	if not enabled then
		if state.spotlight then state.spotlight.Enabled = false end
		return
	end

	if not state.spotlight then
		local anchor = Instance.new("Attachment")
		anchor.Name = "DiscoSpotlightAnchor"
		anchor.Parent = pot
		local spotlight = Instance.new("SpotLight")
		spotlight.Name = "DiscoSpotlight"
		spotlight.Face = Enum.NormalId.Bottom
		spotlight.Angle = 85
		spotlight.Color = Color3.fromRGB(224, 218, 255)
		spotlight.Brightness = 1.35
		spotlight.Shadows = false
		spotlight.Parent = anchor
		state.spotlight = spotlight
		state.lightAnchor = anchor
	end

	local height = math.clamp(math.max(pot.Size.X, pot.Size.Z) * 0.45, 3, 24)
	state.lightAnchor.Position = Vector3.new(0, pot.Size.Y / 2 + height, 0)
	state.spotlight.Range = math.min(54, height + pot.Size.Y + 4)
	state.spotlight.Enabled = true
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
	if not pot:IsA("BasePart") or pot.Name ~= "Disco" or activePots[pot] then return end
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
CollectionService:GetInstanceRemovedSignal("Teapot"):Connect(function(pot)
	local state = activePots[pot]
	if not state then return end
	activePots[pot] = nil
	stop(state)
	if state.shimmer then state.shimmer:destroy() end
	updateOriginalSpin(pot, state, nil)
	if state.lightAnchor then state.lightAnchor:Destroy() end
end)
GuiService:GetPropertyChangedSignal("ReducedMotionEnabled"):Connect(function()
	for pot, state in activePots do
		stop(state)
		cycle(pot, state)
	end
end)
for _, pot in CollectionService:GetTagged("Teapot") do addPot(pot) end

while true do
	local delta = task.wait(0.1)
	if not next(activePots) then continue end
	local camera = workspace.CurrentCamera
	local character = Players.LocalPlayer.Character
	local playerRoot = character and character:FindFirstChild("HumanoidRootPart")
	local minutes = ReplicatedStorage:GetAttribute("CalendarMinutes")
	local isNight = type(minutes) == "number" and (minutes < 360 or minutes >= 1080)
	local candidates = {}
	for pot in activePots do
		if isNight and playerRoot then
			local playerDistance = (playerRoot.Position - pot.Position).Magnitude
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
		updateSpotlight(pot, state, lit)
		if lit and not reducedMotion then
			state.angle = ((state.angle or 0) + delta / spinSecondsPerTurn * 2 * math.pi) % (2 * math.pi)
		end
		if state.shimmer then
			local nearby = camera and (camera.CFrame.Position - pot.Position).Magnitude <= effectDistance
			state.shimmer:update(nearby and not reducedMotion, state.angle)
		else
			updateOriginalSpin(pot, state, lit and not reducedMotion and state.angle or nil)
		end
	end
end

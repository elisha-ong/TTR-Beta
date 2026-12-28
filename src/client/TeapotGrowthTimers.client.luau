local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local displayDistance = 70
local tracked = {}
local growing = {}
local scheduled = false

local function createTimer(teapot)
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "HarvestCountdown"
	billboard.Adornee = teapot
	billboard.Size = UDim2.fromScale(3.6, 1.3)
	billboard.AlwaysOnTop = true
	billboard.MaxDistance = displayDistance + 5
	billboard.ResetOnSpawn = false

	local text = Instance.new("TextLabel")
	text.Name = "TimeRemaining"
	text.AnchorPoint = Vector2.new(0.5, 0.5)
	text.Position = UDim2.fromScale(0.5, 0.5)
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundColor3 = Color3.fromRGB(235, 202, 159)
	text.BorderColor3 = Color3.fromRGB(109, 66, 47)
	text.BorderSizePixel = 2
	text.TextColor3 = Color3.fromRGB(59, 29, 22)
	text.Font = Enum.Font.FredokaOne
	text.TextScaled = true
	text.Parent = billboard
	local fontLimit = Instance.new("UITextSizeConstraint")
	fontLimit.MaxTextSize = 20
	fontLimit.Parent = text
	billboard.Parent = playerGui
	return billboard, text
end

local function updateTimers()
	scheduled = false
	local now = workspace:GetServerTimeNow()
	local camera = workspace.CurrentCamera
	for teapot, state in growing do
		local nearby = camera and (camera.CFrame.Position - teapot.Position).Magnitude <= displayDistance
		if nearby then
			if not state.billboard then state.billboard, state.text = createTimer(teapot) end
			if not state.billboard.Enabled then state.billboard.Enabled = true end
			local offset = Vector3.new(0, teapot.Size.Y / 2 + 0.85, 0)
			if state.billboard.StudsOffsetWorldSpace ~= offset then
				state.billboard.StudsOffsetWorldSpace = offset
			end
			local seconds = math.max(0, math.ceil(state.readyAt - now))
			if seconds ~= state.lastSeconds then
				state.lastSeconds = seconds
				local hours = math.floor(seconds / 3600)
				local minutes = math.floor(seconds / 60)
				state.text.Text = if hours > 0 then string.format("%d:%02d:%02d", hours, minutes % 60, seconds % 60)
					else string.format("%d:%02d", minutes, seconds % 60)
			end
		elseif state.billboard and state.billboard.Enabled then
			state.billboard.Enabled = false
		end
	end
	if next(growing) and not scheduled then
		scheduled = true
		task.delay(0.25, updateTimers)
	end
end

local function clearTimer(teapot, state)
	growing[teapot] = nil
	if state.billboard then state.billboard:Destroy() end
	state.billboard, state.text, state.lastSeconds = nil, nil, nil
end

local function track(teapot)
	if not teapot:IsA("BasePart") or tracked[teapot] then return end
	local state = {}
	tracked[teapot] = state
	local function refresh()
		local readyAt = teapot:GetAttribute("HarvestReadyAt")
		if type(readyAt) ~= "number" then
			clearTimer(teapot, state)
			return
		end
		state.readyAt = readyAt
		growing[teapot] = state
		if not scheduled then
			scheduled = true
			task.defer(updateTimers)
		end
	end
	state.connection = teapot:GetAttributeChangedSignal("HarvestReadyAt"):Connect(refresh)
	refresh()
end

CollectionService:GetInstanceAddedSignal("Teapot"):Connect(track)
CollectionService:GetInstanceRemovedSignal("Teapot"):Connect(function(teapot)
	local state = tracked[teapot]
	if not state then return end
	state.connection:Disconnect()
	clearTimer(teapot, state)
	tracked[teapot] = nil
end)
for _, teapot in CollectionService:GetTagged("Teapot") do track(teapot) end

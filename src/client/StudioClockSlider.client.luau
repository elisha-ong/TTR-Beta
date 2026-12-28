local RunService = game:GetService("RunService")
if not RunService:IsStudio() then return end

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local clockUsers = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("StudioClockUsers"))
if not clockUsers[player.Name:lower()] then return end

local remote = ReplicatedStorage:WaitForChild("StudioClockControl")
local screen = Instance.new("ScreenGui")
screen.Name = "StudioClockSlider"
screen.DisplayOrder = 4
screen.ResetOnSpawn = false
screen.Enabled = false

local cream = Color3.fromRGB(255, 229, 177)
local ink = Color3.fromRGB(59, 29, 22)
local gold = Color3.fromRGB(238, 174, 73)
local maxMinutes = 1435
local panel = Instance.new("Frame")
panel.Name = "ClockControls"
panel.Position = UDim2.fromOffset(12, 12)
panel.Size = UDim2.fromOffset(240, 99)
panel.BackgroundColor3 = cream
panel.BorderColor3 = ink
panel.BorderSizePixel = 3
panel.Parent = screen

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Position = UDim2.fromOffset(10, 4)
title.Size = UDim2.fromOffset(220, 25)
title.Font = Enum.Font.BuilderSansMedium
title.TextColor3 = ink
title.TextSize = 14
title.Parent = panel

local track = Instance.new("TextButton")
track.Name = "TimeTrack"
track.Text = ""
track.AutoButtonColor = false
track.BorderSizePixel = 0
track.BackgroundColor3 = ink
track.Position = UDim2.fromOffset(15, 32)
track.Size = UDim2.fromOffset(210, 23)
track.Parent = panel

local knob = Instance.new("Frame")
knob.AnchorPoint = Vector2.new(0.5, 0.5)
knob.Size = UDim2.fromOffset(12, 29)
knob.BorderSizePixel = 0
knob.BackgroundColor3 = gold
knob.Parent = track

local resume = Instance.new("TextButton")
resume.Text = "Resume automatic clock"
resume.Font = Enum.Font.FredokaOne
resume.TextSize = 13
resume.TextColor3 = ink
resume.BackgroundColor3 = gold
resume.BorderSizePixel = 0
resume.Position = UDim2.fromOffset(15, 64)
resume.Size = UDim2.fromOffset(210, 26)
resume.Parent = panel

local dragInput
local dragMinutes
local lastSent = 0
local function showTime(minutes, held)
	knob.Position = UDim2.fromScale(math.clamp(minutes / maxMinutes, 0, 1), 0.5)
	title.Text = string.format("Studio %02d:%02d %s",
		math.floor(minutes / 60), minutes % 60, if held then "HOLD" else "AUTO")
end

local function refresh()
	if dragInput then return end
	local override = ReplicatedStorage:GetAttribute("StudioClockMinutes")
	showTime(override or ReplicatedStorage:GetAttribute("CalendarMinutes") or 480, override ~= nil)
end

local function moveSlider(x, force)
	local fraction = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
	dragMinutes = math.round(fraction * maxMinutes / 5) * 5
	showTime(dragMinutes, true)
	local now = os.clock()
	if force or now - lastSent >= 0.1 then
		lastSent = now
		remote:FireServer(dragMinutes)
	end
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed or UserInputService:GetFocusedTextBox() or input.KeyCode ~= Enum.KeyCode.F8 then return end
	screen.Enabled = not screen.Enabled
	if not screen.Enabled then
		dragInput = nil
		dragMinutes = nil
	end
	refresh()
end)

track.InputBegan:Connect(function(input)
	if dragInput then return end
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragInput = input
		moveSlider(input.Position.X, true)
	end
end)
UserInputService.InputChanged:Connect(function(input)
	if not dragInput then return end
	if input == dragInput or (dragInput.UserInputType == Enum.UserInputType.MouseButton1
		and input.UserInputType == Enum.UserInputType.MouseMovement) then
		moveSlider(input.Position.X, false)
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input ~= dragInput then return end
	dragInput = nil
	if dragMinutes then remote:FireServer(dragMinutes) end
end)
resume.Activated:Connect(function() remote:FireServer(false) end)
ReplicatedStorage:GetAttributeChangedSignal("CalendarMinutes"):Connect(refresh)
ReplicatedStorage:GetAttributeChangedSignal("StudioClockMinutes"):Connect(refresh)
refresh()
screen.Parent = player:WaitForChild("PlayerGui")

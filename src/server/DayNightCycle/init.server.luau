local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local MINUTES_PER_DAY = 24 * 60
local CLOCK_UPDATE_INTERVAL = 0.2
local DAYS_PER_SEASON = 2
local DAYLIGHT_FRACTION = 0.8
local SUNRISE = 6
local SUNSET = 18
local START_TIME = 8
local DAYLIGHT_HOURS = SUNSET - SUNRISE
local START_PHASE = (START_TIME - SUNRISE) / DAYLIGHT_HOURS * DAYLIGHT_FRACTION
local DAY_BRIGHTNESS = 2
local NIGHT_BRIGHTNESS = 10
local NIGHT_CONTRAST = -0.2
local LIGHTING_ATTRIBUTE = "isDay"

local debounce = true
local lastCalendarMinutes
local lastCalendarDay
local studioClockMinutes

if RunService:IsStudio() then
    local clockUsers = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("StudioClockUsers"))
    local clockControl = Instance.new("RemoteEvent")
    clockControl.Name = "StudioClockControl"
    clockControl.OnServerEvent:Connect(function(player, minutes)
        if not clockUsers[player.Name:lower()] then return end
        if minutes == false then
            studioClockMinutes = nil
        elseif type(minutes) == "number" and minutes >= 0 and minutes < MINUTES_PER_DAY then
            studioClockMinutes = math.floor(minutes)
        else
            return
        end
        ReplicatedStorage:SetAttribute("StudioClockMinutes", studioClockMinutes)
    end)
    clockControl.Parent = ReplicatedStorage
end

local function tweenLighting(contrast, brightness)
    local tweenInfo = TweenInfo.new(3)
    local nightEffect = game.Lighting.NightEffect
    
    local contrastTransition = TweenService:Create(nightEffect, tweenInfo, { Contrast = contrast })
    contrastTransition:Play()

    local brightnessTransition = TweenService:Create(Lighting, tweenInfo, { Brightness = brightness })
    brightnessTransition:Play()
end

local function updateGameLighting()
    if Lighting:GetAttribute(LIGHTING_ATTRIBUTE) == false then
        tweenLighting(NIGHT_CONTRAST, NIGHT_BRIGHTNESS)
    else
        tweenLighting(0, DAY_BRIGHTNESS)
    end
end

local function dayNightCycle()
    while true do
        local seasonStart = ReplicatedStorage:GetAttribute("SeasonStartsAt")
        local seasonEnd = ReplicatedStorage:GetAttribute("SeasonEndsAt")
        local seasonProgress = 0
        if seasonStart and seasonEnd and seasonEnd > seasonStart then
            seasonProgress = math.clamp((workspace:GetServerTimeNow() - seasonStart) / (seasonEnd - seasonStart), 0, 1)
        end

        local phase = (START_PHASE + seasonProgress * DAYS_PER_SEASON) % 1
        local calendarDay = math.min(DAYS_PER_SEASON, math.floor(seasonProgress * DAYS_PER_SEASON) + 1)
        if calendarDay ~= lastCalendarDay then
            lastCalendarDay = calendarDay
            ReplicatedStorage:SetAttribute("CalendarDay", calendarDay)
        end
        local hours
        if phase < DAYLIGHT_FRACTION then
            hours = SUNRISE + phase / DAYLIGHT_FRACTION * DAYLIGHT_HOURS
        else
            local nightProgress = (phase - DAYLIGHT_FRACTION) / (1 - DAYLIGHT_FRACTION)
            hours = (SUNSET + nightProgress * (24 - DAYLIGHT_HOURS)) % 24
        end
        if studioClockMinutes then
            hours = studioClockMinutes / 60
        end
        local minutesNormalized = studioClockMinutes or hours * MINUTES_PER_DAY / 24
        Lighting.ClockTime = hours
        local calendarMinutes = math.floor(minutesNormalized / 5) * 5
        if calendarMinutes ~= lastCalendarMinutes then
            lastCalendarMinutes = calendarMinutes
            ReplicatedStorage:SetAttribute("CalendarMinutes", calendarMinutes)
        end
        
        if hours >= SUNSET or hours < SUNRISE then
            if not debounce then
                Lighting:SetAttribute("isDay", false)
                debounce = true
            end
        else
            if debounce then
                Lighting:SetAttribute("isDay", true)
                debounce = false
            end
        end

        task.wait(CLOCK_UPDATE_INTERVAL)
    end
end

Lighting:GetAttributeChangedSignal("isDay"):Connect(updateGameLighting)

dayNightCycle()


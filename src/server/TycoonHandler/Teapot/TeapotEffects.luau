-- TeapotEffects.lua
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ShakeEvent = ReplicatedStorage.RemoteEvents.TeapotShake

local TeapotEffects = {}

-- Internal cache for attached particle parts
local attached = {}

local softFade = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.3, 0.65),
	NumberSequenceKeypoint.new(0.65, 0.74),
	NumberSequenceKeypoint.new(1, 1),
})

local function softenEmitter(emitter)
	emitter.Rate = math.min(emitter.Rate, 2)
	emitter.Brightness = math.min(emitter.Brightness, 0.45)
	emitter.LightEmission = 0
	emitter.LightInfluence = 1
	emitter.Transparency = softFade
	emitter.Speed = NumberRange.new(math.min(emitter.Speed.Min, 1), math.min(emitter.Speed.Max, 2.5))
	emitter.Lifetime = NumberRange.new(math.min(emitter.Lifetime.Min, 0.8), math.min(emitter.Lifetime.Max, 1.3))
	local sizes = {}
	for index, point in emitter.Size.Keypoints do
		sizes[index] = NumberSequenceKeypoint.new(point.Time, math.min(point.Value, 1.1))
	end
	emitter.Size = NumberSequence.new(sizes)
end

function TeapotEffects.SoftenParticles(container)
	for _, descendant in container:GetDescendants() do
		if descendant:IsA("ParticleEmitter") then softenEmitter(descendant) end
	end
end

local function adjustEmitters(teapot, particlePart, subdued)
	local size = teapot.Size
	local scaleFactor = size.Y / 5 -- Used for particle properties

	-- ⬛ Scale particle part to match width of teapot
	local width = math.max(size.X, size.Z)
	particlePart.Size = Vector3.new(width, width * 0.2, width) -- Flat disc shape

	-- 📍 Position at bottom of teapot
	local teapotBottomY = teapot.Position.Y - (size.Y / 2)
	local particlePartBottomY = teapotBottomY - (particlePart.Size.Y / 2)
	particlePart.Position = Vector3.new(teapot.Position.X, particlePartBottomY, teapot.Position.Z)

	-- 🎇 Adjust emitters
	for _, emitter in ipairs(particlePart:GetChildren()) do
		if emitter:IsA("ParticleEmitter") then
			emitter.Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, scaleFactor),
				NumberSequenceKeypoint.new(1, scaleFactor * 1.5)
			})
			emitter.Speed = NumberRange.new(scaleFactor * 2, scaleFactor * 3)
			emitter.SpreadAngle = Vector2.new(10 + scaleFactor * 2, 10 + scaleFactor * 2)
			emitter.Rate = 5 + (scaleFactor * 3)
			if subdued then softenEmitter(emitter) end
		end
	end
end

function TeapotEffects.AttachParticles(teapot, subdued)
	if not teapot then
		warn("Invalid teapot provided")
		return
	end

	if attached[teapot] then
		return
	end -- Prevent duplicate attachments

	local prefab = ReplicatedStorage:FindFirstChild("TeapotParticles")
	if not prefab then
		warn("TeapotParticles prefab missing from ReplicatedStorage")
		return
	end

	local clone = prefab:Clone()
	clone.Name = "ParticleEffect"
	clone.CFrame = teapot.CFrame
	clone.Anchored = false
	clone.CanCollide = false
	clone.Parent = teapot

	-- Weld it to the teapot
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = teapot
	weld.Part1 = clone
	weld.Parent = teapot

	attached[teapot] = {
		Part = clone,
		Dirt1 = clone:WaitForChild("Dirt1"),
		Dirt2 = clone:WaitForChild("Dirt2"),
		Sound = clone:WaitForChild("dirt"),
		BaseOrientation = teapot.Orientation,
		Rotating = false,
	}

	-- Store for cleanup later
	attached[teapot].SizeConnection = teapot:GetPropertyChangedSignal("Size"):Connect(function()
		adjustEmitters(teapot, clone, subdued)
	end)

	-- Initial adjustment
	adjustEmitters(teapot, clone, subdued)
end

function TeapotEffects.StartShaking(teapot)
	if teapot then
		ShakeEvent:FireAllClients("start", teapot)
	end
end

function TeapotEffects.StopShaking(teapot)
	if teapot then
		ShakeEvent:FireAllClients("stop", teapot)
	end
end

function TeapotEffects.PlayEffect(teapot)
	local info = attached[teapot]
	if not info then
		return
	end

	if info.Dirt1 then
		info.Dirt1.Enabled = true
	end
	if info.Dirt2 then
		info.Dirt2.Enabled = true
	end
	if info.Sound then
		info.Sound.Looped = true
		info.Sound.Volume = 1
		info.Sound:Play()
	end
end

function TeapotEffects.StopEffect(teapot)
	local info = attached[teapot]
	if not info then
		return
	end

	if info.Dirt1 then
		info.Dirt1.Enabled = false
	end
	if info.Dirt2 then
		info.Dirt2.Enabled = false
	end
	if info.Sound then
		info.Sound:Stop()
	end
end

function TeapotEffects.Cleanup(teapot)
	local info = attached[teapot]
	if info and info.Part then
		info.Part:Destroy()
	end

	if attached[teapot] and attached[teapot].SizeConnection then
		attached[teapot].SizeConnection:Disconnect()
	end

	attached[teapot] = nil
end

return TeapotEffects

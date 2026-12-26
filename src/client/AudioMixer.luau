local SoundService = game:GetService("SoundService")

local groups = {}
local levels = { Music = 1, Effects = 1 }
local authoredGroups = {}
for category in levels do
	local group = Instance.new("SoundGroup")
	group.Name = "Player" .. category .. "Volume"
	group.Volume = 1
	group.Parent = SoundService
	groups[category] = group
end

local function getCategory(sound)
	local node = sound
	while node and node ~= game do
		local category = node:GetAttribute("AudioCategory")
		if category == "Music" or category == "Effects" then return category end
		local name = node.Name:lower()
		if node:HasTag("Music") or name:find("music", 1, true)
			or name:find("soundtrack", 1, true) or name:find("bgm", 1, true) then
			return "Music"
		end
		node = node.Parent
	end
	return "Effects"
end

local function route(instance)
	if not instance:IsA("Sound") then return end
	local group = instance.SoundGroup
	if not group then
		local category = getCategory(instance)
		if category == "Effects" and instance.Parent == SoundService and instance.Looped
			and instance:GetAttribute("AudioCategory") == nil then
			category = "Music"
		end
		instance.SoundGroup = groups[category]
		return
	end

	while group.Parent and group.Parent:IsA("SoundGroup") do group = group.Parent end
	if group == groups.Music or group == groups.Effects or authoredGroups[group] then return end
	local category = if getCategory(group) == "Music" then "Music" else getCategory(instance)
	authoredGroups[group] = { category = category, volume = group.Volume }
	group.Volume *= levels[category]
end

local watchedRoots = { workspace, SoundService, game:GetService("ReplicatedStorage"), game:GetService("Players") }
for _, root in watchedRoots do
	root.DescendantAdded:Connect(route)
	for _, instance in root:GetDescendants() do route(instance) end
end

return function(category, volume)
	levels[category] = volume
	groups[category].Volume = volume
	for group, original in authoredGroups do
		if original.category == category and group.Parent then
			group.Volume = original.volume * volume
		end
	end
end

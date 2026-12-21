local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Leaf = require(script.Leaf)
local Grass = require(script.Grass)
local seasonChanged = ReplicatedStorage:WaitForChild("SeasonChanged")
local random = Random.new()
local leaves, grass, trees, fragments = {}, {}, {}, {}
local currentSeason

local MAX_FRAGMENTS = 20
local FRAGMENTS_PER_SHED = 3
local MAX_DISTANCE = 100
local FALL_TIME = 6
local SHED_START_GAP = 1
local FALL_FINISH_BUFFER = 0.5
local FIRST_SHED_FRACTION = 0.12
local LAST_SHED_FRACTION = 0.75
local CANOPY_CELL_SIZE = 14
local TRANSITIONS_PER_TICK = 6
local MIN_CANOPY_FADE_TIME = 8
local FALL_COLOR_MIN = 8
local FALL_COLOR_MAX = 12
local FALL_GRASS_COLOR_TIME = 10
local activeFragments = 0
local nextShedAt = 0
local shedStartGap = SHED_START_GAP
script:SetAttribute("SheddingVersion", "PerTreeRandom")
local pending = {}
local pendingIndex = 1
local fallColors = {}
local fallColorIndex = 1
local grassQueue = {}
local grassIndex = 1

local function shedFragment(source, color)
	if activeFragments >= MAX_FRAGMENTS then return end
	local fragment = Instance.new("Part")
	fragment.Name = "FallingLeaf"
	local size = random:NextNumber(0.2, 0.4)
	fragment.Size = Vector3.new(size, 0.1, size * 0.8)
	fragment.Material = source.Material
	fragment.Color = color
	fragment.Anchored = true
	fragment.CanCollide = false
	fragment.CanTouch = false
	fragment.CanQuery = false
	fragment.CastShadow = false
	fragment.CFrame = source.CFrame * CFrame.new(
		random:NextNumber(-0.5, 0.5) * source.Size.X,
		0,
		random:NextNumber(-0.5, 0.5) * source.Size.Z
	)
	fragment.Parent = workspace

	local tween = TweenService:Create(fragment, TweenInfo.new(FALL_TIME, Enum.EasingStyle.Linear), {
		CFrame = (fragment.CFrame + Vector3.new(random:NextNumber(-4, 4), -12, random:NextNumber(-4, 4)))
			* CFrame.Angles(random:NextNumber(-2, 2), 0, random:NextNumber(-2, 2)),
		Transparency = 1,
	})
	fragments[fragment] = tween
	activeFragments += 1
	tween.Completed:Once(function()
		if fragments[fragment] == tween then
			fragments[fragment] = nil
			activeFragments -= 1
			fragment:Destroy()
		end
	end)
	tween:Play()
end

local function scheduleTree(tree)
	local now = workspace:GetServerTimeNow()
	local startsAt = ReplicatedStorage:GetAttribute("SeasonStartsAt") or now
	tree.endsAt = ReplicatedStorage:GetAttribute("SeasonEndsAt") or startsAt + 5 * 60
	local duration = tree.endsAt - startsAt
	tree.latestStart = math.min(startsAt + duration * LAST_SHED_FRACTION,
		tree.endsAt - math.max(FALL_TIME, MIN_CANOPY_FADE_TIME) - FALL_FINISH_BUFFER)
	local earliestStart = math.min(startsAt + duration * FIRST_SHED_FRACTION, tree.latestStart)
	tree.startsAt = earliestStart + (tree.latestStart - earliestStart) * random:NextNumber()
	tree.started = false
end

local function getTreeRoot(part)
	local namedTree
	local ancestor = part.Parent
	while ancestor and ancestor ~= workspace do
		if CollectionService:HasTag(ancestor, "Tree") then
			return ancestor
		end
		if not namedTree and ancestor:IsA("Model") and ancestor.Name:lower():find("tree", 1, true) then
			namedTree = ancestor
		end
		ancestor = ancestor.Parent
	end
	if namedTree then return namedTree end

	local position = part.Position
	return string.format("%d:%d", math.floor(position.X / CANOPY_CELL_SIZE), math.floor(position.Z / CANOPY_CELL_SIZE))
end

local function addLeaf(part)
	if not part:IsA("BasePart") or leaves[part] then return end
	local root = getTreeRoot(part)
	local tree = trees[root]
	if not tree then
		tree = { leaves = {}, count = 0 }
		trees[root] = tree
		if currentSeason == "FALL" then scheduleTree(tree) end
	end
	local leaf = Leaf.new(part)
	leaf.TreeRoot = root
	leaves[part], tree.leaves[part] = leaf, leaf
	tree.count += 1
	if currentSeason == "FALL" then
		table.insert(fallColors, part)
	elseif currentSeason then
		leaf:ApplySeason(currentSeason)
	end
	if currentSeason == "FALL" and tree.started then
		table.insert(pending, part)
	end
end

local function removeLeaf(part)
	local leaf = leaves[part]
	if not leaf then return end
	local tree = trees[leaf.TreeRoot]
	tree.leaves[part], leaves[part] = nil, nil
	tree.count -= 1
	if tree.count == 0 then trees[leaf.TreeRoot] = nil end
end

local function addGrass(part)
	if not part:IsA("BasePart") or grass[part] then return end
	local effect = Grass.new(part)
	grass[part] = effect
	if currentSeason then
		table.insert(grassQueue, part)
	end
end

for _, part in CollectionService:GetTagged("Leaf") do addLeaf(part) end
for _, part in CollectionService:GetTagged("Grass") do addGrass(part) end
CollectionService:GetInstanceAddedSignal("Leaf"):Connect(addLeaf)
CollectionService:GetInstanceRemovedSignal("Leaf"):Connect(removeLeaf)
CollectionService:GetInstanceAddedSignal("Grass"):Connect(addGrass)
CollectionService:GetInstanceRemovedSignal("Grass"):Connect(function(part)
	local effect = grass[part]
	if effect then
		effect:Stop()
		grass[part] = nil
	end
end)

local function updateSeason(season)
	if not season or season == currentSeason then return end
	local finishingFall = season == "WINTER" and currentSeason == "FALL"
	currentSeason = season
	if not finishingFall then
		table.clear(pending)
		pendingIndex = 1
	end
	table.clear(fallColors)
	fallColorIndex = 1
	table.clear(grassQueue)
	grassIndex = 1
	if not finishingFall then
		for fragment, tween in fragments do
			fragments[fragment] = nil
			tween:Cancel()
			fragment:Destroy()
		end
		activeFragments = 0
	end
	if season ~= "FALL" and season ~= "WINTER" then
		for _, leaf in leaves do leaf:ApplySeason(season) end
	end
	for part in grass do table.insert(grassQueue, part) end
	if season == "FALL" then
		nextShedAt = 0
		for part in leaves do table.insert(fallColors, part) end
		local order = {}
		for _, tree in trees do
			scheduleTree(tree)
			table.insert(order, tree)
		end
		table.sort(order, function(a, b) return a.startsAt < b.startsAt end)
		local first = order[1]
		if first then
			local lastStart = first.latestStart
			shedStartGap = math.min(SHED_START_GAP, math.max(0.05, (lastStart - first.startsAt) / #order))
			for i, tree in ipairs(order) do
				tree.startsAt = math.min(tree.startsAt, lastStart - (#order - i) * shedStartGap)
			end
		end
	elseif season == "WINTER" and not finishingFall then
		for part in leaves do table.insert(pending, part) end
	end
end

seasonChanged.OnClientEvent:Connect(updateSeason)
ReplicatedStorage:GetAttributeChangedSignal("CurrentSeason"):Connect(function()
	if not currentSeason then
		updateSeason(ReplicatedStorage:GetAttribute("CurrentSeason"))
	end
end)
updateSeason(ReplicatedStorage:GetAttribute("CurrentSeason"))

while task.wait(0.05) do
	local transitionBudget = TRANSITIONS_PER_TICK
	local function takeTransition()
		if transitionBudget == 0 then return false end
		transitionBudget -= 1
		return true
	end

	-- Prioritize scheduled shedding so a large color queue cannot delay it.
	if currentSeason == "FALL" or currentSeason == "WINTER" then
		while pending[pendingIndex] and takeTransition() do
			local part = pending[pendingIndex]
			pendingIndex += 1
			local leaf = leaves[part]
			if leaf then
				local deadline = trees[leaf.TreeRoot].endsAt
				local duration = deadline and math.max(
					0, deadline - workspace:GetServerTimeNow() - FALL_FINISH_BUFFER
				) or MIN_CANOPY_FADE_TIME
				leaf:Fade(duration)
			end
		end
		if pendingIndex > #pending then
			table.clear(pending)
			pendingIndex = 1
		end
	end

	local grassBudget = if currentSeason == "FALL" then 2 else TRANSITIONS_PER_TICK
	while grassBudget > 0 and grassQueue[grassIndex] and takeTransition() do
		local part = grassQueue[grassIndex]
		grassIndex += 1
		grassBudget -= 1
		local effect = grass[part]
		if effect then
			local duration = if currentSeason == "FALL" then FALL_GRASS_COLOR_TIME
				elseif currentSeason == "WINTER" then 4 else nil
			effect:ApplySeason(currentSeason, duration)
		end
	end
	if grassIndex > #grassQueue then
		table.clear(grassQueue)
		grassIndex = 1
	end
	if currentSeason == "FALL" then
		while fallColors[fallColorIndex] and takeTransition() do
			local part = fallColors[fallColorIndex]
			fallColorIndex += 1
			local leaf = leaves[part]
			if leaf and part.Transparency < 1 then
				local timeLeft = trees[leaf.TreeRoot].endsAt - workspace:GetServerTimeNow() - FALL_FINISH_BUFFER
				if timeLeft > 0 then
					leaf:ChangeLeafColor(leaf:GetRandomColor("FALL"),
						math.min(timeLeft, random:NextNumber(FALL_COLOR_MIN, FALL_COLOR_MAX)))
				end
			end
		end
		if fallColorIndex > #fallColors then
			table.clear(fallColors)
			fallColorIndex = 1
		end
	end
	if currentSeason ~= "FALL" then continue end
	local now = workspace:GetServerTimeNow()
	if now < nextShedAt then continue end
	local camera = workspace.CurrentCamera
	local nextTree
	for _, tree in trees do
		if not tree.started and tree.startsAt and now >= tree.startsAt
			and (not nextTree or tree.startsAt < nextTree.startsAt) then
			nextTree = tree
		end
	end
	if nextTree then
		local tree = nextTree
		tree.started = true
		nextShedAt = now + shedStartGap
		local burstPlayed = false
		for part, leaf in tree.leaves do
			table.insert(pending, part)
			if currentSeason == "FALL" and not burstPlayed and now + FALL_TIME + FALL_FINISH_BUFFER <= tree.endsAt and camera
				and (camera.CFrame.Position - part.Position).Magnitude <= MAX_DISTANCE then
				for _ = 1, FRAGMENTS_PER_SHED do
					shedFragment(part, leaf:GetRandomColor("FALL"))
				end
				burstPlayed = true
			end
		end
	end
end

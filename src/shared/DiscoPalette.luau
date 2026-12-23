local palette = {
	FadeSeconds = 8,
	Colors = {
		Color3.fromRGB(171, 112, 155),
		Color3.fromRGB(110, 143, 175),
		Color3.fromRGB(100, 156, 146),
		Color3.fromRGB(170, 139, 108),
	},
}

function palette.NextIndex(random, previous)
	if not previous then return random:NextInteger(1, #palette.Colors) end
	local index = random:NextInteger(1, #palette.Colors - 1)
	return if index >= previous then index + 1 else index
end

return palette

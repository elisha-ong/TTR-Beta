local palette = {
	FadeSeconds = 8,
	Colors = {
		Color3.fromRGB(226, 182, 215),
		Color3.fromRGB(182, 207, 234),
		Color3.fromRGB(174, 226, 214),
		Color3.fromRGB(235, 212, 179),
	},
}

function palette.NextIndex(random, previous)
	if not previous then return random:NextInteger(1, #palette.Colors) end
	local index = random:NextInteger(1, #palette.Colors - 1)
	return if index >= previous then index + 1 else index
end

return palette

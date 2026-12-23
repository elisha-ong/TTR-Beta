local pixels = require(script.Parent:WaitForChild("CozyHudPixels"))

local function project(pixel, sourceSize, targetSize, border)
	if not border then
		return if targetSize then UDim.new(0, math.round(pixel * targetSize / sourceSize))
			else UDim.new(pixel / sourceSize, 0)
	end

	local edge = if targetSize then math.min(border * 1.5, targetSize / 2) else border * 1.5
	if pixel <= border then return UDim.new(0, math.round(pixel * edge / border)) end
	if pixel >= sourceSize - border then
		local offset = math.round((sourceSize - pixel) * edge / border)
		return if targetSize then UDim.new(0, targetSize - offset) else UDim.new(1, -offset)
	end
	local center = (pixel - border) / (sourceSize - 2 * border)
	return if targetSize then UDim.new(0, math.round(edge + center * (targetSize - 2 * edge)))
		else UDim.new(center, edge * (1 - 2 * center))
end

return function(parent, spriteName, width, height, border)
	local sprite = pixels[spriteName]
	for rgba, rectangles in sprite.colors do
		local alpha = bit32.extract(rgba, 24, 8)
		local color = Color3.fromRGB(bit32.extract(rgba, 16, 8), bit32.extract(rgba, 8, 8), bit32.extract(rgba, 0, 8))
		for i = 1, #rectangles, 4 do
			local x, y, w, h = rectangles[i], rectangles[i + 1], rectangles[i + 2], rectangles[i + 3]
			local left = project(x, sprite.width, width, border)
			local top = project(y, sprite.height, height, border)
			local right = project(x + w, sprite.width, width, border)
			local bottom = project(y + h, sprite.height, height, border)
			if right ~= left and bottom ~= top then
				local rectangle = Instance.new("Frame")
				rectangle.BorderSizePixel = 0
				rectangle.BackgroundColor3 = color
				rectangle.BackgroundTransparency = 1 - alpha / 255
				rectangle.Position = UDim2.new(left, top)
				rectangle.Size = UDim2.new(right.Scale - left.Scale, right.Offset - left.Offset,
					bottom.Scale - top.Scale, bottom.Offset - top.Offset)
				rectangle.Parent = parent
			end
		end
	end
end

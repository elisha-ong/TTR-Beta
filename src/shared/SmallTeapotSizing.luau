-- Bounds of the fitted Utah teapot, normalized to one stud across the body.
local proportions = Vector3.new(1, 0.776, 1.585)

return function(templateSize)
	return proportions * templateSize.X
end

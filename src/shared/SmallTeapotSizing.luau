local catalog = require(script.Parent.SeedCatalog)

-- Bounds of the fitted Utah teapot, normalized to one stud across the body.
local proportions = Vector3.new(1, 0.776, 1.585)

return function(templateSize, name)
	if name ~= nil and name ~= "Golden" then
		local item = catalog.Items[name]
		if not item or item.Type ~= "Small" then return nil end
	end
	return proportions * templateSize.X
end

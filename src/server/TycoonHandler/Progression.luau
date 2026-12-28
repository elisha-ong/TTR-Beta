local frontPlots = { "PlotA", "PlotB", "PlotC", "PlotD", "PlotE", "PlotF" }
local rearItems = {
	FenceB = true, LampB = true, TreesB = true, FlowersB = true,
	PathC = true, FenceDivider = true, House = true,
}
local rearPlots = { PlotG = true, PlotH = true }

return function(tycoon, item, location)
	if rearItems[item] or (item == "Plot_Small" and rearPlots[location]) then
		for _, frontLocation in frontPlots do
			local plot = tycoon.Plots[frontLocation]
			if not plot or not plot.PlotInstance then return "Own all six front plots first" end
		end
	end
end


local compactWidth = 1080
local compactCashTop = 18
local cashHeight = 60

local function signScale(width)
	return math.clamp((width - 24) / 430, 0.6, 1)
end

return {
	CompactWidth = compactWidth,
	CompactCashTop = compactCashTop,
	CashHeight = cashHeight,
	SignScale = signScale,
	ShopTop = function(width)
		if width >= compactWidth then return 12 end
		return compactCashTop + math.ceil(cashHeight * signScale(width)) + 12
	end,
}

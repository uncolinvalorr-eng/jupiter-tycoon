--!strict

local Module = {}

--[[
	Formats a cash amount as whole dollars with thousands separators, such as
	"$12,500".
]]
function Module.cash(amount: number): string
	local digits = tostring(math.floor(math.abs(amount)))
	local grouped = string.reverse((string.gsub(string.reverse(digits), "(%d%d%d)", "%1,")))
	if string.sub(grouped, 1, 1) == "," then
		grouped = string.sub(grouped, 2)
	end

	local sign = if amount < 0 then "-" else ""
	return `{sign}${grouped}`
end

return Module

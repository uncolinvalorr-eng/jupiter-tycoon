--!strict

const LevelTypes = require("./LevelTypes")

-- Requirements round to this, so players see tidy numbers.
const ROUND_TO = 5

type Tuning = LevelTypes.Tuning

local Module = {}

--[[
	The XP needed to go from this level to the next: XpBase * level ^
	XpExponent, rounded to the nearest multiple of 5 and never below 5. Zero
	at the max level, which has no next.
]]
function Module.xpToNext(level: number, tuning: Tuning): number
	if level >= tuning.MaxLevel then
		return 0
	end
	local raw = tuning.XpBase * level ^ tuning.XpExponent
	return math.max(ROUND_TO, math.floor(raw / ROUND_TO + 0.5) * ROUND_TO)
end

--[[
	Adds XP and returns the new level and the XP carried toward the one after
	it. A big gain can pass several levels. At the max level, XP stops at 0.
]]
function Module.addXp(level: number, xp: number, amount: number, tuning: Tuning): (number, number)
	local newLevel = level
	local newXp = xp + amount
	while newLevel < tuning.MaxLevel do
		local needed = Module.xpToNext(newLevel, tuning)
		if newXp < needed then
			break
		end
		newXp -= needed
		newLevel += 1
	end
	if newLevel >= tuning.MaxLevel then
		return tuning.MaxLevel, 0
	end
	return newLevel, newXp
end

return Module

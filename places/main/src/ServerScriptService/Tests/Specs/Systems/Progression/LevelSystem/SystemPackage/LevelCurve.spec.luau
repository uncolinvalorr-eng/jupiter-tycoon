--!strict

const JestGlobals = require("@game/ServerScriptService/Tests/Packages/JestGlobals")
const describe = JestGlobals.describe
const expect = JestGlobals.expect
const it = JestGlobals.it

const LevelCurve = require(
	"@game/ServerScriptService/Modules/Systems/Progression/LevelSystem/SystemPackage/LevelCurve"
)

-- A fixture with round numbers: level n needs 10 * n^2 XP.
const TUNING = {
	MaxLevel = 5,
	XpBase = 10,
	XpExponent = 2,
}

describe("LevelCurve", function()
	it("rounds each level's requirement to a multiple of 5", function()
		local tuning = { MaxLevel = 30, XpBase = 22, XpExponent = 1.5 }

		-- 22 * 1^1.5 = 22, and 22 * 2^1.5 = 62.2
		expect(LevelCurve.xpToNext(1, tuning)).toBe(20)
		expect(LevelCurve.xpToNext(2, tuning)).toBe(60)
	end)

	it("carries leftover XP across several levels at once", function()
		-- 10 for level 2, 40 for level 3, 5 left over.
		local level, xp = LevelCurve.addXp(1, 0, 55, TUNING)

		expect(level).toBe(3)
		expect(xp).toBe(5)
	end)

	it("stops at the max level, with no XP and nothing more to earn", function()
		local level, xp = LevelCurve.addXp(4, 0, 10000, TUNING)

		expect(level).toBe(5)
		expect(xp).toBe(0)
		expect(LevelCurve.xpToNext(5, TUNING)).toBe(0)
	end)
end)

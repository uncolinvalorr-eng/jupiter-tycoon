--!strict

const JestGlobals = require("@game/ServerScriptService/Tests/Packages/JestGlobals")
const describe = JestGlobals.describe
const expect = JestGlobals.expect
const it = JestGlobals.it

const WavePlanner = require(
	"@game/ServerScriptService/Modules/Systems/Gameplay/WaveSystem/SystemPackage/WavePlanner"
)
const WaveTypes =
	require("@game/ServerScriptService/Modules/Systems/Gameplay/WaveSystem/SystemPackage/WaveTypes")

type WavePlan = WaveTypes.WavePlan

-- A fixture, so the expected numbers don't move when the game's tuning does.
const TUNING: WaveTypes.WaveTuning = {
	FirstPrepDuration = 0,
	PrepDuration = 0,
	PayoutDuration = 0,
	GameOverDuration = 0,
	SpawnInterval = 0,
	CoreMaxHealth = 100,
	FinalWave = 50,
	MiniBossEvery = 5,
	BossEvery = 10,
	MiniBossId = "Mini",
	BossId = "Big",
	HealthGrowthPerWave = 0.1,
	CountPerExtraPlayer = 0.5,
	HealthPerExtraPlayer = 0.25,
	PayoutBase = 100,
	PayoutPerWave = 10,
	BossPayoutMultiplier = 2,
	Roster = {
		{ EnemyId = "Grunt", FirstWave = 1, BaseCount = 4, CountPerWave = 2 },
	},
}

local function countOf(plan: WavePlan, enemyId: string): number
	local count = 0
	for _, group in plan.Spawns do
		if group.EnemyId == enemyId then
			count += group.Count
		end
	end
	return count
end

describe("WavePlanner", function()
	it("raises enemy count and health for each player past the first", function()
		local solo = WavePlanner.plan(1, 1, TUNING)

		local trio = WavePlanner.plan(1, 3, TUNING)

		expect(countOf(solo, "Grunt")).toBe(4)
		expect(solo.HealthMultiplier).toBe(1)
		-- Two extra players: count x (1 + 0.5 * 2), health x (1 + 0.25 * 2).
		expect(countOf(trio, "Grunt")).toBe(8)
		expect(trio.HealthMultiplier).toBe(1.5)
	end)

	it.each({
		{ Wave = 4, Boss = "None", BossId = "" },
		{ Wave = 5, Boss = "MiniBoss", BossId = "Mini" },
		{ Wave = 10, Boss = "Boss", BossId = "Big" },
	})("marks wave $Wave as $Boss and spawns its boss last", function(row)
		local plan = WavePlanner.plan(row.Wave, 1, TUNING)

		expect(plan.Boss).toBe(row.Boss)
		if row.BossId == "" then
			expect(countOf(plan, "Mini") + countOf(plan, "Big")).toBe(0)
		else
			local last = plan.Spawns[#plan.Spawns]
			expect(last.EnemyId).toBe(row.BossId)
			expect(last.Count).toBe(1)
		end
	end)

	it("pays boss waves the boss multiplier", function()
		local normal = WavePlanner.plan(4, 1, TUNING)

		local boss = WavePlanner.plan(5, 1, TUNING)

		-- 100 + 10 per wave after the first; the wave 5 mini-boss doubles it.
		expect(normal.Payout).toBe(130)
		expect(boss.Payout).toBe(280)
	end)
end)

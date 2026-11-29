--!strict

const WaveTypes = require("./WaveTypes")

type BossKind = WaveTypes.BossKind
type WavePlan = WaveTypes.WavePlan
type WaveTuning = WaveTypes.WaveTuning

local Module = {}

--[[
	Plans a wave: which enemies spawn and how many, how much health they
	have, and what the wave pays out.

	Each player past the first raises enemy count and health by the tuning's
	per-player fractions. Every BossEvery-th wave adds a boss, and every other
	MiniBossEvery-th wave adds a mini-boss; both raise the payout. The boss
	group is always last.
]]
function Module.plan(wave: number, playerCount: number, tuning: WaveTuning): WavePlan
	assert(wave >= 1, "Waves start at 1")
	local extraPlayers = math.max(playerCount, 1) - 1
	local countFactor = 1 + tuning.CountPerExtraPlayer * extraPlayers

	local spawns = {}
	for _, entry in tuning.Roster do
		if wave < entry.FirstWave then
			continue
		end
		local base = entry.BaseCount + entry.CountPerWave * (wave - entry.FirstWave)
		local count = math.floor(base * countFactor + 0.5)
		if count > 0 then
			table.insert(spawns, { EnemyId = entry.EnemyId, Count = count })
		end
	end

	local boss: BossKind = "None"
	if wave % tuning.BossEvery == 0 then
		boss = "Boss"
		table.insert(spawns, { EnemyId = tuning.BossId, Count = 1 })
	elseif wave % tuning.MiniBossEvery == 0 then
		boss = "MiniBoss"
		table.insert(spawns, { EnemyId = tuning.MiniBossId, Count = 1 })
	end

	local healthMultiplier = (1 + tuning.HealthGrowthPerWave * (wave - 1))
		* (1 + tuning.HealthPerExtraPlayer * extraPlayers)
	local payoutMultiplier = if boss == "None" then 1 else tuning.BossPayoutMultiplier

	return {
		Spawns = spawns,
		HealthMultiplier = healthMultiplier,
		Payout = math.floor(
			(tuning.PayoutBase + tuning.PayoutPerWave * (wave - 1)) * payoutMultiplier
		),
		Boss = boss,
	}
end

return Module

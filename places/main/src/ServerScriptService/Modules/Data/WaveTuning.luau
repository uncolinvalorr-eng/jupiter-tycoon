--!strict

-- Every duration is in seconds. Enemy ids are keys of EnemyCatalog.
return {
	FirstPrepDuration = 30,
	PrepDuration = 20,
	PayoutDuration = 5,
	GameOverDuration = 10,
	SpawnInterval = 0.8,

	CoreMaxHealth = 1000,
	FinalWave = 50,

	MiniBossEvery = 5,
	BossEvery = 10,
	MiniBossId = "RiftWarden",
	BossId = "StormTitan",

	-- Enemy health grows by this fraction of its base every wave after the first.
	HealthGrowthPerWave = 0.1,
	-- Each player past the first adds these fractions to enemy count and health.
	CountPerExtraPlayer = 0.5,
	HealthPerExtraPlayer = 0.25,

	PayoutBase = 100,
	PayoutPerWave = 30,
	BossPayoutMultiplier = 2,

	-- A wave holds BaseCount of an enemy on its FirstWave, plus CountPerWave for each wave after.
	Roster = {
		{ EnemyId = "Grunt", FirstWave = 1, BaseCount = 6, CountPerWave = 1.5 },
		{ EnemyId = "Runner", FirstWave = 3, BaseCount = 3, CountPerWave = 1 },
		{ EnemyId = "Brute", FirstWave = 6, BaseCount = 1, CountPerWave = 0.5 },
	},
}

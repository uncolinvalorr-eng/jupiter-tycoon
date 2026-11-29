--!strict

export type Phase = "Waiting" | "Prep" | "Wave" | "Payout" | "GameOver"
export type BossKind = "None" | "MiniBoss" | "Boss"

export type RosterEntry = {
	EnemyId: string,
	FirstWave: number,
	BaseCount: number,
	CountPerWave: number,
}

export type WaveTuning = {
	FirstPrepDuration: number,
	PrepDuration: number,
	PayoutDuration: number,
	GameOverDuration: number,
	SpawnInterval: number,
	CoreMaxHealth: number,
	FinalWave: number,
	MiniBossEvery: number,
	BossEvery: number,
	MiniBossId: string,
	BossId: string,
	HealthGrowthPerWave: number,
	CountPerExtraPlayer: number,
	HealthPerExtraPlayer: number,
	PayoutBase: number,
	PayoutPerWave: number,
	BossPayoutMultiplier: number,
	Roster: { RosterEntry },
}

export type SpawnGroup = {
	EnemyId: string,
	Count: number,
}

export type WavePlan = {
	Spawns: { SpawnGroup },
	HealthMultiplier: number,
	Payout: number,
	Boss: BossKind,
}

return {}

--!strict

export type Tuning = {
	MaxLevel: number,
	XpBase: number,
	XpExponent: number,
}

export type Skill = {
	Id: string,
	-- The stat each rank adds to.
	Stat: string,
	-- Added to the stat per rank, as a fraction: 0.05 is +5%.
	PerRank: number,
	MaxRank: number,
}

export type Branch = {
	Skills: { Skill },
}

-- A class's skill tree: its branches, each a chain of skills.
export type Tree = { Branch }

-- Ranks spent in each skill, keyed by skill id.
export type Allocations = { [string]: number }

-- The total fraction each stat is raised by, keyed by stat: 0.15 is +15%.
export type Bonuses = { [string]: number }

export type SpendRefusal = "UnknownSkill" | "NoPoints" | "Maxed" | "Locked"

return {}

--!strict

-- Each class has three branches of four skills. A skill takes one point per
-- rank, and needs the skill above it in its branch to have at least one rank.
-- The end of each branch is a subclass, locked until subclasses are added.

export type Stat =
	"MaxHealth"
	| "WalkSpeed"
	| "Damage"
	| "FireRate"
	| "ReloadSpeed"
	| "MagazineSize"
	| "Income"

export type Skill = {
	Id: string,
	DisplayName: string,
	Stat: Stat,
	-- Added to the stat per rank, as a fraction: 0.05 is +5%.
	PerRank: number,
	MaxRank: number,
}

export type Subclass = {
	Id: string,
	DisplayName: string,
	Description: string,
	-- The level it will open at once subclasses exist.
	RequiredLevel: number,
}

export type Branch = {
	Id: string,
	DisplayName: string,
	Skills: { Skill },
	Subclass: Subclass,
}

local Module = {}

-- How each stat reads in the skill tree.
Module.StatLabels = {
	MaxHealth = "max health",
	WalkSpeed = "move speed",
	Damage = "weapon damage",
	FireRate = "fire rate",
	ReloadSpeed = "reload speed",
	MagazineSize = "magazine size",
	Income = "dropper income",
} :: { [Stat]: string }

local function skill(id: string, displayName: string, stat: Stat, perRank: number): Skill
	return {
		Id = id,
		DisplayName = displayName,
		Stat = stat,
		PerRank = perRank,
		MaxRank = 3,
	}
end

local function subclass(id: string, displayName: string, description: string): Subclass
	return {
		Id = id,
		DisplayName = displayName,
		Description = description,
		RequiredLevel = 20,
	}
end

-- Keyed by class. Skill and subclass ids are unique across the whole catalog.
Module.Trees = {
	Vanguard = {
		{
			Id = "VanguardAssault",
			DisplayName = "Assault",
			Skills = {
				skill("HeavyRounds", "Heavy Rounds", "Damage", 0.05),
				skill("TriggerDiscipline", "Trigger Discipline", "FireRate", 0.04),
				skill("ExtendedMags", "Extended Mags", "MagazineSize", 0.1),
				skill("ArmorPiercing", "Armor Piercing", "Damage", 0.06),
			},
			Subclass = subclass("Commando", "Commando", "Relentless frontline damage."),
		},
		{
			Id = "VanguardGuardian",
			DisplayName = "Guardian",
			Skills = {
				skill("PlatedSuit", "Plated Suit", "MaxHealth", 0.06),
				skill("HoldTheLine", "Hold the Line", "MaxHealth", 0.06),
				skill("Bastion", "Bastion", "MaxHealth", 0.08),
				skill("IronWill", "Iron Will", "MaxHealth", 0.1),
			},
			Subclass = subclass(
				"Juggernaut",
				"Juggernaut",
				"An unbreakable wall between the horde and the core."
			),
		},
		{
			Id = "VanguardTactics",
			DisplayName = "Tactics",
			Skills = {
				skill("QuickHands", "Quick Hands", "ReloadSpeed", 0.08),
				skill("Flanker", "Flanker", "WalkSpeed", 0.04),
				skill("SupplyLines", "Supply Lines", "Income", 0.05),
				skill("FieldCommand", "Field Command", "FireRate", 0.05),
			},
			Subclass = subclass("Warlord", "Warlord", "Leads the squad and the arsenal."),
		},
	},
	Medic = {
		{
			Id = "MedicSurgeon",
			DisplayName = "Field Surgeon",
			Skills = {
				skill("Triage", "Triage", "MaxHealth", 0.06),
				skill("Adrenaline", "Adrenaline", "WalkSpeed", 0.04),
				skill("Stabilizers", "Stabilizers", "MaxHealth", 0.08),
				skill("SecondWind", "Second Wind", "MaxHealth", 0.1),
			},
			Subclass = subclass("Surgeon", "Surgeon", "Brings the fallen back faster."),
		},
		{
			Id = "MedicCombat",
			DisplayName = "Combat Medic",
			Skills = {
				skill("SteadyAim", "Steady Aim", "Damage", 0.05),
				skill("RapidPulse", "Rapid Pulse", "FireRate", 0.05),
				skill("FastSwap", "Fast Swap", "ReloadSpeed", 0.08),
				skill("Overdose", "Overdose", "Damage", 0.06),
			},
			Subclass = subclass(
				"Battlemedic",
				"Battle Medic",
				"Heals with one hand, fights with the other."
			),
		},
		{
			Id = "MedicLogistics",
			DisplayName = "Logistics",
			Skills = {
				skill("SupplyRun", "Supply Run", "Income", 0.05),
				skill("LightPack", "Light Pack", "WalkSpeed", 0.04),
				skill("BulkOrders", "Bulk Orders", "Income", 0.06),
				skill("SpareRounds", "Spare Rounds", "MagazineSize", 0.1),
			},
			Subclass = subclass("Quartermaster", "Quartermaster", "Keeps the whole base stocked."),
		},
	},
	Miner = {
		{
			Id = "MinerProspector",
			DisplayName = "Prospector",
			Skills = {
				skill("RichVeins", "Rich Veins", "Income", 0.06),
				skill("GasPressure", "Gas Pressure", "Income", 0.06),
				skill("DeepCore", "Deep Core", "Income", 0.07),
				skill("MotherLode", "Mother Lode", "Income", 0.08),
			},
			Subclass = subclass("Prospector", "Prospector", "Finds the rarest ores on Jupiter."),
		},
		{
			Id = "MinerDemolitions",
			DisplayName = "Demolitions",
			Skills = {
				skill("BlastCharges", "Blast Charges", "Damage", 0.05),
				skill("ShortFuse", "Short Fuse", "ReloadSpeed", 0.08),
				skill("Shrapnel", "Shrapnel", "Damage", 0.06),
				skill("Detonator", "Detonator", "FireRate", 0.05),
			},
			Subclass = subclass("Sapper", "Sapper", "Turns mining charges on the horde."),
		},
		{
			Id = "MinerEndurance",
			DisplayName = "Endurance",
			Skills = {
				skill("PressureSuit", "Pressure Suit", "MaxHealth", 0.06),
				skill("Sprinter", "Sprinter", "WalkSpeed", 0.05),
				skill("Hardened", "Hardened", "MaxHealth", 0.08),
				skill("DeepBreath", "Deep Breath", "WalkSpeed", 0.05),
			},
			Subclass = subclass("Excavator", "Excavator", "Digs in and outlasts the storm."),
		},
	},
	Engineer = {
		{
			Id = "EngineerFabrication",
			DisplayName = "Fabrication",
			Skills = {
				skill("Efficiency", "Efficiency", "Income", 0.05),
				skill("Automation", "Automation", "Income", 0.06),
				skill("Overclock", "Overclock", "Income", 0.06),
				skill("MassProduction", "Mass Production", "Income", 0.08),
			},
			Subclass = subclass("Architect", "Architect", "Builds the base into a fortress."),
		},
		{
			Id = "EngineerFirepower",
			DisplayName = "Firepower",
			Skills = {
				skill("Rivets", "Rivets", "Damage", 0.05),
				skill("Autoloader", "Autoloader", "ReloadSpeed", 0.08),
				skill("WideChoke", "Wide Choke", "MagazineSize", 0.1),
				skill("Slugs", "Slugs", "Damage", 0.06),
			},
			Subclass = subclass("Gunsmith", "Gunsmith", "Tunes every weapon on the team."),
		},
		{
			Id = "EngineerFortification",
			DisplayName = "Fortification",
			Skills = {
				skill("Reinforced", "Reinforced", "MaxHealth", 0.06),
				skill("Scaffolding", "Scaffolding", "WalkSpeed", 0.04),
				skill("BlastShield", "Blast Shield", "MaxHealth", 0.08),
				skill("Exoframe", "Exoframe", "MaxHealth", 0.1),
			},
			Subclass = subclass("Bulwark", "Bulwark", "Walls that hold any wave."),
		},
	},
} :: { [string]: { Branch } }

return Module

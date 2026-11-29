--!strict

-- Each class has one active ability, used with E (B on a gamepad, a button on
-- touch) and then recharging for Cooldown seconds. Abilities check the class,
-- never the duty: a class nobody plays has no ability on the team.

export type AbilityInfo = {
	Id: string,
	DisplayName: string,
	Description: string,
	Cooldown: number, -- seconds
	-- The ability's own numbers, read by its handler in AbilitySystem.
	Params: { [string]: number },
}

local Module = {}

Module.ByClass = {
	Vanguard = {
		Id = "Shockwave",
		DisplayName = "Shockwave",
		Description = "Blasts every enemy around you.",
		Cooldown = 18,
		Params = {
			Radius = 22, -- studs
			Damage = 90,
		},
	},
	Medic = {
		Id = "NanoBurst",
		DisplayName = "Nano Burst",
		Description = "Heals you and every teammate nearby.",
		Cooldown = 22,
		Params = {
			Radius = 30, -- studs
			HealFraction = 0.4, -- of each player's max health
		},
	},
	Miner = {
		Id = "SeismicCharge",
		DisplayName = "Seismic Charge",
		Description = "Plants a charge where you aim; it blows a moment later.",
		Cooldown = 16,
		Params = {
			Range = 80, -- studs from you the charge can land
			Radius = 16, -- blast radius in studs
			Damage = 160,
			Fuse = 1, -- seconds
		},
	},
	Engineer = {
		Id = "SentryTurret",
		DisplayName = "Sentry Turret",
		Description = "Deploys a turret that shoots enemies for a while.",
		Cooldown = 35,
		Params = {
			Duration = 20, -- seconds the turret lasts
			Range = 70, -- studs it can shoot
			Damage = 9,
			FireRate = 4, -- shots per second
		},
	},
} :: { [string]: AbilityInfo }

return Module

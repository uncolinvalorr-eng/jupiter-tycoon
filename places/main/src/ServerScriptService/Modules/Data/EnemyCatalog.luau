--!strict

export type EnemyInfo = {
	DisplayName: string,
	MaxHealth: number, -- before the wave's health multiplier
	WalkSpeed: number,
	PlayerDamage: number, -- health taken from a player per attack
	CoreDamage: number, -- core health taken per attack
	AttackInterval: number, -- seconds between attacks
	AttackRange: number, -- studs from a player or the core's surface
	-- Studs within which it hunts the nearest player instead of heading for the core.
	AggroRange: number,
	-- XP the player who lands the killing blow earns.
	Xp: number,
	-- Only the placeholder model reads these two; a model in Content/Enemies keeps its own look.
	Scale: number,
	Color: Color3,
}

local Module = {}

-- An enemy's id is its key here, and also the name of its model in Content/Enemies.
Module.Enemies = {
	Grunt = {
		DisplayName = "Rift Grunt",
		MaxHealth = 60,
		WalkSpeed = 11,
		PlayerDamage = 12,
		CoreDamage = 10,
		AttackInterval = 1.5,
		AttackRange = 5,
		AggroRange = 90,
		Xp = 10,
		Scale = 1,
		Color = Color3.fromRGB(150, 80, 200),
	},
	Runner = {
		DisplayName = "Storm Runner",
		MaxHealth = 35,
		WalkSpeed = 19,
		PlayerDamage = 8,
		CoreDamage = 6,
		AttackInterval = 1,
		AttackRange = 4.5,
		AggroRange = 160,
		Xp = 8,
		Scale = 0.8,
		Color = Color3.fromRGB(240, 120, 60),
	},
	Brute = {
		DisplayName = "Gas Brute",
		MaxHealth = 220,
		WalkSpeed = 8,
		PlayerDamage = 30,
		CoreDamage = 30,
		AttackInterval = 2,
		AttackRange = 7,
		AggroRange = 60,
		Xp = 30,
		Scale = 1.5,
		Color = Color3.fromRGB(120, 60, 50),
	},
	RiftWarden = {
		DisplayName = "Rift Warden",
		MaxHealth = 1200,
		WalkSpeed = 9,
		PlayerDamage = 40,
		CoreDamage = 60,
		AttackInterval = 2,
		AttackRange = 9,
		AggroRange = 80,
		Xp = 150,
		Scale = 2.2,
		Color = Color3.fromRGB(200, 40, 120),
	},
	StormTitan = {
		DisplayName = "Storm Titan",
		MaxHealth = 4000,
		WalkSpeed = 7,
		PlayerDamage = 60,
		CoreDamage = 120,
		AttackInterval = 2.5,
		AttackRange = 12,
		AggroRange = 50,
		Xp = 400,
		Scale = 3.2,
		Color = Color3.fromRGB(230, 170, 90),
	},
} :: { [string]: EnemyInfo }

return Module

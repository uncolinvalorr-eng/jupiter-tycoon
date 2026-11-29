--!strict

export type ClassInfo = {
	DisplayName: string,
	Description: string,
	Color: Color3,
	MaxHealth: number,
	WalkSpeed: number,
	StarterWeapon: string,
}

local Module = {}

-- Menus list classes in this order, and duties of empty classes are dealt in it.
Module.Order = { "Vanguard", "Medic", "Miner", "Engineer" }

Module.Classes = {
	Vanguard = {
		DisplayName = "Vanguard",
		Description = "Frontline fighter. Buys the gun shops.",
		Color = Color3.fromRGB(230, 90, 70),
		MaxHealth = 150,
		WalkSpeed = 16,
		StarterWeapon = "Rifle",
	},
	Medic = {
		DisplayName = "Medic",
		Description = "Keeps the team alive. Buys heal stations.",
		Color = Color3.fromRGB(90, 220, 130),
		MaxHealth = 100,
		WalkSpeed = 18,
		StarterWeapon = "Smg",
	},
	Miner = {
		DisplayName = "Miner",
		Description = "Mines ores during waves. Runs the richest dropper line.",
		Color = Color3.fromRGB(240, 190, 70),
		MaxHealth = 120,
		WalkSpeed = 16,
		StarterWeapon = "Pistol",
	},
	Engineer = {
		DisplayName = "Engineer",
		Description = "Builds and repairs defenses.",
		Color = Color3.fromRGB(80, 160, 240),
		MaxHealth = 110,
		WalkSpeed = 16,
		StarterWeapon = "Shotgun",
	},
} :: { [string]: ClassInfo }

function Module.get(className: string): ClassInfo?
	return Module.Classes[className]
end

return Module

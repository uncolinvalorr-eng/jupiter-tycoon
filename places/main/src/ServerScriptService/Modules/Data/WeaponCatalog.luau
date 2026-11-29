--!strict

export type WeaponInfo = {
	DisplayName: string,
	Damage: number, -- per pellet
	FireRate: number, -- shots per second
	Range: number, -- studs
	MagazineSize: number,
	ReloadTime: number, -- seconds
	Spread: number, -- degrees from the aim line
	Pellets: number,
	IsAutomatic: boolean,
}

local Module = {}

-- A weapon's id is its key here, and also the name of its Tool in Content/Weapons.
Module.Weapons = {
	Rifle = {
		DisplayName = "Storm Rifle",
		Damage = 18,
		FireRate = 6,
		Range = 300,
		MagazineSize = 30,
		ReloadTime = 2,
		Spread = 1.5,
		Pellets = 1,
		IsAutomatic = true,
	},
	Smg = {
		DisplayName = "Pulse SMG",
		Damage = 9,
		FireRate = 10,
		Range = 180,
		MagazineSize = 40,
		ReloadTime = 1.6,
		Spread = 3,
		Pellets = 1,
		IsAutomatic = true,
	},
	Pistol = {
		DisplayName = "Ore Pistol",
		Damage = 22,
		FireRate = 3,
		Range = 220,
		MagazineSize = 12,
		ReloadTime = 1.2,
		Spread = 1,
		Pellets = 1,
		IsAutomatic = false,
	},
	Shotgun = {
		DisplayName = "Rivet Shotgun",
		Damage = 10,
		FireRate = 1.2,
		Range = 90,
		MagazineSize = 6,
		ReloadTime = 2.4,
		Spread = 6,
		Pellets = 7,
		IsAutomatic = false,
	},
} :: { [string]: WeaponInfo }

return Module

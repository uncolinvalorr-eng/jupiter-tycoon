--!strict

export type WeaponConfig = {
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

return {}

--!strict

export type DropperConfig = {
	Kind: "Dropper",
	Id: string,
	Duty: string,
	DisplayName: string,
	Price: number,
	Requires: string?,
	DropValue: number,
	Interval: number, -- seconds
}

export type UpgraderConfig = {
	Kind: "Upgrader",
	Id: string,
	Duty: string,
	DisplayName: string,
	Price: number,
	Requires: string?,
	Multiplier: number,
}

export type ItemConfig = DropperConfig | UpgraderConfig

-- One drop for clients to animate along Points over Duration seconds.
export type DropEvent = {
	Duty: string,
	Points: { Vector3 },
	Duration: number,
}

export type Economy = {
	TrySpend: (player: Player, amount: number) -> boolean,
	Credit: (player: Player, amount: number) -> (),
}

return {}

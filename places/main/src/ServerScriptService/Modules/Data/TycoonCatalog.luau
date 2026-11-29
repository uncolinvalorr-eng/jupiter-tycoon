--!strict

-- Everything on the base's one conveyor. Each item belongs to a duty, so only the
-- player holding that duty can buy it, and a dropper's income goes to that player.
-- An item's buy button appears once the item it Requires is bought.

export type DropperItem = {
	Kind: "Dropper",
	Id: string,
	Duty: string,
	DisplayName: string,
	Price: number,
	Requires: string?,
	DropValue: number, -- cash a drop pays before upgraders
	Interval: number, -- seconds between drops
}

export type UpgraderItem = {
	Kind: "Upgrader",
	Id: string,
	Duty: string,
	DisplayName: string,
	Price: number,
	Requires: string?,
	-- Multiplies the value of every drop that rides through it.
	Multiplier: number,
}

export type Item = DropperItem | UpgraderItem

local Module = {}

-- Studs per second that drops ride the conveyor. Only changes how long a drop takes to pay.
Module.ConveyorSpeed = 16

-- An item's Id names its spot in the map (Tycoon/Items/<Id>), its button spot
-- (Tycoon/Buttons/<Id>), and its model in Content. The Miner's droppers pay the
-- most because the Miner duty has nothing else to buy.
Module.Items = {
	-- Vanguard
	{
		Kind = "Dropper",
		Id = "VanguardDropper1",
		Duty = "Vanguard",
		DisplayName = "Scrap Dropper",
		Price = 0,
		DropValue = 4,
		Interval = 2,
	},
	{
		Kind = "Dropper",
		Id = "VanguardDropper2",
		Duty = "Vanguard",
		DisplayName = "Ammo Press",
		Price = 150,
		DropValue = 8,
		Interval = 2,
		Requires = "VanguardDropper1",
	},
	{
		Kind = "Dropper",
		Id = "VanguardDropper3",
		Duty = "Vanguard",
		DisplayName = "Shell Forge",
		Price = 450,
		DropValue = 15,
		Interval = 2,
		Requires = "VanguardDropper2",
	},
	{
		Kind = "Dropper",
		Id = "VanguardDropper4",
		Duty = "Vanguard",
		DisplayName = "Storm Armory",
		Price = 1500,
		DropValue = 35,
		Interval = 2,
		Requires = "VanguardDropper3",
	},

	-- Medic
	{
		Kind = "Dropper",
		Id = "MedicDropper1",
		Duty = "Medic",
		DisplayName = "Gel Dropper",
		Price = 0,
		DropValue = 4,
		Interval = 2,
	},
	{
		Kind = "Dropper",
		Id = "MedicDropper2",
		Duty = "Medic",
		DisplayName = "Serum Still",
		Price = 150,
		DropValue = 8,
		Interval = 2,
		Requires = "MedicDropper1",
	},
	{
		Kind = "Dropper",
		Id = "MedicDropper3",
		Duty = "Medic",
		DisplayName = "Nano Lab",
		Price = 450,
		DropValue = 15,
		Interval = 2,
		Requires = "MedicDropper2",
	},
	{
		Kind = "Dropper",
		Id = "MedicDropper4",
		Duty = "Medic",
		DisplayName = "Life Engine",
		Price = 1500,
		DropValue = 35,
		Interval = 2,
		Requires = "MedicDropper3",
	},

	-- Miner
	{
		Kind = "Dropper",
		Id = "MinerDropper1",
		Duty = "Miner",
		DisplayName = "Gas Siphon",
		Price = 0,
		DropValue = 6,
		Interval = 2,
	},
	{
		Kind = "Dropper",
		Id = "MinerDropper2",
		Duty = "Miner",
		DisplayName = "Cloud Drill",
		Price = 150,
		DropValue = 12,
		Interval = 2,
		Requires = "MinerDropper1",
	},
	{
		Kind = "Dropper",
		Id = "MinerDropper3",
		Duty = "Miner",
		DisplayName = "Ammonia Rig",
		Price = 450,
		DropValue = 22,
		Interval = 2,
		Requires = "MinerDropper2",
	},
	{
		Kind = "Dropper",
		Id = "MinerDropper4",
		Duty = "Miner",
		DisplayName = "Red Spot Extractor",
		Price = 1500,
		DropValue = 50,
		Interval = 2,
		Requires = "MinerDropper3",
	},

	-- Engineer: fewer droppers, plus the upgraders every drop rides through.
	{
		Kind = "Dropper",
		Id = "EngineerDropper1",
		Duty = "Engineer",
		DisplayName = "Bolt Dropper",
		Price = 0,
		DropValue = 3,
		Interval = 2,
	},
	{
		Kind = "Dropper",
		Id = "EngineerDropper2",
		Duty = "Engineer",
		DisplayName = "Gear Mill",
		Price = 150,
		DropValue = 6,
		Interval = 2,
		Requires = "EngineerDropper1",
	},
	{
		Kind = "Upgrader",
		Id = "EngineerUpgrader1",
		Duty = "Engineer",
		DisplayName = "Charge Coil",
		Price = 250,
		Multiplier = 1.25,
		Requires = "EngineerDropper1",
	},
	{
		Kind = "Upgrader",
		Id = "EngineerUpgrader2",
		Duty = "Engineer",
		DisplayName = "Plasma Gate",
		Price = 900,
		Multiplier = 1.5,
		Requires = "EngineerUpgrader1",
	},
	{
		Kind = "Upgrader",
		Id = "EngineerUpgrader3",
		Duty = "Engineer",
		DisplayName = "Fusion Arch",
		Price = 2500,
		Multiplier = 2,
		Requires = "EngineerUpgrader2",
	},
} :: { Item }

return Module

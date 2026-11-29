--!strict

export type TycoonSpots = {
	Conveyor: BasePart,
	Collector: BasePart,
	-- Where each item stands, keyed by item id.
	Items: { [string]: BasePart },
	-- Where each item's buy button goes, keyed by item id. An item without one
	-- has its button on its own spot.
	Buttons: { [string]: BasePart },
}

export type LoadedMap = {
	Model: Model,
	Core: BasePart,
	-- The area enemies come out of.
	Rift: BasePart,
	Tycoon: TycoonSpots,
}

return {}

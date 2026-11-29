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

export type BuildingSpots = {
	-- A box covering the inside of the building.
	Interior: BasePart,
	-- Where players inside are moved when the building locks.
	Exit: BasePart,
	-- Parts that block the doorways while the building is locked. Authored closed.
	Doors: { BasePart },
}

export type LoadedMap = {
	Model: Model,
	Core: BasePart,
	-- The area enemies come out of.
	Rift: BasePart,
	Tycoon: TycoonSpots,
	-- The tycoon's building, which locks during waves. Nil when the map has none.
	Building: BuildingSpots?,
}

return {}

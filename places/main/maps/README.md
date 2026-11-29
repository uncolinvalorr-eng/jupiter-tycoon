# Maps

Everything in this folder syncs to `ServerStorage.Maps`. When a server starts, it loads one map
into the Workspace:

1. the map named by the `Selected` attribute on `ServerStorage.Maps`, if it is set, or
2. the first map by name, or
3. a grey-box placeholder map, when this folder has none.

To add a map, build it in Studio as one **Model**, then right-click it, choose **Save to File...**,
and save it here as `<MapName>.rbxm`. You can also drop the Model into `ServerStorage.Maps` in
Studio to try it out. Rojo leaves it there, but it isn't in Git until you save it as a file.

Build everything around the markers below. If a marker is missing, the server's output lists
every missing one when it tries to load the map.

## Markers the map needs

Names are exact. "Part" means any BasePart (Part, MeshPart, Union).

```
MyMap (Model)
├── Core            Part. The base core. Enemies attack it from its surface.
├── Rift            Part. The wide area enemies come out of: each one appears at a random
│                   spot across its top and drops to the ground. Make it as wide as the lane.
├── Tycoon (Folder)
│   ├── Conveyor    Part. The one conveyor every drop rides. Drops flow along its long side
│   │               toward the collector.
│   ├── Collector   Part. Drops pay out when they reach it. Put it at one end of the conveyor.
│   ├── Items (Folder)
│   │   └── MinerDropper1, EngineerUpgrader1, ...
│   │               One Part per item, named by its Id in Data/TycoonCatalog. It marks where
│   │               the item stands (its bottom center). Droppers go beside the conveyor;
│   │               upgraders go ON the conveyor, with the part's X axis across it (the arch
│   │               spans the part's width). Only upgraders downstream of where a drop lands
│   │               boost it.
│   └── Buttons (Folder, optional)
│       └── MinerDropper1, ...
│                   One Part per item, named the same, marking where its buy button goes.
│                   Scatter them around the base. An item without one gets its button on its
│                   own spot.
└── (anything else) Deck, buildings, decoration. Add a SpawnLocation for players.
```

Item spots and button spots go invisible when the map loads. An item listed in the catalog with
no spot in the map can't be bought, and the server's output names it. Prices, income, and
upgrader multipliers live in `Data/TycoonCatalog`, not in the map.

Enemies don't follow a set path: they walk straight at the core, or at the nearest player in
range. Keep the area between the Rift and the core open enough to walk through.

Don't use ObjectValues or other references between parts. Find things by name, as above.

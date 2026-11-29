# Maps

## The main map: edit it in Studio

The game's map is a real Model at **`Workspace.Map`** in Studio, saved in the repo as
`places/main/map/Map.rbxm`. To change it:

1. Edit `Workspace.Map` in Studio: move, add, or delete parts, and sculpt the terrain hills.
2. If you changed the terrain, save it into the map (see Terrain below).
3. Right-click `Workspace.Map`, choose **Save to File...**, and save over
   `places/main/map/Map.rbxm`. Rojo syncs it back, and it's in Git.

Save before you disconnect Rojo or close Studio: anything not saved to the file is lost the next
time the file changes.

### Terrain

Terrain can't live inside a Model, so the map carries its hills as a `TerrainRegion` named
`Terrain`, and the game pastes it into the world when the map loads. After sculpting, copy the
terrain back into the map by running this in Studio's command bar, then save the map:

```lua
local map = workspace.Map
local min, max = Vector3int16.new(-104, -26, -166), Vector3int16.new(104, 40, 118)
local old = map:FindFirstChild("Terrain")
if old then old:Destroy() end
local region = workspace.Terrain:CopyRegion(Region3int16.new(min, max))
region.Name = "Terrain"
region:SetAttribute("Corner", Vector3.new(min.X, min.Y, min.Z))
region.Parent = map
```

`min` and `max` are the corners of the area copied, in voxels (4 studs each). Widen them if you
sculpt terrain farther out.

## Other maps

Everything in this folder (`places/main/maps`) syncs to `ServerStorage.Maps`, for extra maps a
future lobby can pick. When a server starts, it plays, in order, the first that exists of:

1. the map named by the `Selected` attribute on `ServerStorage.Maps`,
2. `Workspace.Map`, the main map,
3. the first map in `ServerStorage.Maps` by name,
4. a generated grey-box placeholder.

To add one, build it as one **Model**, then **Save to File...** here as `<MapName>.rbxm`. Every
map, main or extra, is built around the markers below. If a marker is missing, the server's
output lists every missing one when it tries to load the map.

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
├── Building (Folder, optional)
│   ├── Interior    Part. A box covering the inside of the tycoon building. It goes invisible.
│   ├── Exit        Part. Where players inside are moved when the building locks. Invisible.
│   └── Doors (Folder)
│       └── ...     Parts that block the doorways, built CLOSED. They vanish while the
│                   building is open and come back when a wave locks it.
├── Terrain         TerrainRegion, optional. The map's hills (see Terrain above).
└── (anything else) Deck, the building's walls and roof, decoration. Add a SpawnLocation
                    for players. The main map spawns them inside the building.
```

**The building locks during waves.** When a wave starts, its doors close and anyone inside is
moved to the Exit, so everyone has to defend. The doors open again when the wave ends. A map
without a `Building` folder has no lockdown.

Item spots and button spots go invisible when the map loads. An item listed in the catalog with
no spot in the map can't be bought, and the server's output names it. Prices, income, and
upgrader multipliers live in `Data/TycoonCatalog`, not in the map.

Enemies don't follow a set path: they walk straight at the core, or at the nearest player in
range. Keep the area between the Rift and the core open enough to walk through.

Don't use ObjectValues or other references between parts. Find things by name, as above.

## What the main map has

The main map started as the code-built placeholder, now real parts you can edit: a station deck
in a valley of Jupiter hills, with Io and Europa in the sky.

- **Hills** of orange sulfur sandstone, dark rock, and basalt, capped with pale ammonia ice, ring
  the deck, stored in the map's `Terrain` region.
- **An invisible barrier** at the deck's edge keeps players and enemies off the hills. Give your
  map one too, or walls, so nobody walks out of the arena.
- **The lane** runs from the purple storm of the Rift to the core, wide and open.
- **The building** behind the core is a hangar with three doorways, a roof, windows, and ceiling
  lights. It holds the conveyor, with room to spare for more items, and four empty plots at the
  back (`Areas`): the gun shop, med bay, refinery, and workshop each duty will unlock later. No
  code reads `Areas` yet, so leaving them out of your map is fine for now.

Lighting (the orange haze, sky, bloom, and color grading) isn't part of a map. It lives in
`places/main/src/Lighting` and `places/main/default.project.json`, so every map shares it.

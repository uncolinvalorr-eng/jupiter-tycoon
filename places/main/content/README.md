# Content: your models and VFX

Everything in this folder syncs to `ReplicatedStorage.Content`. The game looks assets up **by
name**. When one is missing, it builds a grey-box placeholder, so you can replace art one piece at
a time and the game keeps running.

To add an asset, build it in Studio, then right-click it and choose **Save to File...**. Save it
into the right folder below as `<Name>.rbxm`, with the name the table asks for. Rojo syncs it
in, and it is kept in Git.

While you're experimenting, you can also drop an asset straight into
`ReplicatedStorage.Content.<Folder>` in Studio. Rojo leaves it alone there, but it isn't in Git
until you save it as a file.

| Folder | What goes in it | Name it |
|---|---|---|
| `Enemies/` | A **Model** with a `Humanoid` and a `HumanoidRootPart` (an R6 or R15 rig works). Its pivot is at its feet. | An enemy id from `Data/EnemyCatalog`, such as `Grunt`, `Runner`, `Brute`, `RiftWarden`, `StormTitan` |
| `Weapons/` | A **Tool** with a `Handle` part. | A weapon id from `Data/WeaponCatalog`, such as `Rifle`, `Smg`, `Pistol`, `Shotgun` |
| `Droppers/` | A **Model** with its pivot at the bottom center. An optional `Attachment` named `DropPoint` marks where its drops appear. | An item Id from `Data/TycoonCatalog`, such as `MinerDropper3`, for one dropper, or a duty name, such as `Miner`, for all of that duty's droppers |
| `Upgraders/` | A **Model** with its pivot at the bottom center that arches over the conveyor; drops ride through it. | An item Id, such as `EngineerUpgrader2`, or `Default` for all upgraders |
| `Drops/` | A **BasePart** or **Model** that rides the conveyor. Keep it small. | The duty whose dropper made it (`Vanguard`, `Medic`, `Miner`, `Engineer`), or `Default` for all drops |
| `VFX/` | See below. | An effect id from the list below |

Health, speed, damage and prices come from the catalogs in
`src/ServerScriptService/Modules/Data`, not from the models. A bigger model doesn't change the
stats, so tune those in code.

## VFX

An effect is a **Part**, **Model**, or **Attachment** holding any mix of `ParticleEmitter`,
`Sound`, and lights. The game clones it where the effect happens, then:

- each `ParticleEmitter` with a number attribute `EmitCount` emits that many particles at once.
  Emitters left `Enabled` keep emitting until the effect is removed.
- each `Sound` plays.
- the clone is removed after the number of seconds in the effect's `Lifetime` attribute
  (default 2).

| Effect id | Plays |
|---|---|
| `EnemySpawn` | Where an enemy comes out of the Rift |
| `EnemyDeath` | Where an enemy dies |
| `Hit` | Where a bullet hits something |
| `CoreHit` | On the core when an enemy attacks it |
| `PlayerHit` | On a player when an enemy hits them |
| `Purchase` | Where a tycoon item is bought |
| `Collect` | On the collector when a drop arrives |
| `Tracer` | A bullet's path. Use a thin **Part** whose length runs along its Z axis; the game stretches it from the gun to the hit point. |

Without an asset, an effect plays nothing, except `Tracer`, which falls back to a thin glowing line.

# Content: your models, VFX, sounds, and music

Everything in this folder syncs to `ReplicatedStorage.Content`. The game looks assets up **by
name**. When one is missing, it builds a grey-box placeholder (or plays nothing, for sounds), so
you can replace things one piece at a time and the game keeps running.

To add a model or effect, build it in Studio, then right-click it and choose **Save to File...**.
Save it into the right folder below as `<Name>.rbxm`, with the name the table asks for. Rojo syncs
it in, and it is kept in Git.

While you're experimenting, you can also drop an asset straight into
`ReplicatedStorage.Content.<Folder>` in Studio. Rojo leaves it alone there, but it isn't in Git
until you save it as a file.

| Folder | What goes in it | Name it |
|---|---|---|
| `Enemies/` | A **Model** with a `Humanoid` and a `HumanoidRootPart` (an R6 or R15 rig works). Its pivot is at its feet. | An enemy id from `Data/EnemyCatalog`, such as `Grunt`, `Runner`, `Brute`, `RiftWarden`, `StormTitan` |
| `Weapons/` | A **Tool** with a `Handle` part. An optional `Attachment` named `Muzzle` marks where shots come from. | A weapon id from `Data/WeaponCatalog`, such as `Rifle`, `Smg`, `Pistol`, `Shotgun` |
| `Droppers/` | A **Model** with its pivot at the bottom center. An optional `Attachment` named `DropPoint` marks where its drops appear. | An item Id from `Data/TycoonCatalog`, such as `MinerDropper3`, for one dropper, or a duty name, such as `Miner`, for all of that duty's droppers |
| `Upgraders/` | A **Model** with its pivot at the bottom center that arches over the conveyor; drops ride through it. | An item Id, such as `EngineerUpgrader2`, or `Default` for all upgraders |
| `Drops/` | A **BasePart** or **Model** that rides the conveyor. Keep it small. | The duty whose dropper made it (`Vanguard`, `Medic`, `Miner`, `Engineer`), or `Default` for all drops |
| `VFX/` | See VFX below. | An effect id from the list below |
| `Avatars/` | A **Folder** per class. See Avatars below. | A class name: `Vanguard`, `Medic`, `Miner`, `Engineer` |
| `Abilities/` | Models abilities place in the world: a **Model** with its pivot at the bottom center, facing -Z, with an `Attachment` named `Muzzle` where it shoots from. | `SentryTurret` |
| `Sounds/` | A **Sound**. See Sounds and music below. | An effect id from the list below, or a stinger id |
| `Music/<Mood>/` | **Sound**s, any names. See Sounds and music below. | Any name; the folder picks the mood |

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
| `Shoot` | At the gun, once per shot (a muzzle flash) |
| `Hit` | Where a bullet hits something |
| `EnemySpawn` | Where an enemy comes out of the Rift |
| `EnemyDeath` | Where an enemy dies |
| `CoreHit` | On the core when an enemy attacks it |
| `PlayerHit` | On a player when an enemy hits them |
| `Purchase` | Where a tycoon item is bought |
| `Collect` | On the collector when a drop arrives |
| `LevelUp` | On a player when they level up |
| `DoorsClose` | At each blast door when the building locks for a wave |
| `DoorsOpen` | At each blast door when the wave ends |
| `Shockwave` | Around the Vanguard when they use Shockwave |
| `NanoBurst` | Around the Medic when they use Nano Burst |
| `ChargeArmed` | Where the Miner's Seismic Charge lands, during its fuse |
| `SeismicBlast` | Where the Seismic Charge blows |
| `TurretDeploy` | Where the Engineer's Sentry Turret appears |
| `TurretShot` | At a turret's muzzle each time it fires (a sound; the tracer draws on its own) |
| `Tracer` | A bullet's path. Use a thin **Part** whose length runs along its Z axis; the game stretches it from the gun to the hit point. |

Without an asset, an effect plays nothing, except `Tracer`, which falls back to a thin glowing line.

The guns in `Weapons/` and the effects in `VFX/` were built in Studio as starting points. To
change one, drag it from `ReplicatedStorage.Content` into the Workspace, edit it, then **Save to
File...** over its `.rbxm` here.

## Avatars

Players never wear their own Roblox avatar in this game: `StarterPlayer.LoadCharacterAppearance`
is off in `places/main/default.project.json`, so everyone spawns as the same plain body, and the
class's outfit goes on top. Without a folder here, each class wears grey-box armor in its colors
(helmet, glowing visor, chest plate, shoulder pads, and a backpack), sized to fit the body.

To use your own outfit for a class, make a **Folder** named after the class holding any of:

- **Accessory** items. Each one snaps to the body attachment named by the Attachment inside its
  `Handle`, as Roblox accessories always do: `HatAttachment` for a helmet,
  `FaceFrontAttachment` for a visor, `BodyFrontAttachment` for a chest plate,
  `BodyBackAttachment` for a backpack, `LeftShoulderAttachment` and `RightShoulderAttachment`
  for shoulder pads.
- **Shirt** and **Pants**, for a suit texture.
- **BodyColors**, for the colors under the armor.

Save the folder here as `<Class>.rbxm`. The folder replaces the grey-box armor completely, so
include every piece you want.

## Sounds and music

The easiest way to add or swap a sound is to edit a small JSON file. Each `.model.json` here is
one `Sound`:

```json
{
  "className": "Sound",
  "properties": {
    "SoundId": "rbxassetid://9116225257",
    "Volume": 0.35
  }
}
```

Paste a new id from the Creator Store (or one you uploaded) into `SoundId`, save, and Rojo syncs
it. You can set any other `Sound` property the same way, such as `"PlaybackSpeed": 1.2`. You can
also drop a `Sound` into the folder in Studio and save it with **Save to File...** as an `.rbxm`.

**Sound effects** (`Sounds/`): each effect id in the VFX table above also plays the sound with the
same name, where the effect happens. These ones play on their own, for everyone, as the run turns:

| Sound id | Plays |
|---|---|
| `WaveStart` | When a wave begins |
| `BossIncoming` | When a mini-boss or boss wave begins |
| `WaveCleared` | When the last enemy of a wave dies |
| `GameOver` | When the core falls |

A sound that would play again within 0.05 seconds is skipped, so a burst of hits stays one sound.
Delete a file to silence that sound.

**Music** (`Music/`): the game shuffles every `Sound` in the folder for the current mood, and
crossfades when the mood changes. Add as many tracks to a folder as you like.

| Folder | Plays |
|---|---|
| `Music/Calm/` | Between waves |
| `Music/Combat/` | During a wave |
| `Music/Boss/` | During a mini-boss or boss wave |

After the core falls, the music fades out for the `GameOver` sound.

**Volume**: every sound plays through one of two SoundGroups in `SoundService`, `Music` and
`Effects`. Their volumes are set in `places/main/default.project.json`, so you can turn all music
or all effects up or down in one place. A sound's own `Volume` balances it against the others.

The placeholder tracks and sounds are licensed Roblox library audio (APM, Pro Sound Effects) and
Roblox's own coin sound, so they're free to use in a published game.

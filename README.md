# Pocket City — Mobile Open-World Game Prototype

Original open-world city prototype in the style of classic GTA, built for
the Taskmarket bounty TSK-NJ41W3NB. Walk around a small original city,
get into a car, drive, and complete one delivery mission. A foundation
prototype for a small team to learn from and extend — not a full game.

**Engine: Godot 4.3 stable** (exact version used for the submitted APK).
Fully offline: no accounts, ads, analytics, IAP, or network calls.
No GTA names, logos, maps, characters, vehicles, music, or ripped
assets — everything is original primitive geometry built in code
(see ASSETS.md).

## What's inside

- **City** (`scripts/city.gd`): 120×120 m block, cross roads, sidewalks,
  32 buildings with collision, lamps, trees, crates, perimeter walls.
- **Player** (`scripts/player.gd`): walk/run with touch joystick,
  third-person follow camera, rotate by dragging the right side.
- **Car** (`scripts/vehicle.gd`): enter/exit parked car, touch GAS /
  BRAKE-reverse, steering on the joystick, chase camera, speed HUD.
  Kinematic arcade physics (accel/brake/drag/steering) — deliberately
  cannot flip or wedge, so the mission can't soft-lock.
- **Mission** (`scripts/mission.gd`): pick up package at green marker A,
  deliver to gold marker B, 3:00 timer, success/fail states, restart
  from the pause menu (II button).
- **Ambient life** (`scripts/npc.gd`): 6 pedestrians looping sidewalks,
  4 traffic cars looping the roads, both slow/stop for the player.
- **HUD** (`scripts/hud.gd`, `scripts/minimap.gd`): mission text, timer,
  speed/state, minimap with player/car/mission marker, pause menu.

## Controls

Touch: left virtual joystick = walk/steer, drag right side = camera,
ENTER CAR / EXIT CAR button, RUN button on foot, GAS + BRAKE driving.
Desktop testing: WASD/arrows, Shift run, E enter/exit, Space brake,
mouse drag camera, Esc pause, R restart mission.

## Build steps

1. Install Godot 4.3 stable and its export templates.
2. Open this folder as a project (`project.godot`).
3. Android: install JDK 17 + Android SDK (platform 34, build-tools
   34.0.0, platform-tools), set their paths in Editor Settings >
   Export > Android, create a debug keystore, then
   Project > Export > Android > Export Project.
   CLI equivalent:
   `godot --headless --path . --export-debug "Android" pocket-city.apk`
4. The submitted `pocket-city.apk` was built exactly this way from this
   source (arm64-v8a, min SDK 21, target SDK 34) and signed with a
   debug keystore, so it installs directly (allow unknown apps).

## Performance

- Target device class: mid-range Android (arm64, ~4 GB RAM, e.g.
  Snapdragon 6-series / Helio G99 class).
- APK size: 24 MB (mostly the Godot engine; game content is code-only).
- Measured FPS: the demo autopilot run used for the gameplay video
  completed the full mission (walk → drive → pickup → delivery) under
  software rendering (Mesa llvmpipe, no GPU) at 960×540; on a real
  mid-range GPU this scene (flat-shaded primitives, ~600 draw calls,
  one directional light with shadows, MSAA 2x, mobile renderer) is
  expected to hold 60 FPS. Honest note: no physical Android device was
  available to the author, so on-device FPS is an estimate, not a
  measurement.
- Optimizations: no textures at all (flat colours), low-poly primitives
  (10–14 segment cylinders/spheres), shared materials per colour,
  window strips instead of per-window meshes, fog to bound view
  distance, mobile renderer, ETC2/ASTC import enabled, arm64 only.

## Extending it

- Second mission: instance another `Mission`, set `pickup`/`dropoff`,
  chain it from `main.gd` on the `finished` signal (see mission.gd).
- Second car: instance `Vehicle` again with a different `color` and
  start position in `main.gd`; driving logic is self-contained.
- Bigger city: raise `City.WORLD` and add building rows in `city.gd`.

## Known limitations (honest placeholders)

- Characters/cars are primitive-shape placeholders, no skeletal animation
  (limb swing only), no sound at all.
- Car physics is kinematic arcade, not suspension/tyre simulation;
  traffic/pedestrians follow fixed loops with simple proximity slowing,
  no pathfinding or traffic lights.
- One city block, one mission, one drivable car; no weapons, wanted
  system, interiors, day/night, or save data.
- Debug-signed APK (installable, not Play Store ready).

## Licence

MIT for the winning submission per task terms. All code and assets in
this project are original (ASSETS.md).

# Developer and coding-agent handoff

## Setup and builds

Repository: https://github.com/jzxx26/pactborne (private; obtain access from Jason). Work on a feature branch from current `main`. Use Godot **4.8 stable**, GDScript and the GL Compatibility renderer. After cloning, import `project.godot` in the editor and run the configured main scene (F5); or use:

```sh
godot --headless --editor --path . --import --quit
godot --headless --path . --script tests/smoke.gd
godot --path .
```

If the executable on your machine is `godot4`, substitute it. Smoke tests use a SceneTree entry point and return a nonzero code for failures. CI also rejects script/parse/load errors printed to the log. Run tests after every substantive change; don't claim headless tests checked actual phone rendering or finger ergonomics.

### Controls
- Exploration: drag anywhere on the left side, or WASD/arrows. Use the action button, tap the highlighted target, or E. Items are picked up by walking over them.
- Fight: joystick left/right or A/D, right click strike, Q command companion (locked before Fire), Shift evade, Space guard; all rebindable. Hold a horizontal direction when evading to roll that way; neutral evasion retreats unless cornered near an enemy, in which case it escapes through the opponent. Mobile buttons do the same; retreat is a half-second hold.
- Desktop F11 toggles full screen; Android uses landscape immersive mode. On Android system gesture bars may still be controlled by the OS.

### CI and distribution
`.github/workflows/build.yml` runs on main pushes, PRs and manual dispatch. It imports, runs smoke tests, exports Linux x86_64 and Windows x86_64, then Android ARM64 debug APK. Get artifacts at [Actions](https://github.com/jzxx26/pactborne/actions); artifacts expire after 14 days. Extract the ZIP. Linux: `chmod +x Pactborne.x86_64` then launch. Windows: run Pactborne.exe. Android: sideload Pactborne.apk.

Android package `dev.jzxx.pactborne`, current export `1.9.0`, version code 27 at time of writing. Development key is cached; if it is lost, a replacement signature may require uninstalling (which deletes local saves). Keep version code monotonic when shipping new APKs; don't change package or signing identifiers casually. Release signing/store deployment are future tasks. Don't commit local credentials, keystores, builds, editor cache or player saves. Exports already include the Android texture import configuration; do not remove it.

## Current architecture

| File | Responsibility |
| --- | --- |
| `project.godot`, `export_presets.cfg` | Engine, rendering, adaptive viewport, orientation, exports |
| `scenes/main.tscn` | Main Node2D |
| `scripts/game.gd` | Game mode/state routing, drawing and UI hit rectangles, input, hero/companion movement, dialogs, interaction, saves, battle orchestration |
| `scripts/world.gd` | Region data, collision, camera, visible roaming encounters, loot, location lookup and atlas-based world art |
| `scripts/progress.gd` | Saveable local campaign state and authoritative progression/economy methods; no scene/UI dependency |
| `scripts/duel.gd` | RefCounted battle simulation (HP/stamina/positions/attacks, command gating, telegraphs, timings, result); no UI reliance |
| `scripts/affinities.gd` | Stable affinity definitions (Fire/`ember`, Water and Earth playable; future Water/Air/Ice entries) |
| `scripts/art.gd` | CanvasItem drawing helpers and temporary procedural illustration |
| `scripts/woodland_art.gd` | Sprite/terrain atlas region rendering, directional explorer poses and illustrated battle backdrop |
| `scripts/battle_art.gd` | Articulated combat poses, visual dodge interpolation, telegraph and impact/Fire effects from simulation state |
| `tests/smoke.gd` | Headless simulation, progression, world, render-mode and joystick checks |

The prototype has few scenes. Woodland art uses original raster texture atlases and a blended world-space ground shader; remaining menus and combat actors still use procedural drawing. See the asset README for source details. Use incremental improvements: extract domain systems or components where useful, keep boundaries/testability and avoid a speculative full rewrite. Godot nodes, Control scenes, animation and TileMaps can replace provisional drawing in scoped work without changing the design.

### State and data today
- Modes: title → intro → hub (the continuous world, not a menu) → facilities/terminal or fight → result → hub, plus awakening screen.
- 3200×2000 world-space district with deterministic layout, river bridge, site/encounter/pickup records. Camera follows within boundaries. Defeated common enemies reappear after about 50 exploration seconds; the regional boss is gated after completion. Current pickup IDs are one-time and persistent.
- Logical reference viewport 1280×720; canvas stretch with aspect `expand` exposes more horizontal/vertical space at other ratios. `update_layout()` and `bounds` in game.gd define screen-space drawing and hit testing; `to_local()` maps touch/mouse events. World coordinates must stay independent of camera offset. Anchor joystick/HUD to adaptive bounds; don't reintroduce fixed 16:9 bars and don't position action buttons under system cutouts.
- `Progress` saves JSON at `user://pactborne_save_v1.json`; current schema version 2 (same filename). Stores names, stage, HP/injury, typed inventory, coins, mastery and cap, bond, training/victories, flags, blade/armour tiers, looted IDs and location. v1 numeric cores migrate once into `core_legacy`; lab calibration converts that stack 1:1 to Fire. Existing mastery rounds the cap upward to its next 20-point threshold. Saves replace the destination using a temporary file. `fire` and `mastery` are compatibility properties over `affinity_mastery["ember"]`.
- Current stages: 0 new/title, 1 after intro, ≥3 after first field win, 4 Ember Sentinel victory. Stage 2 isn't a reliable independent quest step; migrate to explicit quest flags as content grows. New Journey replaces progress once saved.
- Battle simulation initialized from Progress. Training uses safe health; resolution returns field HP, awards loot and updates injury / stage. Preserve the separation between simulation/actions and presentation. Model validation matters even if a button is greyed out.

### Current mismatches with design
The current introductory rescue is illustrated text, not playable. v0.3.0 implements typed inventory, matching Fire breakthrough costs, paid timed treatment, sword/armour recipes and limited combat recovery. Cinderback uses a recolored Thornback rig; Earth cores are reserved for a future affinity. No trading, full pact strain model or multi-boss campaigns yet. Rank display is placeholder F/E. Lab UI describes compatible Fire energy, but the research quest still needs the playable trial. There is one playable affinity and one boss. See [ROADMAP.md](ROADMAP.md). Do not claim these intended features already exist.

## Engineering contracts

- Keep permanent IDs stable; human-facing labels can change. `ember` is the existing Fire save key; never silently change it to `fire`.
- Model functions validate cost, target, progression, cap, fight state and inventory before changing state. Failed/duplicate/no-benefit actions should be non-destructive. UI reads the same validation/cost logic.
- Typed cores use the v1→v2 migration; future quest upgrades need backward-compatible migration. Preserve old generic core counts and item/loot IDs with an explicit legacy/untyped policy; don't silently discard them or turn them into arbitrarily rare cores. Prevent old saves from restarting or re-awarding the prologue. Take extra care when writing between combat phases or recovery.
- Give quest, item, enemy and affinity definitions stable keys and data-driven relationships. No hard limit of nine elements, brittle display-name keys for new content, or single-stage integer proliferation.
- Add tests for gameplay invariants and negative cases, not just happy paths. Test real input paths and save/reload for persistence changes. Avoid test calls that alter existing player saves; use isolated models/test data.
- New artwork/audio must be original or explicitly licensed for this project. Record provenance and license. No copyrighted series/game assets, no secrets in commits.

## Collaboration workflow
1. Read root AGENTS.md, DESIGN.md, STORY.md and relevant roadmap/task. Fetch latest main; inspect existing code and open PRs before changes.
2. Pick one scoped issue/task, branch (`feat/typed-cores`, `fix/evade-corner`, `art/forest-props`, etc.). State touched files and interfaces; coordinate before touching shared state or large files like game.gd.
3. Keep work reviewable and update docs when decisions change. Use a migration plan for save/schema changes. Do not silently redefine agreed story or progression.
4. Import, smoke test, and personally verify relevant controls/game flow at normal and wide landscape. Report any tests you cannot run. CI must be green before merge; use a PR, not direct competing pushes to main.
5. In the PR: what/why, before/after behavior, tests, remaining limitations, screenshots for visible changes, migration implications and related issue. Track open questions rather than hiding them.

### Suggested work split
One programmer owns domain/economy or combat changes while another handles content/art/world layout on a separate branch. Coordinate any shared game.gd signals or data interface first. Avoid allocating a person or machine agent authority to rewrite the entire project in parallel. Jason reviews canon, balance and player feel; contributor roles remain up to the team.

**Mobile naming:** the essential LineEdit, Confirm and Back controls occupy a top-anchored band above the keyboard. Its compact variant uses reported IME height and viewport bounds. Keyboard Done also submits. Simulation verifies insets and viewport resize; Android IME behavior still needs device confirmation.


### Woodland render budget (v0.3.2)
The compatibility renderer draws cached 640-world-unit chunks of textured quads from the existing terrain, shadow and prop atlases. `woodland_batches.gd` builds ArrayMesh surfaces once per World initialization, retaining all vertex-alpha blending; only mesh chunks whose AABB overlaps the visible viewport are submitted during exploration. Depth-sensitive actors and tall scenery remain drawn in sorted order, while shadows, terrain and low undergrowth are immutable batches. The v0.3.1 base material uses one world-space shader behind the world canvas (two blended atlas samples, animated river sampling only near water). The path overlay has 2,110 quads in 10 meshes (6 visible in the wide crossing test). The shader, bridge, river collision bounds and path mask use the existing world coordinates. Scenery uses two short, low-alpha batched masks beneath each actual sprite base (ellipses for natural props, rounded rectangles for foundations), generated once from a small procedural mask atlas. v0.3.2 removes the projected silhouette layer and narrows the actor canopy tint region; the hero/companion contact shadows are unchanged. All visible depth-sensitive entities, including both companions, are sorted together by feet position. This is a geometry submission count, not a mobile FPS benchmark. Keep input, collision and saved coordinate systems unchanged.
Walking follows real movement distance with 12 pose changes/second at full speed, stable anatomical anchor and diagonal facing hysteresis; long frame deltas are substepped for collision safety. Mobile targets 60 FPS. FPS below the minimap is a Settings option (F3 on desktop). Verify the actual GPU rendering and frame pacing on the phone before extending the region.

### Sprite rigs and presentation (v0.4.0)
- `sprite_rig.gd` draws jointed (hero) and mesh-deformed (creatures, companions, cape) sprites. Poses are dictionaries built by pure functions such as `walk_pose()`; add a move by writing a new pose, not new art. Side-view feet are planted automatically from leg geometry.
- `battle_art.gd` maps duel state to poses. It must stay read-only over the simulation (covered by the smoke test). `BattleArt.frame` carries the combat zoom and impact shake.
- Hit stop pauses `duel.step()` and its input together for 30-90 ms on contact in `game.gd`; durations are in `BattleArt.hit_stop()`. It changes feel, not damage or timing windows measured in simulation time.
- The exploration camera eases toward `view_focus` and leads movement. Use `camera_origin()`, not the hero position, for anything drawn in the world.
- `woodland_flora.gd` draws undergrowth with GPU wind; trees sway by a per-tree shear in `world.gd`.
- Script cost of `world.draw()` in the Wilds measured 0.55 ms before and about 0.8 ms after on the same desktop CPU. Phone frame rate has not been measured.

### River, bridge and trees (v0.4.1)
- The river is procedural pixel-art water in `woodland_ground.gdshader`; the terrain atlas water quadrant is no longer used. Boulder positions are duplicated in `world.gd` (`RIVER_ROCKS`) and checked by the smoke test.
- The crossing was narrowed from 156 to 100 units so the railings match the walkable lane (`BRIDGE_FAR`/`BRIDGE_NEAR`). The near railing is a depth-sorted item, so characters pass behind it; `bridge_rise()` lifts sprites over the arch without moving them.
- Trees bend through a six-row strip mesh. Minimum trunk spacing increased, which removes some trees and their colliders. No IDs or saved data depend on trees.

### Touch controls (v0.5.0)
- `touch_controls.gd` owns stick response, safe-area insets, thumb-arc geometry and button drawing. Change positions in `cluster()`/`stick_rest()`, not in draw code. Everything is relative to `safe`, the display area minus cutouts.
- The stick forms under any touch in `stick_zone()` (left 44%, below the HUD) and trails a thumb that slides past its edge. Touches on the resting ring act on it directly.
- `combat_press()` buffers a tap for 0.24 s when an action is not ready. The duel still validates every action, so buffering never bypasses stamina, cooldown or affinity rules.
- Losing app focus calls `release_all()`, because Android can drop the release of an interrupted touch.

### Settings, save safety and icons (v0.6.0)
- `settings.gd` stores device preferences in their own file, separate from the campaign save. The settings screen draws the live controls as a preview.
- Beginning a new journey asks first. The old save is copied to `pactborne_save_previous.json` when the new one is first written; `swap_previous()` exchanges the two. Only one backup is kept.
- Save codes (`to_code()`/`from_code()`) are compressed snapshots passed through the same validation as a save file. They are not tamper-proof.
- Core colours (`FIRE_DOT`, `EARTH_DOT`) are shared by the minimap, its key and the Field guide in the terminal. Add an entry to all three with each new affinity.
- Android Back closes the current screen, and quits only from the title.
- `tools/build_ui_icons.py` and `tools/build_app_icon.py` regenerate `assets/ui/`. See [RELEASE.md](RELEASE.md) for signing.

### Sound (v0.7.0)
- `tools/build_audio.py` synthesizes every effect, ambience and song into `assets/audio/`; no recordings are used. Songs share one D minor theme (`THEME`, `THEME_CHORDS`) and are rendered circularly so loops have no seam. Impacts are voiced in the mids because phone speakers drop the lows.
- `sound.gd` owns playback: a 12-voice effects pool, cross-faded loops chosen by `SCENES`, and `listen(duel)`, which reads combat changes without altering them. Add a screen to `SCENES` or it defaults to the exploration song.
- River volume follows the hero's distance to it. Footsteps use `world.surface()`.
- Music and Effects are separate buses with sliders in Settings; audio mutes while Android has the app in the background.

### Chapter Four: Lightning (v1.9.0)
- Story steps are `Quests.BELL`, stored in `progress.bell` (optional save key). Flags use the `b_` prefix; `bell_mark()` enforces `Quests.BELL_NEEDS` and pays rewards once. `Quests.academy(marks)` says whether the building is shut, open or posting results, and the yard, the people in it and the barks all follow that.
- `scripts/hall.gd` is the Trial Hall and extends `vault.gd`. Copper strips (`spans`) carry the companion's Spark from a post, through switches, to glass jars that open gates. It sets `rests`, so its floor light is worked out every other frame; any other place can do the same.
- `affinity_mastery.lightning` is Lightning mastery, trained by Jolts that land in won fights, capped at `LIGHTNING_CAP` (40) for now.
- Combat: `Duel.jolt()` is quick and light. It breaks a `gather` and ends a combo early. New enemy attacks: `bolt` marks the floor, locks, then strikes that spot (walk or roll off it); `bolts` is a run of them; `gather` charges in place and must be broken or outlasted. The Proctor counts aloud from one to four as it strikes, and at half health (`RECOUNT`) starts again from one.
- Partner: Pigeon dives after a perfect guard, in fights that have a partner. He never appears in older encounters.
- Four elements fill every petal of the element button. A fifth needs a screen for choosing four before chapter five can ship.
- Art comes from `tools/build_academy.py`, sounds from `tools/build_storm_audio.py`; both need only numpy and Pillow. Rain is the one looping WAV, and `sound.gd` sets its loop points.
- `tests/playthrough_bell.gd` plays the chapter from a v1.8.0 journey to the last line. `-- plain` skips every optional part, `-- from=STEP` starts later.

### Chapter Three: Earth (v1.8.0)
- Story steps are `Quests.ROOTS`, stored in `progress.roots` (optional save key). Flags use the `e_` prefix; `roots_mark()` enforces `Quests.ROOTS_NEEDS` and pays rewards once.
- `scripts/cave.gd` extends `vault.gd`, but has no rooms on a grid: `field(p)` is below zero on open ground, and the walls are cut from it once with marching squares. Afterwards only colours change, and those are worked out one frame and applied the next. Change `CHAMBERS`, `WAYS` and `TUNNELS` to change the place. The smoke suite flood-fills it for the player and for small Vesper after every story step.
- Small Vesper: `take_reins()` hands the stick over, `drop_reins()` hands it back. Tunnels only fit the snake. A `TIPPING` slab lifts its stone lip while someone stands on it and never closes on Vesper. A waiting Vesper returns once the player can walk up to it, or has gone somewhere else.
- `affinity_mastery.earth` is Earth mastery, trained by blows held with Stone in won fights, capped at `EARTH_CAP` (40) for now.
- Combat: `Duel.call_stone()` covers the player for a moment. Behind a guard it stops a `quake` completely and holds most of a heavy blow. Quakes ignore evading, soften with distance, and must stand at least `STONE_COOLDOWN` apart, which the tests enforce. The Hollow Warden adds `sink` at half health.
- One element button: `Progress.elements()` in the order learned, `Game.loadout()` takes the first four, `Touch.PETALS` gives each its direction for good. A tap uses the ready element, a flick makes another one ready and spends nothing. Keys still use their own element directly. A fifth element needs a screen for choosing four.
- The cave and hill come from `tools/build_cave.py`, the new sounds from `tools/build_earth_audio.py`; both need only numpy and Pillow.
- `tests/fixtures/` holds a journey from v1.7.0 and one from v1.8.0, each as a save and as a save code. Players keep codes outside the game, so add a pair for each release and never delete one.
- `tests/playthrough.gd` plays the whole chapter through simulated touch, from a v1.7.0 journey to the last line, in about 20 seconds. Run it before a release.
- `tests/players.gd` plays fights with human reaction times and mistakes, and prints win rates. Use it to place a new fight beside the approved ones: `godot --headless --path . --script tests/players.gd -- fights=80 Warden`.

### Chapter Two: Water (v1.7.0)
- Story steps are `Quests.TIDE`, stored in `progress.tide` (optional save key). Flags use the `t_` prefix; `tide_mark()` enforces `Quests.TIDE_NEEDS`.
- `scripts/drowned.gd` extends `vault.gd`. One flag, `t_high`, is the water level of the whole hall. Sunken floors and stairs are walkable when low, rafts when high, and nothing in between. Ledges can only be crossed by stairs. The smoke suite flood-fills both levels.
- `affinity_mastery.water` is Water mastery, trained by landing Tide in won fights, capped at `WATER_CAP` (40) until a breakthrough system for it exists.
- Combat: `Duel.tide()` slows, heals a little and strips `shell` layers. Only the Tide Warden has a shell; `fire_factor()` holds what water does to fire.
- Companion remarks while exploring are `Quests.BARKS`; they start after Chapter Two ends.

### The buried vault (v1.6.0)
- `scripts/vault.gd` is a second explorable place with the same movement interface as `world.gd`. `game.gd` picks one through `area()`. Below ground `hero` holds vault coordinates and `surface_spot` keeps the position above; saves always store the surface position.
- Story steps are `Quests.RUIN`, stored in `progress.ruin` (optional save key). Vault flags use the `v_` prefix in `marks`; `vault_mark()` enforces `Quests.VAULT_NEEDS` and pays rewards once.
- Light is computed per floor corner in `vault.light()`; actors and props are tinted from the same function.
- Art comes from `tools/build_vault.py` (`assets/woodland/vault.webp`, `scripts/vault_atlas.gd`).

### Playable prologue (v1.3.0)
- `scripts/quests.gd`: steps, goals, places, dialogue and the glade guardian's patrol. Data and pure functions only. Step IDs are saved, so never rename them.
- `scripts/progress.gd` owns the state: `prologue` (current step ID, `done` when finished) and `marks` (flags and counts). `complete(step)` accepts only the current step, and only when its work is done. Both keys are optional in saves: journeys without them, or with an unknown step, are past the prologue. Save version stays 2.
- `has_companion()` is false until the pact. Bond, study, awakening and battle commands all check it.
- `scripts/quest_art.gd` draws people, serpents, waystones and portraits. Townsfolk come from `tools/build_people.py` (`assets/woodland/people.webp`).
- Dialogue uses mode `talk`. A conversation completes its step at the end, so closing the game midway replays it. "Skip" stops at decisions.
- "Skip the rescue" appears only when this device already holds an earlier journey.

### Combat tempo (v1.2.0)
`TUNING` in `scripts/duel.gd` holds every opponent's health, wind-ups, pauses, damage and attack pattern; `ENRAGED` overrides it for the Sentinel's second phase at half health. Patterns use `light`, `heavy`, `combo` (two hits) and `triple`. A `lunge` replaces the pattern when the player stays out of reach. Combo follow-ups are always light and guardable. A perfect guard restores 12 stamina; a late block costs 18. Field opponents gain up to 60% health and 25% damage with Fire mastery; training does not scale. Draw wind-ups from `warning_total`, never a fixed duration. Keep every wind-up above .38 s: the tests enforce it.

### Keyboard and mouse (v1.1.0)
- `bindings.gd` maps physical keys and mouse buttons (stored negative) to actions. Read input through `_held(action)` or `press_control(code)`; do not test key constants elsewhere.
- Rebinding a key already in use swaps the two actions, so none is left without a control. J, K, L, H, I, Enter and the arrows remain alternates unless reassigned. Esc, F3, F11 and left click are reserved.
- `touch_mode` decides whether the joystick or key badges are drawn. It follows the last device used, and is always on for mobile exports.

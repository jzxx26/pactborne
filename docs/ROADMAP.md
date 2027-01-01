# Development roadmap and handoff backlog

This is a suggested implementation order, not a schedule or promise. Check actual code/PRs before starting. [DESIGN.md](DESIGN.md) has the intended gameplay, [STORY.md](STORY.md) has narrative canon. All costs/timings in this backlog are to be tuned by playtest, not locked numbers.

## Baseline: v0.3.2 shadow refinement playtest
- [x] Original Godot prototype, local offline saves and CI exports for Android/Linux/Windows.
- [x] Continuous top-down region, drag joystick, collisions, bridge, visible encounters, forage, minimap.
- [x] Landscape viewport expansion and immersive Android setting; desktop F11.
- [x] Separate combat arenas, attack windup, guard/counter, evade, stamina, enemy tells.
- [x] Nox has zero pre-Fire combat capability; first Fire awakening and mastery; Ember Sentinel.
- [x] Intro panels, basic lab/mentor/arena/infirmary/terminal.
- [x] Directional evade and corner escape (v0.2.1; simulation regression tests).
- [x] Phone playtest confirmed directional/corner evade works and Sentinel is beatable.
- [x] Player and beast name input at character creation/hatching; legacy save naming.
- [x] First procedural combat animation pass; readable distinction between completed boss, Fire mastery and next unavailable affinity.
- [x] Android playtest: combat animations improved; name input obscured by landscape keyboard in v0.2.2.
- [x] v0.2.3 top-anchored, keyboard-aware naming layout; regression tests with wide views, simulated keyboard and resized viewport.
- [ ] Confirm the naming fix on physical Android and desktop.
- [x] Approved original pixel-inspired woodland art direction. First pass: ground, cottages, forest props, directional explorer frames, pre-/post-Fire companion appearance and moonlit arena backdrop. Existing collisions, encounters and progression preserved.
- [x] v0.2.5: remove white matte halos from the woodland props after Android playtest; blend winding paths and riverbanks, improve bridge and ground shadows, add low undergrowth and depth sorting. Retain original atlas and collision coordinates.
- [x] v0.2.6 performance pass: static terrain/vegetation/shadow mesh batches, cached panel styles, stable walking body anchors, distance-based gait and collision-safe movement substeps. 60 FPS mobile target; debug FPS readout.
- [x] v0.3.1 cohesion pass: world-space blended terrain, flowing water and irregular shore, raised bridge, softer directional/contact shadows and projected canopy silhouettes, shared depth sorting and ambient character tint. No change to current atlas source assets or collision.
- [x] v0.3.2: Android feedback: player looks good; scenery shadows too heavy. Replace stacked silhouettes with subdued footprint-shaped contact masks. Keep protagonist scale, sprites, animation, collisions and save schema unchanged.
- [ ] Verify lighter ground contact on the actual Android renderer, especially cottage foundations, roots and fountain.
- [ ] Measure Android frame pacing near the river, cottages, dense forest and combat; verify texture blending on the GPU.
- [ ] Playtest the new atlas rendering on Android and PC, tune sprite scale, foliage readability, terrain seams and performance. Next: dedicated side-view combat sprite sets and effects, followed by original UI and story art. Keep content expansion separate until presentation is satisfying.
- [x] v0.4.0: sprite-rig animation for combat, title, prologue and facilities; repaired prop mattes; wind, light and camera polish.
- [x] v0.4.0 phone check: 60 FPS in town (one device). Houses approved; trees, water and bridge needed work.
- [x] v0.4.1: pixel-art river, arched footbridge with railings, bending and better-spaced trees.
- [x] v0.4.1 phone check: 60 FPS in the Wilds (one device), visuals approved. Joystick too close to the corner; combat and interaction buttons needed work.
- [x] v0.5.0: floating joystick, thumb-arc combat buttons with buffered taps, hold to retreat, walk-over pickups, tap-to-interact.
- [x] v0.5.0 phone check: controls much better. Guard and Ember swapped on request.
- [x] v0.6.0: painted pixel-art action icons and launcher icon, settings screen, new-journey confirmation with backup, save codes, Android Back handling, optional signed release build.
- [x] Owners created the release signing key ([RELEASE.md](RELEASE.md)).
- [x] v0.7.0: original synthesized sound effects, river and forest ambience, three songs, volume settings.
- [x] v0.7.0 phone check: audio approved.
- [x] v1.0.0: Chapter One release. Release signing configured.
- [x] v1.0.0 PC playtest (friend, no help given): finished Chapter One in about 15 minutes; could not tell how to attack; found the boss easy.
- [x] v1.1.0: PC keys shown on screen, right click to strike, Q for Ember, rebindable controls.
- [x] v1.2.0: faster and tougher opponents with combos and lunges, Sentinel second phase, Fire-scaled Wilds. Tuned with simulated players.
- [x] v1.2.0 difficulty: owner approved it after learning the attack patterns. Keep it; do not make fights easier.
- [x] v1.6.1: vault made harder after the owner's playtest: ordered brazier puzzle, Stone Watcher, Hollow Thornback. Vault Sentry approved as is.
- [x] v1.6.0: "What the Sentinel Kept": thorn wall burned with Fire, explorable vault, brazier puzzle, Vault Sentry, map of further rooms, Orrin scene. Completes B3.
- [x] v1.7.0: Hollow Thornback eased after a 30-minute playtest wall. Leaps now mark the landing spot (they had marked the starting spot), and steady opponents never leap twice in a row up close.
- [x] v1.7.0: Chapter Two, "What the River Remembers": flooded hall with water-level puzzle, Water awakening, companion voice, Tide ability, Tide Warden, first meeting with the man in grey.
- [x] v1.8.0: Chapter Three, "What the Roots Answer": the Rooted Cave beside the Root Stone, Earth awakening, Small (steering the companion through cracks), Stone and quakes, the Hollow Warden, and one element button in place of Ember and Tide. Older fights are unchanged; new ones were placed beside them with `tests/players.gd`.
- [x] v1.9.0: Chapter Four, "What the Bell Counts": the academy and its yard, a trial in pairs with Tova and her kestrel, the Trial Hall, Lightning awakening, Jolt and Spark, four new fights. Older fights are unchanged, checked with `tests/players.gd`.
- [ ] v1.9.0 phone check: bolt marks readable on a small screen, four petals on the element button, rain and floor light frame pacing in the Trial Hall.
- [ ] Lightning breakthroughs beyond mastery 40, and a renewable source of Lightning cores.
- [ ] v1.8.0 phone check: the hold and flick on the element button, steering small Vesper, frame pacing in the cave, quake timing.
- [ ] Earth breakthroughs beyond mastery 40, and Stoneback and Stone Coil as creatures outside the cave.
- [ ] A screen for choosing four elements, needed with the fifth.
- [ ] Water breakthroughs beyond mastery 40, and Water creatures in the Wilds as a renewable source of Water cores.
- [ ] Unique creature art for the river enemies, which are recoloured for now.
- [ ] Next chapter: waits for the owners to play and approve this one.
- [x] v1.5.0: Sentinel death sequence, Chapter One ending card, rewatch from the terminal, saved play time (optional `played` key).
- [x] v1.4.0: Fire awakening scene with the researcher's theory, trial and aftermath (start of B3).
- [x] v1.3.0: playable prologue "The Serpent's Debt" (B1 basics and B2): dialogue, choices, moonmoss, waystone riddle, sneaking glade, egg, pact and assessment.
- [ ] Playtest the prologue with a new player: pacing, riddle clarity, sneaking.
- [ ] Chapter One length: extend it with the playable story (B1, B2) rather than more grinding.

## Milestone A — make existing loot and battles meaningful
A1–A3 have an initial playable implementation; see README for current provisional values. Retest balance and physical devices. Full strain across consecutive bosses, trading, rare materials and other affinities remain future work.

### A1 — Typed core inventory and safe migration — implemented in v0.3.0
- Add elemental core types and item metadata, authoritative count/add/spend APIs, and clear inventory UI. Distinguish generic legacy core from typed ones. Preserve total count on migration and use a documented policy for legacy cores.
- Assign appropriate drops and world pickups, especially obtainable Fire cores for first arc. Update research/awakening to check the right resources.
- Tests: incompatible core cannot upgrade Fire; insufficient funds or locked element cannot consume; valid spend removes exactly the intended count; count survives reload; duplicate pickup remains impossible; old v1 save still works.

### A2 — Core use, mastery, battle recovery — initial implementation in v0.3.0
- Permanent Fire upgrades require Fire cores and appropriate training; successful practice builds proficiency, but doesn't bypass the cost of upgrade breakthroughs.
- Combat recovery consumes any core from selected stock with a clear UI and limit. Prevent wasted activation at full HP, cooldown abuse, healing after defeat, cancelling/restarting to duplicate cores. Design transaction boundaries for persistent spending.
- Model and expose pact strain/cooldown; tune so decisions matter without padding playtime. Future multi-boss runs carry forward HP/inventory/strain; don't implement an enormous dungeon just to validate the interface.
- Tests: no pre-awakening attack (unchanged); locked/incorrect upgrade rejected; mastery starts low; exact matching core charged; any valid core heals by intended amount, clamped to max HP; no core lost on rejected action; repeated activation limited; persisted stock correct on return/reload.

### A3 — Forage, forge and infirmary — implemented in v0.3.0
- Establish item recipes: twigs + coins for weapon and armour, then rarer materials for later tiers. Show costs/benefits before confirming. Add armour model and stat effect (no purely cosmetic fake upgrade).
- Paid treatment with and without herbs. Herbs accelerate healing; no-herb option is slower but valid. Distinguish injuries from raw HP. Provide a recovery fallback for players without coins.
- Test material/coin affordability, cap, stats, no negative balances, faster herb-assisted recovery, herb not consumed without a successful treatment, unable-to-pay recovery path, save/reload.
- Improve readable pickup visuals and inventory; decide respawn/common sourcing policy so limited initial twigs don't permanently block progress.

### A4 — Combat and input polish (independent scoped task)
- Test actual phone touch movement, simultaneous joystick/guard/actions, edge/corner escape, readable heavy attack warnings, fair enemy collision, and action lockouts. Evade should not force the player irreversibly into the wall. v0.2.1 implements directional dodge and close-range cross-through plus neutral corner escape. Automated edge tests pass; verify actual touch input and feel on a phone.
- Tune stamina and attack windows against real playtests; keep reckless attack spam less efficient than skill. Keep safe sparring.
- Validate 16:9, tall landscape phones (20:9 or similar), desktop window resizing and fullscreen. Actual device screenshots/video are stronger evidence than headless drawing tests.

## Milestone B — playable Prologue / Act I
### B1 — quest and dialogue framework
Stable quest/step IDs, completion flags, NPC states, item/encounter conditions, optional side quests and journal. Save and recover without duplicates. Keep story definitions separated from UI. No arbitrary mandatory timer.

### B2 — Serpent's Debt
Replace intro summary with playable initial forest journey, first doctor/herbalist clue, rare herb discovery and full healing of the guardian's son over in-game days. Nox doesn't exist as follower or command yet. Hatching, assessment, pact and reveal happen once after healing. Existing saves enter their earned progression rather than being reset.

### B3 — First Fire arc and exploration gate
Develop original Fire awakening challenge, teach elemental command after success, add first obstacle cleared by Fire, implement training and Fire core use, make first boss require learned abilities without scripted invulnerability. Expand optional exploration and a small original supporting cast/quests. Keep the rescue and awakening arcs rewarding even to players with no Fire yet.

### B4 — First regional vertical slice polish
Original world assets, sprites with idle/walk/attack/evade animations, coherent HUD and dialogue, sound feedback/music only from licensed or original sources, accessibility/readability, touch playtesting, performance. Art direction is approved; use the original woodland textures as the initial reference and iterate with playtests. Target a rich region, not a giant empty map. A two-hour polished experience is a **proposed milestone**, not current playtime.

## Milestone C onward — campaign expansion
- Data-driven regions and new enemy behaviors; affinity-specific exploration obstacles and later revisits.
- Water communication, Earth size changes, further primary affinity trials; independent Light/Darkness challenges.
- Core economy/trade, equipment variety, home/research, quest terminal, NPCs/factions, rank exams, companion evolution and secondary affinities.
- Ancient chamber investigation, corruption plots, original bosses, allied coordination and multi-stage finale. Expand campaign only after earlier loops are fun.

## First task for a new collaborator
Choose **one** of these, confirm no one else is doing it, and send a PR:
- Core/economy programmer: A1; interface spec reviewed before dependent tasks.
- World/content developer: a playable forest rescue quest plan + B1/B2 scoped prototype; coordinate save flags before coding.
- Visual/UI contributor: develop a matching original side-view battle sprite and animation set, or A4 touch/readability review without redesigning other systems.
- QA/balance: play v0.2 on Android and PC; log reproducible bugs (version, device, location, steps, expected/actual behavior, clip), then retest fixes.

A handoff is complete when a teammate can clone/run/test, explain the canon and current gaps, select a scoped task, and contribute without losing a player's save or overriding another contributor.

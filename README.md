# Pactborne — Ninefold Ascension

An original, offline mobile action RPG in Godot 4. Landscape exploration, a bonded creature, side-view tactical combat, training, healing, and earned elemental mastery.

## Run
Open `project.godot` in Godot 4.8 (Compatibility renderer), then press F6/F5 or run `godot --path .`. The full-screen landscape game has a joystick that forms wherever your left thumb lands, items collected by walking over them, contextual interactions, and action buttons fanned around the right thumb (hold to retreat). On PC the buttons show their keys, and Settings > Controls changes any of them. Defaults: WASD / arrows to move, E to interact, right click (or left click on the scene, or J) to strike, Q for Ember, R for Tide, T for Stone, G for Jolt, Space to guard, Shift to evade (hold left/right to choose the direction), F to heal, C to switch core, hold X to retreat, Tab for the terminal, Esc for the menu, F11 for fullscreen. 

## v1.0.0 — Chapter One
The first release covers Brackenreach, the Wilds and the full Fire path: awakening, mastery to 100 and the Ember Sentinel. It includes sprite-rig animation, a pixel-art river and arched bridge, touch controls that form under your thumbs, an in-game field guide, settings, save backups and save codes, and original synthesized sound and music. The prologue, "The Serpent's Debt", is playable. Other affinities and further regions are planned, not included. Signing and publishing: [docs/RELEASE.md](docs/RELEASE.md).

## v1.9.0 — Chapter Four
"What the Bell Counts" follows Chapter Three (Earth). Go to Master Ivara once the roots' story is told. It adds the academy, a trial fought beside a classmate and her kestrel, the Lightning awakening, and Jolt, which breaks an enemy's charge before it lands. On a keyboard Jolt is G.

## v1.8.0 — Chapter Three
"What the Roots Answer" follows Chapter Two (Water). Go to the infirmary once the river's story is told. It adds the Rooted Cave, the Earth awakening, a small companion you steer yourself, and Stone, which holds what a guard alone can't. One button now holds every element: tap to use the one shown, or hold and flick towards another to change it. On a keyboard each element keeps its own key (Q, R, T).

## Game loop
Name your character (the field and Confirm stay at the top for landscape keyboard use), follow the opening story and name your beast when it hatches (returning players keep progress and supply any missing names). Explore the continuous Brackenreach and Wilds map, cross the bridge, practice at the arena, and visit Master Ivara. Approach visible creatures to challenge them, or avoid combat and search for pickups: twigs, herbs, coins and an occasional core. Your companion has zero combat abilities until Fire is awakened. Return to the lab to study cores and awaken Fire. Continue hunting to build mastery (100 maximum); face the Ember Sentinel once ready. Boss completion is separate from mastery, and future affinities are not yet playable. Infirmary restores health and injuries. The personal terminal tracks objectives, boss completion and mastery. Combat uses procedural articulated animations, dodge rolls, enemy windups and impact effects. Progress is stored on-device.

## v0.3.2 — Scenery contact shadows
- Following Android feedback, remove the stacked projected sprite silhouette and oversized dark shadow patches. Use a procedural translucent ellipse for roots, stones and the fountain, and a rounded footprint mask for foundations/ruins. Keep the same player and snake art, size, animation, and ground-contact shadows.
- Scenery shadows are short, soft and aligned with sprite bases; actor canopy tint follows the smaller shadow region. Bridge and enemy shadow footprints are tightened. The terrain, depth order, collision, gameplay and save data are unchanged.
- Headless tests cover contact placement, mask alpha and shape; a separate software sprite study verifies the new silhouettes. Actual Godot GPU/Android appearance is still a playtest item.

## v0.3.1 — World visual cohesion
- Replaces visible repeated square grass tiles and abrupt biome transitions with a single world-space blended meadow/forest material. Subdued texture contrast, mottled ground light, flowing river water, shallow banks, irregular reeds and a raised bridge.
- Static batched directional/canopy silhouette shadows and tighter ground-contact shadows; characters respond to local canopy shade. Player, companion, enemies and scenery share one feet-based depth order. The player scale is slightly larger; building labels only appear when nearby. Subtle distant pollen motes.
- No new character/terrain assets, map collision changes, story changes or save migration. This pass prepares rendering for the artist's eventual sprite sheets. Render and shader math checks passed locally; physical Android visuals and frame pacing still require playtest.

## v0.3.0 — Resource economy
- Terminal → Satchel: Fire, Earth and legacy cores, twigs and herbs. Previous generic cores migrate to a legacy stack, which the lab can calibrate 1:1 into Fire. Existing names, mastery, equipment and loot are preserved.
- Hunt the orange-marked Cinderback in the eastern Wilds or find the abandoned Fire core. Thornbacks drop Earth; Sentinel drops three Fire. Regular loot includes a twig every field victory and an herb every third.
- Fire analysis requires one Fire core (not consumed); awakening consumes two. Practice up to 20/40/60/80/100; breakthroughs cost 1/2/3/4 Fire cores to raise the cap. Existing earned mastery is retained.
- Select a core in field combat and consume for up to 25 HP; two uses per fight with an eight-second cooldown. No spending at full HP, when defeated, or in training. Core consumption saves immediately.
- Research lab → Workshop: sword and armour tiers 1–3 require twigs and coins. Infirmary charges 8 coins for treatment (6 seconds, or 1.5 with one herb); free ten-second charity treatment when unable to pay. Cancelling treatment before completion costs nothing.
- These costs, timing and damage curves are provisional. One playable affinity; no playable rescue quest or multi-boss expedition yet. Original placeholder artwork retained pending the artist's assets.

## v0.2.6 — Woodland art & performance
v0.2.6 caches ground, shadow and low-vegetation geometry into visible mesh chunks, stabilizes walk-frame anchors and gait, and targets 60 FPS on mobile without changing the art assets. FPS can be shown beneath the minimap from Settings, or with F3 on desktop. v0.2.5 fixes the pale background halos around trees and other woodland props reported in the Android playtest, softens the path and riverbank edges, improves the bridge, adds contact shadows and low vegetation, and depth-sorts scenery and enemies. The same playable Brackenreach and Wilds now have original illustrated terrain, timber cottages, pines, ruins, a fountain, directional explorer walk frames, and separate ordinary/Fire companion sprites. Side-view battles have a matching moonlit woodland backdrop; their articulated combat rigs and timings are unchanged. The art is a first implementation, not a finished vertical slice. Art source and atlas details: [assets/woodland/README.md](assets/woodland/README.md).

## Automated builds
The Actions workflow imports the game, runs a headless smoke test and produces Linux, Windows, and Android builds using Godot 4.8. Download the artifacts from a successful Actions run. On Fedora, unzip the Linux artifact, make the binary executable with `chmod +x Pactborne.x86_64`, then launch it with `./Pactborne.x86_64`. On Windows, unzip and launch Pactborne.exe. On Android, sideload the APK. Debug signing uses a cached development key (not for production); if the cache is reset, uninstall the previous APK before installing the next version, which will remove local saves. Production signing, store deployment, and final art/cinematics are separate milestones.

## Scope
This is Chapters One to Three, not the complete nine-element campaign. See the [roadmap](docs/ROADMAP.md) for what comes next.

## Contributor / agent handoff

Start with [AGENTS.md](AGENTS.md), then read the relevant documents:

- [Game design document](docs/DESIGN.md) — gameplay pillars, combat, elements, resource economy, world systems and scope.
- [Story bible](docs/STORY.md) — established lore, playable opening, original characters and proposed campaign arcs.
- [Developer guide](docs/DEVELOPMENT.md) — repo architecture, save compatibility, setup, builds and collaboration.
- [Roadmap and backlog](docs/ROADMAP.md) — priorities, dependencies and concrete acceptance tests for upcoming work.

Planned design is separate from the current prototype. Select a scoped task together before branching; do not overwrite other contributors' changes.

# Woodland artwork (v0.2.5)
Original AI-generated concept-derived textures created for Pactborne on 2026-12-21. No existing game assets were used. These are work-in-progress production assets, not screenshots of the game. The approved concept is the visual guide; the region remains interactive.

- **props.webp** — 1448×1086, 4×3 sprite atlas. Pines/leafy tree/boulder; four cottages; ruins/fountain/fern/bridge. Prepared by removing the light matte, preserving transparent backgrounds and encoding to WebP. v0.2.5 uses a stronger foliage matte and an interior-preserving edge mask for other props. Reproduce with `bash tools/clean_woodland_props.sh original-props.png assets/woodland/props.webp` (ImageMagick 7; original atlas source kept out of builds).
- **actors.webp** — 1448×1086, 4×3 atlas. Down idle/walk A/walk B/up idle; up walk A/walk B/right idle/right walk A; right walk B/ordinary snake/Fire companion/armored woodland creature. Left walking mirrors the right poses.
- **terrain.webp** — 1254×1254, four 627×627 regions: meadow, shaded forest, cobble, river.
- **arena.webp** — 1672×941, the empty moonlit forest battlefield, anchored at the existing battle simulation ground line.

Region coordinates, scale/feet anchoring, and sampling are defined in `scripts/woodland_art.gd`. The source mattes, concept board and intermediate files are not shipped. These assets do not alter combat rules, map collision, saves or element gating. The same enemy art is currently reused at separate scales for exploration encounters; the remaining procedural side-view fighter rigs need their own future sprite sets. Decorative landmarks are not additional collision geometry.

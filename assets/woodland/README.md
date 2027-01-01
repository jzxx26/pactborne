# Woodland artwork (v0.2.5)
Original AI-generated concept-derived textures created for Pactborne on 2026-12-21. No existing game assets were used. These are work-in-progress production assets, not screenshots of the game. The approved concept is the visual guide; the region remains interactive.

- **props.webp** — 1448×1086, 4×3 sprite atlas. Pines/leafy tree/boulder; four cottages; ruins/fountain/fern/bridge. Prepared by removing the light matte, preserving transparent backgrounds and encoding to WebP. v0.2.5 uses a stronger foliage matte and an interior-preserving edge mask for other props. Reproduce with `bash tools/clean_woodland_props.sh original-props.png assets/woodland/props.webp` (ImageMagick 7; original atlas source kept out of builds).
- **actors.webp** (now `assets/source/actors.webp`) — 1448×1086, 4×3 atlas. Down idle/walk A/walk B/up idle; up walk A/walk B/right idle/right walk A; right walk B/ordinary snake/Fire companion/armored woodland creature. Left walking mirrors the right poses.
- **terrain.webp** — 1254×1254, four 627×627 regions: meadow, shaded forest, cobble, river.
- **arena.webp** — 1672×941, the empty moonlit forest battlefield, anchored at the existing battle simulation ground line.

Region coordinates, scale/feet anchoring, and sampling are defined in `scripts/woodland_art.gd`. The source mattes, concept board and intermediate files are not shipped. These assets do not alter combat rules, map collision, saves or element gating. The same enemy art is currently reused at separate scales for exploration encounters; the remaining procedural side-view fighter rigs need their own future sprite sets. Decorative landmarks are not additional collision geometry.

## v0.4.0 repair and rig atlas
- **props.webp** was re-matted: highlights the old white key had punched out (fountain water, banners, lamp glass, petals) are restored, edges are antialiased and pale fringes removed. Cell coordinates are unchanged.
- **rigs.webp** holds animation parts cut from the existing approved sprites: hero limbs for the jointed side view, front/back walk frames, four hue variants of the woodland creature, both companions, and a procedurally generated plank bridge deck. `scripts/rig_atlas.gd` is its generated index.
- Originals live in `assets/source/` (ignored by Godot, never exported). Rebuild both atlases with `python3 tools/build_woodland_rigs.py assets/source/props_v0.3.2.webp assets/source/actors.webp`. No third-party art was added.
- All four atlases import with mipmaps; they are always drawn smaller than source and shimmered without them.

## v1.8.0 cave atlas
- **cave.webp** is painted entirely by `python3 tools/build_cave.py` (numpy and Pillow, fixed seeds): ground, rock and wall textures, stones, roots, the hill, the guardian around her column, the Hollow Warden, and the lamp. The Rootbound Thornback and Stoneback are repainted from this project's own Thornback. `scripts/cave_atlas.gd` is its generated index. No third-party art was used.

## v1.9.0 academy atlas
- **academy.webp** is painted entirely by `python3 tools/build_academy.py` (numpy and Pillow, fixed seeds): the academy, its yard, the Trial Hall's stone, copper and glass, the students and their beasts, the Steeple Ram and the Proctor. The academy building and the Wound Construct are repainted from this project's own art. `scripts/academy_atlas.gd` is its generated index. No third-party art was used.

# Pactborne — contributor/agent instructions

## Read first
1. [README.md](README.md): run, controls, build artifacts.
2. [docs/DESIGN.md](docs/DESIGN.md): agreed gameplay, economy, design constraints.
3. [docs/STORY.md](docs/STORY.md): narrative canon, prologue and provisional campaign.
4. [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md): current code architecture, saves, technical workflow.
5. [docs/ROADMAP.md](docs/ROADMAP.md): prioritized work and acceptance criteria.

This is an original offline 2D RPG in Godot 4.8/GDScript. The current baseline is v1.0.0, a complete Chapter One (Fire); planned features are not implemented unless code/tests prove that they are. Preserve agreed design, and label any proposed decisions clearly.

## Required gameplay invariants
- Actual top-down continuous joystick/keyboard exploration; optional encounters and useful pickups.
- Dedicated timing-based side-view battles. Nox is an ordinary powerless F-rank black snake before Fire; absolutely no companion damage/command effect pre-awakening. The protagonist can fight without it.
- Players name themselves at creation and their companion on hatching; Nox is a documentation reference. Preserve names and progress across updates.
- Rescue the mother serpent's injured son with a rare herb BEFORE receiving the egg. Null Affinity means genuinely no initial elemental alignment, not a dormant secret power. Quests and practice earn power.
- Typed matching elemental cores upgrade the corresponding earned affinity; any core can be consumed for emergency healing, or saved for later. Consumable resources must never duplicate. Twigs + coins upgrade equipment; coins pay for healing, herbs make it faster.
- Keep Light/Darkness separate and support additional affinities beyond the original nine. No hard-coded nine-element cap.
- Mobile immersive landscape/fullscreen layout and desktop support. No mandatory online service, gacha or real-world waiting gates.
- Original names, art, writing, music and layouts; no direct copying existing works.

## Engineering/workflow
- Branch from current main for a scoped task. Coordinate interfaces and shared files; use reviewable commits and PRs. Never overwrite teammates' work or force-push shared branches.
- Follow existing Godot compatibility renderer and file organization; avoid unrelated rewrites/dependency upgrades. Preserve IDs, saves and package/signing configuration. Add/test migrations for schema changes.
- Domain validation must enforce gating and affordability even when directly called (not just disabled buttons). Keep testability and simulation/UI boundaries.
- Run `godot --headless --editor --path . --import --quit` and `godot --headless --path . --script tests/smoke.gd`. Add tests for relevant behavior, failure paths and persistence. Playtest actual input/layout when available. Report what was not tested.
- Update docs/roadmap for changed behavior or agreed decisions. Clearly distinguish implementation, proposal and open question. Ask the project owners before changing canon, scope, monetization, final art direction or save compatibility.
- Do not commit secrets, local saves, keystores, editor caches or generated builds.

See DEVELOPMENT.md for detailed setup and commit/PR checklist.

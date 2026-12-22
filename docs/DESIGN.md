# Pactborne — Game Design Document

**Project:** Pactborne (working subtitle: Ninefold Ascension)  
**Status:** v0.2.2 playable prototype with first combat animation pass; evolving design  
**Audience:** contributors, designers, artists and coding agents  
**Updated:** 2026-12-21

Read [STORY.md](STORY.md) for narrative canon and [DEVELOPMENT.md](DEVELOPMENT.md) for implementation. [ROADMAP.md](ROADMAP.md) describes the next work. Root [AGENTS.md](../AGENTS.md) is the entry point for agents.

## 1. Vision

An original, single-player, offline, landscape-first 2D action RPG. A human and a seemingly ordinary snake grow together through a blood pact. Explore a connected fantasy world, earn elemental awakenings, master them through practice, investigate a mystery, and face adversaries whose interest in your unusual companion grows with its power.

The fantasy is **earning power, not being handed power**. The protagonist begins vulnerable. The companion has no elemental abilities and cannot fight. The unusual advantage is its ability to learn otherwise incompatible affinities, not innate damage or an instant SSS-rank transformation.

### Non-negotiable pillars (agreed)
1. **Real exploration:** a player-controlled top-down character with a mobile joystick, a following companion, free movement, discoveries, optional encounters, useful loot, and a connected world. Do not reduce exploration to a list of destinations or mandatory fights.
2. **Skillful battles:** separate real-time 2D side-view arenas with movement, attack timing, guarding, evasion and beast commands after awakening. Stronger enemies should demand better decisions, not just larger health bars.
3. **Earned progression:** unlock an affinity through a quest/trial, then train and spend matching resources to master it. No automatic max-level powers.
4. **Meaningful resources:** every ordinary material has a practical use; cores are consumable choices, not a single universal upgrade currency.
5. **Story with purpose:** character relationships, quests, mystery and elemental abilities support one another. The opening rescue is playable, not merely narrated.
6. **Mobile first, PC supported:** landscape, immersive full-screen Android, responsive wide/ultrawide layouts without fixed black side bars; keyboard controls and desktop full-screen.
7. **Original IP:** original world, names, dialogue, characters, bosses, visual identity, music and level design. Genre inspiration is fine; do not reproduce specific shows, existing games, art, music or interfaces.

### Scope and status
- Current prototype: Brackenreach / Wilds / Ember Sentinel, Fire only; code is intentionally small and visuals provisional.
- Next major goal: one cohesive, polished playable region with the rescue prologue, resource economy, satisfying combat and first complete awakening arc.
- Long-term working ambition: a substantial multi-act campaign (roughly 25–35 hours is an aspiration, not a release promise), revisitable regions, optional quests, growing companion, elemental combinations and a later ancient-energy crisis.
- Out of initial scope: multiplayer, accounts, live service, paid power, gacha, always-online checks, real-time energy gates, enormous empty maps, production store deployment.
- The title is Pactborne. The working subtitle describes the initial campaign, not a permanent limit of nine affinities.

## 2. Core player loops

**Minute to minute:** move → spot landmarks or creatures → choose whether to investigate, forage, fight or avoid → collect resources → decide whether to push deeper or return.

**Expedition:** inspect quest and equipment → prepare supplies → explore → solve obstacles/fight → gather and rescue → return to a safe hub → recover, research, train, upgrade → explore new routes.

**Progression arc:** encounter a power-related problem → learn the element's nature → gather evidence and specific cores → undertake a difficult trial → awaken at low mastery → learn practical and combat applications → demonstrate mastery → unlock the next region or challenge.

All three should feel worthwhile. The player can make progress on equipment or supplies without advancing the story. No forced fights merely for crossing the Wilds gate.

## 3. World and exploration

### Brackenreach — first district
Established settlement of the Lantern Compact, a society where beast cores power equipment and infrastructure. The training arena, research lab, mentor Ivara and infirmary exist in v0.2. A bridge crosses the river to the Wilds, with roaming Thornbacks, foliage, stones, forage and the Ember Sentinel encounter.

| Location | Purpose | Status |
| --- | --- | --- |
| Training arena | Safe human/beast combat drills, evaluation and mastery exercises | Basic implementation |
| Mentor / sensei | Teaches techniques, timing, combos, counters; practical lessons | Basic implementation |
| Research lab | Analyze cores, discover affinity requirements, unlock recipes | Basic Fire research |
| Infirmary | Treat injuries and recover health using coins and optionally herbs | Paid treatment and herb acceleration implemented |
| Personal terminal / phone | Quest journal, new reports, notifications, inventory, bestiary; fast updates on the move | Basic terminal; phone/investigation planned |
| Forge / workshop | Sword and armour crafting/upgrade, dismantle/sell materials | Planned |
| Home / sanctuary | Rest, companion bonding, storage, long-term research | Planned |
| Guild / market | Contracts, traders, faction reputation, core economy | Planned |

### World rules
- Top-down traversable world with camera follow; doors/collisions/obstacles are real, not just artwork.
- Visible beasts may be approached, avoided, or investigated; certain dangerous areas can have clearly telegraphed aggressive threats later.
- Loot in out-of-the-way places: twigs, herbs, coins, ores and occasional valuable cores; discovery should reward curiosity. Use readable silhouettes and context prompts rather than forcing players to tap every pixel.
- Common materials should renew at a reasonable in-game rate or be tradeable. Earned quest items and rare caches must not be farmable by reloading a save. Boss rematches, if added, are explicit.
- Future regions have distinct fauna, element-specific cores, traversal puzzles, side stories, shortcuts, optional rare encounters and a reason to revisit after awakening.
- Elemental gates should have in-world feedback (e.g. sealed by dry thorn vines; Fire can clear them) rather than arbitrary invisible barriers.

## 4. Blood pact, ranks and companion

**Blood pact:** a mutually accepted bond links a human and a beast. It shares resonance and changes what the human can endure as the creature evolves. It is not mind control. The human learns weapon/physical techniques; the beast executes elemental powers. Special bond effects (e.g. Water communication, Earth size-changing) are earned individually.

**Affinity:** a natural elemental alignment. Ordinary serpents tend toward Earth and other species have their own affinity. Normal beasts are limited by incompatible cores. Nox begins with **Null Affinity**, genuinely empty: no trained element, no active attack, no secret max-level skill. Its rare adaptability comes from the circumstances of its egg's incubation. See story bible.

**Ranks:** F through SSS (F, E, D, C, B, A, S, SS, SSS as the working ladder). Rank measures demonstrated current ability, not future potential. A separate potential assessment can be unknown. The player names both their character and their companion; Nox is the working reference name only. The companion begins F, and future rank promotion should require achievements and evaluation, not just a number of cores consumed.

**Growth tracks:** human equipment and skills; companion affinity mastery; bond resonance; companion evolution and rank. Keep tracks distinct. Form changes should result from sufficient trained power and trial milestones. A many-headed or other evolved form may be an eventual reward, not a guaranteed form at hatch. Exact evolution stages, names, rank thresholds and visual design remain proposals.

## 5. Combat

### Basic flow
Initiate an encounter in the overworld → enter a dedicated side-view arena → read enemy telegraphs → position, strike, defend, evade, use available companion commands → win or retreat → resolve rewards/injury → return to the same location.

- Before Fire, the companion is a non-combat follower. No bite damage, disguised elemental spell, passive attack, or free command effect; this applies to UI, keyboard and model code.
- The human has physical weapon attacks from the start. Use timing, spacing, stamina, recovery windows and sensei-taught techniques to make wins satisfying.
- Enemy attack wind-ups must be readable; guards can be punished by heavy attacks, evasion has timing and recovery, and spamming consumes resources or opens the player to counters. Directional evade allows a close-range roll through an enemy; a neutral evade retreats unless cornered, when it can escape past the enemy.
- Training should be safe, with no persistent injury. It teaches movement and actual mechanics, not a giant XP button.
- Battles outside training consume health and can produce persistent injuries; a loss should be meaningful but recoverable. No unavoidable softlocks or surprise resource loss.
- Later: distinct enemy patterns, elemental resistances, stagger/interrupts, companion commands, bosses with changing phases, and multi-boss expeditions that retain health, injury and supplies between fights.
- Emergency core recovery must use a consumable from the actual inventory. Cannot generate free health by cancelling or restarting a battle.

### Progression and difficulty
Fire mastery starts low: short-range ember attack, modest damage, cost and cooldown. Each skill needs a use case. Practice successful casts to learn timing; spend matching cores for permanent mastery upgrades/breakthroughs; unlock additional techniques through mentors or trials. The exact division between practice XP and mastery tiers is **open**. It must not be possible to bypass a required core upgrade by repeatedly casting at training dummies, nor bypass all training by buying cores.

Prototype v0.3.0 Fire gate is 2 Fire cores + bond ≥10 + non-consuming Fire-core study + a field victory; mastery 10 gates the boss. Practice raises mastery up to current cap, beginning at 20. Breakthroughs cost 1/2/3/4 Fire cores to raise the cap by 20, up to 100. Boss completion remains independent of mastery. No further affinities are playable. These values are **provisional playtest balance**, not approved final balance.

## 6. Affinity system (extensible)

Use stable IDs and data-driven definitions. The first campaign explores a foundation set; no hard-coded nine-slot assumptions. A new affinity can be primary, secondary, or advanced, with prerequisite affinities, compatible cores, skills, mastery limits, awakening quest, traversal application and resistance rules.

The following nine-element roster is a **working design**, not final order or promised content. Fire first, separate Light/Darkness trials, Water communication and Earth size-change are agreed. Other roles/order are proposed to avoid overlapping healing kits.

| Affinity | Combat identity | Exploration identity |
| --- | --- | --- |
| Fire (internal ID `ember`) | Damage over time, pressure, ignite | Burn flammable barriers |
| Water | Flow control, sustain / cleansing | Navigate water; bond telepathy |
| Earth | Durability, fortification, stagger | Change companion size; access narrow passages |
| Air | Mobility, knockback, evasion | Glide over gaps |
| Lightning | Interrupts, fast burst | Power dormant machinery |
| Wood | Bind/root enemies, battlefield control | Grow bridges or vines |
| Metal | Armour penetration, reinforced weapons | Break reinforced gates / manipulate metal mechanisms |
| Light | Purify corruption, reveal disguised threats | Reveal hidden inscriptions / dispel illusions |
| Darkness | Absorb/redirect energy, misdirection | Traverse shadow paths |

Water is not a universal healer, Wood is primarily control, Light is anti-corruption. They should feel mechanically distinct. Nox gains telepathy with the protagonist from Water, not a general human power to manipulate all elements. Earth grants Nox size change; don't make Earth the snake's innate power. The human may gain pact-related physical resilience as the beast grows.

Possible secondary/advanced affinities: Ice, Steam, Storm, Crystal, and fictional chemical/reaction-based abilities. Do not treat these examples or ingredient combinations as locked canon. Each needs a reason to exist, a mastery path and a world utility. Abyss energy is a corruptive phenomenon, not interchangeable with the learnable Darkness affinity.

## 7. Inventory and economy (new design; not yet implemented)

**Cores are typed by element.** Any core can be used for emergency recovery, but Fire cores are required to upgrade Fire; Water cores for Water, etc. The special companion is not forced to discard other affinities forever: it can later make use of them once those affinities are unlocked. An ordinary single-affinity summoner must seek compatible cores, so rarities and geography matter.

Cores have mutually exclusive uses. Consuming one destroys it; never award the mastery/health and also retain or sell the same core. A core can be:
- **Consumed for permanent upgrade** of a matching, already-awakened affinity, with practice/other gating where appropriate.
- **Consumed for immediate combat recovery**, including between phases/within multi-boss expeditions. Any affinity is valid for this; cap healing at the actual max health. Exact healing split if separate beast HP is introduced is open.
- **Saved** for future use (trade, future awakenings, upgrades, crafting). Selling/crafting are planned, not present yet.

| Resource | Use |
| --- | --- |
| Fire core, other typed cores | Matching affinity upgrade; any core for emergency heal; reserve or trade |
| Twigs / timber | Sword and armour upgrades (e.g. bindings, grips, reinforcement) plus coins |
| Common herbs | Accelerate healing at infirmary, alongside coins; future recovery recipes |
| Rare medicinal herb | Prologue quest medicine; distinct from ordinary forage |
| Coins | Infirmary treatment, sword/armour upgrades; future training, trade and supplies |
| Ores and other materials (future) | Higher-tier smithing and other recipes |

**Infirmary:** treatment costs coins whether or not a player brings herbs. Herbs make healing faster, not a mandatory ingredient to recover at all. Use a clear in-game time/interaction or treatment process rather than a mobile real-world wait gate; the exact duration, cost, and how to present partial recovery are balance decisions. Avoid making broke/injured players permanently stuck; a safe fallback (e.g. free slow rest, work/training access or basic charity treatment) is proposed.

**Forge:** upgrades use coins AND materials, initially collected twigs. Equipment higher tiers require appropriate rarer ingredients, not infinite sticks. Sword improves performance (damage/timing/stamina), armour improves defense (damage mitigation, recovery, resistances); exact stats and recipes are open. Provide clear cost preview, availability and outcome before committing.

**Constraints / balancing proposals:**
- Pact strain limits repeated core absorption; recovery cooldown or limited charges prevent infinite healing during boss fights. Owners want a cost, not an arbitrary frustrating timer. Specific caps and formulas need playtesting.
- Match core sources to enemy ecology; don't make all Thornbacks conveniently drop Fire cores forever without lore. Ensure the first Fire path has enough obtainable compatible cores even if some are used for healing; rare loot must never permanently softlock progression.
- Core economy is part of world politics: both industry and summoners need them. Future merchants and faction quests should make this competition visible.
- Save resource changes atomically where possible. Check affordability, matching affinity, mastery cap, cooldown/strain, state and actual benefit before consuming resources. No negative stock, double consumption, paid no-op or duplication.
- Typed inventory, recovery, material recipes and faster/slower treatment are **next implementation work**, not v0.2 features. See roadmap.

## 8. Quests, feedback and UX

A quest records durable ID, prerequisites, steps, objectives, rewards and completion flags. Prefer objectives derived from actual world state (rescue an injured animal, find the herb, defeat a boss, investigate a corrupted core) over generic click counters. Main and optional quests may coexist. Side quests reward resources, knowledge, relationships, optional powers or access, not just chores.

Keep HUD readable: vital health/stamina, available commands, contextual interaction, minimap and terse active objective. Inventory shows type, quantity, effect and uses. Show unavailable abilities with useful reasons, not fake functional buttons. The personal terminal helps when lost without interrupting exploration constantly.

Touch joystick supports diagonals and independent multi-touch buttons; PC movement WASD/arrows, interaction E, combat J/K/L/Space, F11 fullscreen. Maintain safe control margins and adapt to display aspect ratio rather than stretching fixed graphics. Non-woodland procedural art remains temporary. v0.2.2 adds original articulated procedural side-view poses, sword trails, impact feedback, smooth evade presentation, enemy attack tells and a short battle-ending animation while preserving combat timing. Approved regional art direction: original richly textured, pixel-inspired dark fantasy woodland, mossy stone and timber architecture, warm lanterns against cool forest shadows, and readable character silhouettes. v0.2.4 implements the first atlas-based world and arena background; final combat sprite animation, UI and story illustrations still need iterative playtesting.

## 9. Release criteria

A coherent region must offer navigation, meaningful discoveries, playable rescue, a believable pact, resource choices, safe drills, challenging field encounters, Fire awakening and mastery, and a climactic boss. The companion cannot deal pre-Fire damage. Players can return from expeditions, upgrade, recover, save/reload, and revisit the world without inventory duplication or quest resets. Validate on wide Android and Linux/Windows. Do not treat a finished checklist as a substitute for actual playtesting.

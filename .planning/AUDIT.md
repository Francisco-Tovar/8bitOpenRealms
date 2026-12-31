# 8-bit Open Realms: Audit and Improvement Brief

**Engine:** Godot 4.6.1 Â· GDScript Â· ~4,000 LOC across 45 scripts
**Verified:** Headless import and a 15 s run of `Main.tscn` in a sandbox copy. It booted with no script errors, generated the world, spawned the player and loaded the save.
**Scope:** Code review of every gameplay script, plus scenes, planning docs, project and export config.

> [!IMPORTANT]
> **How to use this file:** Give it to Gemini one phase at a time. Every item lists its file, the problem, the fix and an acceptance check. Do P0 first. Those items are bugs or exploits that change how the game plays.

---

## 0. Summary

The technical base is solid for a solo project: chunk streaming with persistence, a data-driven `Biome` resource, a node-less bullet manager, rolled item stats and the TV-chassis HUD concept. The main weaknesses are:

1. **The core loop can be bypassed.** A short press of `R` saves all loot and XP and leaves the run, which is the same as extracting. Real extraction only happens after the boss.
2. **Several combat bugs.** Enemies can die twice (double loot and XP), the player's death fires twice, and pooled audio volume drifts.
3. **Balance mixes exponential and flat formulas.** Player power multiplies every level, but potions and contact damage are flat. Enemy level depends only on distance from spawn, so a saved high-level character makes the early game and the fixed level-10 boss trivial.
4. **Very little content.** One class, one basic enemy, two elites, one boss, one weapon, one armor piece, four potions. Gold has no use.
5. **Some hot paths waste work.** Group lookups run per bullet per frame, and fonts and styleboxes are allocated every frame.
6. **The docs don't match the code.** The docs say 256Ã—256 viewport, 3Ã—3 grid and "100% complete". The code uses a 480Ã—360 viewport and a 5Ã—5 grid, and roadmap features are missing.

---

## P0: Bugs and exploits (fix first)

| # | Issue | Where | Fix | Acceptance |
|---|---|---|---|---|
| P0-1 | **A short press of `R` banks loot and XP.** It saves the character and returns to the hub, so extraction is pointless. | [ChassisLayout.gd](file:///d:/REPOSITORIO/8bitOpenRealms/src/UI/ChassisLayout.gd#L63-L97) | Treat `R` as "abandon run": no save, or save with the bag and run XP removed. Show a confirmation prompt. | Quitting with `R` never keeps loot gained in the run. |
| P0-2 | **Extraction is only possible after the boss** (needs level 8 and 40 rooms). `_spawn_extraction_portal()` is only called from `mark_boss_as_defeated`. | [WorldManager.gd](file:///d:/REPOSITORIO/8bitOpenRealms/src/World/WorldManager.gd#L297-L316) | Add extraction points that don't need the boss. For example, a portal appears after N elite kills or N rooms, or at a fixed distance. The boss portal becomes the "advance World Level" exit. | A normal run can extract without the boss. |
| P0-3 | **Enemies can die more than once.** Several bullets or sword hits in the same frame each run `died.emit` and `_die()` before `queue_free` takes effect, which duplicates loot and XP. | [EnemyBase.gd](file:///d:/REPOSITORIO/8bitOpenRealms/src/Enemies/EnemyBase.gd#L208-L222) | Add `var is_dead := false`. Return early from `take_damage` if dead, and set it before emitting. | Firing a shotgun burst into a 1-HP enemy drops one set of loot. |
| P0-4 | **Player death runs twice.** `session_fail` is emitted twice, and the code keeps running after `queue_free()`. | [PlayerBase.gd](file:///d:/REPOSITORIO/8bitOpenRealms/src/Player/PlayerBase.gd#L143-L171) | Add a single `_die()` behind an `is_dead` guard: clear bullets, clear the bag, emit once, disable input and processing, then free. | `session_fail` is emitted exactly once per death. |
| P0-5 | **Permadeath can be skipped.** The save is only erased when the player presses Continue on the death screen. Closing the game on that screen keeps the character. | [DeathScreen.gd](file:///d:/REPOSITORIO/8bitOpenRealms/src/UI/DeathScreen.gd#L44-L50), [WorldManager.gd](file:///d:/REPOSITORIO/8bitOpenRealms/src/World/WorldManager.gd#L329-L334) | Call `SaveManager.clear_character()` in `_on_session_fail`, before changing scene. | Killing the process on the death screen still wipes the save. |
| P0-6 | **Stale autoload references between runs.** `world_root`, `blood_root`, `blood_stain_count`, `boss_defeated` and `portal_instance` aren't reset in `clear_session_state()`, so they point at freed nodes in the next run. | [WorldManager.gd](file:///d:/REPOSITORIO/8bitOpenRealms/src/World/WorldManager.gd#L336-L355) | Reset all of them. Replace `if not world_root` and `if not blood_root` with `is_instance_valid()`. | Two runs in a row, with blood and floating text in both, log no "previously freed" errors. |
| P0-7 | **Boss defeat is handled twice.** `Minotaur._die()` calls `mark_boss_as_defeated()`, and so does `WorldChunk._on_boss_died` through the `died` signal. "VICTORY!" spawns twice. | [Minotaur.gd](file:///d:/REPOSITORIO/8bitOpenRealms/src/Bosses/Minotaur.gd#L87-L105), [WorldChunk.gd](file:///d:/REPOSITORIO/8bitOpenRealms/src/World/WorldChunk.gd#L720-L740) | Keep only the signal path. Remove the call from `Minotaur._die`. | One victory message and one portal. |
| P0-8 | **Pooled SFX volume drifts.** `play_hit()` sets `volume_db = -8` and nothing resets it, so other sounds that reuse that player come out quieter. | [AudioManager.gd](file:///d:/REPOSITORIO/8bitOpenRealms/src/Autoloads/AudioManager.gd#L60-L95) | Reset `volume_db = 0` in `_get_idle_player()`, or route through one `_play(stream, vol, pitch_range)` helper. Add SFX and Music audio buses. | All sounds play at a consistent volume. |
| P0-9 | **Chunk generation reseeds the global RNG.** `seed(hash(...))` runs on every chunk load, so crit rolls, damage variance and loot after a load follow a fixed sequence. | [WorldChunk.gd](file:///d:/REPOSITORIO/8bitOpenRealms/src/World/WorldChunk.gd#L107-L111), [RoomGenerator.gd](file:///d:/REPOSITORIO/8bitOpenRealms/src/World/RoomGenerator.gd) | Pass a per-chunk `RandomNumberGenerator` into `RoomGenerator` and `_spawn_enemies`. Never call global `seed()`. | Crit rate stays near 10% no matter how often chunks load. |
| P0-10 | **Perk labels are overwritten every frame.** `_process` writes ATT/DEF/â€¦ into `perk1..6`, so `perks_updated` never shows. It also allocates a `SystemFont` six times per frame. | [ChassisLayout.gd](file:///d:/REPOSITORIO/8bitOpenRealms/src/UI/ChassisLayout.gd#L139-L170) | Give stats and perks separate labels. Update stats on `stats_updated`, not in `_process`. Set fonts once in `_ready` or in the theme. | Perks are visible, and no per-frame allocations show in the profiler. |
| P0-11 | **Enemy fire code reads `player_ref` without a null check.** If the player is missing or freed, it errors. | [EnemyBase.gd](file:///d:/REPOSITORIO/8bitOpenRealms/src/Enemies/EnemyBase.gd#L176-L184) | Guard with `is_instance_valid(player_ref)` at the top of `_physics_process`. | No errors during the frame the player dies. |
| P0-12 | **Small correctness issues:** the damage popup shows `amount` instead of `final_damage`; `hp_label` is created but never set; `_on_hp_changed(int,int)` truncates the float signal; `debug_change_level` uses exponent 1.4 where `level_up` uses 1.35. | [PlayerBase.gd](file:///d:/REPOSITORIO/8bitOpenRealms/src/Player/PlayerBase.gd), [ChassisLayout.gd](file:///d:/REPOSITORIO/8bitOpenRealms/src/UI/ChassisLayout.gd) | Fix each one. | n/a |

---

## P1: Combat feel and fairness (bullet-hell basics)

| # | Issue | Fix |
|---|---|---|
| P1-1 | **Off-screen shots.** The viewport is 480Ã—360, so half-height is 180 px. Crabs shoot from up to **250 px** ([Crab.gd](file:///d:/REPOSITORIO/8bitOpenRealms/src/Enemies/Crab.gd#L39-L47)) and elites from 400 px. Bullets come from enemies the player can't see. | Cap enemy fire range to what's visible (about 170 px), or only fire when the enemy is inside the camera rect (`VisibleOnScreenNotifier2D`). |
| P1-2 | **The player is outranged.** Player bullets reach 128 px; basic enemies shoot from 250 px. | Raise player range to about 180â€“220 px, or make range a weapon stat. |
| P1-3 | **The player hitbox is hidden.** Enemy bullets use an 8 px radius check, but nothing shows it. | Draw a small hitbox dot and add a "focus" key (Shift) for slow movement that also shows the hitbox, as most bullet-hell games do. Use a 3â€“4 px radius. |
| P1-4 | **Bullets have no telegraph or variety.** Every enemy shot is the same ball sprite and speed. | Add bullet types to `BulletManager.Bullet` (size, color, curve, acceleration, wave). Add a 0.3 s wind-up flash before elite and boss patterns. |
| P1-5 | **Weak hit feedback.** | Add 30â€“60 ms hit-stop on melee and crits, a small player knockback when shooting, muzzle flash, and a white flash shader instead of `modulate` overdrive. Clear bullets with a "bullet cancel" when an elite dies. |
| P1-6 | **Damage sources mix scaled and flat values.** Contact damage is a flat 5â€“10 ([PlayerBase.gd](file:///d:/REPOSITORIO/8bitOpenRealms/src/Player/PlayerBase.gd#L357-L376)), the default `EnemyBase._fire_pattern` damage is a flat 25, and Crab and elite damage scale with level. | Route all enemy damage through `damage_multiplier`. |
| P1-7 | **The boss has only two phases** and reuses nova plus targeted shots. | Add 3â€“4 phases with distinct patterns (spiral, walls with gaps, charge attack using the existing sprite, adds), phase transitions with invulnerability and screen flash, and a boss HP bar on the chassis. |

---

## P2: Balance and progression

**Current formulas:**

| | Per level |
|---|---|
| Player HP | Ã—1.20 |
| Player melee | Ã—1.25 |
| Player ranged | Ã—1.20 |
| Enemy HP | Ã—1.35 |
| Enemy damage | Ã—1.25 |
| Enemy XP | Ã—1.30 |
| XP required | `100Â·L^1.35` (polynomial) |
| Enemy level | `1 + dist_from_origin/3` |
| Boss level | fixed 10 |

| # | Issue | Fix |
|---|---|---|
| P2-1 | **Runaway leveling.** XP per kill grows exponentially, XP required grows polynomially, and kills on higher-level enemies get up to a 5Ã— bonus. Pushing outward snowballs. | Make XP required exponential (about Ã—1.25/level), or cap the level-difference bonus at 2Ã—. Build a small balance spreadsheet or script that simulates time-to-kill and hits-to-die per level. |
| P2-2 | **Saved progress makes the start trivial.** A level-20 character starts next to level-1 enemies and a level-10 boss. | Add **World Level** (in PROJECT.md but not built): enemy level = `world_level_base + dist/3`, and boss level = `player_level + 2` or tied to World Level. Clearing a boss raises World Level. |
| P2-3 | **Potions are flat (10/25 HP)** while max HP grows Ã—1.2 per level. At level 8 (about 537 HP), a small potion heals 2%. | Make potions heal a percentage (25% / 50%) or scale with level. |
| P2-4 | **Gold does nothing.** | Ship Roadmap V2 Phase 8: a shop in the lobby (`CharacterSelect.tscn` already has a walkable hub and portal). |
| P2-5 | **Enemies leave for good.** Enemies freed at more than 1200 px don't respawn, because `enemies_spawned` stays true, so revisited rooms are empty without being cleared. | Track live enemies per chunk. Despawn them with their chunk and respawn the survivors on reload. |
| P2-6 | **The 0.6 s i-frames after every hit** and the i-frames on dodge make bullet density forgiving. | Tune i-frames to about 0.3â€“0.4 s once patterns are denser. |

---

## P3: Performance

| # | Hot path | Fix |
|---|---|---|
| P3-1 | [BulletManager.gd](file:///d:/REPOSITORIO/8bitOpenRealms/src/Autoloads/BulletManager.gd#L37-L113): every bullet, every frame, calls `get_nodes_in_group("enemies")`, `("destructible")`, `append_array`, and creates a new `PhysicsPointQueryParameters2D`. | Fetch groups once per frame. Reuse one query object. Use squared distances. Bucket targets into a simple spatial hash (32 px cells). Check walls against the chunk `logical_grid` (tile lookup) instead of physics queries. Add a max bullet count. |
| P3-2 | Bullets are stored as `class Bullet` objects in an `Array`. | Use parallel `PackedVector2Array` / `PackedFloat32Array` with swap-remove, and draw with `MultiMeshInstance2D` or a single batched `_draw`. `BulletManager` (Node2D autoload) also has a `_draw` that never renders in the SubViewport. Remove it. |
| P3-3 | `EnemyBase._get_separation_vector` is O(nÂ²) over all enemies every physics frame. | Use the same spatial hash, or `get_overlapping_bodies` on a small Area2D, or update separation every 3rd frame. |
| P3-4 | `_update_hp_bar_visual()` creates a `SystemFont` and `StyleBoxFlat` on every hit. | Cache them as shared static resources. |
| P3-5 | `is_elite_room_tracked()` iterates all of `chunk_memory`, which keeps growing, every frame from the HUD. | Cache a flag and update it when state changes. |
| P3-6 | 44 `print()` calls, including **one per hit** in `EnemyBase.take_damage`. | Use a `Log` helper gated by `OS.is_debug_build()`, or remove them. |
| P3-7 | Renderer is **Forward+** for a 2D pixel game with a web export preset. | Switch to the **Compatibility** renderer. Forward+ doesn't support web export, and Compatibility runs better on integrated GPUs. |

---

## P4: Architecture and code health

1. **Split `WorldChunk.gd` (740 lines).** Edge sealing is repeated four times (N/S/W/E). Move it into one parameterized function. Separate the generation, sealing, spawning and boss-arena logic.
2. **Replace legacy and dead code:** the elite-room system (`is_elite_room`, `ELITE_GOAL_*`, `"elite_encountered"`, the `[S]/[D]` flags), `_drop_legacy_loot`, `CharacterHub.gd`, the unused `artifact_scene`, and the commented-out `_spawn_enemies`.
3. **Make item effects data-driven.** `InventoryComponent.use_item` hard-codes potion IDs. Add `heal_amount` / `heal_percent` / `stamina_amount` fields (or an `effect` sub-resource) to `ItemData`.
4. **Don't look up the player by group every frame.** `get_tree().get_nodes_in_group("player")[0]` appears in about 10 places. Store a `GameState.player` reference.
5. **Make the Artifact slot real.** `ArtifactItem` only toggles a HUD switch, and F1 god mode toggles the same switch. Give artifacts an `ItemData` with effects and lose them on death.
6. **Hide debug features in release builds.** F1 (god mode), +/- (level), F12 (debug menu) and M are active in release. Gate them with `OS.is_debug_build()`.
7. **Input map:** add gamepad bindings, and add `use_potion_1`/`use_potion_2` actions instead of raw `KEY_Q`/`KEY_E`. Q/E currently use bag slots 0 and 4, which isn't obvious. Add a real potion belt.
8. **Version the save file.** Add a `"version"` field and write to a temp file then rename, so a crash mid-write can't corrupt `save.json`.
9. **Clean up the repo.** `.godot/` is tracked (**5,465 files**, about 216 MB of loose objects). Add `.godot/` to `.gitignore` and `git rm -r --cached .godot`. `droptool/` and `scratch/` should probably not be committed either.
10. **Add tests.** There are none. Add GUT or gdUnit4 tests for `RoomGenerator` (edges match, spawn room has all exits open), `InventoryComponent` (stack, swap, serialize round-trip), damage and XP formulas, and a check that every room is reachable from spawn with BFS across a 10Ã—10 grid.

---

## P5: Content and design roadmap (after P0â€“P2)

- **Classes:** Warrior assets (ATTACK 1â€“3, DEFEATâ€¦) already exist under `Assets/Characters/WARRIOR`. Turn the "Warrior" button in CharacterSelect back on, with a distinct kit (heavy melee, shield block; `is_blocking` already exists but is never set).
- **Enemy roster:** add 6â€“8 basic enemy types (chaser, sniper, burst, orbiter, splitter, turret) using `Biome.basic_enemy_scenes`. Add one more boss.
- **Loot:** add 3â€“5 items per slot type (helmet, ring, shoes and scroll icons already exist) with rarity-colored names and roll ranges by rarity. The tooltip and compare UI already supports this.
- **Biomes:** add a second `Biome.tres` (the kenney tiny-town tileset is already imported) and unlock it by World Level.
- **Map generation (V2 Phase 9):** make sure every room is reachable. Neighbor sealing is local and nothing checks the whole map, so the boss arena 10â€“15 chunks away can end up cut off. Add special rooms: shrine, treasure, shop, extraction.
- **TV chassis (V2 Phase 6):** make the Power and Reset buttons clickable. Add the CRT barrel curvature, vignette and phosphor bloom from PROJECT.md (the current shader only has aberration and scanlines).

---

## Documentation drift (update or delete)

| Doc says | Code does |
|---|---|
| 256Ã—256 "tube" viewport | 480Ã—360 SubViewport, shrink 2 ([Main.tscn](file:///d:/REPOSITORIO/8bitOpenRealms/src/Main.tscn)) |
| 3Ã—3 active chunk grid | 5Ã—5 active, unload radius 4 |
| STATE: "100% complete" | Extraction loop, World Levels and artifact slot are incomplete |
| CRT curvature, phosphor glow | Aberration and scanlines only |

---

## Suggested prompt for Gemini

> You're working on a Godot 4.6 GDScript game in `d:\REPOSITORIO\8bitOpenRealms`. Read `.planning/AUDIT.md`. Do **phase P0 only**, one item per commit, with commit messages like `fix(P0-3): ...`. Don't refactor beyond what each item needs. After each item, run `D:\Godot_v4.6.1\Godot_v4.6.1-stable_win64_console.exe --headless --path . --quit-after 600 res://src/Main.tscn` and confirm there are no new `SCRIPT ERROR` lines. When P0 is done, stop and summarize.

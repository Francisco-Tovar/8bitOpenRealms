# Handoff: 8-bit Open Realms (Updated 2026-12-30 after Phase P0)

## Completed
- **Repo hygiene (`P4-9`)**: Added `.godot/` to `.gitignore` and untracked all 5,465 editor/shader cache files so headless runs never dirty git status.
- **All Phase P0 bugs & exploits fixed and verified (`P0-1` through `P0-12`)**:
  - `P0-1`: Short-press `R` no longer saves session loot/XP; requires double-press confirmation within 3 s and abandons run cleanly to `CharacterSelect.tscn` (long-press 3 s also aborts to `CharacterSelect.tscn` instead of the stub `CharacterHub.tscn`).
  - `P0-2`: Extraction portal now spawns during regular runs upon defeating 1 elite OR reaching 8 kills + 8 discovered rooms (preferring a previously visited loaded room so it doesn't pop directly underneath the player mid-fight), in addition to boss victory.
  - `P0-3` & `P0-11`: Added `is_dead` guard in `EnemyBase.take_damage` (and `is_broken` check in `BreakableObject.take_damage`) to prevent multi-hit double loot/XP, and guarded all `player_ref` accesses across `EnemyBase`, `Crab`, `EliteCrab`, `EliteScorpion`, and `Minotaur` with `is_instance_valid()`.
  - `P0-4`: Consolidated player death into a single `is_dead`-guarded `_die()` in `PlayerBase.gd` so `session_fail` fires once and processing stops immediately; damage popup now shows post-defense `final_damage`.
  - `P0-5`: `WorldManager._on_session_fail()` immediately clears the dead character's save before loading `DeathScreen.tscn`, closing the Alt-F4 permadeath bypass.
  - `P0-6`: `WorldManager.clear_session_state()` resets `world_root`, `blood_root`, `blood_stain_count`, `portal_instance`, and `boss_defeated`, using `is_instance_valid()` checks throughout.
  - `P0-7`: Removed duplicate `WorldManager.mark_boss_as_defeated()` call in `Minotaur._die()` when connected to `WorldChunk._on_boss_died`.
  - `P0-8`: `AudioManager._get_idle_player()` resets `volume_db = 0.0` so `play_hit()` (-8 dB) no longer quiets subsequent pooled SFX.
  - `P0-9`: Replaced global `seed()` in `WorldChunk` with an isolated `_chunk_rng` passed into `RoomGenerator` and `_spawn_enemies`, and made `BreakableObject` / `Torch` initial visuals position-deterministic so chunk loads never touch global RNG.
  - `P0-10` & `P0-12`: `ChassisLayout` updates `perk1..6` via `StatBus.stats_updated` with a cached `SystemFont` (zero per-frame allocations), displays class perks in `perk7` + `ProgressionLabel`, populates `NumericHP` (`current/max`), and `PlayerBase.debug_change_level` uses the matching `1.35` exponent.
- **Verification**: Ran a 16-assertion headless integration test suite covering every P0 fix plus full scene smoke tests; user's real `"Knight"` save (Lv5, 55 gold) verified intact.

## Next steps (Phase P1 → P2 in `.planning/AUDIT.md`)
1. **Phase P1 — Combat Feel & Fairness**:
   - `P1-1` & `P1-2`: Cap enemy fire range to on-screen visibility (~170 px or `VisibleOnScreenNotifier2D`) and increase player weapon range (~180–220 px).
   - `P1-3`: Add visible bullet-hell hitbox indicator + Shift focus-slow mode.
   - `P1-4` & `P1-5`: Add 0.3 s attack wind-up telegraphs on elites/bosses, hit-stop on melee/crits, and bullet variety.
   - `P1-6`: Scale contact damage and fallback enemy projectile damage with `damage_multiplier`.
   - `P1-7`: Expand Minotaur to 3–4 distinct phases + chassis boss HP bar.
2. **Phase P2 — Balance & Progression**:
   - Implement World Levels, percentage-based potion healing, exponential XP curve tuning, and lobby gold shop.

## Key environment notes
- Godot binary: `D:\Godot_v4.6.1\Godot_v4.6.1-stable_win64_console.exe` (not on PATH).
- Headless smoke test command:
  `& "D:\Godot_v4.6.1\Godot_v4.6.1-stable_win64_console.exe" --headless --path . --quit-after 600 res://src/Main.tscn`
- Protect `user://save.json` slot `"Knight"` (use temporary character keys like `"__TestRunner__"` in automated tests).

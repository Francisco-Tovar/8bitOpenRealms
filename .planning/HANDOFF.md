# Handoff: 8-bit Open Realms audit session (2026-12-30)

## Done
- Audited all 45 GDScript files, plus the scenes, project.godot, export presets and the .planning docs.
- Headless smoke test in a sandbox copy (not this repo): Godot 4.6.1 imported the project, booted Main.tscn, generated chunks, spawned the player and loaded the save with **no SCRIPT ERROR lines**. The test did not exercise combat.
- Wrote the full prioritized audit to `.planning/AUDIT.md` (P0 bugs → P5 content), with files, fixes and acceptance checks.
- **No game code was changed.**

## Next steps for the next agent
1. Read `.planning/AUDIT.md`.
2. Do **P0 only**, one item per commit (`fix(P0-N): ...`), in this order of impact:
   P0-1 (R-key loot banking), P0-3 (enemy double death), P0-4 (player double death),
   P0-5 (permadeath bypass), P0-6 (stale WorldManager refs), P0-9 (global RNG reseed),
   then the rest.
3. After each fix, run:
   `D:\Godot_v4.6.1\Godot_v4.6.1-stable_win64_console.exe --headless --path . --quit-after 600 res://src/Main.tscn`
   and confirm there are no new `SCRIPT ERROR` lines.
   Note: `.godot/` is tracked in git, so running Godot in the repo will dirty it. Either untrack it first (AUDIT P4-9, needs user approval) or test in a copy.
4. Stop after P0 and summarize for the user.

## Key facts
- Godot exe: `D:\Godot_v4.6.1\`. There is no `godot` on PATH.
- Autoloads: AudioManager, WorldManager, StatBus, BulletManager, Instantiate, SaveManager.
- Save file: `user://save.json`, keyed by class ("Knight"). It holds the user's real progress (level 5, 55 gold), so don't wipe it.
- Only playable class: Knight. Main flow: StartScreen → CharacterSelect (lobby portal) → Main.tscn.
- Actual viewport is 480×360 with a 5×5 active chunk grid (the docs wrongly say 256×256 and 3×3).

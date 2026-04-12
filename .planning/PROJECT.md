# 8-bit Open Realms

## What This Is

A Single-Player Action RPG featuring 8-bit aesthetics and high-intensity Bullet Hell combat. The game is presented as a simulated Retro TV Set, where gameplay occurs in a square "tube" and the UI is built into the physical hardware chassis of an 1980s-style television.

## Core Value

A high-intensity 8-bit Bullet Hell Action RPG experience delivered through an immersive, tactile "Retro TV" interface.

## Requirements

### Validated

(None yet — ship to validate)

### Active

- [ ] **Retro TV HUD Architecture**: 256x256 px active viewport ("CRT Tube") with a physical TV Chassis sidebar.
- [ ] **Hardware-style HUD Components**: Analog VU meters for HP/MP, Oscilloscope mini-map, LED readouts for stats, and a Cartridge/Cassette rack for inventory.
- [ ] **Immersion & Feedback**: CRT scanlines, chromatic aberration, phosphor glow, and tactile "clack" audio for UI interactions.
- [ ] **Procedural World System**: Session start at (0,0), 3x3 active chunk grid for processing, and radial difficulty scaling.
- [ ] **Equipment & Rarity System**: 5 main gear slots plus a rare session-only Artifact slot with rarity tiers from Common (White) to Legendary (Orange).
- [ ] **Extraction Progression**: Reach higher "World Levels" (Biodomes) by extracting or suffer a total reset upon death.
- [ ] **Gameplay Loop**: Hub character selection -> World deployment -> Scavenge/Loot -> Extraction to advance.

### Out of Scope

- [Multiplayer] — Focused on core single-player session loop for now.
- [Complex Narrative] — Priority is on gameplay loop and tactile UI immersion.

## Context

- **Aesthetics**: Heavy emphasis on 1980s retro tech (plastic, wood-grain, analog dials).
- **Combat**: Bullet Hell mechanics requiring precise movement in a constrained 256x256 viewport.
- **Persistence**: Hybrid roguelite system where higher-tier gear is kept between successful runs but lost on death.

## Constraints

- **Resolution**: 256x256 active viewport is a hard constraint for gameplay balance and matching Chunk size.
- **Visuals**: Must maintain "8-bit" feel despite modern shaders for post-processing effects.

## Key Decisions

| Decision | Rationale | Outcome |
|----------|-----------|---------|
| 256x256 Viewport | Matches Chunk size exactly for seamless 3x3 grid processing. | — Pending |
| Analog VU Meters | Enhances tactile "hardware" feel over typical progress bars. | — Pending |

## Evolution

This document evolves at phase transitions and milestone boundaries.

**After each phase transition** (via `/gsd-transition`):
1. Requirements invalidated? → Move to Out of Scope with reason
2. Requirements validated? → Move to Validated with phase reference
3. New requirements emerged? → Add to Active
4. Decisions to log? → Add to Key Decisions
5. "What This Is" still accurate? → Update if drifted

**After each milestone** (via `/gsd-complete-milestone`):
1. Full review of all sections
2. Core Value check — still the right priority?
3. Audit Out of Scope — reasons still valid?
4. Update Context with current state

---
*Last updated: 2026-04-12 after initialization*

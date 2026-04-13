# Roadmap: 8-bit Open Realms

## Overview

This roadmap takes "8-bit Open Realms" from a fresh Godot 4 project to a fully playable roguelite session loop. We start by nailing the "Retro TV" aesthetic and core viewport, followed by the dynamic 3x3 world system, the tactile hardware HUD, and finally the high-intensity bullet hell combat and extraction mechanics.

## Phases

- [ ] **Phase 1: Retro Foundation** - Godot setup and CRT post-processing aesthetics.
- [ ] **Phase 2: World & Movement** - 3x3 dynamic grid and precision player movement.
- [ ] **Phase 3: Hardware HUD** - Tactile TV Chassis, VU meters, and secondary screens.
- [ ] **Phase 4: Bullet Hell & Loot** - Optimized projectile systems and rarity-based looting.
- [ ] **Phase 5: Extraction Loop** - Session persistence, Artifact mechanics, and Hub deployment.

## Phase Details

### Phase 1: Retro Foundation
**Goal**: Establish the "Pixel-Perfect" engine setup and the CRT aesthetic layer.
**Depends on**: Nothing
**Requirements**: CORE-01, CORE-02, CORE-04, CORE-03
**Success Criteria**:
  1. Window runs at 256x256 (or scaled) with perfect square pixels.
  2. CRT Shader is visible (Scanlines, glow, distortion).
  3. "Tactile" audio system plays a clack on a test button press.
**Plans**: 2 plans

Plans:
- [ ] 01-01: Godot project config and Viewport/CanvasLayer architecture.
- [ ] 01-02: CRT Shader implementation and Audio manager setup.

### Phase 2: World & Movement
**Goal**: Implement the infinite/procedural 3x3 grid and fluid player control.
**Depends on**: Phase 1
**Requirements**: WRLD-01, WRLD-02, COMB-01
**Success Criteria**:
  1. Player can move in 8 directions with a snappy feel.
  2. Chunks load/unload correctly as the player crosses coordinate boundaries.
  3. Debug view shows a 3x3 dictionary-based active grid.
**Plans**: 2 plans

Plans:
- [ ] 02-01: 8-way player movement and dodge logic.
- [ ] 02-02: Coordinate-based World Manager and chunk loading system.

### Phase 3: Hardware HUD
**Goal**: Build the tactile "TV Chassis" interface and analog monitoring tools.
**Depends on**: Phase 2
**Requirements**: CHAS-01, CHAS-02, CHAS-03, CHAS-04
**Success Criteria**:
  1. Game viewport is correctly "inset" into the TV Chassis graphic.
  2. HP/MP needles jitter and rotate correctly when stats change.
  3. Oscilloscope mini-map renders discovered chunks.
**Plans**: 2 plans

Plans:
- [ ] 03-01: UI Chassis layout and high-res asset integration.
- [ ] 03-02: Analog VU meters and Oscilloscope mini-map logic.

### Phase 4: Bullet Hell & Loot
**Goal**: Implement procedural dungeon collisions, high-performance combat mechanics, and rarity loot.
**Depends on**: Phase 3
**Requirements**: COMB-02, COMB-03, COMB-04, PROG-04
**Success Criteria**:
  1. World chunks generate solid 2.5D collisions and terrain logic based on the Dungeon Architect skill.
  2. Rendering system handles 500+ projectiles at 60fps via pooling.
  3. Enemy AI fires structural bullet patterns and drops rarity-colored loot.
**Plans**: 3 plans

Plans:
- [ ] 04-01: Dungeon Architect integration (TileMapLayer & Collisions).
- [ ] 04-02: Optimized Projectile Pooler (RenderingServer/MultiMesh).
- [ ] 04-03: Enemy AI patterns and Rarity Loot system.

### Phase 5: Extraction Loop
**Goal**: Finalize session persistence and the Roguelite progression loop.
**Depends on**: Phase 4
**Requirements**: PROG-01, PROG-02, PROG-03, CHAS-05, CHAS-06, WRLD-03, WRLD-04
**Success Criteria**:
  1. Player can select a class in the Hub and deploy to (0,0).
  2. Extraction portal secures gear; death resets everything.
  3. Chunks preserve "dirty" state (loot gone, enemies dead) within the session.
**Plans**: 2 plans

Plans:
- [ ] 05-01: Session World Dictionary persistence and extraction logic.
- [ ] 05-02: Character Hub and "Artifact Switch" implementation.

## Progress

**Execution Order:**
Phases execute in numeric order: 1 → 2 → 3 → 4 → 5

| Phase | Plans Complete | Status | Completed |
|-------|----------------|--------|-----------|
| 1. Retro Foundation | 2/2 | Complete | 2026-04-12 |
| 2. World & Movement | 2/2 | Complete | 2026-04-12 |
| 3. Hardware HUD | 2/2 | Complete | 2026-04-12 |
| 4. Bullet Hell & Loot | 3/3 | Complete | 2026-04-12 |
| 5. Extraction Loop | 2/2 | Complete | 2026-04-13 |

---
*Roadmap defined: 2026-04-12*
*Last updated: 2026-04-12 after initial planning*

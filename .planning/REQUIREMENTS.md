# Requirements: 8-bit Open Realms

**Defined:** 2026-04-12
**Core Value:** A high-intensity 8-bit Bullet Hell Action RPG experience delivered through an immersive, tactile "Retro TV" interface.

## v1 Requirements

### CORE: Engine & Aesthetics
- [ ] **CORE-01**: Godot 4 project configured for 256x256 base resolution with integer scaling.
- [ ] **CORE-02**: CRT Post-processing shader implemented (Scanlines, Chromatic Aberration, Phosphor Glow).
- [ ] **CORE-03**: Tactical Audio System for mechanical "clacks" and analog interference sounds.
- [ ] **CORE-04**: Pixel-perfect rendering enforced via Nearest-neighbor filtering across all assets.

### HUD: The TV Chassis
- [ ] **CHAS-01**: Retro TV HUD interface with high-res "physical" chassis (plastic/wood-grain textures).
- [ ] **CHAS-02**: Analog VU Meters for HP/MP with jittering needles based on real-time stats.
- [ ] **CHAS-03**: Oscilloscope Mini-map (64x64) displaying current session's discovered chunks.
- [ ] **CHAS-04**: Segmented LED readouts for ATT, DEF, SPD, and DEX stats.
- [ ] **CHAS-05**: Vertical "Cartridge/Cassette Rack" style inventory for 12 gear/consumable slots.
- [ ] **CHAS-06**: Glowing "Artifact Switch" (Exp. Unit) that activates when an Artifact is equipped.

### WORLD: 3x3 Dynamic Grid
- [ ] **WRLD-01**: World Manager using coordinate-based dictionary for chunk tracking.
- [ ] **WRLD-02**: Active 3x3 Grid processing for AI, projectiles, and physics based on player position.
- [ ] **WRLD-03**: Session Persistence: Loot and chest states saved within the current run to the World Dictionary.
- [ ] **WRLD-04**: Radial Scaling: Enemy difficulty and loot quality increase as distance from (0,0) increases.

### COMBAT: Bullet Hell ARPG
- [ ] **COMB-01**: Precision 8-way player movement with dodge/dash mechanics.
- [ ] **COMB-02**: Projectile Pooler capable of managing 500+ active bullets with minimal overhead.
- [ ] **COMB-03**: Geometric bullet patterns (Circular, Spiral, Fan) for enemies and bosses.
- [ ] **COMB-04**: Class-specific basic combat actions (Weapon slot logic).

### PROGRESSION: Roguelite Loop
- [ ] **PROG-01**: Character Selection Hub (gallery style).
- [ ] **PROG-02**: Extraction Portal (Signal Tower) or Guardian defeat to advance to next World Level.
- [ ] **PROG-03**: Persistence Logic: Keep Green-Orange gear on extraction; lose all on death.
- [ ] **PROG-04**: Rarity Table implementation (White to Orange) with 0.1% Artifact spawn rate.

## v2 Requirements (Future)
- **MULT-01**: Local co-op support (secondary TV screen?)
- **META-01**: Permanent Hub upgrades (Meta-progression).
- **MODS-01**: Custom character class modding support.

## Out of Scope
| Feature | Reason |
|---------|--------|
| Multiplayer Online | High complexity, detracts from tight single-player loop. |
| Narrative Cutscenes | Aesthetic priority is gameplay and UI tactile feel. |

## Traceability
*To be populated during Roadmap creation.*

| Requirement | Phase | Status |
|-------------|-------|--------|
| CORE-01 | Phase 1 | Pending |
| CORE-02 | Phase 1 | Pending |
| CORE-04 | Phase 1 | Pending |
| WRLD-01 | Phase 2 | Pending |
| WRLD-02 | Phase 2 | Pending |
| COMB-01 | Phase 2 | Pending |
| COMB-02 | Phase 3 | Pending |
| COMB-03 | Phase 3 | Pending |
| CHAS-01 | Phase 4 | Pending |
| CHAS-02 | Phase 4 | Pending |
| PROG-03 | Phase 5 | Pending |

**Coverage:**
- v1 requirements: 21 total
- Mapped to phases: 0 (pending roadmap)
- Unmapped: 21 ⚠️

---
*Requirements defined: 2026-04-12*
*Last updated: 2026-04-12 after initial definition*

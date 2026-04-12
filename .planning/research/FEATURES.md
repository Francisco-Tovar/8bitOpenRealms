# Features Research: 8-bit Open Realms

## Table Stakes (Must Have)
- **8-bit Bullet Hell Combat**: Precision movement, geometric projectile patterns (circles, spirals, fans), and low-res collision.
- **Retro TV UI (The Chassis)**: Non-flat UI elements.
  - **VU Meters**: Analog-style needles for HP/MP.
  - **Oscilloscope Mini-map**: Green-on-black low-res radar.
  - **Tactile Feedback**: Hardware-style sound effects (clacks, switches).
- **Session Persistence**: Chunks stay "dirty" (opened chests, dropped loot) during the current run.

## Differentiators (Competitive Advantage)
- **The "Artifact" Switch**: A physical, glowing protected switch that fundamentally changes gameplay for the duration of the artifact's life.
- **Physical Integration**: UI that feels part of a physical object (the TV) rather than an overlay.
- **Radial Bio-scaling**: Seamless transition between difficulty zones mapped to a coordinate system.

## Performance/Complexity Notes
- **Loot Generation**: Needs a robust rarity table (White to Orange) with session-only Artifact weighting (0.1%).
- **AI Processing**: Only 3x3 active grid should process entity logic to maintain 60fps on weaker hardware.

---
*Last updated: 2026-04-12*

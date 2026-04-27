# Architecture - 8-bit Open Realms

## Retro TV Architecture
The core architecture is based on a "simulated hardware" approach:

### 1. The Physical Chassis (UI)
- **High-Resolution Layer**: The TV Chassis is rendered at the native window resolution.
- **Hardware Components**: `VUMeter`, `Oscilloscope`, and `LEDReadout` are decoupled scenes that respond to signals from the `StatBus`.
- **Tactile Feedback**: UI interactions trigger mechanical "clack" sounds and subtle screen shakes.

### 2. The CRT Tube (Viewport)
- **Nested Rendering**: A `SubViewportContainer` acts as the "tube" with a fixed 256x256 resolution.
- **8-bit Aesthetic**: All gameplay logic occurs in this constrained space to maintain perfect pixel ratios.
- **Post-Processing**: GLSL shaders (CRT scanlines, curvature, phosphor glow) are applied to this viewport to simulate an analog monitor.

### 3. Procedural World System
- **Chunk-Based**: The world is divided into discrete `WorldChunk` units.
- **Active Grid**: `WorldManager` maintains a 3x3 grid of active chunks around the player.
- **Radial Difficulty**: Enemies and loot rarity scale based on the Euclidean distance from the origin (0,0).

## Design Patterns
- **Signal-Driven UI**: Components like VU Meters listen to the `StatBus` singleton rather than polling data.
- **Manager-Renderer Split**: `BulletManager` handles bullet data/logic, while `BulletRenderer` uses optimized MultiMesh rendering for thousands of projectiles.
- **State Machine (Player)**: A hierarchical state machine manages movement, dashing, and firing states.

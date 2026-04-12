# Stack Research: 8-bit Open Realms

## Recommended Stack: Godot 4.x (GDScript)

### Core Components
- **Engine**: Godot 4.6.2 for modern 2D performance and improved tilemap systems.
- **Language**: GDScript (Native performance is sufficient for Bullet Hell with optimization).
- **Rendering**: 
  - **Viewport**: 256x256 base resolution with "Integer Scaling" enabled to prevent pixel shimmering.
  - **Texture Filter**: Nearest-neighbor everywhere to maintain 8-bit crispness.
  - **Post-Processing**: CanvasLayer-based ColorRect with a custom CRT Shader (Scanlines, Chromatic Aberration, Phosphor Glow).

### Optimization Suite
- **Projectile System**: 
  - **Object Pooling**: Mandatory system for active bullets to avoid GC spikes.
  - **Distance-Squared Collision**: Use manual math checks for bullet-to-player hits instead of Area2D signals for high-count scenarios.
  - **MultiMeshInstance2D**: For extremely high-intensity patterns (1000+ bullets), offload rendering to the RenderingServer.
- **World System**:
  - **Chunk Loading**: Dynamic 3x3 grid manager using a `Dictionary` for coordinate-based session persistence.

### Rationale
Godot 4 provides the best balance of "out-of-the-box" pixel-perfect support and flexible shader integration for the CRT effects. Its scene tree is ideal for creating the "Chassis" UI components as separate, reusable scenes.

### Confidence Level
- High (Godot is the industry standard for 2D indies of this type).

---
*Last updated: 2026-04-12*

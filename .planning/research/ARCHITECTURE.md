# Architecture Research: 8-bit Open Realms

## System Boundaries

### 1. Viewport & Chassis decoupling
- **HUD Chassis**: Main scene containing the TV frame assets.
- **Active Game Viewport**: A `SubViewport` fixed at 256x256 px inside the TV "tube." 
  - Allows the game to run at actual low-res while the CRT shader and high-res UI assets (wood-grain, plastic textures) remain crisp.

### 2. Bullet Management (Single Point of Flow)
- **BulletManager Node**: Orchestrates all projectiles.
- **Pooling**: Pre-allocates a fixed array of `Sprite2D` nodes.
- **Update Loop**: Performs manual updates for all active bullets in a single loop to avoid scene tree overhead.

### 3. World Chunking (3x3 Grid)
- **WorldManager**: Stores a `Dictionary` of discovered chunks: `{ Vector2i(x, y): ChunkData }`.
- **Active Grid**: Only the player's current coordinate and neighbors (N, S, E, W, NE, NW, SE, SW) have active `Node2D` instances.
- **Serialization**: When a chunk enters the 8-neighbor buffer, it is instantiated. When it leaves, its state (loot, dead enemies) is saved back to the Dictionary.

### 4. Stats & HUD (Analog Bridge)
- **StatBus**: A singleton (Autoload) that broadcasts HP/MP changes.
- **VU Meters**: Simple rotations of "Needle" sprites mapped to stat percentages (with added "jitter" for a real analog feel).

---
*Last updated: 2026-04-12*

# Structure - 8-bit Open Realms

## File Hierarchy

```text
8bitOpenRealms/
├── .planning/                  # Project planning and codebase mapping
│   └── codebase/               # GSD (Golden Standard Documentation) files
├── src/                        # Source Code Root
│   ├── Assets/                 # Sprites, SFX, and Fonts
│   ├── Autoloads/              # Global Singletons (AudioManager, BulletManager, StatBus)
│   ├── Effects/                # Particles and visual feedback
│   ├── Enemies/                # AI entities and behaviors
│   ├── Items/                  # Equipment, Loot, and Rarity data
│   ├── Player/                 # Player Controller and Stat management
│   ├── Shaders/                # CRT, Aberration, and Phosphor Glow
│   ├── UI/                     # TV Chassis, VU Meters, Oscilloscope, and Hub
│   ├── World/                  # Procedural Generation, WorldManager, and Chunks
│   └── Main.tscn               # Application entry point
├── project.godot               # Godot Project Configuration
└── README.md                   # Project intro
```

## Scene Organization
The project follows a "Scene-per-Entity" pattern:
- **Main Shell**: `Main.tscn` hosts the high-res `ChassisLayout`.
- **Gameplay Viewport**: A `SubViewport` (256x256) inside the TV tube for 8-bit rendering.
- **World Container**: `WorldManager` manages the active 3x3 grid of `WorldChunk` instances.

## Naming Conventions
- **Files**: PascalCase for `.tscn` and `.gd` files (e.g., `WorldChunk.gd`).
- **Nodes**: PascalCase (e.g., `PlayerSprite`).
- **Variables**: snake_case (e.g., `health_points`).

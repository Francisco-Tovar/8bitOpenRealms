---
name: godot-8bit-expert
description: Use when developing Godot 4 features, handling pixel-perfect rendering, optimizing bullet-hell logic, or structuring project architecture for the 8-bit Open Realms project.
metadata:
  category: technique
  triggers: godot, gdscript, pixel-perfect, bullet hell, multimesh, 8-bit open realms
---

# Godot 4 - 8-Bit Open Realms Expert

## When to Use
- You are writing GDScript for the `8-bit Open Realms` project.
- You are implementing pixel-perfect UI, CRT shaders, or integrating high-res UI elements with low-res viewports.
- You are optimizing bullet-hell projectiles and collision systems.
- You are structuring the 3x3 procedural world grid and session state.

## Core Directives

### 1. Pixel-Perfect Aesthetics & Rendering
- **Texture Filtering:** ALWAYS use "Nearest" (Nearest-Neighbor) texture filtering for sprites, tilemaps, and pixel fonts to maintain 8-bit crispness.
- **Viewport Architecture:** The active game must be constrained to a `256x256` pixel `SubViewport`. 
- **Scaling:** Ensure Integer Scaling is used to prevent pixel distortion and shimmering.
- **Decoupled UI:** Keep the 256x256 gameplay `SubViewport` independent of the high-resolution "TV Chassis" HUD which requires smooth analog dials and detailed wood/plastic textures.

### 2. Bullet-Hell Optimization
- **Node Management:** NEVER use `instantiate()` or `queue_free()` for projectiles during active gameplay. ALWAYS use an Object Pool.
- **Rendering Strategies:** For high bullet counts (500+ active projectiles), avoid individual `Sprite2D` nodes. Use `MultiMeshInstance2D` or the `RenderingServer` directly.
- **Collision Detection:** Bypass Godot's built-in physics/Area2D overhead for dense projectile waves. Use manual math checks (e.g., `position.distance_squared_to(target) < radius_squared`) in a centralized update loop.

### 3. Procedural World & Persistence (3x3 Grid)
- **Coordinate System:** Keep chunk logic tied strictly to coordinates using a `Dictionary`: `{ Vector2i(x, y): ChunkData }`.
- **Node Loading:** Only instantiate active `Node2D` scenes for the central chunk and its literal 8 neighbors.
- **Session Serialization:** When a chunk unloads (moves out of the 3x3 grid), serialize its state differences (killed enemies, opened chests, custom loot) back into the Dictionary. Discard state on death; persist green+ gear on extraction.

### 4. Tactile & Analog UI
- The HUD ("TV Chassis") simulates physical hardware. Avoid standard flat progress bars.
- For gauges (HP/MP), use rotated `Sprite2D` nodes acting as Needles, instead of `TextureProgressBar`.
- Apply slight random rotation (jitter) to analog needles for a mechanical feel when stats change.

## Code Standards (GDScript 4.x)
- **Conventions:** Follow Godot 4 standards: `snake_case` for variables and functions, `PascalCase` for class names and nodes.
- **Static Typing:** Strongly type all variable declarations, function parameters, and return types (e.g., `var hp: int = 100`, `func get_speed() -> float:`).
- **Architecture Efficiency:** Avoid placing logic in `_process` or `_physics_process` across hundreds of child nodes. Centralize logic in singleton managers (e.g., `BulletManager`) that iterate over data arrays.

## Anti-Rationalization Rules
- **DO NOT** suggest adding `CollisionShape2D` or `CollisionPolygon2D` to individual bullets for collisions. Use distance math.
- **DO NOT** suggest using standard scalable UI fonts (like TTF vectors) inside the 256x256 Viewport. Use strictly custom pixel fonts.
- **DO NOT** rely on automatic garbage collection for rapid short-lived objects. The Object Pool is non-negotiable.

## Common Pitfalls
1. **Shimmering Pixels:** Usually caused by fractional/non-integer window scaling or incorrect texture filtering settings.
2. **GC Spikes & Frame Stutters:** Caused by creating/destroying nodes rapidly during combat. Ensure the Object Pool covers the maximum expected wave density.
3. **Save State Bloat:** The World Dictionary can grow massively. Avoid saving the position of every single common dropped item if it is excessively distant. Cull distant un-looted common items.

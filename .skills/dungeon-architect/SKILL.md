---
name: Dungeon Architect
description: Expert logic and patterns for procedural generation of congruent top-down 2.5D dungeons using tile assets.
---

# Dungeon Architect Skill: 2.5D Procedural Generation

When building top-down 2.5D dungeons (Zelda-like perspective) using asset packs like Kenney's Tiny Dungeon, terrain generation cannot use pure random noise. It must follow strict architectural rules to be visually congruent and computationally efficient.

## 1. Tile Dictionary & Metadatos
Based on the Kenney Tiny Dungeon mapping logic:
*   **Walkable Floors**: `tile_0000` (base), `tile_0001`, `tile_0002` (variations), `tile_0036` (sand).
*   **Solid Structures (Obstacles)**:
    *   `tile_0003`: **Wall Top** - Represents the flat roof/top of a wall structure.
    *   `tile_0015`, `tile_0016`: **Wall Face** - Represents the vertical front-facing facade of a wall.
*   **Props (Obstacles)**: `tile_0042` (barrel), `tile_0043` (crate), `tile_0024` (iron bars).

## 2. The Golden Rule of 2.5D Perspective
In top-down 2.5D games, walls occupy logical space, but their physical rendering depends on their surrounding neighbors to simulate depth.
*   **Rule A (The Face)**: If a solid wall tile is immediately North of a Walkable Floor tile, it must be rendered as a **Wall Face** (`tile_0015`). This simulates the camera looking at the facade dropping down to the floor.
*   **Rule B (The Top)**: If a solid wall tile is immediately North of another Wall tile, OR if it's the South-facing boundary of a room (where the face points away from the camera), it must be rendered as a **Wall Top** (`tile_0003`).

## 3. Seamless Chunk Interconnectivity
To make an infinite world map load seamlessly via a chunk grid (where each chunk is 16x16 tiles):
1.  **Fixed Corridors**: Ensure that every chunk, regardless of its internal procedural generation, opens a walkable corridor at specific coordinates on its 4 edges (e.g., coordinates `x=7,8` for North/South edges, `y=7,8` for East/West edges).
2.  **Room Carving**: Fill the chunk with solid `Wall_Top` tiles by default. Then carve a deterministic room in the center (e.g., `x` from 3 to 12, `y` from 4 to 11) by replacing them with `Floor` tiles.
3.  **Corridor Carving**: Carve paths connecting the central room to the predetermined edge exits.

## 4. The Execution Algorithm (Two-Pass Pattern)
When generating a chunk matrix in code, use a Two-Pass approach:
1.  **Pass 1: Geometry Logic**: Generate a pure logical grid consisting only of `FLOOR` (0) and `WALL` (1). Use a deterministic random seed based on the chunk coordinates to place room sizes and variations.
2.  **Pass 2: Perspective Rendering**: Iterate through the logical grid. 
    *   If `grid[x][y] == FLOOR`, paint `tile_0000`.
    *   If `grid[x][y] == WALL`, check `grid[x][y+1]`. If it is a `FLOOR`, paint the current tile as `Wall Face (0015)`. Otherwise, paint it as `Wall Top (0003)`.
3.  **Pass 3: Decorators**: Sprinkle crates, barrels, or floor cracks strictly on designated `FLOOR` spaces using the deterministic chunk seed.

By adhering to this skill, the world generator will output flawless, interconnected, mathematically congruent labyrinths without clipping anomalies or perspective errors.

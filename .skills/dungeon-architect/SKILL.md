---
name: Dungeon Architect
description: Expert logic and patterns for procedural generation of congruent top-down 2.5D dungeons using Kenney Tiny Dungeon tile assets. All tile IDs have been verified by visual inspection of every individual PNG file.
---

# Dungeon Architect Skill: 2.5D Procedural Generation

## 1. Tile Dictionary (VERIFIED by visual inspection)

### Void/Roof (Dark Brown - Unwalkable)
| Tile ID | File | Description |
|---------|------|-------------|
| `tile_0000` | Solid dark brown | Primary void/roof mass |
| `tile_0001` | Solid dark brown variant | Roof variant |

### Floor (Orange/Sand - Walkable)
| Tile ID | File | Description |
|---------|------|-------------|
| `tile_0048` | **Plain orange sand** | **Primary walkable floor** |
| `tile_0049` | Orange with tiny speck | Floor variation 1 |
| `tile_0050` | Clean orange | Floor variation 2 |
| `tile_0030` | Orange solid | Floor variation 3 |

### Wall Faces (Grey Vertical Bricks - North wall dropping into floor)
| Tile ID | File | Description |
|---------|------|-------------|
| `tile_0014` | Grey bricks left shadow | Face left corner (NW) |
| `tile_0015` | Grey bricks solid | Face center |
| `tile_0016` | Grey bricks right darker | Face right corner (NE) |

### Wall Tops (Grey Cap - sits above Wall Faces)
| Tile ID | File | Description |
|---------|------|-------------|
| `tile_0002` | Dark brown + grey corner TL | Top left corner (NW) |
| `tile_0003` | Dark brown + grey top edge | Top center horizontal |
| `tile_0004` | Grey corner TR + dark brown | Top right corner (NE) |

### Side Walls (Vertical boundaries along corridors)
| Tile ID | File | Description |
|---------|------|-------------|
| `tile_0026` | Reddish + grey left bar | West wall (floor is east) |
| `tile_0027` | Dark reddish + shadow right | East wall (floor is west) |

### Bottom Edges (South boundary where floor meets void below)
| Tile ID | File | Description |
|---------|------|-------------|
| `tile_0005` | Orange + grey top-left | Bottom center edge |
| `tile_0017` | Orange-grey corner BL | Bottom left corner (SW) |
| `tile_0006` | Orange + dark upper half | Bottom right corner (SE) |

## 2. Generation Algorithm (3-Pass)

### Pass 1: Geometry Carving
- Fill the entire 16x16 grid with **VOID** (`tile_0000`).
- Carve rooms by setting cells to **FLOOR** (`tile_0048`).
- Carve 2-wide corridors at grid positions 7,8 on all 4 edges for seamless chunk connectivity.

### Pass 2: Neighbor-Based Wall Placement
Iterate all remaining VOID cells and check their 4+4 neighbors:
1. **If South neighbor is FLOOR** → This cell becomes a **WALL FACE**:
   - Check diagonal `(y+1, x-1)` and `(y+1, x+1)` to determine corner type (L/C/R).
2. **If North neighbor is FLOOR** → This cell becomes a **BOTTOM EDGE**:
   - Check diagonal `(y-1, x-1)` and `(y-1, x+1)` for corner type.
3. **If East neighbor is FLOOR** → **WALL_W** (`tile_0026`).
4. **If West neighbor is FLOOR** → **WALL_E** (`tile_0027`).

### Pass 3: Wall Tops
Iterate all remaining VOID cells:
- If South neighbor is a FACE_L → place **TOP_L** (`tile_0002`).
- If South neighbor is a FACE_R → place **TOP_R** (`tile_0004`).
- If South neighbor is a FACE_C → place **TOP_C** (`tile_0003`).

## 3. Collision Logic
- **Walkable**: ONLY `TILE_FLOOR` cells allow movement.
- **Solid**: ALL other tile types block movement.
- **Optimization**: Use horizontal Run-Length Encoding to merge adjacent solid tiles into single `RectangleShape2D` collision shapes.

---
name: godot-pixel-art-animation
description: "Workflow for identifying, extracting, and scaling pixel art animations from complex spritesheets in Godot 4."
category: game-development
risk: safe
tags: "[godot, gdscript, animation, spritesheet, pixel-art]"
---

# Godot Pixel Art Animation

## Purpose
This skill provides a standardized workflow for the AI assistant to identify, extract, and implement animations from complex spritesheets (tilesets) when working in Godot 4. It specifically handles cases where the asset resolution differs from the game's internal grid (e.g., using high-res monsters in a 16x16 world).

## When to Use This Skill
- When a user provides a tileset image and wants to animate a specific character/monster.
- When the spritesheet contains multiple monsters and directions.
- When there is an "Invalid UID" issue with manually integrated textures.
- When high-resolution assets look "too small" or "too big" in the game world.

## Workflow

### 1. Image Data Collection
Before guessing coordinates, get the exact pixel dimensions of the image. If internal tools like `identify` or `magick` are missing, use this Python script:

```python
import struct
def get_image_size(fname):
    with open(fname, 'rb') as f:
        data = f.read(25)
        if data[:8] == b'\x89PNG\r\n\x1a\n':
            w, h = struct.unpack('>LL', data[16:24])
            return int(w), int(h)
    return None
```

### 2. Grid Inference
Most standard monster sheets (e.g., RPG Maker, LPC, Kenney) follow these rules:
- **Horizontal**: 3 frames per monster (Stand/Walk1, Walk2, Walk3).
- **Vertical**: 4 rows per monster (Down, Left, Right, Up).
- **Monsters per Sheet**: Often 4 or 8 monsters per sheet arranged in blocks.

**Grid Calculation Formulas:**
- `TilesWide = TotalWidth / Columns (e.g., 12 or 24)`
- `TilesHigh = TotalHeight / Rows (e.g., 8 or 32)`
- `Monster_X_Start = ColumnIndex * TileWidth`
- `Monster_Y_Start = RowIndex * TileHeight`

### 3. Implementation Patterns

#### .tscn (AtlasTexture Pattern)
Use `AtlasTexture` to extract frames without creating new files. **IMPORTANT**: Do not include `uid` in the `ext_resource` if manually adding it, as it causes system errors.

```gdscript
[ext_resource type="Texture2D" path="res://path/to/sheet.png" id="2_sheet"]

[sub_resource type="AtlasTexture" id="AtlasTexture_f1"]
atlas = ExtResource("2_sheet")
region = Rect2(X_PIXELS, Y_PIXELS, WIDTH, HEIGHT)
```

#### Scaling Strategy
When assets are higher resolution than the game world (e.g., 60px monster in a 16px game):
1. **Target Scale**: `TargetScale = (ExpectedWorldSize / ActualAssetSize)`.
2. **Elite/Boss Multiplier**: Apply a `1.5` to `2.5` multiplier to the base scale.
3. **Internal Padding**: High-res sheets often have transparent padding. Compensate with higher `scale` in the script.

```gdscript
# Inside _ready()
var base_scale = 16.0 / AssetTileWidth
scale = Vector2(base_scale * 2.5, base_scale * 2.5) # Example for a Boss
```

## Troubleshooting
- **Enemy is invisible**: Check if `uid` is in `.tscn`. Remove it. Ensure `Rect2` matches actual pixels.
- **Enemy is tiny**: Check the `scale` variable. High-res assets need a larger `scale` to counteract their internal pixels.
- **Animation is jittery**: Use a 3-frame cycle (1-2-3-2) in `SpriteFrames` to loop smoothly.

## Examples
*Integrated from the monster1.png (720x512) extraction:*
- **TileSize**: 60x64
- **Monster 4 (Red Spider)**: `Rect2(540, 0, 60, 64)`
## Singular Sprite Mappings
When using singular sprite files instead of a spreadsheet, use these standard mappings:

### Scorpion (EliteScorpion)
Individual frames located in `res://src/Assets/monsters/scorpion/`:
- **UP**: `000.png` - `002.png`
- **RIGHT**: `003.png` - `005.png`
- **LEFT**: `006.png` - `008.png`
- **DOWN**: `009.png` - `011.png`

*Note: Use a 4-frame cycle (e.g., 009 -> 010 -> 011 -> 010) for smooth movement loops.*

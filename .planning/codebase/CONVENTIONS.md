# Conventions - 8-bit Open Realms

## GDScript Best Practices
- **Type Hinting**: Mandatory for all function parameters and return types.
  ```gdscript
  func take_damage(amount: int) -> void:
  ```
- **Node Access**: Use `@onready` for all child node references.
- **Signals**: Connect signals in `_ready()` or via the editor. Prefer "Signal-up, Method-down" pattern.

## Scene Composition
- **Decoupling**: Scenes should be "branch-runnable" whenever possible.
- **Configuration**: Use `export` variables (Godot 4 `@export`) for balancing and tweaking values.
- **Resource Usage**: Shared data (like item stats) should be stored in Godot `.tres` (Resources).

## UI & Aesthetics
- **Pixel Perfect**: All movement in the viewport must be snapped to integer coordinates to avoid pixel jitter.
- **Color Palette**: Stick to a 64-color "NES-plus" palette for consistency.
- **Feedback**: Every button click must have a sound and a visual state change.

## Project Structure
- `src/`: All source code and assets.
- `.planning/`: GSD documentation and phase tracking.
- `scratch/`: Temporary scripts and experiments.

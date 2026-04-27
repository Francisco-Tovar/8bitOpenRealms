# Technology Stack - 8-bit Open Realms

## Core Engine
- **Engine**: Godot 4.x (Standard Edition)
- **Language**: GDScript 2.0 (Type-hinted)

## Rendering & Shaders
- **Renderer**: Forward+ (for high-end shader effects)
- **Viewport**: 256x256 (Nested SubViewport)
- **Shaders**: GLSL (Custom CRT and Chromatic Aberration)

## Audio & Assets
- **Audio**: Built-in Godot AudioServer (using `AudioManager` singleton)
- **Assets**: 
  - **Sprites**: Aseprite-generated pixel art
  - **Fonts**: Custom bitmap fonts for 8-bit HUD
  - **SFX**: Synthetic retro sounds (mechanical clicks, analog buzz)

## Infrastructure
- **Version Control**: Git
- **State Management**: Autoload Singletons (`StatBus`, `GameState`)
- **Optimization**: MultiMeshInstance2D for bullet hell projectiles

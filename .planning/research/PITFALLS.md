# Pitfalls Research: 8-bit Open Realms

## Technical Pitfalls
- **Pixel Shimmering**: Avoid non-integer scaling. 
  - *Mitigation*: Enable "Viewport" stretch mode and ensure the project window size is a multiple of 256.
- **Node Bloom**: Godot performance drops if thousands of nodes are created/deleted simultaneously.
  - *Mitigation*: Use `MultiMeshInstance2D` or `RenderingServer` for bullets. Do NOT use standard `Area2D` for every bullet.
- **Save Bloat**: Storing every dropped loot item in a massive session dictionary can lead to memory issues.
  - *Mitigation*: Cap the number of saved items per chunk or clear items distance > 10 chunks from (0,0).

## Design Pitfalls
- **Legibility in 256x256**: Text must be carefully chosen (pixel fonts only).
  - *Mitigation*: Limit UI text in the gameplay viewport; move information to the high-res "Chassis" sidebar.
- **Bullet Fatigue**: Constant dodging can be exhausting.
  - *Mitigation*: Ensure the "Hub" and "Extraction" phases provide enough breather space relative to the high-intensity world.
- **Rogue-lite Frustration**: Losing legendary gear on World Level 10 can be devastating.
  - *Mitigation*: Ensure the character progression (permanent Hub unlocks) feels meaningful even after a total gear reset.

---
*Last updated: 2026-04-12*

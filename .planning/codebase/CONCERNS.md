# Concerns - 8-bit Open Realms

## Technical Debt
- **WorldManager Complexity**: The logic for swapping 3x3 chunks during high-speed movement is sensitive and can cause frame drops if not optimized.
- **Shader Overhead**: The combination of CRT curvature, scanlines, and chromatic aberration might hit performance on integrated graphics.
- **Bullet Pooling**: Currently using a custom manager, but thousands of bullets might still strain the CPU if collision logic is too complex.

## Potential Bottlenecks
- **Procedural Generation**: Room generation in new chunks occurs on the main thread, potentially causing hitches during traversal.
- **Resource Management**: Large number of unique `.tres` files for loot could increase load times if not bundled correctly.

## UX & Gameplay
- **Viewport Constraints**: The 256x256 space is very tight; bullet hell patterns must be carefully designed to remain fair.
- **HUD Readability**: Analog VU meters are immersive but can be harder to read than digital bars during intense combat.
- **Difficulty Curve**: Procedural scaling based on distance needs fine-tuning to avoid "difficulty spikes" when crossing chunk boundaries.

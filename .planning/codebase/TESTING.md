# Testing - 8-bit Open Realms

## Testing Strategy
- **Manual Playtesting**: Primary method for verifying "feel" and difficulty.
- **Scene-Based Testing**: Isolating specific enemies or room types for behavior verification.
- **Performance Profiling**: Using Godot's built-in profiler to monitor frame times and draw calls.

## Verification Checklist
- [ ] CRT Shaders render correctly on different window sizes.
- [ ] 3x3 Chunk loading is seamless during fast movement.
- [ ] Bullet collision is accurate at high projectile counts.
- [ ] Equipment persistence across extraction/death.
- [ ] VU Meters respond accurately to health/mana changes.

## Automated Verification (Future)
- **GUT (Godot Unit Testing)**: Proposed framework for future unit tests.
- **CI/CD**: Automated export checks via GitHub Actions.

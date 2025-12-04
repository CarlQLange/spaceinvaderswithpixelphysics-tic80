# Space Invaders with Pixel Physics

## Game Concept

Classic space invaders with a twist: when enemies are destroyed, they shatter into individual pixels that have physics. These debris pixels fall, bounce, and accumulate on the ground. The battlefield gradually fills with pixel debris as the wave progresses.

Key mechanics:
- Player ship at bottom, moves left/right, fires upward
- Waves of enemy invaders descending
- Destroyed enemies explode into colored pixel debris
- Debris has gravity, bounces off walls/ground
- Debris pile grows throughout the wave
- Player must avoid debris or it damages them
- Power-ups could include debris vacuum, shield, etc.

## Controls

- Left/Right arrows: Move ship
- A button: Fire
- X button: Pause

## Technical Notes

- Pixel physics system with gravity and collision
- Object pooling for debris (hundreds of particles)
- Debris-debris collision would be expensive - debris only collides with ground/walls
- Ground heightmap to track where debris has accumulated
- Enemy sprites are small (8x8 or 4x4) so debris count is manageable

# Space Invaders with Pixel Physics

## Game Concept

Classic space invaders with a twist: when enemies are destroyed, they shatter into individual pixels that have physics. These debris pixels fall, bounce, and accumulate on the ground. The battlefield gradually fills with pixel debris as the wave progresses.

## Controls

- Left/Right arrows: Move ship
- A button (hold): Charge shot, release to fire
- X button: Pause

## Architecture

### Pixel Size Convention

Everything is built on `PX = 2` - all entities are composed of 2x2 pixel blocks. This keeps visuals chunky and ensures debris matches what you see on screen.

### Entity Pixel System

Both invaders and player ship are defined as arrays of pixel positions:

```livescript
INVADER_PIXELS = [
  {dx: 0, dy: 0, weak: false}, ...  # relative positions + weak spot flag
]
PLAYER_PIXELS = [
  {dx: 1.5, dy: 0}, ...  # relative positions (can be fractional)
]
```

At runtime, entities have a `pixels` array with `{dx, dy, alive}` for each block. When a pixel is destroyed, `alive` becomes false and debris spawns at that exact position.

### Collision System

All collision is AABB (axis-aligned bounding box):
```
if ax + aw > bx and ax < bx + bw
  if ay + ah > by and ay < by + bh
    # collision!
```

Collision checks happen between:
- Bullets ↔ Invader pixels
- Bullets ↔ Player pixels (only when falling, `vy > 0`)
- Bullets ↔ Shield (only when falling)
- Debris ↔ Invader pixels (chain reactions)
- Debris ↔ Player pixels / Shield
- Debris ↔ Ground heightmap

### Bullet Mechanics

- **Charge system**: Hold A to charge (0-45 frames), affects speed and penetration
- **Gravity**: Bullets affected by gravity, weaker shots arc more (`GRAVITY * (1.2 - power)`)
- **Penetration**: Strong shots can punch through multiple pixels (1-4 based on charge)
- **Armor threshold**: Bullets with `power < 0.5` bounce off non-weak pixels
- **Off-screen**: Bullets can fly off top, gravity brings them back (no top despawn)

### Shield System

Three states managed by `shield.state` and `shield.timer`:
- `"ready"`: Shield up, waiting for impact
- `"active"`: Triggered on hit, lasts 2 seconds, reflects bullets at angles
- `"cooldown"`: Down for 5 seconds, ship vulnerable

Shield only interacts with falling projectiles (`vy > 0`). Debris is vaporized, bullets are reflected with angle based on hit position relative to ship center.

### Debris Physics

```livescript
d.vy += GRAVITY      # fall
d.vx *= FRICTION     # slow horizontal
d.x += d.vx
d.y += d.vy
```

- Bounces off walls with `BOUNCE = 0.6` energy retention
- Settles on ground when velocity < threshold
- Ground is a heightmap array `ground[x]` tracking pile height at each x position

### Game States

```
"menu" → "playing" ↔ "paused"
              ↓
       "intermission" (wave clear, 3 sec)
              ↓
         "playing" (next wave)

"playing" → "dying" (8 sec slow-mo) → "gameover" → "menu"
```

### Rendering Layers (draw order)

1. Ground line
2. Debris pile (settled)
3. Active debris
4. Invaders
5. Bullets (+ off-screen markers)
6. Shield effect
7. Player ship
8. Charge meter (when charging)
9. HUD (score, wave, shield bar)

### Key Constants

```livescript
PX = 2                    # pixel block size
GRAVITY = 0.12            # fall acceleration
BOUNCE = 0.6              # energy retained on bounce
FRICTION = 0.98           # horizontal damping
ARMOR_THRESHOLD = 0.5     # min power to damage non-weak pixels
MAX_DEBRIS = 400          # particle cap
SHIELD_ACTIVE_TIME = 120  # 2 seconds
SHIELD_COOLDOWN_TIME = 300 # 5 seconds
INTERMISSION_TIME = 180   # 3 seconds
DEATH_SLOWMO_TIME = 480   # 8 seconds
```

### Future Extension Points

- **Intermission**: `draw-intermission` has overlay ready for upgrade selection UI
- **Invader variety**: Change `INVADER_PIXELS` shape, add new templates
- **Power-ups**: Could spawn as special debris or from destroyed invaders
- **Invader shooting**: Add enemy bullets using same bullet system

# Feature flags
CARDS_ENABLED = false

# Constants
SCREEN_W = 240
SCREEN_H = 136
GROUND_Y = 130
GRAVITY = 0.12
BOUNCE = 0.6
FRICTION = 0.98
MAX_DEBRIS = 400
PX = 2
ARMOR_THRESHOLD = 0.5

SHIELD_ACTIVE_TIME = 120
SHIELD_COOLDOWN_TIME = 300

INTERMISSION_TIME = 180  # 3 seconds
DEATH_SLOWMO_TIME = 336  # ~5.5 seconds

# Card definitions with rarities
# Rarities: common (gray), uncommon (green), rare (blue), epic (purple)
CARDS =
  "efficiency":
    id: "efficiency"
    name: "EFFICIENCY"
    desc: "Cooldowns -33%"
    color: 9
    rarity: "uncommon"
  "piercing":
    id: "piercing"
    name: "PIERCING"
    desc: "Full penetration"
    color: 12
    rarity: "rare"
  "wide-shot":
    id: "wide-shot"
    name: "WIDE SHOT"
    desc: "3-way spread"
    color: 11
    rarity: "uncommon"
  "rapid-fire":
    id: "rapid-fire"
    name: "RAPID FIRE"
    desc: "2x charge speed"
    color: 8
    rarity: "common"

CARD_LIST = ["efficiency", "piercing", "wide-shot", "rapid-fire"]

RARITY_COLORS =
  "common": 6
  "uncommon": 11
  "rare": 12
  "epic": 13

# Invader shape
INVADER_PIXELS = [
  {dx: 0, dy: 0, weak: false}, {dx: 3, dy: 0, weak: false}
  {dx: 1, dy: 1, weak: true}, {dx: 2, dy: 1, weak: true}
  {dx: 0, dy: 2, weak: false}, {dx: 1, dy: 2, weak: false}
  {dx: 2, dy: 2, weak: false}, {dx: 3, dy: 2, weak: false}
  {dx: 0, dy: 3, weak: false}, {dx: 3, dy: 3, weak: false}
]

# Player ship shape
PLAYER_PIXELS = [
  {dx: 1.5, dy: 0}
  {dx: 0.5, dy: 1}, {dx: 1.5, dy: 1}, {dx: 2.5, dy: 1}
  {dx: 0, dy: 2}, {dx: 1, dy: 2}, {dx: 2, dy: 2}, {dx: 3, dy: 2}
]

# Game state
game =
  state: "menu"
  score: 0
  timer: 0
  wave: 1
  state-timer: 0  # Timer for intermission/death states

# Player
player =
  x: 116
  y: 118
  charge: 0
  charging: false
  max-charge: 45
  pixels: []

# Shield
shield =
  state: "ready"
  timer: 0

# Card system
deck = []  # Player's collected cards
card-choices = []  # Current selection options
card-selected = 0  # Currently highlighted choice
cards-to-pick = 1  # How many cards to pick (1 for waves, 2 for start)

# Invaders
invaders = []
invader-dir = 1
invader-speed = 0.2
invader-drop = 0

bullets = []
debris = []
ground = []

init-ground = ->
  ground := [0 for i from 0 to SCREEN_W]

reset-player-pixels = ->
  player.pixels = [{dx: p.dx, dy: p.dy, alive: true} for p in PLAYER_PIXELS]

reset-shield = ->
  shield.state = "ready"
  shield.timer = 0

activate-shield = ->
  if shield.state == "ready"
    shield.state = "active"
    shield.timer = SHIELD_ACTIVE_TIME

update-shield = ->
  if shield.state == "active"
    shield.timer -= 1
    if shield.timer <= 0
      shield.state = "cooldown"
      shield.timer = get-cooldown SHIELD_COOLDOWN_TIME
  else if shield.state == "cooldown"
    shield.timer -= 1
    if shield.timer <= 0
      shield.state = "ready"

shield-up = ->
  shield.state == "ready" or shield.state == "active"

# Card helpers
has-card = (card-id) ->
  card-id in deck

get-cooldown = (base-time) ->
  if has-card "efficiency"
    Math.floor base-time * 0.67
  else
    base-time

get-random-cards = (count) ->
  available = [c for c in CARD_LIST]
  result = []
  for i from 1 to count
    if available.length > 0
      idx = Math.floor Math.random! * available.length
      result.push available[idx]
      available.splice idx, 1
  result

init-deck = ->
  deck := []

start-initial-card-select = ->
  deck := []
  card-choices := get-random-cards 3
  card-selected := 0
  cards-to-pick := 2

add-card-to-deck = (card-id) ->
  if card-id not in deck
    deck.push card-id

make-invader = (x, y, color) ->
  pixels = [{dx: p.dx, dy: p.dy, weak: p.weak, alive: true} for p in INVADER_PIXELS]
  {x, y, pixels, color, alive: true}

spawn-invaders = ->
  invaders := []
  invader-dir := 1
  invader-speed := 0.2 + game.wave * 0.05
  for row from 0 to 2
    for col from 0 to 4
      color = 2 + row
      invaders.push make-invader 30 + col * 38, 15 + row * 18, color

reset-game = ->
  game.score = 0
  game.timer = 0
  game.wave = 1
  game.state-timer = 0
  player.x = 116
  player.charge = 0
  player.charging = false
  reset-player-pixels!
  reset-shield!
  init-deck!
  bullets := []
  debris := []
  init-ground!
  spawn-invaders!

spawn-pixel-debris = (x, y, color) ->
  active-count = [d for d in debris when d.active].length
  if active-count < MAX_DEBRIS
    vx = (Math.random! - 0.5) * 2.5
    vy = (Math.random! - 0.5) * 2 - 0.5
    debris.push {x, y, vx, vy, color, size: PX, active: true}

explode-invader = (inv) ->
  for pix in inv.pixels when pix.alive
    px = inv.x + pix.dx * PX
    py = inv.y + pix.dy * PX
    spawn-pixel-debris px, py, inv.color
    pix.alive = false
  inv.alive = false
  game.score += 100

fire-bullet = ->
  power = player.charge / player.max-charge
  speed = 1.5 + power * 3.5
  base-penetration = Math.floor power * 3 + 1

  # Wide shot fires 3 bullets
  if has-card "wide-shot"
    for spread in [-0.8, 0, 0.8]
      bullets.push do
        x: player.x + 3
        y: player.y - 2
        vx: spread
        vy: -speed
        power: Math.max 0.3, power
        penetration: base-penetration
        active: true
  else
    bullets.push do
      x: player.x + 3
      y: player.y - 2
      vx: 0
      vy: -speed
      power: Math.max 0.3, power
      penetration: base-penetration
      active: true

  player.charge = 0
  player.charging = false

update-player = ->
  if btn 2
    player.x = Math.max 0, player.x - 2
  if btn 3
    player.x = Math.min SCREEN_W - 8, player.x + 2

  # Charge speed (rapid fire doubles it)
  charge-speed = if has-card "rapid-fire" then 2 else 1

  if btn 4
    player.charging = true
    player.charge = Math.min player.max-charge, player.charge + charge-speed
  else if player.charging
    fire-bullet!

update-invaders = ->
  hit-edge = false
  for inv in invaders when inv.alive
    if invader-dir > 0 and inv.x >= SCREEN_W - 16 then hit-edge = true
    if invader-dir < 0 and inv.x <= 8 then hit-edge = true

  if hit-edge
    invader-dir := -invader-dir
    invader-drop := 6

  for inv in invaders when inv.alive
    inv.x += invader-speed * invader-dir
    if invader-drop > 0 then inv.y += 1

  if invader-drop > 0
    invader-drop := invader-drop - 1

  for inv in invaders when inv.alive
    if inv.y >= player.y - 8
      start-death!

bounce-bullet = (bullet) ->
  bullet.vy = -bullet.vy * 0.6
  bullet.vx += (Math.random! - 0.5) * 0.5
  bullet.power *= 0.7

reflect-bullet-shield = (bullet, hit-x) ->
  ship-center = player.x + 4
  offset = hit-x - ship-center
  angle-factor = offset / 8
  bullet.vx = angle-factor * 3 + (Math.random! - 0.5) * 0.5
  bullet.vy = -Math.abs(bullet.vy) * 0.8
  bullet.power *= 0.8

update-bullets = ->
  for bullet in bullets when bullet.active
    bullet-gravity = GRAVITY * (1.2 - bullet.power)
    bullet.vy += bullet-gravity
    bullet.x += bullet.vx
    bullet.y += bullet.vy

    if bullet.y > GROUND_Y or bullet.x < 0 or bullet.x > SCREEN_W
      bullet.active = false

    bx = bullet.x
    by = bullet.y
    for inv in invaders when inv.alive and bullet.active
      for pix in inv.pixels when pix.alive and bullet.active
        px = inv.x + pix.dx * PX
        py = inv.y + pix.dy * PX
        if bx + PX > px and bx < px + PX
          if by + PX > py and by < py + PX
            if pix.weak
              explode-invader inv
            else if bullet.power < ARMOR_THRESHOLD
              bounce-bullet bullet
            else
              pix.alive = false
              spawn-pixel-debris px, py, inv.color
              # Piercing rounds don't lose penetration
              if not has-card "piercing"
                bullet.penetration -= 1
                if bullet.penetration <= 0 then bullet.active = false
              alive-pixels = [p for p in inv.pixels when p.alive]
              if alive-pixels.length == 0
                inv.alive = false
                game.score += 100

    # Player/shield collision (falling bullets only)
    ship-left = player.x - 2
    ship-right = player.x + 10
    ship-top = player.y - 4
    ship-bottom = player.y + 8

    if bx + PX > ship-left and bx < ship-right
      if by + PX > ship-top and by < ship-bottom
        if shield-up! and bullet.vy > 0
          activate-shield!
          reflect-bullet-shield bullet, bx
        else if not shield-up!
          for pix in player.pixels when pix.alive and bullet.active
            px = player.x + pix.dx * PX
            py = player.y + pix.dy * PX
            if bx + PX > px and bx < px + PX
              if by + PX > py and by < py + PX
                pix.alive = false
                spawn-pixel-debris px, py, 6
                bullet.active = false

update-debris = ->
  for d in debris when d.active
    d.vy += GRAVITY
    d.vx *= FRICTION
    d.x += d.vx
    d.y += d.vy

    if d.x < 0
      d.x = 0
      d.vx = -d.vx * BOUNCE
    if d.x >= SCREEN_W - d.size
      d.x = SCREEN_W - d.size
      d.vx = -d.vx * BOUNCE

    for inv in invaders when inv.alive
      for pix in inv.pixels when pix.alive
        px = inv.x + pix.dx * PX
        py = inv.y + pix.dy * PX
        if d.x + d.size > px and d.x < px + PX
          if d.y + d.size > py and d.y < py + PX
            d.active = false
            if pix.weak
              explode-invader inv
            else
              pix.alive = false
              spawn-pixel-debris px, py, inv.color
              alive-pixels = [p for p in inv.pixels when p.alive]
              if alive-pixels.length == 0
                inv.alive = false
                game.score += 100

    if d.active
      gx = Math.floor d.x
      gx = Math.max 0, Math.min SCREEN_W - 1, gx
      ground-level = GROUND_Y - ground[gx] - d.size
      if d.y >= ground-level
        if Math.abs(d.vy) < 0.5 and Math.abs(d.vx) < 0.1
          d.active = false
          for i from 0 to d.size - 1
            gxi = Math.min SCREEN_W - 1, gx + i
            ground[gxi] = ground[gxi] + d.size
        else
          d.y = ground-level
          d.vy = -d.vy * BOUNCE
          d.vx *= 0.8

check-debris-player = ->
  for d in debris when d.active
    ship-left = player.x - 2
    ship-right = player.x + 10
    ship-top = player.y - 4
    ship-bottom = player.y + 8

    if d.x + d.size > ship-left and d.x < ship-right
      if d.y + d.size > ship-top and d.y < ship-bottom
        if shield-up!
          activate-shield!
          d.active = false
        else
          for pix in player.pixels when pix.alive
            px = player.x + pix.dx * PX
            py = player.y + pix.dy * PX
            if d.x + d.size > px and d.x < px + PX
              if d.y + d.size > py and d.y < py + PX
                d.active = false
                pix.alive = false
                spawn-pixel-debris px, py, 6

  if not shield-up!
    alive-pixels = [p for p in player.pixels when p.alive]
    if alive-pixels.length == 0
      start-death!

start-death = ->
  game.state = "dying"
  game.state-timer = DEATH_SLOWMO_TIME

check-wave = ->
  alive-count = [inv for inv in invaders when inv.alive].length
  if alive-count == 0
    game.state = "intermission"
    if CARDS_ENABLED
      start-card-selection!
    else
      game.state-timer = 120  # 2 sec pause before next wave

start-next-wave = ->
  game.wave += 1
  spawn-invaders!
  reset-player-pixels!
  reset-shield!
  game.state = "playing"

# Main loop
export TIC = ->
  game.timer += 1

  switch game.state
  | "menu" =>
    update-menu!
    draw-menu!
  | "card-select" =>
    update-card-select!
    draw-card-select!
  | "playing" =>
    update-game!
    draw-game!
  | "paused" =>
    draw-game!
    draw-pause!
  | "intermission" =>
    update-intermission!
    draw-intermission!
  | "dying" =>
    update-dying!
    draw-dying!
  | "gameover" =>
    update-gameover!
    draw-gameover!

update-menu = ->
  if btnp 4
    reset-game!
    if CARDS_ENABLED
      start-initial-card-select!
      game.state = "card-select"
    else
      game.state = "playing"

draw-menu = ->
  cls 0
  print "PIXEL INVADERS", 75, 50, 12
  print "A to start", 90, 80, 6

update-card-select = ->
  if btnp 2  # Left
    card-selected := Math.max 0, card-selected - 1
  if btnp 3  # Right
    card-selected := Math.min card-choices.length - 1, card-selected + 1
  if btnp 4  # A to select
    chosen = card-choices[card-selected]
    if chosen not in deck
      add-card-to-deck chosen
      cards-to-pick := cards-to-pick - 1
      if cards-to-pick <= 0
        game.state = "playing"

draw-card-select = ->
  cls 0

  print "BUILD YOUR LOADOUT", 70, 15, 12
  print "Pick #{cards-to-pick} card#{if cards-to-pick > 1 then 's' else ''}", 95, 28, 6

  # Draw card choices
  card-w = 60
  card-h = 50
  total-w = card-choices.length * card-w + (card-choices.length - 1) * 10
  start-x = (SCREEN_W - total-w) / 2

  for card-id, i in card-choices
    card = CARDS[card-id]
    if not card then continue
    cx = start-x + i * (card-w + 10)
    cy = 45
    is-selected = i == card-selected
    is-picked = card-id in deck

    # Card background
    if is-picked
      rect cx, cy, card-w, card-h, 1
      rectb cx, cy, card-w, card-h, 6
    else
      rect cx, cy, card-w, card-h, if is-selected then 1 else 0
      rectb cx, cy, card-w, card-h, if is-selected then card.color else 5

    # Card content
    name-color = if is-picked then 6 else card.color
    print card.name, cx + 3, cy + 5, name-color
    desc-color = if is-picked then 5 else (if is-selected then 15 else 6)
    print card.desc, cx + 3, cy + 20, desc-color

    # Checkmark if picked
    if is-picked
      print "OK", cx + card-w - 15, cy + card-h - 12, 11

  # Already picked cards
  if deck.length > 0
    print "Selected:", 2, SCREEN_H - 20, 6
    for card-id, i in deck
      card = CARDS[card-id]
      if card
        print card.name, 2 + i * 65, SCREEN_H - 10, card.color

  # Hint
  print "<A> Select", 95, SCREEN_H - 8, 6

update-game = ->
  update-player!
  update-shield!
  update-invaders!
  update-bullets!
  update-debris!
  check-debris-player!
  check-wave!
  if btnp 6 then game.state = "paused"

start-card-selection = ->
  # Get 2 cards that player doesn't have yet
  available = [c for c in CARD_LIST when c not in deck]
  if available.length == 0
    # Player has all cards, skip selection
    card-choices := []
    game.state-timer = 60
  else if available.length == 1
    card-choices := [available[0]]
  else
    card-choices := get-random-cards-from available, 2
  card-selected := 0
  cards-to-pick := 1

get-random-cards-from = (list, count) ->
  available = [c for c in list]
  result = []
  for i from 1 to count
    if available.length > 0
      idx = Math.floor Math.random! * available.length
      result.push available[idx]
      available.splice idx, 1
  result

update-intermission = ->
  update-debris!  # Let debris settle

  if CARDS_ENABLED
    # Card selection input
    if card-choices.length > 0 and cards-to-pick > 0
      if btnp 2  # Left
        card-selected := Math.max 0, card-selected - 1
      if btnp 3  # Right
        card-selected := Math.min card-choices.length - 1, card-selected + 1
      if btnp 4  # A to select
        chosen = card-choices[card-selected]
        if chosen not in deck
          add-card-to-deck chosen
          cards-to-pick := cards-to-pick - 1
          if cards-to-pick <= 0
            card-choices := []
            game.state-timer = 60  # Brief pause before next wave
    else
      game.state-timer -= 1
      if game.state-timer <= 0
        start-next-wave!
  else
    game.state-timer -= 1
    if game.state-timer <= 0
      start-next-wave!

draw-intermission = ->
  draw-game-world!

  if CARDS_ENABLED and card-choices.length > 0 and cards-to-pick > 0
    # Card selection UI
    rect 30, 35, 180, 70, 0
    rectb 30, 35, 180, 70, 12

    print "WAVE #{game.wave} CLEAR", 80, 40, 12
    print "Choose a card:", 80, 52, 6

    # Draw card choices
    for card-id, i in card-choices
      card = CARDS[card-id]
      if not card then continue
      cx = 55 + i * 70
      cy = 65
      is-selected = i == card-selected

      # Card background
      rect cx, cy, 60, 30, if is-selected then 1 else 0
      rectb cx, cy, 60, 30, if is-selected then card.color else 5

      # Card content
      print card.name, cx + 3, cy + 4, card.color
      print card.desc, cx + 3, cy + 16, if is-selected then 15 else 6

    # Selection hint
    print "<A> Select", 90, 95, 6
  else
    # Waiting to start
    rect 70, 55, 100, 26, 0
    rectb 70, 55, 100, 26, 12
    print "WAVE #{game.wave} CLEAR", 80, 62, 12
    print "Get ready...", 88, 72, 6

update-dying = ->
  game.state-timer -= 1
  # Slow-mo: only update physics every 8 frames
  if game.timer % 8 == 0
    update-debris!
    update-bullets!
  if game.state-timer <= 0
    game.state = "gameover"

draw-dying = ->
  draw-game-world!
  # Show GAME OVER immediately
  print "GAME OVER", 90, 60, 2
  # Fade effect - draw translucent overlay that gets darker
  progress = 1 - (game.state-timer / DEATH_SLOWMO_TIME)
  if progress > 0.7
    # Darken edges
    for i from 0 to 10
      if Math.random! < progress - 0.5
        rect 0, i * 14, SCREEN_W, 2, 0
        rect 0, SCREEN_H - i * 14, SCREEN_W, 2, 0

draw-game = ->
  draw-game-world!
  draw-hud!

draw-game-world = ->
  cls 0

  # Ground
  line 0, GROUND_Y, SCREEN_W, GROUND_Y, 1

  # Debris pile
  for x from 0 to SCREEN_W - 1
    h = ground[x]
    if h > 0 then rect x, GROUND_Y - h, 1, h, 8

  # Active debris
  for d in debris when d.active
    rect Math.floor(d.x), Math.floor(d.y), d.size, d.size, d.color

  # Invaders
  for inv in invaders when inv.alive
    for pix in inv.pixels when pix.alive
      px = inv.x + pix.dx * PX
      py = inv.y + pix.dy * PX
      c = if pix.weak then inv.color + 8 else inv.color
      rect px, py, PX, PX, c

  # Bullets
  for bullet in bullets when bullet.active
    if bullet.y < 0
      bx = Math.floor bullet.x
      dist = Math.min 100, Math.abs bullet.y
      size = Math.max 1, Math.floor 6 - (dist / 100) * 5
      col = if dist < 30 then 12 else 13
      if bullet.vy > 0
        tri bx - size, 0, bx + PX + size, 0, bx + 1, size * 2, col
      else
        trib bx - size, 0, bx + PX + size, 0, bx + 1, size * 2, col
    else
      rect bullet.x, bullet.y, PX, PX, 12

  # Shield
  draw-shield!

  # Player ship
  for pix in player.pixels when pix.alive
    px = player.x + pix.dx * PX
    py = player.y + pix.dy * PX
    rect px, py, PX, PX, 11

  # Charge meter (only when charging)
  if player.charging
    meter-w = Math.floor (player.charge / player.max-charge) * 16
    rect player.x - 4, player.y + 8, 16, 2, 1
    rect player.x - 4, player.y + 8, meter-w, 2, 12

draw-hud = ->
  # Minimal HUD - score top left, small shield bar top right
  print "#{game.score}", 2, 2, 15

  # Wave indicator - small
  print "W#{game.wave}", 110, 2, 6

  # Shield bar only (no text)
  bar-x = 200
  bar-y = 2
  bar-w = 36
  bar-h = 3

  if shield.state == "ready"
    rect bar-x, bar-y, bar-w, bar-h, 9
  else if shield.state == "active"
    progress = shield.timer / SHIELD_ACTIVE_TIME
    rect bar-x, bar-y, bar-w, bar-h, 1
    rect bar-x, bar-y, Math.floor(bar-w * progress), bar-h, 10
  else
    progress = 1 - (shield.timer / (get-cooldown SHIELD_COOLDOWN_TIME))
    rect bar-x, bar-y, bar-w, bar-h, 1
    rect bar-x, bar-y, Math.floor(bar-w * progress), bar-h, 2

  # Deck indicators (bottom left)
  for card-id, i in deck
    card = CARDS[card-id]
    if card
      x = 2 + i * 6
      rect x, SCREEN_H - 6, 5, 5, card.color
      rectb x, SCREEN_H - 6, 5, 5, 15

draw-shield = ->
  cx = player.x + 4
  cy = player.y + 2

  if shield.state == "ready"
    pulse = Math.sin(game.timer * 0.1) * 0.5 + 0.5
    if pulse > 0.3 then ellib cx, cy, 8, 6, 9
  else if shield.state == "active"
    pulse = Math.sin(game.timer * 0.3) * 0.5 + 0.5
    ellib cx, cy, 10, 7, 13
    if pulse > 0.2
      elli cx, cy, 8, 6, 10
    else
      elli cx, cy, 8, 6, 9
    if game.timer % 4 < 2
      pix cx - 6 + (game.timer % 12), cy - 4, 12
      pix cx + 4 - (game.timer % 10), cy + 3, 12
  else if shield.state == "cooldown"
    progress = 1 - (shield.timer / SHIELD_COOLDOWN_TIME)
    if progress > 0.8 and game.timer % 10 < 5
      ellib cx, cy, 8, 6, 1
    else if game.timer % 30 < 3
      ellib cx, cy, 6, 5, 1

draw-pause = ->
  rect 90, 58, 60, 20, 0
  rectb 90, 58, 60, 20, 15
  print "PAUSED", 102, 65, 15
  if btnp 6 then game.state = "playing"

update-gameover = ->
  if btnp 4 then game.state = "menu"

draw-gameover = ->
  cls 0
  print "GAME OVER", 90, 50, 2
  print "#{game.score}", 108, 70, 12
  print "A to retry", 90, 100, 6

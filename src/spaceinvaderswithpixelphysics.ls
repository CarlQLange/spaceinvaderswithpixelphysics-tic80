# Game state
game =
  state: "menu"  # menu, playing, paused, gameover
  score: 0
  timer: 0

# Main loop
export TIC = ->
  game.timer += 1

  switch game.state
  | "menu" =>
    update-menu!
    draw-menu!

  | "playing" =>
    update-game!
    draw-game!

  | "paused" =>
    draw-game!
    draw-pause!

  | "gameover" =>
    update-gameover!
    draw-gameover!

# Menu state
update-menu = ->
  if btnp 4  # A button
    game.state = "playing"
    game.score = 0
    game.timer = 0

draw-menu = ->
  cls 0
  print "Spaceinvaderswithpixelphysics", 80, 60, 12
  print "Press A to start", 70, 75, 15

# Game state
update-game = ->
  # TODO: Game logic here
  if btnp 6  # X button (pause)
    game.state = "paused"

draw-game = ->
  cls 0
  # TODO: Game rendering here
  print "Playing...", 10, 10, 15
  print "Score: #{game.score}", 10, 20, 12

# Pause state
draw-pause = ->
  print "PAUSED", 100, 60, 15
  print "Press X to resume", 70, 75, 13
  if btnp 6
    game.state = "playing"

# Game over state
update-gameover = ->
  if btnp 4  # A button
    game.state = "menu"

draw-gameover = ->
  cls 0
  print "GAME OVER", 90, 60, 2
  print "Score: #{game.score}", 85, 75, 12
  print "Press A for menu", 70, 90, 15

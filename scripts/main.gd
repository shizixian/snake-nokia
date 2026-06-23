extends Control

# Nokia 3310 color palette
const BG_COLOR = Color("9BBC0F")
const SNAKE_COLOR = Color("435506")
const FOOD_COLOR = Color("5B7D0A")
const BONUS_COLOR = Color("E01010")       # bright red bonus
const BORDER_COLOR = Color("2D3700")
const TEXT_COLOR = Color("2D3700")

# Grid settings
const CELL = 38
const COLS = 22
const ROWS = 24

# Game area origin
var game_x: int
var game_y: int

# Snake
var snake: Array = []
var direction = Vector2i(1, 0)
var next_direction = Vector2i(1, 0)
var food_pos = Vector2i.ZERO
var score: int = 0
var high_score: int = 0
var game_over: bool = false
var game_started: bool = false

# Bonus food — spawns every 6 regular foods eaten
var food_eaten: int = 0
var bonus_pos = Vector2i(-1, -1)
var bonus_active: bool = false
var bonus_timer: float = 0.0
const BONUS_DURATION = 10.0  # seconds before bonus disappears
const BONUS_SCORE = 5
const BONUS_INTERVAL = 6     # spawn every N regular foods

# Timer
var move_timer: float = 0.0
var move_interval: float = 0.15

func _ready():
	game_x = (size.x - COLS * CELL) / 2
	game_y = (size.y - ROWS * CELL) / 2 + 34
	spawn_food()
	reset_snake()

# ── Input ──

func _input(event: InputEvent):
	if event is InputEventKey and event.pressed:
		_handle_key(event.keycode)

func _handle_key(keycode: Key):
	if game_over:
		if keycode == KEY_ENTER or keycode == KEY_SPACE or keycode == KEY_KP_ENTER:
			if score > high_score:
				high_score = score
			reset_snake()
		return

	if not game_started:
		if keycode == KEY_UP or keycode == KEY_W:
			if direction != Vector2i(0, 1):
				next_direction = Vector2i(0, -1)
			game_started = true
		elif keycode == KEY_DOWN or keycode == KEY_S:
			if direction != Vector2i(0, -1):
				next_direction = Vector2i(0, 1)
			game_started = true
		elif keycode == KEY_LEFT or keycode == KEY_A:
			if direction != Vector2i(1, 0):
				next_direction = Vector2i(-1, 0)
			game_started = true
		elif keycode == KEY_RIGHT or keycode == KEY_D:
			if direction != Vector2i(1, 0):
				next_direction = Vector2i(1, 0)
			game_started = true
		return

	if keycode == KEY_UP or keycode == KEY_W:
		if direction != Vector2i(0, 1):
			next_direction = Vector2i(0, -1)
	elif keycode == KEY_DOWN or keycode == KEY_S:
		if direction != Vector2i(0, -1):
			next_direction = Vector2i(0, 1)
	elif keycode == KEY_LEFT or keycode == KEY_A:
		if direction != Vector2i(1, 0):
			next_direction = Vector2i(-1, 0)
	elif keycode == KEY_RIGHT or keycode == KEY_D:
		if direction != Vector2i(-1, 0):
			next_direction = Vector2i(1, 0)

func reset_snake():
	snake.clear()
	var sx = COLS / 2
	var sy = ROWS / 2
	snake.append(Vector2i(sx, sy))
	snake.append(Vector2i(sx - 1, sy))
	snake.append(Vector2i(sx - 2, sy))
	direction = Vector2i(1, 0)
	next_direction = Vector2i(1, 0)
	score = 0
	food_eaten = 0
	bonus_active = false
	bonus_timer = 0.0
	bonus_pos = Vector2i(-1, -1)
	game_over = false
	game_started = false
	move_timer = 0.0
	spawn_food()

func spawn_food():
	var occupied = snake.duplicate()
	if bonus_active:
		occupied.append(bonus_pos)
	var free_cells = []
	for x in range(COLS):
		for y in range(ROWS):
			var pos = Vector2i(x, y)
			if pos not in occupied:
				free_cells.append(pos)
	if free_cells.is_empty():
		return
	food_pos = free_cells[randi() % free_cells.size()]

func spawn_bonus():
	var occupied = snake.duplicate()
	occupied.append(food_pos)
	var free_cells = []
	for x in range(COLS):
		for y in range(ROWS):
			var pos = Vector2i(x, y)
			if pos not in occupied:
				free_cells.append(pos)
	if free_cells.is_empty():
		return
	bonus_pos = free_cells[randi() % free_cells.size()]
	bonus_active = true
	bonus_timer = BONUS_DURATION

# ── Game loop ──

func _process(delta):
	if game_started and not game_over:
		move_timer += delta
		if move_timer >= move_interval:
			move_timer -= move_interval
			tick()
		# Bonus countdown
		if bonus_active:
			bonus_timer -= delta
			if bonus_timer <= 0.0:
				bonus_active = false
	queue_redraw()

func tick():
	direction = next_direction
	var new_head = snake[0] + direction

	if new_head.x < 0 or new_head.x >= COLS or new_head.y < 0 or new_head.y >= ROWS:
		die()
		return

	if new_head in snake:
		die()
		return

	snake.insert(0, new_head)

	# Check bonus food first
	if bonus_active and new_head == bonus_pos:
		score += BONUS_SCORE
		bonus_active = false
		bonus_timer = 0.0
		# Don't pop tail — bonus food makes you grow too
		# But also count it toward the bonus interval
		food_eaten += 1
		if food_eaten >= BONUS_INTERVAL:
			food_eaten = 0
			spawn_bonus()
	# Check regular food
	elif new_head == food_pos:
		score += 1
		food_eaten += 1
		move_interval = max(0.05, 0.15 - score * 0.003)
		if food_eaten >= BONUS_INTERVAL:
			food_eaten = 0
			spawn_bonus()
		spawn_food()
	else:
		snake.pop_back()

func die():
	game_over = true
	if score > high_score:
		high_score = score

# ── Drawing ──

func _draw():
	var fm = 12
	var top_bar = 56
	var total_w = COLS * CELL + fm * 2
	var total_h = ROWS * CELL + fm * 2 + top_bar
	var fx = game_x - fm
	var fy = game_y - top_bar - fm

	# Phone body
	draw_rect(Rect2(fx, fy, total_w, total_h), Color("1A1A1A"), true)
	draw_rect(Rect2(fx, fy, total_w, total_h), BORDER_COLOR, false, 3.0)

	# Screen background
	var sr = Rect2(game_x, game_y, COLS * CELL, ROWS * CELL)
	draw_rect(sr, BG_COLOR, true)
	draw_rect(sr, BORDER_COLOR, false, 2.0)

	# Subtle grid
	var ga = 0.12
	for x in range(COLS + 1):
		var lx = game_x + x * CELL
		draw_line(Vector2(lx, game_y), Vector2(lx, game_y + ROWS * CELL), Color(0, 0, 0, ga))
	for y in range(ROWS + 1):
		var ly = game_y + y * CELL
		draw_line(Vector2(game_x, ly), Vector2(game_x + COLS * CELL, ly), Color(0, 0, 0, ga))

	# Food (blinking)
	if not game_over:
		var t = fmod(Time.get_ticks_msec() / 1000.0, 0.6)
		if t < 0.45:
			draw_food()
	else:
		draw_food()

	# Bonus food — blinks fast when about to expire
	if bonus_active:
		var show = true
		if bonus_timer < 2.0:
			show = fmod(Time.get_ticks_msec() / 1000.0, 0.3) < 0.2
		draw_bonus_food() if show else null

	# Snake
	draw_snake()

	# ── Scoreboard (top panel) ──
	var font = get_theme_default_font()
	if font:
		# Scoreboard background panel
		var sb_margin = 4
		var sb_rect = Rect2(game_x + sb_margin, game_y - top_bar + 16, COLS * CELL - sb_margin * 2, top_bar - 24)
		draw_rect(sb_rect, Color(0, 0, 0, 0.08), true)
		draw_rect(sb_rect, Color(0, 0, 0, 0.2), false, 1.0)

		var center_x = game_x + COLS * CELL / 2

		# Title "NOKIA SNAKE" at the very top
		var title = "NOKIA SNAKE"
		var ts = 11
		var tw = font.get_string_size(title, HORIZONTAL_ALIGNMENT_CENTER, -1, ts)
		draw_string(font, Vector2(fx + total_w / 2 - tw.x / 2, fy + 16), title,
			HORIZONTAL_ALIGNMENT_LEFT, -1, ts, Color("8A9E2B"))

		# Score — large and centered
		var ss = 16
		var score_text = "SCORE  %d" % score
		var sw = font.get_string_size(score_text, HORIZONTAL_ALIGNMENT_CENTER, -1, ss)
		draw_string(font, Vector2(center_x - sw.x / 2, sb_rect.position.y + 4), score_text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, ss, TEXT_COLOR)

		# High score — small, below score
		if high_score > 0:
			var hs = 10
			var hi_text = "HI  %d" % high_score
			var hw = font.get_string_size(hi_text, HORIZONTAL_ALIGNMENT_CENTER, -1, hs)
			draw_string(font, Vector2(center_x - hw.x / 2, sb_rect.position.y + 24), hi_text,
				HORIZONTAL_ALIGNMENT_LEFT, -1, hs, Color("5A6E00"))

		# Bonus progress dots (show how close to next bonus)
		var dot_size = 5
		var dot_spacing = 9
		var dot_y = sb_rect.position.y + sb_rect.size.y - dot_size - 2
		var dots_start_x = game_x + 10
		for i in range(BONUS_INTERVAL):
			var dx = dots_start_x + i * dot_spacing
			if i < food_eaten:
				# Filled dot — already earned toward next bonus
				draw_rect(Rect2(dx, dot_y, dot_size, dot_size), BONUS_COLOR, true)
			else:
				# Empty dot
				draw_rect(Rect2(dx, dot_y, dot_size, dot_size), Color(0, 0, 0, 0.2), false, 1.0)

		# Bonus label
		var bl = "NEXT +%d" % BONUS_SCORE
		var bls = 8
		draw_string(font, Vector2(dots_start_x + BONUS_INTERVAL * dot_spacing + 4, dot_y - 1), bl,
			HORIZONTAL_ALIGNMENT_LEFT, -1, bls, Color("6A0000"))

	# ── Overlays ──
	if game_over:
		if font:
			var go = "GAME OVER"
			var gs = 18
			var gw = font.get_string_size(go, HORIZONTAL_ALIGNMENT_CENTER, -1, gs)
			var ty = game_y + ROWS * CELL / 2 - 14
			draw_rect(Rect2(game_x + COLS * CELL / 2 - gw.x / 2 - 22, ty - 6, gw.x + 44, 34),
				Color(0, 0, 0, 0.75), true)
			draw_string(font, Vector2(game_x + COLS * CELL / 2 - gw.x / 2, ty + 18), go,
				HORIZONTAL_ALIGNMENT_LEFT, -1, gs, Color("C7CF00"))
			var rt = "PRESS ENTER"
			var rs = 11
			var rw = font.get_string_size(rt, HORIZONTAL_ALIGNMENT_CENTER, -1, rs)
			draw_string(font, Vector2(game_x + COLS * CELL / 2 - rw.x / 2, ty + 44), rt,
				HORIZONTAL_ALIGNMENT_LEFT, -1, rs, Color("8A9E2B"))
	elif not game_started:
		if font:
			var hint = "PRESS ARROW KEYS TO START"
			var hs = 10
			var hw = font.get_string_size(hint, HORIZONTAL_ALIGNMENT_CENTER, -1, hs)
			draw_string(font, Vector2(game_x + COLS * CELL / 2 - hw.x / 2, game_y + ROWS * CELL / 2 - 4), hint,
				HORIZONTAL_ALIGNMENT_LEFT, -1, hs, Color(0, 0, 0, 0.35))

func draw_snake():
	var sc = SNAKE_COLOR
	var bg = BG_COLOR
	for i in range(snake.size()):
		var seg = snake[i]
		var sx = game_x + seg.x * CELL
		var sy = game_y + seg.y * CELL
		var pad = 3
		if i == 0:
			draw_rect(Rect2(sx + pad, sy + pad, CELL - pad * 2, CELL - pad * 2), sc, true)
			var es = 4
			var cx = sx + CELL / 2
			var cy = sy + CELL / 2
			match direction:
				Vector2i(1, 0):
					draw_rect(Rect2(cx + 7, cy - 7, es, es), bg, true)
					draw_rect(Rect2(cx + 7, cy + 3, es, es), bg, true)
				Vector2i(-1, 0):
					draw_rect(Rect2(cx - 11, cy - 7, es, es), bg, true)
					draw_rect(Rect2(cx - 11, cy + 3, es, es), bg, true)
				Vector2i(0, -1):
					draw_rect(Rect2(cx - 7, cy - 11, es, es), bg, true)
					draw_rect(Rect2(cx + 3, cy - 11, es, es), bg, true)
				Vector2i(0, 1):
					draw_rect(Rect2(cx - 7, cy + 7, es, es), bg, true)
					draw_rect(Rect2(cx + 3, cy + 7, es, es), bg, true)
		elif i == snake.size() - 1:
			draw_rect(Rect2(sx + 5, sy + 5, CELL - 10, CELL - 10), sc, true)
		else:
			draw_rect(Rect2(sx + pad, sy + pad, CELL - pad * 2, CELL - pad * 2), sc, true)

func draw_food():
	var cx = game_x + food_pos.x * CELL + CELL / 2
	var cy = game_y + food_pos.y * CELL + CELL / 2
	var r = CELL * 0.36
	var points = PackedVector2Array([
		Vector2(cx, cy - r),
		Vector2(cx + r, cy),
		Vector2(cx, cy + r),
		Vector2(cx - r, cy),
	])
	draw_colored_polygon(points, FOOD_COLOR)

func draw_bonus_food():
	var cx = game_x + bonus_pos.x * CELL + CELL / 2
	var cy = game_y + bonus_pos.y * CELL + CELL / 2
	# Larger — almost fills the cell
	var r = CELL * 0.44
	# Draw a circle-ish shape (octagon for retro feel)
	var n = 8
	var points = PackedVector2Array()
	for i in range(n):
		var angle = TAU * i / n - TAU / 16
		points.append(Vector2(cx + cos(angle) * r, cy + sin(angle) * r))
	draw_colored_polygon(points, BONUS_COLOR)
	# Inner highlight for visibility
	var r2 = r * 0.55
	var points2 = PackedVector2Array()
	for i in range(n):
		var angle = TAU * i / n - TAU / 16
		points2.append(Vector2(cx + cos(angle) * r2, cy + sin(angle) * r2))
	draw_colored_polygon(points2, Color("FF4040"))

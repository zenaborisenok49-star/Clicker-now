extends Node2D

# --- Настройки ---
const PADDLE_WIDTH := 120.0
const PADDLE_HEIGHT := 20.0
const PADDLE_Y_OFFSET := 50.0
const PADDLE_SPEED := 600.0

const BALL_RADIUS := 10.0
const BALL_SPEED := 350.0

const BRICK_ROWS := 5
const BRICK_COLS := 10
const BRICK_WIDTH := 80.0
const BRICK_HEIGHT := 30.0
const BRICK_GAP := 5.0

# --- Состояние ---
var viewport_size: Vector2 = Vector2(1152, 648)
var paddle_x: float = 0.0
var ball_pos: Vector2
var ball_velocity: Vector2
var bricks: Array = []   # [{rect: Rect2, alive: bool, row: int}]
var score := 0
var lives := 3
var game_over := false
var won := false


func _ready() -> void:
	var w = ProjectSettings.get_setting("display/window/size/viewport_width")
	var h = ProjectSettings.get_setting("display/window/size/viewport_height")
	if w != null and h != null and w > 0 and h > 0:
		viewport_size = Vector2(w, h)
	
	paddle_x = viewport_size.x / 2.0
	reset_ball()
	create_bricks()
	queue_redraw()


func reset_ball() -> void:
	ball_pos = Vector2(
		paddle_x,
		viewport_size.y - PADDLE_Y_OFFSET - PADDLE_HEIGHT / 2.0 - BALL_RADIUS - 1.0
	)
	var angle := randf_range(-PI * 0.75, -PI * 0.25)
	ball_velocity = Vector2(cos(angle), sin(angle)) * BALL_SPEED


func create_bricks() -> void:
	bricks.clear()
	var total_w := BRICK_COLS * BRICK_WIDTH + (BRICK_COLS - 1) * BRICK_GAP
	var start_x := (viewport_size.x - total_w) / 2.0
	for row in range(BRICK_ROWS):
		for col in range(BRICK_COLS):
			var x := start_x + col * (BRICK_WIDTH + BRICK_GAP)
			var y := 60.0 + row * (BRICK_HEIGHT + BRICK_GAP)
			bricks.append({
				"rect": Rect2(x, y, BRICK_WIDTH, BRICK_HEIGHT),
				"alive": true,
				"row": row,
			})


func _process(delta: float) -> void:
	if game_over:
		queue_redraw()
		return

	# --- Управление платформой ---
	var move := 0.0
	if Input.is_action_pressed("ui_left") or Input.is_key_pressed(KEY_A):
		move -= 1.0
	if Input.is_action_pressed("ui_right") or Input.is_key_pressed(KEY_D):
		move += 1.0
	paddle_x += move * PADDLE_SPEED * delta
	paddle_x = clamp(paddle_x, PADDLE_WIDTH / 2.0, viewport_size.x - PADDLE_WIDTH / 2.0)

	# --- Подшаги для надёжной коллизии ---
	var steps := 6
	var sub_delta := delta / float(steps)
	for _i in range(steps):
		move_ball(sub_delta)
		if game_over:
			break

	queue_redraw()


func move_ball(delta: float) -> void:
	ball_pos += ball_velocity * delta

	# Стены
	if ball_pos.x - BALL_RADIUS < 0.0:
		ball_pos.x = BALL_RADIUS
		ball_velocity.x = abs(ball_velocity.x)
	if ball_pos.x + BALL_RADIUS > viewport_size.x:
		ball_pos.x = viewport_size.x - BALL_RADIUS
		ball_velocity.x = -abs(ball_velocity.x)
	if ball_pos.y - BALL_RADIUS < 0.0:
		ball_pos.y = BALL_RADIUS
		ball_velocity.y = abs(ball_velocity.y)

	var ball_rect := Rect2(
		ball_pos.x - BALL_RADIUS, ball_pos.y - BALL_RADIUS,
		BALL_RADIUS * 2.0, BALL_RADIUS * 2.0
	)

	# Платформа
	var paddle_rect := Rect2(
		paddle_x - PADDLE_WIDTH / 2.0,
		viewport_size.y - PADDLE_Y_OFFSET - PADDLE_HEIGHT / 2.0,
		PADDLE_WIDTH, PADDLE_HEIGHT
	)
	if ball_velocity.y > 0.0 and ball_rect.intersects(paddle_rect):
		var hit := (ball_pos.x - paddle_x) / (PADDLE_WIDTH / 2.0)
		hit = clamp(hit, -1.0, 1.0)
		var angle := hit * PI / 3.0
		var speed := ball_velocity.length()
		ball_velocity = Vector2(sin(angle), -cos(angle)) * speed
		ball_pos.y = paddle_rect.position.y - BALL_RADIUS - 1.0

	# Кирпичи
	for brick in bricks:
		if not brick.alive:
			continue
		if ball_rect.intersects(brick.rect):
			brick.alive = false
			score += 10
			var overlap_left := ball_rect.end.x - brick.rect.position.x
			var overlap_right := brick.rect.end.x - ball_rect.position.x
			var overlap_top := ball_rect.end.y - brick.rect.position.y
			var overlap_bottom := brick.rect.end.y - ball_rect.position.y
			var min_o: float = min(min(overlap_left, overlap_right), min(overlap_top, overlap_bottom))
			if min_o == overlap_left or min_o == overlap_right:
				ball_velocity.x = -ball_velocity.x
			else:
				ball_velocity.y = -ball_velocity.y
			break

	# Падение — минус жизнь
	if ball_pos.y - BALL_RADIUS > viewport_size.y:
		lives -= 1
		if lives <= 0:
			game_over = true
		else:
			reset_ball()

	# Победа
	if not bricks.is_empty():
		var all_dead := true
		for brick in bricks:
			if brick.alive:
				all_dead = false
				break
		if all_dead:
			won = true
			game_over = true


func _draw() -> void:
	# Тёмный фон
	draw_rect(Rect2(Vector2.ZERO, viewport_size), Color(0.1, 0.1, 0.14))

	var font := ThemeDB.fallback_font

	# Платформа
	draw_rect(Rect2(
		paddle_x - PADDLE_WIDTH / 2.0,
		viewport_size.y - PADDLE_Y_OFFSET - PADDLE_HEIGHT / 2.0,
		PADDLE_WIDTH, PADDLE_HEIGHT
	), Color.CYAN)

	# Мяч
	draw_circle(ball_pos, BALL_RADIUS, Color.WHITE)

	# Кирпичи
	for brick in bricks:
		if brick.alive:
			var c := Color.from_hsv(0.6 - brick.row * 0.12, 0.8, 0.9)
			draw_rect(brick.rect, c)

	# HUD
	draw_string(font, Vector2(20, 34),
		"Score: %d   Lives: %d" % [score, lives],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)

	# Экран победы/поражения
	if game_over:
		var msg := "YOU WIN!" if won else "GAME OVER"
		var size_msg := font.get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 56)
		draw_string(font,
			Vector2((viewport_size.x - size_msg.x) / 2.0, viewport_size.y / 2.0),
			msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 56, Color.YELLOW)

		var hint := "Press SPACE to restart"
		var size_hint := font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 22)
		draw_string(font,
			Vector2((viewport_size.x - size_hint.x) / 2.0, viewport_size.y / 2.0 + 60),
			hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)


func _input(event: InputEvent) -> void:
	if game_over and event is InputEventKey and event.pressed and event.keycode == KEY_SPACE:
		score = 0
		lives = 3
		game_over = false
		won = false
		paddle_x = viewport_size.x / 2.0
		reset_ball()
		create_bricks()

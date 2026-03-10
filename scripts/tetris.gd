extends Node2D

const BOARD_WIDTH = 10
const BOARD_HEIGHT = 20
const BLOCK_SIZE = 25

var board = []
var current_piece = null
var score = 0
var level = 1
var game_over = false
var drop_timer = 0.0
var drop_interval = 0.5

const SHAPES = [
	[[1,1,1,1]], # I
	[[1,1],[1,1]], # O
	[[1,1,1],[0,1,0]], # T
	[[1,1,1],[1,0,0]], # L
	[[1,1,1],[0,0,1]], # J
	[[1,1,0],[0,1,1]], # S
	[[0,1,1],[1,1,0]] # Z
]

const COLORS = [
	Color.CYAN, Color.YELLOW, Color.MAGENTA, 
	Color.ORANGE, Color.BLUE, Color.GREEN, Color.RED
]

func _ready():
	_reset_game()
	set_process(true)

func _reset_game():
	board = []
	for i in range(BOARD_HEIGHT):
		board.append([])
		for j in range(BOARD_WIDTH):
			board[i].append(0)
	score = 0
	level = 1
	game_over = false
	drop_interval = 0.5
	_spawn_piece()
	queue_redraw()

func _spawn_piece():
	var idx = randi() % SHAPES.size()
	current_piece = {
		"shape": SHAPES[idx].duplicate(true),
		"color": COLORS[idx],
		"x": BOARD_WIDTH / 2 - 1,
		"y": 0
	}
	
	if not _can_move(0, 0):
		game_over = true

func _can_move(dx, dy, shape = null):
	var s = shape if shape else current_piece["shape"]
	var px = current_piece["x"] + dx
	var py = current_piece["y"] + dy
	
	for r in range(s.size()):
		for c in range(s[r].size()):
			if s[r][c]:
				var nx = px + c
				var ny = py + r
				if nx < 0 or nx >= BOARD_WIDTH or ny >= BOARD_HEIGHT:
					return false
				if ny >= 0 and board[ny][nx] != 0:
					return false
	return true

func _rotate_piece():
	var old = current_piece["shape"]
	var new = []
	for c in range(old[0].size()):
		new.append([])
		for r in range(old.size() - 1, -1, -1):
			new[c].append(old[r][c])
	
	if _can_move(0, 0, new):
		current_piece["shape"] = new

func _lock_piece():
	var s = current_piece["shape"]
	for r in range(s.size()):
		for c in range(s[r].size()):
			if s[r][c]:
				var y = current_piece["y"] + r
				var x = current_piece["x"] + c
				if y >= 0:
					board[y][x] = current_piece["color"]
	
	_check_lines()
	_spawn_piece()

func _check_lines():
	var lines = 0
	for r in range(BOARD_HEIGHT - 1, -1, -1):
		var full = true
		for c in range(BOARD_WIDTH):
			if board[r][c] == 0:
				full = false
				break
		if full:
			lines += 1
			for y in range(r, 0, -1):
				board[y] = board[y-1].duplicate()
				board[y-1] = []
				for c in range(BOARD_WIDTH):
					board[y-1].append(0)
	
	if lines > 0:
		score += lines * 100 * lines
		if score > level * 1000:
			level += 1
			drop_interval = max(0.1, drop_interval - 0.05)

func _process(delta):
	if game_over:
		if Input.is_action_just_pressed("ui_accept"):
			_reset_game()
		return
	
	drop_timer += delta
	if drop_timer >= drop_interval:
		drop_timer = 0
		if _can_move(0, 1):
			current_piece["y"] += 1
		else:
			_lock_piece()
		queue_redraw()

func _input(event):
	if game_over or not current_piece:
		return
	
	if event.is_action_pressed("ui_left"):
		if _can_move(-1, 0):
			current_piece["x"] -= 1
			queue_redraw()
	elif event.is_action_pressed("ui_right"):
		if _can_move(1, 0):
			current_piece["x"] += 1
			queue_redraw()
	elif event.is_action_pressed("ui_down"):
		if _can_move(0, 1):
			current_piece["y"] += 1
			queue_redraw()
	elif event.is_action_just_pressed("ui_up"):
		_rotate_piece()
		queue_redraw()

func _draw():
	# 背景
	draw_rect(Rect2(0, 0, BOARD_WIDTH * BLOCK_SIZE, BOARD_HEIGHT * BLOCK_SIZE), Color(0.05, 0.05, 0.1))
	
	# 邊框
	draw_rect(Rect2(-2, -2, BOARD_WIDTH * BLOCK_SIZE + 4, BOARD_HEIGHT * BLOCK_SIZE + 4), Color(0, 0.8, 1), false, 2)
	
	# 已落下的方塊
	for y in range(BOARD_HEIGHT):
		for x in range(BOARD_WIDTH):
			if board[y][x] != 0:
				_draw_block(x, y, board[y][x])
	
	# 當前方塊
	if current_piece and not game_over:
		var s = current_piece["shape"]
		for r in range(s.size()):
			for c in range(s[r].size()):
				if s[r][c]:
					_draw_block(current_piece["x"] + c, current_piece["y"] + r, current_piece["color"])
	
	# UI
	draw_string(ThemeDB.fallback_font, Vector2(BOARD_WIDTH * BLOCK_SIZE + 20, 30), "分數: %d" % score, HORIZONTAL_ALIGNMENT_LEFT, -1, 20)
	draw_string(ThemeDB.fallback_font, Vector2(BOARD_WIDTH * BLOCK_SIZE + 20, 60), "等級: %d" % level, HORIZONTAL_ALIGNMENT_LEFT, -1, 20)
	
	if game_over:
		draw_string(ThemeDB.fallback_font, Vector2(BOARD_WIDTH * BLOCK_SIZE / 2 - 60, BOARD_HEIGHT * BLOCK_SIZE / 2), "遊戲結束!", HORIZONTAL_ALIGNMENT_CENTER, -1, 24)

func _draw_block(x, y, color):
	var pos = Vector2(x * BLOCK_SIZE, y * BLOCK_SIZE)
	draw_rect(Rect2(pos.x + 1, pos.y + 1, BLOCK_SIZE - 2, BLOCK_SIZE - 2), color)
	draw_rect(Rect2(pos.x + 1, pos.y + 1, BLOCK_SIZE - 2, BLOCK_SIZE - 2), color.lightened(0.3), false, 1)

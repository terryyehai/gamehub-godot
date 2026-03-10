extends Node2D

# 象棋 - 簡化版
const CELL_SIZE = 50
const BOARD_PADDING = 30

# 棋盤: 0=空, 1=帥, 2=仕, 3=相, 4=俥, 5=傌, 6=砲, 7=兵 (紅方)
# -1=-將, -2=-士, -3=-象, -4=-車, -5=-馬, -6=-炮, -7=-卒 (黑方)
var board = []
var selected = null
var turn = 1  # 1=紅方, -1=黑方
var game_over = false

# 初始化棋盤
func _ready():
	_reset_board()
	set_process(true)

func _reset_board():
	board = [
		[4, 5, 3, 2, 1, 2, 3, 5, 4],
		[0, 0, 0, 0, 0, 0, 0, 0, 0],
		[0, 6, 0, 0, 0, 0, 0, 6, 0],
		[7, 0, 7, 0, 7, 0, 7, 0, 7],
		[0, 0, 0, 0, 0, 0, 0, 0, 0],
		[0, 0, 0, 0, 0, 0, 0, 0, 0],
		[-7, 0, -7, 0, -7, 0, -7, 0, -7],
		[0, -6, 0, 0, 0, 0, 0, -6, 0],
		[0, 0, 0, 0, 0, 0, 0, 0, 0],
		[-4, -5, -3, -2, -1, -2, -3, -5, -4]
	]
	selected = null
	turn = 1
	game_over = false
	queue_redraw()

func _input(event):
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if game_over:
			_reset_board()
			return
		
		var x = int(event.position.x / CELL_SIZE)
		var y = int(event.position.y / CELL_SIZE)
		
		if x >= 0 and x < 9 and y >= 0 and y < 10:
			_click_cell(x, y)

func _click_cell(x, y):
	var piece = board[y][x]
	
	if selected:
		# 嘗試移動
		if _can_move(selected.x, selected.y, x, y):
			_move_piece(selected.x, selected.y, x, y)
			selected = null
			turn = -turn
			queue_redraw()
		elif _is_same_side(piece, board[selected.y][selected.x]):
			# 選擇另一個棋子
			selected = Vector2(x, y)
			queue_redraw()
		else:
			selected = null
			queue_redraw()
	else:
		# 選擇棋子
		if piece != 0 and _is_red(piece) == (turn == 1):
			selected = Vector2(x, y)
			queue_redraw()

func _is_red(piece):
	return piece > 0

func _is_same_side(p1, p2):
	if p1 == 0 or p2 == 0:
		return false
	return (_is_red(p1) == _is_red(p2))

func _can_move(x1, y1, x2, y2):
	var piece = board[y1][x1]
	var dx = x2 - x1
	var dy = y2 - y1
	
	# 帥/將
	if abs(piece) == 1:
		if abs(dx) + abs(dy) == 1:
			return _is_palace(x2, y2) and _is_red(piece) == (y2 < 5)
		return false
	
	# 仕/士
	if abs(piece) == 2:
		if abs(dx) == 1 and abs(dy) == 1:
			return _is_palace(x2, y2) and _is_red(piece) == (y2 < 5)
		return false
	
	# 相/象
	if abs(piece) == 3:
		if abs(dx) == 2 and abs(dy) == 2:
			var mx = (x1 + x2) / 2
			var my = (y1 + y2) / 2
			if board[my][mx] == 0 and _is_red(piece) == (y2 < 5):
				return true
		return false
	
	# 俥/車
	if abs(piece) == 4:
		if dx == 0:
			var step = 1 if dy > 0 else -1
			for y in range(y1 + step, y2, step):
				if board[y][x1] != 0:
					return false
			return true
		elif dy == 0:
			var step = 1 if dx > 0 else -1
			for x in range(x1 + step, x2, step):
				if board[y1][x] != 0:
					return false
			return true
		return false
	
	# 傌/馬
	if abs(piece) == 5:
		if (abs(dx) == 1 and abs(dy) == 2) or (abs(dx) == 2 and abs(dy) == 1):
			var mx = x1 + dx / 2
			var my = y1 + dy / 2
			if board[my][mx] == 0:
				return true
		return false
	
	# 砲
	if abs(piece) == 6:
		if dy == 0:
			var count = 0
			var step = 1 if dx > 0 else -1
			for x in range(x1 + step, x2, step):
				if board[y1][x] != 0:
					count += 1
			if count == 0 and board[y2][x2] == 0:
				return true
			if count == 1 and board[y2][x2] != 0 and not _is_same_side(piece, board[y2][x2]):
				return true
		return false
	
	# 兵/卒
	if abs(piece) == 7:
		var forward = 1 if _is_red(piece) else -1
		if y2 < 5:
			# 過河前
			if dy == forward and dx == 0:
				return true
		else:
			# 過河後
			if (abs(dx) + abs(dy) == 1) and (dy == forward or dx != 0):
				return true
		return false
	
	return false

func _is_palace(x, y):
	return x >= 3 and x <= 5 and ((y >= 0 and y <= 2) or (y >= 7 and y <= 9))

func _move_piece(x1, y1, x2, y2):
	board[y2][x2] = board[y1][x1]
	board[y1][x1] = 0
	
	# 檢查將帥對面
	for y in range(10):
		for x in range(9):
			if board[y][x] == 1:
				_check_facing(x, y, 1)
			elif board[y][x] == -1:
				_check_facing(x, y, -1)

func _check_facing(x, y, general):
	# 簡化版：檢查是否獲勝
	pass

func _draw():
	var w = 9 * CELL_SIZE
	var h = 10 * CELL_SIZE
	
	# 背景
	draw_rect(Rect2(0, 0, w, h), Color(0.15, 0.1, 0.05))
	
	# 棋盤
	draw_rect(Rect2(BOARD_PADDING, BOARD_PADDING, CELL_SIZE * 8, CELL_SIZE * 9), Color(0.25, 0.18, 0.08), true, 3)
	
	# 網格
	for i in range(9):
		var x = BOARD_PADDING + i * CELL_SIZE
		draw_line(Vector2(x, BOARD_PADDING), Vector2(x, BOARD_PADDING + CELL_SIZE * 9), Color(0.6, 0.5, 0.3), 1)
	for i in range(10):
		var y = BOARD_PADDING + i * CELL_SIZE
		draw_line(Vector2(BOARD_PADDING, y), Vector2(BOARD_PADDING + CELL_SIZE * 8, y), Color(0.6, 0.5, 0.3), 1)
	
	# 楚河漢界
	draw_rect(Rect2(BOARD_PADDING, BOARD_PADDING + CELL_SIZE * 4, CELL_SIZE * 8, CELL_SIZE), Color(0.15, 0.1, 0.05))
	draw_string(ThemeDB.fallback_font, Vector2(BOARD_PADDING + CELL_SIZE * 3, BOARD_PADDING + CELL_SIZE * 4.7), "楚河        漢界", HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
	
	# 畫棋子
	for y in range(10):
		for x in range(9):
			_draw_piece(x, y, board[y][x])
	
	# 選中標記
	if selected:
		var rect = Rect2(selected.x * CELL_SIZE, selected.y * CELL_SIZE, CELL_SIZE, CELL_SIZE)
		draw_rect(rect, Color(1, 1, 0), false, 2)
	
	# 回合顯示
	var turn_text = "紅方回合" if turn == 1 else "黑方回合"
	var turn_color = Color(1, 0.3, 0.3) if turn == 1 else Color.WHITE
	draw_string(ThemeDB.fallback_font, Vector2(10, 20), turn_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18)

func _draw_piece(x, y, piece):
	if piece == 0:
		return
	
	var cx = x * CELL_SIZE + CELL_SIZE / 2
	var cy = y * CELL_SIZE + CELL_SIZE / 2
	var radius = CELL_SIZE * 0.45
	
	var is_red = piece > 0
	var color = Color(0.9, 0.2, 0.2) if is_red else Color(0.2, 0.2, 0.2)
	var text = _get_piece_char(piece)
	
	# 棋身
	draw_circle(Vector2(cx, cy), radius, color)
	draw_arc(Vector2(cx, cy), radius, 0, TAU, 32, Color(0.8, 0.8, 0.8), 2.0)
	
	# 字
	draw_string(ThemeDB.fallback_font, Vector2(cx - 8, cy + 6), text, HORIZONTAL_ALIGNMENT_CENTER, -1, 20, Color.WHITE)

func _get_piece_char(piece):
	var chars = {1: "帥", 2: "仕", 3: "相", 4: "俥", 5: "傌", 6: "砲", 7: "兵",
	             -1: "將", -2: "士", -3: "象", -4: "車", -5: "馬", -6: "炮", -7: "卒"}
	return chars.get(piece, "?")

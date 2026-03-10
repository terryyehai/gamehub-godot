extends Node2D

# 暗棋 - 翻轉吃子遊戲
const CELL_SIZE = 45
const BOARD_PADDING = 25

var board = []  # 棋子
var revealed = []  # 是否翻開
var flipped = []  # 是否已翻轉過
var selected = null
var turn = 1  # 1=紅方, -1=黑方
var game_over = false

var pieces_init = [
	["車", "馬", "象", "士", "將", "士", "象", "馬", "車"],
	["", "", "炮", "", "", "", "炮", "", ""],
	["兵", "", "兵", "", "兵", "", "兵", "", "兵"],
	["", "", "", "", "", "", "", "", ""],
	["", "", "", "", "", "", "", "", ""],
	["", "", "", "", "", "", "", "", ""],
	["卒", "", "卒", "", "卒", "", "卒", "", "卒"],
	["", "炮", "", "", "", "", "炮", "", ""],
	["車", "馬", "象", "士", "將", "士", "象", "馬", "車"]
]

var piece_values = {
	"帥": 6, "將": 6, "仕": 5, "士": 5, "相": 4, "象": 4,
	"俥": 3, "車": 3, "傌": 2, "馬": 2, "砲": 1, "炮": 1,
	"兵": 0, "卒": 0
}

func _ready():
	_reset_game()
	set_process(true)

func _reset_game():
	# 收集所有棋子
	var all_pieces = []
	for row in pieces_init:
		for p in row:
			if p != "":
				all_pieces.append(p)
	
	# 洗牌
	all_pieces.shuffle()
	
	# 擺放棋子
	board = []
	revealed = []
	flipped = []
	var idx = 0
	for y in range(9):
		board.append([])
		revealed.append([])
		flipped.append([])
		for x in range(9):
			if y < 3 or y > 5:
				board[y].append(all_pieces[idx])
				revealed[y].append(false)
				flipped[y].append(false)
				idx += 1
			else:
				board[y].append("")
				revealed[y].append(false)
				flipped[y].append(false)
	
	selected = null
	turn = 1
	game_over = false
	queue_redraw()

func _input(event):
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if game_over:
			_reset_game()
			return
		
		var x = int(event.position.x / CELL_SIZE)
		var y = int(event.position.y / CELL_SIZE)
		
		if x >= 0 and x < 9 and y >= 0 and y < 9:
			_click_cell(x, y)

func _click_cell(x, y):
	var piece = board[y][x]
	if piece == "":
		return
	
	if not revealed[y][x]:
		# 翻牌
		revealed[y][x] = true
		flipped[y][x] = true
		selected = null
		
		_check_win()
		turn = -turn
		queue_redraw()
		return
	
	# 已翻開的棋子
	var is_red = _is_red(piece)
	
	if selected:
		if selected.x == x and selected.y == y:
			# 取消選擇
			selected = null
		elif _is_same_side(piece, board[selected.y][selected.x]):
			# 選擇另一個
			selected = Vector2(x, y)
		else:
			# 吃子
			if _can_capture(selected.x, selected.y, x, y):
				_capture_piece(selected.x, selected.y, x, y)
				selected = null
				_check_win()
				turn = -turn
			else:
				selected = null
		queue_redraw()
	else:
		# 選擇棋子
		if is_red == (turn == 1):
			selected = Vector2(x, y)
			queue_redraw()

func _is_red(piece):
	return "帥仕相俥傌兵".contains(piece)

func _is_same_side(p1, p2):
	if p1 == "" or p2 == "":
		return false
	return _is_red(p1) == _is_red(p2)

func _can_capture(x1, y1, x2, y2):
	var attacker = board[y1][x1]
	var defender = board[y2][x2]
	
	var a_val = piece_values.get(attacker, -1)
	var d_val = piece_values.get(defender, -1)
	
	# 吃子規則：大吃小，同級互換
	return a_val >= d_val

func _capture_piece(x1, y1, x2, y2):
	board[y2][x2] = board[y1][x1]
	board[y1][x1] = ""
	revealed[y2][x2] = true
	revealed[y1][x1] = false

func _check_win():
	var red_count = 0
	var black_count = 0
	
	for y in range(9):
		for x in range(9):
			if board[y][x] != "" and revealed[y][x]:
				if _is_red(board[y][x]):
					red_count += 1
				else:
					black_count += 1
	
	if red_count == 0:
		game_over = true
		print("黑方獲勝!")
	elif black_count == 0:
		game_over = true
		print("紅方獲勝!")
	
	queue_redraw()

func _draw():
	var w = 9 * CELL_SIZE
	var h = 9 * CELL_SIZE
	
	# 背景
	draw_rect(Rect2(0, 0, w, h), Color(0.1, 0.1, 0.15))
	
	# 棋盤
	draw_rect(Rect2(BOARD_PADDING, BOARD_PADDING, CELL_SIZE * 8, CELL_SIZE * 8), Color(0.55, 0.27, 0.07), true, 2)
	
	# 網格
	for i in range(1, 9):
		var pos = BOARD_PADDING + i * CELL_SIZE
		draw_line(Vector2(pos, BOARD_PADDING), Vector2(pos, BOARD_PADDING + CELL_SIZE * 8), Color(0.4, 0.25, 0.1), 1)
		draw_line(Vector2(BOARD_PADDING, pos), Vector2(BOARD_PADDING + CELL_SIZE * 8, pos), Color(0.4, 0.25, 0.1), 1)
	
	# 楚河漢界
	draw_rect(Rect2(BOARD_PADDING, BOARD_PADDING + CELL_SIZE * 4, CELL_SIZE * 8, CELL_SIZE), Color(0.1, 0.1, 0.15))
	draw_string(ThemeDB.fallback_font, Vector2(BOARD_PADDING + CELL_SIZE * 2.5, BOARD_PADDING + CELL_SIZE * 4.6), "楚河  漢界", HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
	
	# 畫棋子
	for y in range(9):
		for x in range(9):
			if board[y][x] != "":
				_draw_piece(x, y, board[y][x], revealed[y][x])
	
	# 選中標記
	if selected:
		var rect = Rect2(selected.x * CELL_SIZE, selected.y * CELL_SIZE, CELL_SIZE, CELL_SIZE)
		draw_rect(rect, Color(0, 1, 0), false, 3)
	
	# 回合顯示
	var turn_text = "紅方回合" if turn == 1 else "黑方回合"
	var turn_color = Color(1, 0.3, 0.3) if turn == 1 else Color.WHITE
	draw_string(ThemeDB.fallback_font, Vector2(10, 20), turn_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18)
	
	# 遊戲結束
	if game_over:
		draw_string(ThemeDB.fallback_font, Vector2(w/2 - 50, h/2), "遊戲結束!", HORIZONTAL_ALIGNMENT_CENTER, -1, 24)

func _draw_piece(x, y, piece, is_revealed):
	var cx = x * CELL_SIZE + CELL_SIZE / 2
	var cy = y * CELL_SIZE + CELL_SIZE / 2
	var radius = CELL_SIZE * 0.42
	
	if not is_revealed:
		# 背面
		var grad = Gradient.new()
		draw_circle(Vector2(cx, cy), radius, Color(0.1, 0.1, 0.25))
		draw_arc(Vector2(cx, cy), radius, 0, TAU, 32, Color(0, 0.8, 1), 2.0)
		draw_string(ThemeDB.fallback_font, Vector2(cx - 6, cy + 6), "?", HORIZONTAL_ALIGNMENT_CENTER, -1, 24, Color(0, 0.8, 1))
	else:
		# 正面
		var is_red = _is_red(piece)
		var color = Color(0.9, 0.2, 0.2) if is_red else Color(0.2, 0.2, 0.2)
		
		draw_circle(Vector2(cx, cy), radius, color)
		draw_arc(Vector2(cx, cy), radius, 0, TAU, 32, Color(0.8, 0.8, 0.8), 2.0)
		
		draw_string(ThemeDB.fallback_font, Vector2(cx - 8, cy + 6), piece, HORIZONTAL_ALIGNMENT_CENTER, -1, 22, Color.WHITE)
		
		# 等級
		var val = piece_values.get(piece, 0)
		draw_string(ThemeDB.fallback_font, Vector2(cx + radius * 0.5, cy - radius * 0.5), str(val), HORIZONTAL_ALIGNMENT_CENTER, -1, 14, Color.YELLOW if is_red else Color.GREEN)

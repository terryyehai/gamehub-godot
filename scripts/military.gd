extends Node2D

# 軍棋 - 四人對戰（簡化版）
# 棋子從大到小：司令 > 軍長 > 師長 > 旅長 > 團長 > 營長 > 連長 > 排長 > 工兵 > 地雷 > 炸彈 > 軍旗

const CELL_SIZE = 40
const BOARD_WIDTH = 13
const BOARD_HEIGHT = 11

var board = []  # 棋子位置
var revealed = []  # 是否翻開
var current_player = 0  # 0-3 代表四個玩家
var selected = null
var game_over = false
var winner = -1

# 玩家顏色
var player_colors = [Color.RED, Color.BLUE, Color.YELLOW, Color.GREEN]
var player_names = ["紅", "藍", "黃", "綠"]

# 棋子類型（數字越大越大）
var piece_types = {
	"司令": 25, "軍長": 24, "師長": 23, "旅長": 22, "團長": 21, 
	"營長": 20, "連長": 19, "排長": 18, "工兵": 17,
	"地雷": 2, "炸彈": 1, "軍旗": 0
}

# 初始擺放
var initial_setup = []

func _ready():
	_setup_board()
	_reset_game()
	set_process(true)

func _setup_board():
	# 初始化擺放（簡化版：每人8個棋子）
	# 紅: 下方, 藍: 上方, 黃: 左, 綠: 右
	initial_setup = [
		# 紅方 (下方) - 玩家
		{"type": "司令", "player": 0, "x": 5, "y": 10},
		{"type": "軍長", "player": 0, "x": 3, "y": 10},
		{"type": "師長", "player": 0, "x": 7, "y": 10},
		{"type": "旅長", "player": 0, "x": 4, "y": 9},
		{"type": "團長", "player": 0, "x": 6, "y": 9},
		{"type": "營長", "player": 0, "x": 5, "y": 9},
		{"type": "連長", "player": 0, "x": 2, "y": 10},
		{"type": "工兵", "player": 0, "x": 8, "y": 10},
		# 藍方 (上方)
		{"type": "司令", "player": 1, "x": 7, "y": 0},
		{"type": "軍長", "player": 1, "x": 9, "y": 0},
		{"type": "師長", "player": 1, "x": 5, "y": 0},
		{"type": "旅長", "player": 1, "x": 8, "y": 1},
		{"type": "團長", "player": 1, "x": 6, "y": 1},
		{"type": "營長", "player": 1, "x": 7, "y": 1},
		{"type": "連長", "player": 1, "x": 10, "y": 0},
		{"type": "工兵", "player": 1, "x": 4, "y": 0},
		# 黃方 (左)
		{"type": "司令", "player": 2, "x": 0, "y": 4},
		{"type": "軍長", "player": 2, "x": 0, "y": 6},
		{"type": "師長", "player": 2, "x": 1, "y": 5},
		{"type": "旅長", "player": 2, "x": 2, "y": 4},
		{"type": "團長", "player": 2, "x": 2, "y": 5},
		{"type": "營長", "player": 2, "x": 2, "y": 6},
		{"type": "連長", "player": 2, "x": 0, "y": 3},
		{"type": "工兵", "player": 2, "x": 0, "y": 7},
		# 綠方 (右)
		{"type": "司令", "player": 3, "x": 12, "y": 4},
		{"type": "軍長", "player": 3, "x": 12, "y": 6},
		{"type": "師長", "player": 3, "x": 11, "y": 5},
		{"type": "旅長", "player": 3, "x": 10, "y": 4},
		{"type": "團長", "player": 3, "x": 10, "y": 5},
		{"type": "營長", "player": 3, "x": 10, "y": 6},
		{"type": "連長", "player": 3, "x": 12, "y": 3},
		{"type": "工兵", "player": 3, "x": 12, "y": 7},
	]

func _reset_game():
	board = []
	revealed = []
	
	# 初始化棋盤
	for y in range(BOARD_HEIGHT):
		board.append([])
		revealed.append([])
		for x in range(BOARD_WIDTH):
			board[y].append(null)
			revealed[y].append(false)
	
	# 放置棋子
	for setup in initial_setup:
		board[setup["y"]][setup["x"]] = setup.duplicate()
	
	current_player = 0
	selected = null
	game_over = false
	winner = -1
	queue_redraw()

func _input(event):
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if game_over:
			_reset_game()
			return
		
		var x = int(event.position.x / CELL_SIZE)
		var y = int(event.position.y / CELL_SIZE)
		
		if x >= 0 and x < BOARD_WIDTH and y >= 0 and y < BOARD_HEIGHT:
			_click_cell(x, y)

func _click_cell(x, y):
	var piece = board[y][x]
	
	if selected:
		# 嘗試移動
		if _can_move(selected.x, selected.y, x, y):
			_move_piece(selected.x, selected.y, x, y)
			selected = null
			_next_player()
		elif piece and piece["player"] == current_player:
			# 選擇自己的另一個棋子
			selected = Vector2(x, y)
		else:
			selected = null
		queue_redraw()
	else:
		# 選擇棋子
		if piece and piece["player"] == current_player:
			selected = Vector2(x, y)
			queue_redraw()

func _can_move(x1, y1, x2, y2):
	var p1 = board[y1][x1]
	var p2 = board[y2][x2]
	
	if p1 == null:
		return false
	
	# 軍旗不能移動
	if p1["type"] == "軍旗":
		return false
	
	# 地雷不能移動
	if p1["type"] == "地雷":
		return false
	
	# 檢查目標位置
	if p2 == null:
		# 空位
		return _is_adjacent(x1, y1, x2, y2)
	elif p2["player"] != current_player:
		# 敵方棋子 - 檢查是否能吃
		return _can_capture(p1, p2) and _is_adjacent(x1, y1, x2, y2)
	
	return false

func _is_adjacent(x1, y1, x2, y2):
	var dx = abs(x2 - x1)
	var dy = abs(y2 - y1)
	
	# 軍棋特殊路線（鐵路）
	if _is_railroad(x1, y1, x2, y2):
		return true
	
	# 只能走一步
	return (dx + dy == 1)

func _is_railroad(x1, y1, x2, y2):
	# 簡化：允許直線移動（鐵路）
	if x1 == x2:
		return true
	if y1 == y2:
		return true
	return false

func _can_capture(attacker, defender):
	# 吃子規則
	if defender["type"] == "炸彈":
		return true  # 炸彈被任何棋子吃掉
	if defender["type"] == "地雷":
		return attacker["type"] == "工兵"  # 只有工兵能吃地雷
	if defender["type"] == "軍旗":
		return true  # 可以吃掉軍旗
	
	var a_val = piece_types.get(attacker["type"], -1)
	var d_val = piece_types.get(defender["type"], -1)
	
	return a_val >= d_val  # 大吃小

func _move_piece(x1, y1, x2, y2):
	var attacker = board[y1][x1]
	var defender = board[y2][x2]
	
	if defender:
		# 吃子
		if defender["type"] == "炸彈":
			# 炸彈一換一
			board[y1][x1] = null
			board[y2][x2] = null
		elif defender["type"] == "軍旗":
			# 遊戲結束
			game_over = true
			winner = current_player
		else:
			# 正常吃子
			board[y2][x2] = board[y1][x1]
			board[y1][x1] = null
	else:
		# 移動
		board[y2][x2] = board[y1][x1]
		board[y1][x1] = null
	
	# 翻開棋子
	revealed[y2][x2] = true
	queue_redraw()

func _next_player():
	current_player = (current_player + 1) % 4
	
	# 檢查每個玩家是否還有棋子
	for p in range(4):
		var has_piece = false
		for y in range(BOARD_HEIGHT):
			for x in range(BOARD_WIDTH):
				if board[y][x] and board[y][x]["player"] == p:
					has_piece = true
					break
			if has_piece:
				break
		
		if not has_piece and not game_over:
			if winner == -1:
				winner = p
			game_over = true

func _draw():
	# 背景
	draw_rect(Rect2(0, 0, BOARD_WIDTH * CELL_SIZE, BOARD_HEIGHT * CELL_SIZE), Color(0.15, 0.15, 0.2))
	
	# 棋盤格
	for y in range(BOARD_HEIGHT):
		for x in range(BOARD_WIDTH):
			var rect = Rect2(x * CELL_SIZE, y * CELL_SIZE, CELL_SIZE, CELL_SIZE)
			var color = Color(0.2, 0.25, 0.2) if (x + y) % 2 == 0 else Color(0.25, 0.3, 0.25)
			draw_rect(rect, color)
	
	# 鐵路（縱向）
	draw_rect(Rect2(5 * CELL_SIZE, 0, CELL_SIZE * 3, CELL_SIZE * 5), Color(0.3, 0.2, 0.1))
	draw_rect(Rect2(5 * CELL_SIZE, 6 * CELL_SIZE, CELL_SIZE * 3, CELL_SIZE * 5), Color(0.3, 0.2, 0.1))
	# 鐵路（橫向）
	draw_rect(Rect2(0, 4 * CELL_SIZE, CELL_SIZE * 5, CELL_SIZE * 3), Color(0.3, 0.2, 0.1))
	draw_rect(Rect2(8 * CELL_SIZE, 4 * CELL_SIZE, CELL_SIZE * 5, CELL_SIZE * 3), Color(0.3, 0.2, 0.1))
	
	# 軍事基地
	for bx in [0, 12]:
		for by in [0, 10]:
			draw_rect(Rect2(bx * CELL_SIZE, by * CELL_SIZE, CELL_SIZE, CELL_SIZE), Color(0.4, 0.3, 0.1), false, 2)
	
	# 畫棋子
	for y in range(BOARD_HEIGHT):
		for x in range(BOARD_WIDTH):
			var piece = board[y][x]
			if piece:
				_draw_piece(x, y, piece)
	
	# 選中標記
	if selected:
		var rect = Rect2(selected.x * CELL_SIZE, selected.y * CELL_SIZE, CELL_SIZE, CELL_SIZE)
		draw_rect(rect, Color.YELLOW, false, 3)
	
	# UI
	draw_string(ThemeDB.fallback_font, Vector2(10, BOARD_HEIGHT * CELL_SIZE + 25), "當前: %s方" % player_names[current_player], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, player_colors[current_player])
	
	# 遊戲結束
	if game_over:
		draw_rect(Rect2(BOARD_WIDTH * CELL_SIZE / 2 - 100, BOARD_HEIGHT * CELL_SIZE / 2 - 30, 200, 60), Color(0, 0, 0, 0.8))
		var w = player_names[winner] if winner >= 0 else "無"
		draw_string(ThemeDB.fallback_font, Vector2(BOARD_WIDTH * CELL_SIZE / 2 - 60, BOARD_HEIGHT * CELL_SIZE / 2 + 5), "%s獲勝!" % w, HORIZONTAL_ALIGNMENT_CENTER, -1, 24)

func _draw_piece(x, y, piece):
	var cx = x * CELL_SIZE + CELL_SIZE / 2
	var cy = y * CELL_SIZE + CELL_SIZE / 2
	var radius = CELL_SIZE * 0.4
	
	var color = player_colors[piece["player"]]
	
	# 棋子圓
	draw_circle(Vector2(cx, cy), radius, color)
	draw_arc(Vector2(cx, cy), radius, 0, TAU, 32, Color.WHITE, 2.0)
	
	# 文字
	var text = piece["type"].substr(0, 1)  # 取第一個字
	draw_string(ThemeDB.fallback_font, Vector2(cx - 6, cy + 6), text, HORIZONTAL_ALIGNMENT_CENTER, -1, 16, Color.WHITE)

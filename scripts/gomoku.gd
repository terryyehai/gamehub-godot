extends Node2D

const BOARD_SIZE = 15
const CELL_SIZE = 40
const BOARD_PADDING = 30

var board = []
var current_player = 1 # 1: 黑棋, 2: 白棋
var game_over = false

func _ready():
	_reset_game()
	set_process(true)

func _reset_game():
	board = []
	for i in range(BOARD_SIZE):
		board.append([])
		for j in range(BOARD_SIZE):
			board[i].append(0)
	current_player = 1
	game_over = false
	queue_redraw()

func _process(event):
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if game_over:
			_reset_game()
			return
		
		var pos = event.position
		var x = round((pos.x - BOARD_PADDING) / CELL_SIZE)
		var y = round((pos.y - BOARD_PADDING) / CELL_SIZE)
		
		if x >= 0 and x < BOARD_SIZE and y >= 0 and y < BOARD_SIZE:
			_place_piece(x, y)

func _place_piece(x, y):
	if board[y][x] != 0:
		return
	
	board[y][x] = current_player
	queue_redraw()
	
	if _check_win(x, y, current_player):
		game_over = true
		return
	
	current_player = 3 - current_player # 切換玩家

func _check_win(x, y, player):
	# 四個方向檢查
	var directions = [Vector2(1, 0), Vector2(0, 1), Vector2(1, 1), Vector2(1, -1)]
	
	for dir in directions:
		var count = 1
		
		# 正方向
		var nx = x + dir.x
		var ny = y + dir.y
		while nx >= 0 and nx < BOARD_SIZE and ny >= 0 and ny < BOARD_SIZE and board[ny][nx] == player:
			count += 1
			nx += dir.x
			ny += dir.y
		
		# 反方向
		nx = x - dir.x
		ny = y - dir.y
		while nx >= 0 and nx < BOARD_SIZE and ny >= 0 and ny < BOARD_SIZE and board[ny][nx] == player:
			count += 1
			nx -= dir.x
			ny -= dir.y
		
		if count >= 5:
			return true
	
	return false

func _draw():
	var board_width = BOARD_SIZE * CELL_SIZE + BOARD_PADDING * 2
	
	# 背景
	draw_rect(Rect2(0, 0, board_width, board_width), Color(0.2, 0.15, 0.1))
	
	# 網格
	for i in range(BOARD_SIZE):
		# 橫線
		var y = BOARD_PADDING + i * CELL_SIZE
		draw_line(Vector2(BOARD_PADDING, y), Vector2(board_width - BOARD_PADDING, y), Color(0.6, 0.5, 0.3), 1)
		# 豎線
		var x = BOARD_PADDING + i * CELL_SIZE
		draw_line(Vector2(x, BOARD_PADDING), Vector2(x, board_width - BOARD_PADDING), Color(0.6, 0.5, 0.3), 1)
	
	# 星位
	var star_points = [Vector2(3, 3), Vector2(3, 11), Vector2(7, 7), Vector2(11, 3), Vector2(11, 11)]
	for sp in star_points:
		var px = BOARD_PADDING + sp.x * CELL_SIZE
		var py = BOARD_PADDING + sp.y * CELL_SIZE
		draw_circle(Vector2(px, py), 4, Color(0.6, 0.5, 0.3))
	
	# 棋子
	for y in range(BOARD_SIZE):
		for x in range(BOARD_SIZE):
			if board[y][x] != 0:
				var cx = BOARD_PADDING + x * CELL_SIZE
				var cy = BOARD_PADDING + y * CELL_SIZE
				var radius = CELL_SIZE * 0.4
				
				if board[y][x] == 1:
					# 黑棋
					draw_circle(Vector2(cx, cy), radius, Color(0.1, 0.1, 0.1))
					draw_arc(Vector2(cx - radius*0.3, cy - radius*0.3), radius*0.3, 0, TAU, 32, Color(1,1,1,0.2), 2)
				else:
					# 白棋
					draw_circle(Vector2(cx, cy), radius, Color(0.95, 0.95, 0.95))
					draw_arc(Vector2(cx - radius*0.3, cy - radius*0.3), radius*0.3, 0, TAU, 32, Color(1,1,1,0.4), 2)
	
	# 回合顯示
	var player_text = "黑棋回合" if current_player == 1 else "白棋回合"
	draw_string(ThemeDB.fallback_font, Vector2(10, 20), player_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18)
	
	# 遊戲結束
	if game_over:
		var winner = "黑棋" if current_player == 1 else "白棋"
		draw_string(ThemeDB.fallback_font, Vector2(board_width/2 - 60, board_width/2), winner + "獲勝!", HORIZONTAL_ALIGNMENT_CENTER, -1, 28)
		draw_string(ThemeDB.fallback_font, Vector2(board_width/2 - 80, board_width/2 + 30), "點擊重新開始", HORIZONTAL_ALIGNMENT_CENTER, -1, 16)

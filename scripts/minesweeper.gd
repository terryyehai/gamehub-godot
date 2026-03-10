extends Node2D

const BOARD_WIDTH = 16
const BOARD_HEIGHT = 12
const CELL_SIZE = 30
const MINES = 20

var board = []  # -1 = 炸彈, 0-8 = 周圍炸彈數
var revealed = []
var flagged = []
var game_over = false
var win = false

func _ready():
	_reset_game()
	set_process(true)

func _reset_game():
	# 初始化
	board = []
	revealed = []
	flagged = []
	for y in range(BOARD_HEIGHT):
		board.append([])
		revealed.append([])
		flagged.append([])
		for x in range(BOARD_WIDTH):
			board[y].append(0)
			revealed[y].append(false)
			flagged[y].append(false)
	
	# 放置炸彈
	var mines_placed = 0
	while mines_placed < MINES:
		var x = randi() % BOARD_WIDTH
		var y = randi() % BOARD_HEIGHT
		if board[y][x] != -1:
			board[y][x] = -1
			mines_placed += 1
	
	# 計算數字
	for y in range(BOARD_HEIGHT):
		for x in range(BOARD_WIDTH):
			if board[y][x] == -1:
				continue
			var count = 0
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var nx = x + dx
					var ny = y + dy
					if nx >= 0 and nx < BOARD_WIDTH and ny >= 0 and ny < BOARD_HEIGHT:
						if board[ny][nx] == -1:
							count += 1
			board[y][x] = count
	
	game_over = false
	win = false
	queue_redraw()

func _input(event):
	if event is InputEventMouseButton and event.pressed:
		if game_over:
			_reset_game()
			return
		
		var x = int(event.position.x / CELL_SIZE)
		var y = int(event.position.y / CELL_SIZE)
		
		if x >= 0 and x < BOARD_WIDTH and y >= 0 and y < BOARD_HEIGHT:
			if event.button_index == MOUSE_BUTTON_LEFT:
				_reveal(x, y)
			elif event.button_index == MOUSE_BUTTON_RIGHT:
				_toggle_flag(x, y)

func _toggle_flag(x, y):
	if not revealed[y][x]:
		flagged[y][x] = not flagged[y][x]
		queue_redraw()

func _reveal(x, y):
	if revealed[y][x] or flagged[y][x]:
		return
	
	revealed[y][x] = true
	
	if board[y][x] == -1:
		game_over = true
		queue_redraw()
		return
	
	if board[y][x] == 0:
		# 自動展開空白
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var nx = x + dx
				var ny = y + dy
				if nx >= 0 and nx < BOARD_WIDTH and ny >= 0 and ny < BOARD_HEIGHT:
					if not revealed[ny][nx]:
						_reveal(nx, ny)
	
	_check_win()
	queue_redraw()

func _check_win():
	var revealed_count = 0
	for y in range(BOARD_HEIGHT):
		for x in range(BOARD_WIDTH):
			if revealed[y][x]:
				revealed_count += 1
	
	if revealed_count == BOARD_WIDTH * BOARD_HEIGHT - MINES:
		win = true
		game_over = true

func _draw():
	# 背景
	draw_rect(Rect2(0, 0, BOARD_WIDTH * CELL_SIZE, BOARD_HEIGHT * CELL_SIZE), Color(0.3, 0.3, 0.35))
	
	# 格子
	for y in range(BOARD_HEIGHT):
		for x in range(BOARD_WIDTH):
			var rect = Rect2(x * CELL_SIZE, y * CELL_SIZE, CELL_SIZE, CELL_SIZE)
			
			if revealed[y][x]:
				draw_rect(rect, Color(0.2, 0.2, 0.25))
				
				if board[y][x] == -1:
					# 炸彈
					draw_circle(rect.get_center(), CELL_SIZE * 0.35, Color(1, 0, 0))
				elif board[y][x] > 0:
					# 數字
					var colors = [Color.BLACK, Color.BLUE, Color.GREEN, Color.RED, Color.DARK_BLUE, Color.MAROON, Color.TEAL, Color.BLACK, Color.GRAY]
					draw_string(ThemeDB.fallback_font, rect.get_center() + Vector2(-6, 6), str(board[y][x]), HORIZONTAL_ALIGNMENT_CENTER, -1, 18, colors[board[y][x]])
			else:
				draw_rect(rect, Color(0.5, 0.5, 0.55))
				draw_rect(rect, Color(0.7, 0.7, 0.75), false, 1)
				
				if flagged[y][x]:
					draw_string(ThemeDB.fallback_font, rect.get_center() + Vector2(-8, 6), "🚩", HORIZONTAL_ALIGNMENT_CENTER, -1, 16)
	
	# 遊戲結束顯示
	if game_over:
		var text = "勝利! 🎉" if win else "失敗 💥"
		draw_string(ThemeDB.fallback_font, Vector2(10, BOARD_HEIGHT * CELL_SIZE + 25), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20)
		draw_string(ThemeDB.fallback_font, Vector2(10, BOARD_HEIGHT * CELL_SIZE + 50), "點擊重新開始", HORIZONTAL_ALIGNMENT_LEFT, -1, 14)

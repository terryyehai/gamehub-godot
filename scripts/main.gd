extends Node2D

# 遊戲列表
var games = [
	{"id": "gomoku", "name": "五子棋", "icon": "⭕", "scene": "res://scenes/gomoku.tscn"},
	{"id": "chess", "name": "象棋", "icon": "🎲", "scene": "res://scenes/chess.tscn"},
	{"id": "darkchess", "name": "暗棋", "icon": "🌑", "scene": "res://scenes/darkchess.tscn"},
	{"id": "military", "name": "軍棋", "icon": "⚔️", "scene": "res://scenes/military.tscn"},
	{"id": "tetris", "name": "俄羅斯方塊", "icon": "🧊", "scene": "res://scenes/tetris.tscn"},
	{"id": "snake", "name": "貪食蛇", "icon": "🐍", "scene": "res://scenes/snake.tscn"},
	{"id": "minesweeper", "name": "踩地雷", "icon": "💣", "scene": "res://scenes/minesweeper.tscn"},
	{"id": "solitaire", "name": "接龍", "icon": "🃏", "scene": "res://scenes/solitaire.tscn"},
	{"id": "bigtwo", "name": "大老二", "icon": "🃗", "scene": "res://scenes/bigtwo.tscn"},
]

var current_game = null
var menu_buttons = []

func _ready():
	_setup_ui()

func _setup_ui():
	# 標題
	var title = Label.new()
	title.text = "🎮 GameHub"
	title.add_theme_font_size_override("font_size", 48)
	title.position = Vector2(540, 30)
	add_child(title)
	
	# 副標題
	var subtitle = Label.new()
	subtitle.text = "按數字鍵選擇遊戲"
	subtitle.add_theme_font_size_override("font_size", 24)
	subtitle.position = Vector2(480, 90)
	add_child(subtitle)
	
	# 遊戲按鈕 - 兩排
	var y_pos = 150
	var col = 0
	var btn_per_col = 5
	for i in range(games.size()):
		if i == btn_per_col:
			y_pos = 150
			col = 1
		
		var btn = Button.new()
		btn.text = "%d. %s %s" % [i+1, games[i]["icon"], games[i]["name"]]
		btn.position = Vector2(250 + col * 350, y_pos)
		btn.size = Vector2(300, 50)
		btn.pressed.connect(_on_game_selected.bind(i))
		add_child(btn)
		menu_buttons.append(btn)
		y_pos += 65
	
	# 說明
	var info = Label.new()
	info.text = "ESC 返回選單"
	info.add_theme_font_size_override("font_size", 18)
	info.position = Vector2(550, 650)
	add_child(info)

func _input(event):
	if event is InputEventKey and event.pressed:
		var idx = -1
		if event.keycode == KEY_1: idx = 0
		elif event.keycode == KEY_2: idx = 1
		elif event.keycode == KEY_3: idx = 2
		elif event.keycode == KEY_4: idx = 3
		elif event.keycode == KEY_5: idx = 4
		elif event.keycode == KEY_6: idx = 5
		elif event.keycode == KEY_7: idx = 6
		elif event.keycode == KEY_8: idx = 7
		elif event.keycode == KEY_9: idx = 8
		elif event.keycode == KEY_ESCAPE:
			_back_to_menu()
			return
		
		if idx >= 0 and idx < games.size():
			_load_game(idx)

func _on_game_selected(idx):
	_load_game(idx)

func _load_game(idx):
	if current_game:
		current_game.queue_free()
	
	var game_scene = load(games[idx]["scene"])
	if game_scene:
		current_game = game_scene.instantiate()
		add_child(current_game)

func _back_to_menu():
	if current_game:
		current_game.queue_free()
		current_game = null

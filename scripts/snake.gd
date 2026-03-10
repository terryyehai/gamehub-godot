extends Node2D

const CELL_SIZE = 20
const BOARD_WIDTH = 30
const BOARD_HEIGHT = 20

var snake = []
var direction = Vector2(1, 0)
var food = Vector2()
var game_over = false
var score = 0
var move_timer = 0.0
var move_interval = 0.15

func _ready():
	_reset_game()
	set_process(true)

func _reset_game():
	snake = [Vector2(BOARD_WIDTH/2, BOARD_HEIGHT/2)]
	direction = Vector2(1, 0)
	score = 0
	game_over = false
	_spawn_food()
	queue_redraw()

func _spawn_food():
	var valid = false
	while not valid:
		food = Vector2(randi() % BOARD_WIDTH, randi() % BOARD_HEIGHT)
		valid = not food in snake

func _process(delta):
	if game_over:
		if Input.is_action_just_pressed("ui_accept"):
			_reset_game()
		return
	
	move_timer += delta
	if move_timer >= move_interval:
		move_timer = 0
		_move_snake()
	
	# 控制方向
	if Input.is_action_just_pressed("ui_left") and direction != Vector2(1, 0):
		direction = Vector2(-1, 0)
	elif Input.is_action_just_pressed("ui_right") and direction != Vector2(-1, 0):
		direction = Vector2(1, 0)
	elif Input.is_action_just_pressed("ui_up") and direction != Vector2(0, 1):
		direction = Vector2(0, -1)
	elif Input.is_action_just_pressed("ui_down") and direction != Vector2(0, -1):
		direction = Vector2(0, 1)

func _move_snake():
	var head = snake[0] + direction
	
	# 邊界檢查
	if head.x < 0 or head.x >= BOARD_WIDTH or head.y < 0 or head.y >= BOARD_HEIGHT:
		game_over = true
		queue_redraw()
		return
	
	# 自我碰撞
	if head in snake:
		game_over = true
		queue_redraw()
		return
	
	snake.push_front(head)
	
	# 吃食物
	if head == food:
		score += 10
		_spawn_food()
	else:
		snake.pop_back()
	
	queue_redraw()

func _draw():
	# 背景
	draw_rect(Rect2(0, 0, BOARD_WIDTH * CELL_SIZE, BOARD_HEIGHT * CELL_SIZE), Color(0.1, 0.1, 0.15))
	
	# 蛇
	for i in range(snake.size()):
		var color = Color(0, 1, 0.5) if i == 0 else Color(0, 0.8, 0.4)
		draw_rect(Rect2(snake[i].x * CELL_SIZE, snake[i].y * CELL_SIZE, CELL_SIZE-1, CELL_SIZE-1), color)
	
	# 食物
	draw_rect(Rect2(food.x * CELL_SIZE, food.y * CELL_SIZE, CELL_SIZE-1, CELL_SIZE-1), Color(1, 0.3, 0.3))
	
	# 分數
	var score_label = Label.new()
	score_label.text = "分數: %d" % score
	score_label.add_theme_font_size_override("font_size", 24)
	draw_string(ThemeDB.fallback_font, Vector2(10, 30), "分數: %d" % score, HORIZONTAL_ALIGNMENT_LEFT, -1, 24)
	
	if game_over:
		draw_string(ThemeDB.fallback_font, Vector2(BOARD_WIDTH * CELL_SIZE / 2 - 80, BOARD_HEIGHT * CELL_SIZE / 2), "遊戲結束! 按 Enter 重新開始", HORIZONTAL_ALIGNMENT_CENTER, -1, 20)

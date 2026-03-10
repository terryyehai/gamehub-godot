extends Node2D

# 大老二 (Big Two)
var player_hand = []  # 玩家手牌
var computer_hand = []  # 電腦手牌
var last_play = []  # 最後出的牌
var current_turn = 1  # 1=玩家, -1=電腦
var game_over = false
var selected_cards = []  # 玩家選中的牌
var pass_count = 0  # 連續PASS次數

const CARD_WIDTH = 45
const CARD_HEIGHT = 65
const SUITS = ["♠", "♥", "♦", "♣"]
const RANKS = ["3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K", "A", "2"]

func _ready():
	_init_game()
	set_process(true)

func _init_game():
	# 創建一副牌
	var deck = []
	var suit_idx = 0
	for suit in SUITS:
		for rank in range(13):
			var power = rank * 4 + suit_idx
			deck.append({"suit": suit, "rank": rank, "power": power, "face_up": true})
		suit_idx += 1
	
	deck.shuffle()
	
	# 發牌
	player_hand = deck.slice(0, 13)
	computer_hand = deck.slice(13, 26)
	
	# 排序手牌
	player_hand.sort_custom(func(a, b): return a["power"] < b["power"])
	computer_hand.sort_custom(func(a, b): return a["power"] < b["power"])
	
	last_play = []
	current_turn = 1  # 玩家先
	pass_count = 0
	game_over = false
	selected_cards = []
	
	queue_redraw()
	
	# 電腦延遲出牌
	if current_turn == -1:
		await get_tree().create_timer(1.0).timeout
		_computer_play()

func _input(event):
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if game_over:
			_init_game()
			return
		
		if current_turn != 1:
			return
		
		var pos = event.position
		var start_x = 400 - (player_hand.size() * CARD_WIDTH) / 2
		
		# 點擊選牌
		for i in range(player_hand.size()):
			var card_pos = Vector2(start_x + i * CARD_WIDTH, 450)
			if pos.x >= card_pos.x and pos.x <= card_pos.x + CARD_WIDTH and pos.y >= card_pos.y and pos.y <= card_pos.y + CARD_HEIGHT:
				if i in selected_cards:
					selected_cards.erase(i)
				else:
					selected_cards.append(i)
				queue_redraw()
				return
		
		# 點擊出牌按鈕
		if pos.x >= 600 and pos.x <= 700 and pos.y >= 420 and pos.y <= 460:
			_play_cards()
		# 點擊PASS
		elif pos.x >= 500 and pos.x <= 580 and pos.y >= 420 and pos.y <= 460:
			_pass_turn()

func _play_cards():
	if selected_cards.size() == 0:
		return
	
	# 獲取選中的牌
	var cards = []
	for i in selected_cards:
		cards.append(player_hand[i])
	
	# 檢查是否為有效牌型
	if not _is_valid_play(cards):
		return
	
	# 出牌
	for i in range(selected_cards.size() - 1, -1, -1):
		player_hand.remove_at(selected_cards[i])
	
	last_play = cards
	selected_cards = []
	pass_count = 0
	
	if player_hand.size() == 0:
		game_over = true
		queue_redraw()
		return
	
	current_turn = -1
	queue_redraw()
	
	# 電腦出牌
	await get_tree().create_timer(1.0).timeout
	_computer_play()

func _pass_turn():
	pass_count += 1
	selected_cards = []
	
	if pass_count >= 2:
		# 兩人都PASS，清除最後出的牌
		last_play = []
		pass_count = 0
	
	current_turn = -1
	queue_redraw()
	
	await get_tree().create_timer(1.0).timeout
	_computer_play()

func _computer_play():
	if game_over:
		return
	
	# 簡單AI：嘗試出最小的有效牌型
	var best_play = null
	
	for size in range(1, 5):  # 嘗試不同數量的牌
		for start_idx in range(computer_hand.size() - size + 1):
			var test_play = computer_hand.slice(start_idx, start_idx + size)
			if _is_valid_play(test_play):
				best_play = test_play
				break
		if best_play:
			break
	
	if best_play:
		# 出牌
		for card in best_play:
			computer_hand.erase(card)
		last_play = best_play
		pass_count = 0
	else:
		# PASS
		pass_count += 1
		if pass_count >= 2:
			last_play = []
			pass_count = 0
	
	if computer_hand.size() == 0:
		game_over = true
		queue_redraw()
		return
	
	current_turn = 1
	queue_redraw()

func _is_valid_play(cards):
	if cards.size() == 0:
		return false
	
	if last_play.size() == 0:
		# 首次出牌必須是單張 3
		if cards.size() == 1:
			return cards[0]["power"] == 0  # 3♣
		# 或者可以出其他牌型
		return _check_pattern(cards) != null
	
	# 檢查牌型是否比上次大
	var last_pattern = _check_pattern(last_play)
	var new_pattern = _check_pattern(cards)
	
	if new_pattern == null:
		return false
	
	if new_pattern["type"] != last_pattern["type"]:
		return false
	
	return new_pattern["power"] > last_pattern["power"]

func _check_pattern(cards):
	if cards.size() == 1:
		return {"type": "single", "power": cards[0]["power"]}
	
	if cards.size() == 2:
		if cards[0]["rank"] == cards[1]["rank"]:
			return {"type": "pair", "power": cards[0]["power"]}
	
	if cards.size() == 3:
		if cards[0]["rank"] == cards[1]["rank"] == cards[2]["rank"]:
			return {"type": "triple", "power": cards[0]["power"]}
	
	if cards.size() == 5:
		# 檢查順子
		if _is_straight(cards):
			return {"type": "straight", "power": cards[4]["power"]}
		# 檢查同花
		if _is_flush(cards):
			return {"type": "flush", "power": cards[4]["power"]}
		# 檢查同花順
		if _is_straight(cards) and _is_flush(cards):
			return {"type": "straight_flush", "power": cards[4]["power"]}
		# 鐵支
		if _is_four_of_kind(cards):
			return {"type": "four", "power": cards[2]["power"]}
	
	return null

func _is_straight(cards):
	if cards.size() != 5:
		return false
	var sorted = cards.duplicate()
	sorted.sort_custom(func(a, b): return a["power"] < b["power"])
	
	# 檢查是否是順子 (考慮 A2345)
	for i in range(4):
		if sorted[i + 1]["power"] - sorted[i]["power"] != 1:
			# 檢查特殊情況 A2345
			if i == 3 and sorted[0]["power"] == 0 and sorted[4]["power"] == 12:
				return true
			return false
	return true

func _is_flush(cards):
	if cards.size() != 5:
		return false
	for i in range(1, cards.size()):
		if cards[i]["suit"] != cards[0]["suit"]:
			return false
	return true

func _is_four_of_kind(cards):
	if cards.size() != 5:
		return false
	var ranks = []
	for c in cards:
		ranks.append(c["rank"])
	for r in ranks:
		if ranks.count(r) == 4:
			return true
	return false

func _draw():
	# 背景
	draw_rect(Rect2(0, 0, 800, 600), Color(0.1, 0.4, 0.2))
	
	# 標題
	draw_string(ThemeDB.fallback_font, Vector2(350, 30), "🃗 大老二", HORIZONTAL_ALIGNMENT_LEFT, -1, 24)
	
	# 回合顯示
	var turn_text = "你的回合" if current_turn == 1 else "電腦思考中..."
	draw_string(ThemeDB.fallback_font, Vector2(350, 60), turn_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18)
	
	# 電腦手牌（背面）
	var c_start_x = 400 - (computer_hand.size() * 30) / 2
	for i in range(computer_hand.size()):
		var pos = Vector2(c_start_x + i * 30, 80)
		draw_rect(Rect2(pos.x, pos.y, CARD_WIDTH - 15, CARD_HEIGHT), Color(0.8, 0.2, 0.2), false, 2)
	
	draw_string(ThemeDB.fallback_font, Vector2(350, 80), "電腦: %d 張" % computer_hand.size(), HORIZONTAL_ALIGNMENT_LEFT, -1, 16)
	
	# 最後出的牌
	if last_play.size() > 0:
		draw_string(ThemeDB.fallback_font, Vector2(350, 200), "上一手:", HORIZONTAL_ALIGNMENT_LEFT, -1, 18)
		var l_start_x = 400 - (last_play.size() * 50) / 2
		for i in range(last_play.size()):
			_draw_card(Vector2(l_start_x + i * 50, 220), last_play[i], true)
	else:
		draw_string(ThemeDB.fallback_font, Vector2(320, 220), "首局 - 玩家先出", HORIZONTAL_ALIGNMENT_LEFT, -1, 18)
	
	# 玩家手牌
	draw_string(ThemeDB.fallback_font, Vector2(350, 440), "你: %d 張" % player_hand.size(), HORIZONTAL_ALIGNMENT_LEFT, -1, 16)
	var p_start_x = 400 - (player_hand.size() * CARD_WIDTH) / 2
	for i in range(player_hand.size()):
		var card_pos = Vector2(p_start_x + i * CARD_WIDTH, 450)
		var offset = -20 if i in selected_cards else 0
		card_pos.y += offset
		_draw_card(card_pos, player_hand[i], true)
	
	# 按鈕
	if current_turn == 1:
		draw_rect(Rect2(600, 420, 100, 40), Color(0.2, 0.6, 0.3))
		draw_string(ThemeDB.fallback_font, Vector2(620, 445), "出牌", HORIZONTAL_ALIGNMENT_LEFT, -1, 18)
		
		draw_rect(Rect2(500, 420, 80, 40), Color(0.6, 0.4, 0.2))
		draw_string(ThemeDB.fallback_font, Vector2(515, 445), "PASS", HORIZONTAL_ALIGNMENT_LEFT, -1, 18)
	
	# 遊戲結束
	if game_over:
		var winner = "你贏了!" if player_hand.size() == 0 else "電腦贏了!"
		draw_rect(Rect2(250, 250, 300, 100), Color(0, 0, 0, 0.8))
		draw_string(ThemeDB.fallback_font, Vector2(350, 290), winner, HORIZONTAL_ALIGNMENT_CENTER, -1, 32)
		draw_string(ThemeDB.fallback_font, Vector2(320, 330), "點擊重新開始", HORIZONTAL_ALIGNMENT_CENTER, -1, 18)

func _draw_card(pos, card, face_up):
	if face_up:
		draw_rect(Rect2(pos.x, pos.y, CARD_WIDTH, CARD_HEIGHT), Color.WHITE)
		draw_rect(Rect2(pos.x, pos.y, CARD_WIDTH, CARD_HEIGHT), Color.BLACK, false, 1)
		
		var color = Color.RED if card["suit"] in ["♥", "♦"] else Color.BLACK
		draw_string(ThemeDB.fallback_font, pos + Vector2(5, 15), card["suit"], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, color)
		draw_string(ThemeDB.fallback_font, pos + Vector2(CARD_WIDTH/2, CARD_HEIGHT/2 + 6), card["suit"], HORIZONTAL_ALIGNMENT_CENTER, -1, 24, color)
	else:
		draw_rect(Rect2(pos.x, pos.y, CARD_WIDTH, CARD_HEIGHT), Color(0.8, 0.2, 0.2))

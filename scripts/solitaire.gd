extends Node2D

# 接龍 (Solitaire / Klondike)
const CARD_WIDTH = 70
const CARD_HEIGHT = 100
const SPACING = 80

var deck = []
var piles = []  # 7 個牌堆
var foundations = []  # 4 個地基
var stock = []  # 牌庫
var waste = []  # 廢牌堆
var drag_card = null
var drag_pos = Vector2()

const SUITS = ["♠", "♥", "♦", "♣"]
const COLORS = ["♠", "♣", "♥", "♦"]

func _ready():
	_init_game()
	set_process(true)

func _init_game():
	# 創建一副牌
	deck = []
	for suit in SUITS:
		for rank in range(1, 14):
			deck.append({"suit": suit, "rank": rank, "color": "red" if suit in ["♥", "♦"] else "black"})
	
	deck.shuffle()
	
	# 初始化牌堆
	piles = []
	for i in range(7):
		piles.append([])
		for j in range(i + 1):
			var card = deck.pop_front()
			card["face_up"] = (j == i)  # 只有最上面的牌翻開
			piles[i].append(card)
	
	# 剩餘的放入牌庫
	stock = deck.duplicate()
	
	# 初始化地基
	foundations = [[], [], [], []]
	
	# 廢牌堆
	waste = []
	
	queue_redraw()

func _input(event):
	if event is InputEventMouseButton:
		var pos = event.position
		
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				# 點擊牌庫
				if _in_rect(pos, Vector2(20, 20), CARD_WIDTH, CARD_HEIGHT):
					_draw_card()
					return
				
				# 點擊廢牌堆
				if waste.size() > 0 and _in_rect(pos, Vector2(20 + SPACING, 20), CARD_WIDTH, CARD_HEIGHT):
					var card = waste[waste.size() - 1]
					if not card["face_up"]:
						card["face_up"] = true
					return
				
				# 點擊地基
				for i in range(4):
					var f_pos = Vector2(20 + SPACING * (i + 4), 20)
					if _in_rect(pos, f_pos, CARD_WIDTH, CARD_HEIGHT):
						if foundations[i].size() > 0:
							var f_card = foundations[i][foundations[i].size() - 1]
							if f_card["rank"] == 13:  # K
								foundations[i].pop_back()
						queue_redraw()
						return
					elif foundations[i].size() == 0:
						# 可以在空的根基放 A
						pass
				
				# 點擊牌堆
				for i in range(7):
					var p_y = 150
					for j in range(piles[i].size()):
						var card = piles[i][j]
						var c_pos = Vector2(20 + SPACING * i, p_y + j * 25)
						if _in_rect(pos, c_pos, CARD_WIDTH, CARD_HEIGHT):
							if card["face_up"]:
								drag_card = {"pile": i, "index": j, "card": card}
								drag_pos = pos
							return
						if not card["face_up"]:
							break
		else:
			# 放開拖曳
			if drag_card:
				_try_drop(drag_card["card"], pos)
				drag_card = null
				queue_redraw()

func _in_rect(pos, top_left, w, h):
	return pos.x >= top_left.x and pos.x <= top_left.x + w and pos.y >= top_left.y and pos.y <= top_left.y + h

func _draw_card():
	if stock.size() > 0:
		var card = stock.pop_front()
		card["face_up"] = true
		waste.append(card)
	else:
		# 牌庫空了，重新放入
		stock = waste.duplicate()
		stock.reverse()
		for card in stock:
			card["face_up"] = false
		waste.clear()
	queue_redraw()

func _try_drop(card, pos):
	# 嘗試放到牌堆
	for i in range(7):
		var p_y = 150
		var top_card = null
		if piles[i].size() > 0:
			top_card = piles[i][piles[i].size() - 1]
			p_y = 150 + (piles[i].size() - 1) * 25
		
		var pile_pos = Vector2(20 + SPACING * i, p_y)
		if _in_rect(pos, pile_pos, CARD_WIDTH, CARD_HEIGHT):
			if _can_place_on_pile(card, top_card):
				_remove_from_source(card)
				piles[i].append(card)
				return
	
	# 嘗試放到地基
	for i in range(4):
		var f_pos = Vector2(20 + SPACING * (i + 4), 20)
		if _in_rect(pos, f_pos, CARD_WIDTH, CARD_HEIGHT):
			if _can_place_on_foundation(card, i):
				_remove_from_source(card)
				foundations[i].append(card)
				return

func _can_place_on_pile(card, top_card):
	if top_card == null:
		return card["rank"] == 13  # K
	
	if card["color"] != top_card["color"] and card["rank"] == top_card["rank"] - 1:
		return true
	return false

func _can_place_on_foundation(card, idx):
	if foundations[idx].size() == 0:
		return card["rank"] == 1  # A
	var top = foundations[idx][foundations[idx].size() - 1]
	return card["suit"] == top["suit"] and card["rank"] == top["rank"] + 1

func _remove_from_source(card):
	if drag_card:
		var pile_idx = drag_card["pile"]
		var card_idx = drag_card["index"]
		
		# 移除這張牌和它上面的牌
		var removed = piles[pile_idx].slice(card_idx)
		piles[pile_idx].resize(card_idx)
		
		# 翻開下一張
		if piles[pile_idx].size() > 0:
			piles[pile_idx][piles[pile_idx].size() - 1]["face_up"] = true

func _process(event):
	queue_redraw()

func _draw():
	# 背景
	draw_rect(Rect2(0, 0, 800, 600), Color(0.1, 0.5, 0.2))
	
	# 牌庫
	_draw_card_rect(Vector2(20, 20), null, stock.size() > 0)
	
	# 廢牌堆
	if waste.size() > 0:
		_draw_card_rect(Vector2(20 + SPACING, 20), waste[waste.size() - 1], true)
	
	# 地基
	for i in range(4):
		var f_pos = Vector2(20 + SPACING * (i + 4), 20)
		if foundations[i].size() > 0:
			_draw_card_rect(f_pos, foundations[i][foundations[i].size() - 1], true)
		else:
			# 空位
			draw_rect(Rect2(f_pos.x, f_pos.y, CARD_WIDTH, CARD_HEIGHT), Color(0.2, 0.3, 0.2), false, 2)
			draw_string(ThemeDB.fallback_font, f_pos + Vector2(20, 60), "A", HORIZONTAL_ALIGNMENT_CENTER, -1, 24)
	
	# 牌堆
	for i in range(7):
		var p_y = 150
		for j in range(piles[i].size()):
			var card = piles[i][j]
			var c_pos = Vector2(20 + SPACING * i, p_y + j * 25)
			_draw_card_rect(c_pos, card, card["face_up"])
	
	# 拖曳中的牌
	if drag_card:
		var mouse_pos = get_viewport().get_mouse_position()
		_draw_card_rect(mouse_pos - Vector2(CARD_WIDTH/2, CARD_HEIGHT/2), drag_card["card"], true)

func _draw_card_rect(pos, card, face_up):
	if face_up and card:
		# 卡片背景
		draw_rect(Rect2(pos.x, pos.y, CARD_WIDTH, CARD_HEIGHT), Color.WHITE)
		draw_rect(Rect2(pos.x, pos.y, CARD_WIDTH, CARD_HEIGHT), Color.BLACK, false, 2)
		
		# 花色和數字
		var suit = card["suit"]
		var rank = card["rank"]
		var color = Color.RED if card["color"] == "red" else Color.BLACK
		var rank_str = _get_rank_str(rank)
		
		draw_string(ThemeDB.fallback_font, pos + Vector2(5, 20), rank_str + suit, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, color)
		draw_string(ThemeDB.fallback_font, pos + Vector2(CARD_WIDTH/2, CARD_HEIGHT/2 + 8), suit, HORIZONTAL_ALIGNMENT_CENTER, -1, 32, color)
	else:
		# 卡片背面
		draw_rect(Rect2(pos.x, pos.y, CARD_WIDTH, CARD_HEIGHT), Color(0.8, 0.2, 0.2))
		draw_rect(Rect2(pos.x, pos.y, CARD_WIDTH, CARD_HEIGHT), Color(0.6, 0.1, 0.1), false, 2)

func _get_rank_str(rank):
	var ranks = {1: "A", 2: "2", 3: "3", 4: "4", 5: "5", 6: "6", 7: "7", 8: "8", 9: "9", 10: "10", 11: "J", 12: "Q", 13: "K"}
	return ranks.get(rank, "?")

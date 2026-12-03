extends Control

## Каркас игры «Покерный двор».
## Правила:
## - поле 5x5 в центре стола, каждая клетка — карта из колоды;
## - на нижнем ряду стоят белые король и башня, на верхнем — чёрные;
## - игроки по очереди двигают короля или башню на соседнюю клетку;
## - вместо хода можно убрать карту из-под своего короля в одну из пяти ячеек слева;
## - когда все пять ячеек заполнены, сравниваются покерные комбинации
##   2 карты руки + 5 общих карт у каждого игрока.

const SUITS := ["c", "d", "h", "s"]
const RANK_FILE := {
	2: "2",
	3: "3",
	4: "4",
	5: "5",
	6: "6",
	7: "7",
	8: "8",
	9: "9",
	10: "10",
	11: "j",
	12: "q",
	13: "k",
	14: "a",
}
const RANK_LABEL := {
	2: "2",
	3: "3",
	4: "4",
	5: "5",
	6: "6",
	7: "7",
	8: "8",
	9: "9",
	10: "10",
	11: "J",
	12: "Q",
	13: "K",
	14: "A",
}
const SUIT_SYMBOL := {"c": "♣", "d": "♦", "h": "♥", "s": "♠"}
const PLAYER_NAMES := {"white": "БЕЛЫЕ", "black": "ЧЁРНЫЕ"}
const PLAYER_COLORS := {
	"white": Color(1.0, 0.94, 0.76),
	"black": Color(0.68, 0.80, 0.96),
}
const PIECE_TEXTURES := {
	"white_king": preload("res://sprites/white_king.png"),
	"white_castle": preload("res://sprites/white_castle.png"),
	"black_king": preload("res://sprites/black_king.png"),
	"black_castle": preload("res://sprites/black_castle.png"),
}
const PIECE_NAMES := {
	"white_king": "Белый король",
	"white_castle": "Белая башня",
	"black_king": "Чёрный король",
	"black_castle": "Чёрная башня",
}
const CASTLE_DIRECTION_ORDER := ["ne", "se", "sw", "nw"]
const CASTLE_DIRECTION_CELLS := {
	"ne": Vector2i(1, -1),
	"se": Vector2i(1, 1),
	"sw": Vector2i(-1, 1),
	"nw": Vector2i(-1, -1),
}
const CASTLE_DIRECTION_VECTORS := {
	"ne": Vector2(0.70710678, -0.70710678),
	"se": Vector2(0.70710678, 0.70710678),
	"sw": Vector2(-0.70710678, 0.70710678),
	"nw": Vector2(-0.70710678, -0.70710678),
}
const HP_MAX := 2
const PROTECTED_BLUE := Color(0.30, 0.64, 1.0, 0.26)
const PROTECTED_RED := Color(1.0, 0.30, 0.28, 0.24)
const PROTECTED_BOTH := Color(0.76, 0.38, 0.88, 0.25)
const HEART_COLOR := Color(1.0, 0.22, 0.24)
const PIECE_SHADER_CODE := """
shader_type canvas_item;

void fragment() {
	vec4 color = texture(TEXTURE, UV);
	if (color.r > 0.93 && color.g > 0.93 && color.b > 0.93) {
		discard;
	}
	COLOR = color;
}
"""

const BOARD_RECT := Rect2(361.0, 132.0, 302.0, 302.0)
const BOARD_CELL := 302.0 / 5.0
const BOARD_SIZE := 5

const SLOT_SIZE := 60.0
const SLOT_X := 38.0
const SLOT_Y := 132.0
const SLOT_GAP := 6.0

const HAND_SIZE := 60.0
const HAND_TOP_Y := 16.0
const HAND_BOTTOM_Y := 492.0
const HAND_X := 450.0
const HAND_GAP := 4.0

const PANEL_BG := Color(0.025, 0.075, 0.052, 0.90)
const PANEL_BORDER := Color(0.68, 0.58, 0.34, 0.85)
const TEXT_MAIN := Color(0.95, 0.93, 0.84)
const TEXT_DIM := Color(0.74, 0.79, 0.70)
const GOLD := Color(0.95, 0.79, 0.38)

var deck: Array = []
var board: Array = []
var community: Array = [null, null, null, null, null]
var hands: Dictionary = {"white": [], "black": []}
var pieces: Dictionary = {}
var king_hp := {"white": HP_MAX, "black": HP_MAX}
var castle_directions := {"white_castle": "nw", "black_castle": "sw"}
var current_player := "white"
var selected_piece_id := ""
var game_over := false
var result: Dictionary = {}

var board_layer: Control
var slots_layer: Control
var hands_layer: Control
var pieces_layer: Control
var ui_layer: Control
var overlay_layer: Control

var turn_label: Label
var table_label: Label
var deck_label: Label
var hint_label: Label
var collect_button: Button
var rotate_button: Button
var skip_button: Button
var white_hearts_label: Label
var black_hearts_label: Label
var piece_material: ShaderMaterial


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_static_ui()
	_start_game()


# ---------------------------------------------------------------------------
# Построение интерфейса
# ---------------------------------------------------------------------------

func _build_static_ui() -> void:
	var piece_shader := Shader.new()
	piece_shader.code = PIECE_SHADER_CODE
	piece_material = ShaderMaterial.new()
	piece_material.shader = piece_shader

	var background := TextureRect.new()
	background.texture = load("res://sprites/table1.png")
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_SCALE
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	board_layer = _make_full_layer("BoardLayer")
	slots_layer = _make_full_layer("SlotsLayer")
	hands_layer = _make_full_layer("HandsLayer")
	pieces_layer = _make_full_layer("PiecesLayer")
	ui_layer = _make_full_layer("UILayer")
	overlay_layer = _make_full_layer("OverlayLayer")

	# Заголовок и подпись.
	_label(ui_layer, "ПОКЕРНЫЙ ДВОР", Vector2(28, 16), Vector2(280, 30), 20, GOLD)
	_label(ui_layer, "пять на пять · фигуры и карты", Vector2(30, 46), Vector2(280, 22), 11, TEXT_DIM)

	_label(ui_layer, "ОБЩИЕ КАРТЫ", Vector2(30, 104), Vector2(160, 22), 12, TEXT_DIM)
	_label(ui_layer, "РУКА ЧЁРНЫХ", Vector2(250, 35), Vector2(165, 24), 12, PLAYER_COLORS["black"], HORIZONTAL_ALIGNMENT_RIGHT)
	_label(ui_layer, "РУКА БЕЛЫХ", Vector2(250, 514), Vector2(165, 24), 12, PLAYER_COLORS["white"], HORIZONTAL_ALIGNMENT_RIGHT)

	black_hearts_label = _label(ui_layer, "♥ ♥", Vector2(584, 31), Vector2(110, 26), 18, HEART_COLOR)
	white_hearts_label = _label(ui_layer, "♥ ♥", Vector2(584, 509), Vector2(110, 26), 18, HEART_COLOR)

	_build_status_panel()
	_build_rules_panel()

	collect_button = _make_button(ui_layer, "ВЗЯТЬ КАРТУ", Vector2(28, 468), Vector2(154, 32))
	collect_button.pressed.connect(_on_collect_pressed)

	rotate_button = _make_button(ui_layer, "ПОВЕРНУТЬ", Vector2(28, 504), Vector2(154, 32))
	rotate_button.pressed.connect(_on_rotate_pressed)

	skip_button = _make_button(ui_layer, "ПРОПУСТИТЬ ХОД", Vector2(28, 540), Vector2(154, 30))
	skip_button.pressed.connect(_on_skip_pressed)
	skip_button.visible = false

	var new_game_button := _make_button(ui_layer, "НОВАЯ ИГРА", Vector2(710, 528), Vector2(292, 36))
	new_game_button.pressed.connect(_on_new_game_pressed)


func _build_status_panel() -> void:
	var panel := Panel.new()
	panel.position = Vector2(710, 18)
	panel.size = Vector2(292, 150)
	panel.add_theme_stylebox_override("panel", _style_box(PANEL_BG, PANEL_BORDER, 1, 10))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(panel)

	turn_label = _label(panel, "ХОД: БЕЛЫЕ", Vector2(16, 10), Vector2(260, 30), 21, PLAYER_COLORS["white"])
	table_label = _label(panel, "Общие карты: 0 / 5", Vector2(16, 44), Vector2(260, 22), 13, TEXT_MAIN)
	deck_label = _label(panel, "В колоде: 23", Vector2(16, 66), Vector2(260, 22), 13, TEXT_DIM)
	hint_label = _label(panel, "", Vector2(16, 94), Vector2(260, 46), 11, TEXT_DIM)
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _build_rules_panel() -> void:
	var panel := Panel.new()
	panel.position = Vector2(710, 176)
	panel.size = Vector2(292, 346)
	panel.add_theme_stylebox_override("panel", _style_box(Color(0.02, 0.06, 0.042, 0.80), Color(0.55, 0.48, 0.28, 0.55), 1, 10))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(panel)

	_label(panel, "ПРАВИЛА", Vector2(16, 10), Vector2(260, 24), 13, GOLD)
	var rules := _label(
		panel,
		"Ходы по очереди.\n\n"
		+ "Король и башня — на 1 клетку.\n"
		+ "«Взять карту» — карта из-под\n"
		+ "короля сразу уходит влево.\n\n"
		+ "Стрелка башни защищает 3\n"
		+ "клетки. «Повернуть» — ход.\n"
		+ "Голубые — защита белых,\n"
		+ "красные — защита чёрных.\n"
		+ "Вход на чужую защиту: −1 ♥.\n\n"
		+ "У короля 2 ♥. Без жизней башня\n"
		+ "становится королём с 2 ♥, потом\n"
		+ "фигуры исчезают.\n\n"
		+ "5 ячеек — вскрытие: 2 карты\n"
		+ "руки + 5 общих.",
		Vector2(16, 38),
		Vector2(258, 300),
		10,
		TEXT_DIM
	)
	rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rules.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	rules.clip_text = true


func _make_full_layer(layer_name: String) -> Control:
	var layer := Control.new()
	layer.name = layer_name
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layer)
	return layer


# ---------------------------------------------------------------------------
# Игровое состояние
# ---------------------------------------------------------------------------

func _start_game() -> void:
	randomize()
	deck = _build_deck()
	deck.shuffle()

	hands = {"white": [], "black": []}
	hands["black"].append(deck.pop_back())
	hands["white"].append(deck.pop_back())
	hands["black"].append(deck.pop_back())
	hands["white"].append(deck.pop_back())

	board = []
	for _i in range(BOARD_SIZE * BOARD_SIZE):
		board.append(deck.pop_back())

	community = [null, null, null, null, null]
	# Белые — нижний ряд, чёрные — верхний. Вторая и четвёртая клетки.
	pieces = {
		"white_king": Vector2i(1, 4),
		"white_castle": Vector2i(3, 4),
		"black_king": Vector2i(1, 0),
		"black_castle": Vector2i(3, 0),
	}
	king_hp = {"white": HP_MAX, "black": HP_MAX}
	castle_directions = {"white_castle": "nw", "black_castle": "sw"}

	current_player = "white"
	selected_piece_id = ""
	game_over = false
	result = {}

	_render()


func _build_deck() -> Array:
	var cards: Array = []
	for suit in SUITS:
		for rank in range(2, 15):
			var file_rank: String = RANK_FILE[rank]
			var card_id := "%s_%s" % [suit, file_rank]
			var texture: Texture2D = load("res://sprites/cards/%s.png" % card_id)
			cards.append({
				"id": card_id,
				"suit": suit,
				"rank": rank,
				"texture": texture,
			})
	return cards


func _advance_turn() -> void:
	if _all_slots_filled():
		_finish_game()
		return

	var next_player := _other_player(current_player)
	selected_piece_id = ""

	if not _player_has_pieces(next_player):
		if not _player_has_pieces(current_player):
			_finish_game()
			return
		_render()
		return

	current_player = next_player
	_render()


func _finish_game() -> void:
	game_over = true
	selected_piece_id = ""

	var white_cards: Array = hands["white"].duplicate()
	var black_cards: Array = hands["black"].duplicate()
	for card in community:
		if card != null:
			white_cards.append(card)
			black_cards.append(card)

	var white_hand := Poker.best_hand(white_cards)
	var black_hand := Poker.best_hand(black_cards)
	var comparison := Poker.compare_scores(white_hand["score"], black_hand["score"])
	var winner := "white" if comparison > 0 else ("black" if comparison < 0 else "draw")

	var white_name := String(white_hand["name"])
	var black_name := String(black_hand["name"])
	if winner == "white" and Poker.is_decided_by_kicker(white_hand["score"], black_hand["score"]):
		white_name += "+Старшая карта"
	elif winner == "black" and Poker.is_decided_by_kicker(black_hand["score"], white_hand["score"]):
		black_name += "+Старшая карта"

	white_hand["display_name"] = white_name
	black_hand["display_name"] = black_name

	result = {
		"winner": winner,
		"winner_name": white_name if winner == "white" else (black_name if winner == "black" else ""),
		"white": white_hand,
		"black": black_hand,
	}

	_render()


# ---------------------------------------------------------------------------
# Ходы
# ---------------------------------------------------------------------------

func _on_piece_pressed(piece_id: String) -> void:
	if game_over:
		return
	if not piece_id.begins_with(current_player + "_"):
		return

	selected_piece_id = "" if selected_piece_id == piece_id else piece_id
	_render()


func _on_board_cell_pressed(cell: Vector2i) -> void:
	if game_over or selected_piece_id.is_empty():
		return
	if not _is_move_target(cell):
		return

	var moving_piece := selected_piece_id
	var takes_damage := _protected_cells(_other_player(current_player)).has(cell)
	pieces[moving_piece] = cell
	selected_piece_id = ""

	if takes_damage:
		_apply_damage(current_player)

	_advance_turn()


func _on_rotate_pressed() -> void:
	if game_over:
		return

	var castle_id := current_player + "_castle"
	if selected_piece_id != castle_id or not pieces.has(castle_id):
		return

	var current_direction := String(castle_directions.get(castle_id, "nw"))
	var direction_index := CASTLE_DIRECTION_ORDER.find(current_direction)
	if direction_index < 0:
		direction_index = CASTLE_DIRECTION_ORDER.size() - 1
	castle_directions[castle_id] = CASTLE_DIRECTION_ORDER[(direction_index + 1) % CASTLE_DIRECTION_ORDER.size()]
	selected_piece_id = ""
	_advance_turn()


func _on_collect_pressed() -> void:
	if game_over or not _can_collect_for(current_player):
		return

	var slot_index := -1
	for i in range(community.size()):
		if community[i] == null:
			slot_index = i
			break
	if slot_index < 0:
		return

	var king_cell: Vector2i = pieces[current_player + "_king"]
	var king_index := _cell_index(king_cell)
	if board[king_index] == null:
		return

	community[slot_index] = board[king_index]
	board[king_index] = null
	selected_piece_id = ""
	_advance_turn()


func _on_skip_pressed() -> void:
	if game_over or _has_any_action(current_player):
		return

	var next_player := _other_player(current_player)
	if not _player_has_pieces(next_player):
		_finish_game()
		return

	current_player = next_player
	selected_piece_id = ""
	_render()


func _on_new_game_pressed() -> void:
	_start_game()


func _can_collect_for(player: String) -> bool:
	if _all_slots_filled():
		return false
	if not pieces.has(player + "_king"):
		return false
	var king_cell: Vector2i = pieces[player + "_king"]
	if board[_cell_index(king_cell)] == null:
		return false

	for card in community:
		if card == null:
			return true
	return false


func _has_any_action(player: String) -> bool:
	if not _player_has_pieces(player):
		return false

	# Башню всегда можно повернуть — это тоже ход.
	if pieces.has(player + "_castle"):
		return true

	if _can_collect_for(player):
		return true

	for piece_id in [player + "_king", player + "_castle"]:
		if not pieces.has(piece_id):
			continue
		var cell: Vector2i = pieces[piece_id]
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				if dx == 0 and dy == 0:
					continue
				var target := cell + Vector2i(dx, dy)
				if _in_bounds(target) and not _is_occupied(target, piece_id):
					return true
	return false


func _player_has_pieces(player: String) -> bool:
	return pieces.has(player + "_king") or pieces.has(player + "_castle")


func _other_player(player: String) -> String:
	return "black" if player == "white" else "white"


func _protected_cells(player: String) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var castle_id := player + "_castle"
	if not pieces.has(castle_id):
		return result

	var castle_cell: Vector2i = pieces[castle_id]
	var direction_key := String(castle_directions.get(castle_id, "nw"))
	if not CASTLE_DIRECTION_CELLS.has(direction_key):
		direction_key = "nw"
	var direction: Vector2i = CASTLE_DIRECTION_CELLS[direction_key]

	# Две клетки по бокам и одна по диагонали в сторону стрелки.
	for offset in [Vector2i(direction.x, 0), Vector2i(0, direction.y), direction]:
		var target: Vector2i = castle_cell + offset
		if _in_bounds(target):
			result.append(target)
	return result


func _apply_damage(player: String) -> void:
	var king_id := player + "_king"
	if not pieces.has(king_id):
		return

	king_hp[player] = maxi(0, int(king_hp.get(player, HP_MAX)) - 1)
	if int(king_hp[player]) > 0:
		return

	# Король потерял все жизни. Башня занимает его место и становится королём.
	selected_piece_id = ""
	var castle_id := player + "_castle"
	pieces.erase(king_id)
	if pieces.has(castle_id):
		var castle_cell: Vector2i = pieces[castle_id]
		pieces.erase(castle_id)
		pieces[king_id] = castle_cell
		castle_directions.erase(castle_id)
		king_hp[player] = HP_MAX
	else:
		king_hp[player] = 0


func _is_move_target(cell: Vector2i) -> bool:
	if selected_piece_id.is_empty() or not pieces.has(selected_piece_id):
		return false

	var from: Vector2i = pieces[selected_piece_id]
	if cell == from:
		return false
	var delta := cell - from
	if maxi(absi(delta.x), absi(delta.y)) != 1:
		return false
	return not _is_occupied(cell, selected_piece_id)


func _is_occupied(cell: Vector2i, except_piece_id := "") -> bool:
	for piece_id in pieces.keys():
		if piece_id == except_piece_id:
			continue
		if pieces[piece_id] == cell:
			return true
	return false


func _in_bounds(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < BOARD_SIZE and cell.y >= 0 and cell.y < BOARD_SIZE


func _cell_index(cell: Vector2i) -> int:
	return cell.y * BOARD_SIZE + cell.x


func _all_slots_filled() -> bool:
	for card in community:
		if card == null:
			return false
	return true


# ---------------------------------------------------------------------------
# Отрисовка игрового состояния
# ---------------------------------------------------------------------------

func _render() -> void:
	_render_board()
	_render_slots()
	_render_hands()
	_render_pieces()
	_render_overlay()
	_update_status()


func _render_board() -> void:
	_clear(board_layer)
	var white_protected := _protected_cells("white")
	var black_protected := _protected_cells("black")

	for y in range(BOARD_SIZE):
		for x in range(BOARD_SIZE):
			var cell := Vector2i(x, y)
			var cell_pos := BOARD_RECT.position + Vector2(x * BOARD_CELL, y * BOARD_CELL)
			var cell_size := Vector2(BOARD_CELL, BOARD_CELL)
			var holder := Control.new()
			holder.position = cell_pos
			holder.size = cell_size
			holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
			board_layer.add_child(holder)

			var inset := 1.5
			var card_size := cell_size - Vector2(inset * 2.0, inset * 2.0)

			var backing := ColorRect.new()
			backing.position = Vector2(inset, inset)
			backing.size = card_size
			backing.color = Color(0.015, 0.035, 0.025, 0.42)
			backing.mouse_filter = Control.MOUSE_FILTER_IGNORE
			holder.add_child(backing)

			var card = board[_cell_index(cell)]
			if card != null:
				var texture_rect := TextureRect.new()
				texture_rect.texture = card["texture"]
				texture_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				texture_rect.stretch_mode = TextureRect.STRETCH_SCALE
				texture_rect.position = Vector2(inset, inset)
				texture_rect.size = card_size
				texture_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
				holder.add_child(texture_rect)
			else:
				var empty_label := _label(holder, "·", Vector2.ZERO, card_size, 18, Color(0.85, 0.88, 0.75, 0.30), HORIZONTAL_ALIGNMENT_CENTER)
				empty_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

			var white_here := white_protected.has(cell)
			var black_here := black_protected.has(cell)
			if white_here or black_here:
				var protection := ColorRect.new()
				protection.position = Vector2(inset, inset)
				protection.size = card_size
				if white_here and black_here:
					protection.color = PROTECTED_BOTH
				elif white_here:
					protection.color = PROTECTED_BLUE
				else:
					protection.color = PROTECTED_RED
				protection.mouse_filter = Control.MOUSE_FILTER_IGNORE
				holder.add_child(protection)

			if _is_move_target(cell):
				var highlight := ColorRect.new()
				highlight.position = Vector2(inset, inset)
				highlight.size = card_size
				highlight.color = Color(1.0, 0.82, 0.25, 0.38)
				highlight.mouse_filter = Control.MOUSE_FILTER_IGNORE
				holder.add_child(highlight)

				var frame := Panel.new()
				frame.position = Vector2(inset, inset)
				frame.size = card_size
				frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
				frame.add_theme_stylebox_override("panel", _style_box(Color(0, 0, 0, 0), GOLD, 2, 5))
				holder.add_child(frame)

			var button := _make_invisible_button(holder, cell_size)
			button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _is_move_target(cell) else Control.CURSOR_ARROW
			button.pressed.connect(_on_board_cell_pressed.bind(cell))


func _render_slots() -> void:
	_clear(slots_layer)

	for i in range(5):
		var slot_pos := Vector2(SLOT_X, SLOT_Y + i * (SLOT_SIZE + SLOT_GAP))
		var holder := Control.new()
		holder.position = slot_pos
		holder.size = Vector2(SLOT_SIZE, SLOT_SIZE)
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slots_layer.add_child(holder)

		var is_empty := community[i] == null
		var border_color := Color(0.68, 0.72, 0.58, 0.55)
		var bg_color := Color(0.02, 0.06, 0.04, 0.50)

		var frame := Panel.new()
		frame.position = Vector2.ZERO
		frame.size = Vector2(SLOT_SIZE, SLOT_SIZE)
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_theme_stylebox_override("panel", _style_box(bg_color, border_color, 2, 7))
		holder.add_child(frame)

		if is_empty:
			var mark := _label(holder, "?", Vector2.ZERO, Vector2(SLOT_SIZE, SLOT_SIZE), 20, Color(0.86, 0.89, 0.77, 0.38), HORIZONTAL_ALIGNMENT_CENTER)
			mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		else:
			var texture_rect := TextureRect.new()
			texture_rect.texture = community[i]["texture"]
			texture_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			texture_rect.stretch_mode = TextureRect.STRETCH_SCALE
			texture_rect.position = Vector2(2, 2)
			texture_rect.size = Vector2(SLOT_SIZE - 4.0, SLOT_SIZE - 4.0)
			texture_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			holder.add_child(texture_rect)


func _render_hands() -> void:
	_clear(hands_layer)

	_draw_hand(hands["black"], Vector2(HAND_X, HAND_TOP_Y))
	_draw_hand(hands["white"], Vector2(HAND_X, HAND_BOTTOM_Y))


func _draw_hand(cards: Array, origin: Vector2) -> void:
	for i in range(cards.size()):
		var position := origin + Vector2(i * (HAND_SIZE + HAND_GAP), 0)
		var frame := Panel.new()
		frame.position = position - Vector2(1, 1)
		frame.size = Vector2(HAND_SIZE + 2.0, HAND_SIZE + 2.0)
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_theme_stylebox_override("panel", _style_box(Color(0.02, 0.05, 0.035, 0.55), Color(0.80, 0.72, 0.48, 0.55), 1, 5))
		hands_layer.add_child(frame)

		var texture_rect := TextureRect.new()
		texture_rect.texture = cards[i]["texture"]
		texture_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		texture_rect.stretch_mode = TextureRect.STRETCH_SCALE
		texture_rect.position = position
		texture_rect.size = Vector2(HAND_SIZE, HAND_SIZE)
		texture_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hands_layer.add_child(texture_rect)


func _render_pieces() -> void:
	_clear(pieces_layer)

	var piece_size := Vector2(30, 47)
	for piece_id in pieces.keys():
		var cell: Vector2i = pieces[piece_id]
		var center := BOARD_RECT.position + Vector2(
			(cell.x + 0.5) * BOARD_CELL,
			(cell.y + 0.5) * BOARD_CELL
		)
		var position := center - piece_size * 0.5 + Vector2(0, -2)

		if piece_id == selected_piece_id:
			var ring := Panel.new()
			ring.position = position - Vector2(4, 4)
			ring.size = piece_size + Vector2(8, 8)
			ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ring.add_theme_stylebox_override("panel", _style_box(Color(1.0, 0.78, 0.22, 0.14), GOLD, 2, 10))
			pieces_layer.add_child(ring)

		var shadow := TextureRect.new()
		shadow.texture = PIECE_TEXTURES[piece_id]
		shadow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		shadow.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		shadow.position = position + Vector2(2, 3)
		shadow.size = piece_size
		shadow.modulate = Color(0, 0, 0, 0.38)
		shadow.material = piece_material
		shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pieces_layer.add_child(shadow)

		var button := TextureButton.new()
		button.texture_normal = PIECE_TEXTURES[piece_id]
		button.ignore_texture_size = true
		button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		button.material = piece_material
		button.position = position
		button.size = piece_size
		button.focus_mode = Control.FOCUS_NONE
		button.tooltip_text = PIECE_NAMES[piece_id]
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _can_select(piece_id) else Control.CURSOR_ARROW
		button.modulate = Color(1.0, 0.93, 0.62) if piece_id == selected_piece_id else Color.WHITE
		button.pressed.connect(_on_piece_pressed.bind(piece_id))
		pieces_layer.add_child(button)

	# Стрелки рисуем отдельным проходом, чтобы они всегда были поверх фигур.
	for piece_id in pieces.keys():
		if String(piece_id).ends_with("_castle"):
			_draw_castle_arrow(String(piece_id))


func _draw_castle_arrow(piece_id: String) -> void:
	if not pieces.has(piece_id) or not castle_directions.has(piece_id):
		return

	var direction_key := String(castle_directions[piece_id])
	if not CASTLE_DIRECTION_VECTORS.has(direction_key):
		direction_key = "nw"
	var direction: Vector2 = CASTLE_DIRECTION_VECTORS[direction_key]
	var perpendicular := Vector2(-direction.y, direction.x)
	var cell: Vector2i = pieces[piece_id]
	var center := BOARD_RECT.position + Vector2(
		(cell.x + 0.5) * BOARD_CELL,
		(cell.y + 0.5) * BOARD_CELL
	)

	var tail := center - direction * 2.0
	var tip := center + direction * 17.0
	var head_base := tip - direction * 7.0

	# Тёмный контур, чтобы стрелка читалась и на жёлтой, и на тёмной башне.
	var outline_line := Line2D.new()
	outline_line.points = PackedVector2Array([tail, head_base])
	outline_line.width = 5.6
	outline_line.default_color = Color(0.03, 0.025, 0.015, 0.92)
	outline_line.antialiased = true
	pieces_layer.add_child(outline_line)

	var arrow_line := Line2D.new()
	arrow_line.points = PackedVector2Array([tail, head_base])
	arrow_line.width = 2.6
	arrow_line.default_color = Color(1.0, 0.97, 0.82)
	arrow_line.antialiased = true
	pieces_layer.add_child(arrow_line)

	var outline_head := Polygon2D.new()
	outline_head.polygon = PackedVector2Array([
		tip + direction * 1.4,
		head_base + perpendicular * 6.2,
		head_base - perpendicular * 6.2,
	])
	outline_head.color = Color(0.03, 0.025, 0.015, 0.92)
	pieces_layer.add_child(outline_head)

	var arrow_head := Polygon2D.new()
	arrow_head.polygon = PackedVector2Array([
		tip,
		head_base + perpendicular * 4.3,
		head_base - perpendicular * 4.3,
	])
	arrow_head.color = Color(1.0, 0.97, 0.82)
	arrow_head.antialiased = true
	pieces_layer.add_child(arrow_head)


func _can_select(piece_id: String) -> bool:
	return not game_over and piece_id.begins_with(current_player + "_")


# ---------------------------------------------------------------------------
# Вспомогательные элементы интерфейса
# ---------------------------------------------------------------------------

func _render_overlay() -> void:
	_clear(overlay_layer)
	if not game_over or result.is_empty():
		return

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.005, 0.012, 0.008, 0.74)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay_layer.add_child(dim)

	var panel := Panel.new()
	panel.position = Vector2(182, 88)
	panel.size = Vector2(660, 400)
	panel.add_theme_stylebox_override("panel", _style_box(Color(0.025, 0.070, 0.048, 0.98), PANEL_BORDER, 2, 14))
	overlay_layer.add_child(panel)

	_label(panel, "ИГРА ОКОНЧЕНА", Vector2(0, 18), Vector2(660, 36), 28, GOLD, HORIZONTAL_ALIGNMENT_CENTER)

	var winner_text := "НИЧЬЯ"
	var winner_color := GOLD
	if result["winner"] != "draw":
		winner_text = "ПОБЕДА: " + PLAYER_NAMES[result["winner"]]
		winner_color = PLAYER_COLORS[result["winner"]]
	_label(panel, winner_text, Vector2(0, 54), Vector2(660, 34), 23, winner_color, HORIZONTAL_ALIGNMENT_CENTER)

	var winning_line := "Комбинации обоих игроков равны"
	if result["winner"] != "draw":
		winning_line = "Победная комбинация: " + String(result["winner_name"])
	_label(panel, winning_line, Vector2(0, 92), Vector2(660, 26), 16, GOLD, HORIZONTAL_ALIGNMENT_CENTER)

	_draw_result_column(panel, Rect2(30, 126, 290, 150), "БЕЛЫЕ", result["white"], "white")
	_draw_result_column(panel, Rect2(340, 126, 290, 150), "ЧЁРНЫЕ", result["black"], "black")

	_label(
		panel,
		"Показаны только карты, образующие комбинацию",
		Vector2(0, 284),
		Vector2(660, 20),
		11,
		TEXT_DIM,
		HORIZONTAL_ALIGNMENT_CENTER
	)

	var button := _make_button(panel, "НОВАЯ ИГРА", Vector2(235, 330), Vector2(190, 38))
	button.pressed.connect(_on_new_game_pressed)


func _draw_result_column(parent: Control, rect: Rect2, title: String, hand: Dictionary, player: String) -> void:
	var panel := Panel.new()
	panel.position = rect.position
	panel.size = rect.size
	panel.add_theme_stylebox_override("panel", _style_box(Color(0.035, 0.10, 0.068, 0.92), Color(0.50, 0.44, 0.26, 0.50), 1, 8))
	parent.add_child(panel)

	_label(panel, title, Vector2(12, 8), Vector2(266, 24), 14, PLAYER_COLORS[player])
	_label(panel, String(hand.get("display_name", hand["name"])), Vector2(12, 36), Vector2(266, 28), 19, TEXT_MAIN)
	var combination_cards := Poker.combination_cards(hand["cards"], hand["score"])
	var cards_text := _cards_text(combination_cards)
	var description := _label(panel, cards_text, Vector2(12, 70), Vector2(266, 70), 12, TEXT_DIM)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _update_status() -> void:
	_update_hearts()

	if game_over:
		if result["winner"] == "draw":
			turn_label.text = "НИЧЬЯ"
			turn_label.add_theme_color_override("font_color", GOLD)
			hint_label.text = "Комбинации обоих игроков равны."
		else:
			turn_label.text = "ПОБЕДА: " + PLAYER_NAMES[result["winner"]]
			turn_label.add_theme_color_override("font_color", PLAYER_COLORS[result["winner"]])
			hint_label.text = "Победная комбинация: " + String(result["winner_name"]) + "."
	else:
		turn_label.text = "ХОД: " + PLAYER_NAMES[current_player]
		turn_label.add_theme_color_override("font_color", PLAYER_COLORS[current_player])

		var castle_id := current_player + "_castle"
		if selected_piece_id == castle_id and pieces.has(castle_id):
			hint_label.text = "Клетка — ход, «Повернуть» — поворот стрелки на 90°."
		elif not selected_piece_id.is_empty():
			hint_label.text = "Выберите соседнюю клетку для хода."
		elif not _has_any_action(current_player):
			hint_label.text = "Нет доступных ходов — пропустите ход."
		elif not _player_has_pieces(_other_player(current_player)):
			hint_label.text = "Фигуры соперника потеряны. Заполните 5 общих карт."
		else:
			hint_label.text = "Выберите своего короля или башню, либо возьмите карту."

	var filled := 0
	for card in community:
		if card != null:
			filled += 1
	table_label.text = "Общие карты: %d / 5" % filled
	deck_label.text = "Осталось в колоде: %d" % deck.size()

	collect_button.text = "ВЗЯТЬ КАРТУ"
	collect_button.disabled = game_over or not _can_collect_for(current_player)

	var current_castle := current_player + "_castle"
	rotate_button.disabled = game_over or selected_piece_id != current_castle or not pieces.has(current_castle)
	skip_button.visible = not game_over and not _has_any_action(current_player)


func _update_hearts() -> void:
	white_hearts_label.text = _hearts_text("white")
	black_hearts_label.text = _hearts_text("black")


func _hearts_text(player: String) -> String:
	if not pieces.has(player + "_king"):
		return ""
	var count := int(king_hp.get(player, 0))
	var text := ""
	for _i in range(count):
		text += "♥ "
	return text.strip_edges()


func _cards_text(cards: Array) -> String:
	var sorted := cards.duplicate()
	sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["rank"]) > int(b["rank"])
	)

	var parts: Array = []
	for card in sorted:
		parts.append(_card_label(card))
	return ", ".join(PackedStringArray(parts))


func _card_label(card: Dictionary) -> String:
	return String(RANK_LABEL[int(card["rank"])]) + String(SUIT_SYMBOL[String(card["suit"])])


func _make_invisible_button(parent: Control, button_size: Vector2) -> Button:
	var button := Button.new()
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	button.position = Vector2.ZERO
	button.size = button_size
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(button)
	return button


func _make_button(parent: Control, text: String, position: Vector2, button_size: Vector2) -> Button:
	var button := Button.new()
	button.text = text
	button.position = position
	button.size = button_size
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 13)
	button.add_theme_color_override("font_color", Color(0.97, 0.93, 0.78))
	button.add_theme_color_override("font_hover_color", Color(1.0, 0.98, 0.86))
	button.add_theme_color_override("font_pressed_color", Color(0.82, 0.78, 0.62))
	button.add_theme_color_override("font_disabled_color", Color(0.52, 0.56, 0.50, 0.65))
	button.add_theme_stylebox_override("normal", _style_box(Color(0.055, 0.15, 0.095, 0.96), Color(0.66, 0.56, 0.30, 0.85), 1, 7))
	button.add_theme_stylebox_override("hover", _style_box(Color(0.085, 0.22, 0.14, 0.98), Color(0.92, 0.78, 0.40, 0.95), 1, 7))
	button.add_theme_stylebox_override("pressed", _style_box(Color(0.04, 0.11, 0.072, 0.98), Color(0.80, 0.68, 0.34, 0.95), 1, 7))
	button.add_theme_stylebox_override("disabled", _style_box(Color(0.04, 0.08, 0.06, 0.72), Color(0.35, 0.32, 0.22, 0.55), 1, 7))
	parent.add_child(button)
	return button


func _label(
	parent: Node,
	text: String,
	position: Vector2,
	label_size: Vector2,
	font_size: int,
	color: Color,
	alignment := HORIZONTAL_ALIGNMENT_LEFT
) -> Label:
	var label := Label.new()
	label.text = text
	label.position = position
	label.size = label_size
	label.horizontal_alignment = alignment
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.72))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


func _style_box(bg: Color, border: Color, border_width: int, radius: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.border_width_left = border_width
	box.border_width_top = border_width
	box.border_width_right = border_width
	box.border_width_bottom = border_width
	box.corner_radius_top_left = radius
	box.corner_radius_top_right = radius
	box.corner_radius_bottom_left = radius
	box.corner_radius_bottom_right = radius
	return box


func _clear(layer: Node) -> void:
	for child in layer.get_children():
		layer.remove_child(child)
		child.queue_free()

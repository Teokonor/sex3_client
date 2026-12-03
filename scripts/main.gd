extends Control

## Клиент игры «Покерный двор».
## Состояние матча приходит с FastAPI-сервера; клиент отправляет только команды ходов.

const DEFAULT_SERVER_URL := "ws://176.53.245.145:3322/ws"
const EMPTY_FIELD_TEXTURE := preload("res://sprites/cards/m_0.png")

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
const ADJACENT_OFFSETS := [
	Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1),
	Vector2i(-1, 0), Vector2i(1, 0),
	Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1),
]
const KNIGHT_OFFSETS := [
	Vector2i(1, -2), Vector2i(2, -1), Vector2i(2, 1), Vector2i(1, 2),
	Vector2i(-1, 2), Vector2i(-2, 1), Vector2i(-2, -1), Vector2i(-1, -2),
]
const ROOK_DIRECTIONS := [
	Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
]
const BISHOP_DIRECTIONS := [
	Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1),
]
const QUEEN_DIRECTIONS := [
	Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
	Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1),
]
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

var deck_count := 0
var board: Array = []
var community: Array = [null, null, null, null, null]
var hands: Dictionary = {"white": [], "black": []}
var pieces: Dictionary = {}
var king_hp := {"white": 0, "black": 0}
var castle_directions := {}
var current_player := ""
var selected_piece_id := ""
var game_over := false
var result: Dictionary = {}

var my_side := ""
var opponent_side := ""
var network_state := "idle"
var server_error := ""
var socket: WebSocketPeer = null
var pending_find := false
var pending_action := false
var confirm_exit := false
var server_url := DEFAULT_SERVER_URL
var card_texture_cache: Dictionary = {}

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
var skip_button: Button
var action_button: Button
var own_hand_label: Label
var opponent_info_label: Label
var own_hearts_label: Label
var opponent_hearts_label: Label
var piece_material: ShaderMaterial


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--server="):
			server_url = argument.substr("--server=".length())
	_build_static_ui()
	_clear_game_view()
	_render()
	_center_window()


func _center_window() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var screen_size := DisplayServer.screen_get_size()
	var window_size := DisplayServer.window_get_size()
	DisplayServer.window_set_position(Vector2i(
		maxi(0, (screen_size.x - window_size.x) / 2),
		maxi(0, (screen_size.y - window_size.y) / 2)
	))


func _process(_delta: float) -> void:
	_poll_network()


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
	_label(ui_layer, "сетевая партия · фигуры и карты", Vector2(30, 46), Vector2(280, 22), 11, TEXT_DIM)

	_label(ui_layer, "ОБЩИЕ КАРТЫ", Vector2(30, 104), Vector2(160, 22), 12, TEXT_DIM)
	opponent_info_label = _label(ui_layer, "СОПЕРНИК", Vector2(250, 31), Vector2(165, 24), 12, TEXT_DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	own_hand_label = _label(ui_layer, "ВАША РУКА", Vector2(250, 514), Vector2(165, 24), 12, TEXT_DIM, HORIZONTAL_ALIGNMENT_RIGHT)

	opponent_hearts_label = _label(ui_layer, "", Vector2(584, 31), Vector2(110, 26), 18, HEART_COLOR)
	own_hearts_label = _label(ui_layer, "", Vector2(584, 509), Vector2(110, 26), 18, HEART_COLOR)

	_build_status_panel()
	_build_rules_panel()

	collect_button = _make_button(ui_layer, "ВЗЯТЬ КАРТУ", Vector2(28, 468), Vector2(154, 32))
	collect_button.pressed.connect(_on_collect_pressed)

	skip_button = _make_button(ui_layer, "ПРОПУСТИТЬ ХОД", Vector2(28, 506), Vector2(154, 32))
	skip_button.pressed.connect(_on_skip_pressed)
	skip_button.visible = false

	action_button = _make_button(ui_layer, "НОВАЯ ИГРА", Vector2(710, 528), Vector2(292, 36))
	action_button.pressed.connect(_on_main_action_pressed)


func _build_status_panel() -> void:
	var panel := Panel.new()
	panel.position = Vector2(710, 18)
	panel.size = Vector2(292, 150)
	panel.add_theme_stylebox_override("panel", _style_box(PANEL_BG, PANEL_BORDER, 1, 10))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(panel)

	turn_label = _label(panel, "НЕТ МАТЧА", Vector2(16, 10), Vector2(260, 30), 21, TEXT_MAIN)
	table_label = _label(panel, "Общие карты: 0 / 5", Vector2(16, 44), Vector2(260, 22), 13, TEXT_MAIN)
	deck_label = _label(panel, "В колоде: 0", Vector2(16, 66), Vector2(260, 22), 13, TEXT_DIM)
	hint_label = _label(panel, "Нажмите «Новая игра» для поиска соперника.", Vector2(16, 94), Vector2(260, 46), 11, TEXT_DIM)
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
		"Фигура ходит на 1 клетку.\n"
		+ "На картах: валет — конь,\n"
		+ "дама — слон, король — ладья,\n"
		+ "туз — ферзь.\n\n"
		+ "«Взять карту» — сразу влево.\n"
		+ "Стрелка башни защищает 3\n"
		+ "клетки. ◀ ▶ — поворот.\n"
		+ "Голубые — ваша защита,\n"
		+ "красные — защита врага.\n"
		+ "Вход на чужую защиту: −1 ♥.\n\n"
		+ "У короля 2 ♥. Без жизней башня\n"
		+ "становится королём с 2 ♥, потом\n"
		+ "фигуры исчезают.\n"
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
# Сеть и состояние матча
# ---------------------------------------------------------------------------

func _start_matchmaking() -> void:
	server_error = ""
	pending_action = false
	confirm_exit = false
	game_over = false
	result = {}
	my_side = ""
	opponent_side = ""
	_clear_game_view()
	network_state = "connecting"
	_render()

	if socket != null:
		var ready_state := socket.get_ready_state()
		if ready_state == WebSocketPeer.STATE_OPEN:
			_send_find_match()
			return
		if ready_state == WebSocketPeer.STATE_CONNECTING:
			pending_find = true
			return
		socket.close()
		socket = null

	socket = WebSocketPeer.new()
	pending_find = true
	var connect_error := socket.connect_to_url(server_url)
	if connect_error != OK:
		socket = null
		pending_find = false
		network_state = "error"
		server_error = "Не удалось подключиться к серверу."
		_render()


func _send_find_match() -> void:
	if socket == null or socket.get_ready_state() != WebSocketPeer.STATE_OPEN:
		pending_find = true
		return

	pending_find = false
	var send_error := socket.send_text(JSON.stringify({"type": "find_match"}))
	if send_error != OK:
		network_state = "error"
		server_error = "Не удалось отправить запрос поиска."
		_render()
		return

	network_state = "searching"
	_render()


func _cancel_search() -> void:
	pending_find = false
	pending_action = false
	confirm_exit = false
	if socket != null:
		if socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
			_send_json({"type": "cancel_search"})
		else:
			socket.close()
			socket = null
	network_state = "idle"
	my_side = ""
	opponent_side = ""
	_clear_game_view()
	_render()


func _poll_network() -> void:
	if socket == null:
		return

	socket.poll()
	var ready_state := socket.get_ready_state()

	if ready_state == WebSocketPeer.STATE_OPEN:
		while socket.get_available_packet_count() > 0:
			var packet := socket.get_packet()
			if socket.was_string_packet():
				_handle_server_text(packet.get_string_from_utf8())
		if pending_find:
			_send_find_match()
	elif ready_state == WebSocketPeer.STATE_CLOSED:
		if network_state != "idle" and network_state != "error":
			network_state = "error"
			server_error = "Соединение с сервером потеряно."
			pending_action = false
			pending_find = false
			_render()
		socket = null


func _handle_server_text(text: String) -> void:
	var parsed = JSON.parse_string(text)
	if not parsed is Dictionary:
		return

	var message: Dictionary = parsed
	var message_type := String(message.get("type", ""))
	match message_type:
		"hello", "pong":
			pass
		"searching":
			network_state = "searching"
			pending_action = false
			_render()
		"match_found", "state":
			var state_value = message.get("state")
			if state_value is Dictionary:
				_apply_server_state(state_value)
				network_state = "playing"
				pending_action = false
				server_error = ""
				_render()
		"error":
			server_error = String(message.get("message", "Ошибка сервера."))
			pending_action = false
			if network_state != "playing":
				network_state = "error"
			_render()
		"opponent_left":
			network_state = "opponent_left"
			pending_action = false
			confirm_exit = false
			selected_piece_id = ""
			_render()
		"resigned":
			_enter_lobby()


func _apply_server_state(state: Dictionary) -> void:
	my_side = String(state.get("you", ""))
	opponent_side = String(state.get("opponent", _other_player(my_side)))

	var board_payload = state.get("board", [])
	board = []
	if board_payload is Array:
		for card_payload in board_payload:
			board.append(_card_from_network(card_payload))
	while board.size() < BOARD_SIZE * BOARD_SIZE:
		board.append(null)

	var community_payload = state.get("community", [])
	community = []
	if community_payload is Array:
		for card_payload in community_payload:
			community.append(_card_from_network(card_payload))
	while community.size() < 5:
		community.append(null)

	pieces = {}
	var pieces_payload = state.get("pieces", {})
	if pieces_payload is Dictionary:
		for piece_id in pieces_payload.keys():
			var cell = pieces_payload[piece_id]
			if cell is Array and cell.size() >= 2:
				pieces[String(piece_id)] = Vector2i(int(cell[0]), int(cell[1]))

	castle_directions = {}
	var directions_payload = state.get("castle_directions", {})
	if directions_payload is Dictionary:
		for castle_id in directions_payload.keys():
			castle_directions[String(castle_id)] = String(directions_payload[castle_id])

	var hp_payload = state.get("hp", {})
	king_hp = {
		"white": int(hp_payload.get("white", 0)) if hp_payload is Dictionary else 0,
		"black": int(hp_payload.get("black", 0)) if hp_payload is Dictionary else 0,
	}

	hands = {"white": [], "black": []}
	var hand_payload = state.get("hand", [])
	if my_side != "" and hand_payload is Array:
		for card_payload in hand_payload:
			hands[my_side].append(_card_from_network(card_payload))

	var opponent_hand_payload = state.get("opponent_hand")
	if my_side != "" and opponent_side != "" and opponent_hand_payload is Array:
		for card_payload in opponent_hand_payload:
			hands[opponent_side].append(_card_from_network(card_payload))

	current_player = String(state.get("current_player", ""))
	deck_count = int(state.get("deck_count", 0))
	game_over = bool(state.get("game_over", false))
	if game_over:
		confirm_exit = false
	var result_value = state.get("result")
	result = result_value if result_value is Dictionary else {}
	selected_piece_id = ""


func _card_from_network(payload):
	if payload == null or not payload is Dictionary:
		return null

	var card_id := String(payload.get("id", ""))
	var rank := int(payload.get("rank", 0))
	var suit := String(payload.get("suit", ""))
	if card_id.is_empty():
		return null

	return {
		"id": card_id,
		"rank": rank,
		"suit": suit,
		"texture": _texture_for_card(card_id),
	}


func _texture_for_card(card_id: String) -> Texture2D:
	if not card_texture_cache.has(card_id):
		card_texture_cache[card_id] = load("res://sprites/cards/%s.png" % card_id)
	return card_texture_cache[card_id]


func _clear_game_view() -> void:
	board = []
	for _i in range(BOARD_SIZE * BOARD_SIZE):
		board.append(null)
	community = [null, null, null, null, null]
	hands = {"white": [], "black": []}
	pieces = {}
	king_hp = {"white": 0, "black": 0}
	castle_directions = {}
	current_player = ""
	selected_piece_id = ""
	game_over = false
	result = {}
	deck_count = 0


func _send_json(payload: Dictionary) -> bool:
	if socket == null or socket.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return false
	return socket.send_text(JSON.stringify(payload)) == OK


func _send_action(action: String, extra: Dictionary = {}) -> void:
	if not _can_interact():
		return

	var payload := {"type": "action", "action": action}
	for key in extra.keys():
		payload[key] = extra[key]

	if not _send_json(payload):
		network_state = "error"
		server_error = "Соединение с сервером потеряно."
		_render()
		return

	pending_action = true
	selected_piece_id = ""
	server_error = ""
	_render()


func _can_interact() -> bool:
	return (
		network_state == "playing"
		and not game_over
		and not pending_action
		and my_side != ""
		and current_player == my_side
	)


# ---------------------------------------------------------------------------
# Ходы
# ---------------------------------------------------------------------------

func _on_piece_pressed(piece_id: String) -> void:
	if not _can_interact():
		return
	if not piece_id.begins_with(my_side + "_"):
		return

	server_error = ""
	selected_piece_id = "" if selected_piece_id == piece_id else piece_id
	_render()


func _on_board_cell_pressed(cell: Vector2i) -> void:
	if not _can_interact() or selected_piece_id.is_empty():
		return
	if _is_occupied(cell):
		return
	if not _is_move_target(cell):
		return

	_send_action("move", {
		"piece": selected_piece_id,
		"to": [cell.x, cell.y],
	})


func _rotate_castle(step: int) -> void:
	if not _can_interact():
		return

	var castle_id := my_side + "_castle"
	if selected_piece_id != castle_id or not pieces.has(castle_id):
		return

	_send_action("rotate", {"step": step})


func _on_collect_pressed() -> void:
	if not _can_interact() or not _can_collect_for(my_side):
		return
	_send_action("collect")


func _on_skip_pressed() -> void:
	if not _can_interact() or _has_any_action(my_side):
		return
	_send_action("skip")


func _on_main_action_pressed() -> void:
	if network_state == "playing" and not game_over:
		_request_exit()
	else:
		_on_new_game_pressed()


func _on_new_game_pressed() -> void:
	_start_matchmaking()


func _request_exit() -> void:
	if network_state != "playing" or game_over:
		return
	confirm_exit = true
	_render()


func _cancel_exit() -> void:
	confirm_exit = false
	_render()


func _confirm_exit() -> void:
	confirm_exit = false
	if _send_json({"type": "resign"}):
		_enter_lobby()
	else:
		network_state = "error"
		server_error = "Не удалось выйти из игры: соединение потеряно."
		_render()


func _enter_lobby() -> void:
	pending_action = false
	pending_find = false
	confirm_exit = false
	network_state = "idle"
	my_side = ""
	opponent_side = ""
	_clear_game_view()
	_render()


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
		if not _movement_targets(piece_id).is_empty():
			return true
	return false


func _card_under_piece(piece_id: String):
	if not pieces.has(piece_id):
		return null
	var cell: Vector2i = pieces[piece_id]
	return board[_cell_index(cell)]


func _movement_mode(piece_id: String) -> String:
	var card = _card_under_piece(piece_id)
	if card == null:
		return "adjacent"

	match int(card["rank"]):
		11:
			return "knight"
		12:
			return "bishop"
		13:
			return "rook"
		14:
			return "queen"
		_:
			return "adjacent"


func _movement_targets(piece_id: String) -> Array[Vector2i]:
	var targets: Array[Vector2i] = []
	if not pieces.has(piece_id):
		return targets

	var origin: Vector2i = pieces[piece_id]
	var mode := _movement_mode(piece_id)
	match mode:
		"knight":
			for offset in KNIGHT_OFFSETS:
				var target: Vector2i = origin + offset
				if _in_bounds(target) and not _is_occupied(target, piece_id):
					targets.append(target)
		"bishop", "rook", "queen":
			var directions: Array = BISHOP_DIRECTIONS
			if mode == "rook":
				directions = ROOK_DIRECTIONS
			elif mode == "queen":
				directions = QUEEN_DIRECTIONS

			for direction in directions:
				var target: Vector2i = origin + direction
				while _in_bounds(target):
					if _is_occupied(target, piece_id):
						break
					targets.append(target)
					target += direction
		_:
			for offset in ADJACENT_OFFSETS:
				var target: Vector2i = origin + offset
				if _in_bounds(target) and not _is_occupied(target, piece_id):
					targets.append(target)

	return targets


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


func _is_move_target(cell: Vector2i) -> bool:
	if selected_piece_id.is_empty() or not pieces.has(selected_piece_id):
		return false
	return _movement_targets(selected_piece_id).has(cell)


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


func _display_cell(cell: Vector2i) -> Vector2i:
	if my_side == "black":
		return Vector2i(BOARD_SIZE - 1 - cell.x, BOARD_SIZE - 1 - cell.y)
	return cell


func _board_cell_center(cell: Vector2i) -> Vector2:
	var shown := _display_cell(cell)
	return BOARD_RECT.position + Vector2(
		(shown.x + 0.5) * BOARD_CELL,
		(shown.y + 0.5) * BOARD_CELL
	)


func _display_direction_vector(direction_key: String) -> Vector2:
	var direction: Vector2 = CASTLE_DIRECTION_VECTORS.get(direction_key, CASTLE_DIRECTION_VECTORS["nw"])
	if my_side == "black":
		return -direction
	return direction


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
	var own_protected := black_protected if my_side == "black" else white_protected
	var enemy_protected := white_protected if my_side == "black" else black_protected

	for y in range(BOARD_SIZE):
		for x in range(BOARD_SIZE):
			var cell := Vector2i(x, y)
			var shown_cell := _display_cell(cell)
			var cell_pos := BOARD_RECT.position + Vector2(shown_cell.x * BOARD_CELL, shown_cell.y * BOARD_CELL)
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
				var empty_texture := TextureRect.new()
				empty_texture.texture = EMPTY_FIELD_TEXTURE
				empty_texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				empty_texture.stretch_mode = TextureRect.STRETCH_SCALE
				empty_texture.position = Vector2(inset, inset)
				empty_texture.size = card_size
				empty_texture.mouse_filter = Control.MOUSE_FILTER_IGNORE
				holder.add_child(empty_texture)

			var own_here := own_protected.has(cell)
			var enemy_here := enemy_protected.has(cell)
			if own_here or enemy_here:
				var protection := ColorRect.new()
				protection.position = Vector2(inset, inset)
				protection.size = card_size
				if own_here and enemy_here:
					protection.color = PROTECTED_BOTH
				elif own_here:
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

	if opponent_side != "" and not hands.get(opponent_side, []).is_empty():
		_draw_hand(hands[opponent_side], Vector2(HAND_X, HAND_TOP_Y))
	if my_side != "":
		_draw_hand(hands.get(my_side, []), Vector2(HAND_X, HAND_BOTTOM_Y))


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
		var center := _board_cell_center(cell)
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

	var selected_castle := my_side + "_castle"
	if _can_interact() and selected_piece_id == selected_castle and pieces.has(selected_castle):
		_draw_rotate_controls(selected_castle)


func _draw_rotate_controls(castle_id: String) -> void:
	var cell: Vector2i = pieces[castle_id]
	var center := _board_cell_center(cell)
	var button_size := Vector2(20, 20)
	var top := center.y - button_size.y * 0.5
	_add_rotate_button("◀", Vector2(center.x - 29.0, top), -1, "Повернуть влево")
	_add_rotate_button("▶", Vector2(center.x + 9.0, top), 1, "Повернуть вправо")


func _add_rotate_button(text: String, position: Vector2, step: int, tooltip: String) -> void:
	var button := Button.new()
	button.text = text
	button.position = position
	button.size = Vector2(20, 20)
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.tooltip_text = tooltip
	button.add_theme_font_size_override("font_size", 10)
	button.add_theme_color_override("font_color", Color(1.0, 0.97, 0.82))
	button.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))
	button.add_theme_color_override("font_pressed_color", Color(0.85, 0.80, 0.62))
	button.add_theme_stylebox_override("normal", _style_box(Color(0.025, 0.07, 0.05, 0.96), GOLD, 1, 10))
	button.add_theme_stylebox_override("hover", _style_box(Color(0.09, 0.22, 0.14, 0.98), Color(1.0, 0.86, 0.48), 1, 10))
	button.add_theme_stylebox_override("pressed", _style_box(Color(0.04, 0.11, 0.072, 0.98), Color(0.80, 0.68, 0.34), 1, 10))
	button.pressed.connect(_rotate_castle.bind(step))
	pieces_layer.add_child(button)


func _draw_castle_arrow(piece_id: String) -> void:
	if not pieces.has(piece_id) or not castle_directions.has(piece_id):
		return

	var direction_key := String(castle_directions[piece_id])
	if not CASTLE_DIRECTION_VECTORS.has(direction_key):
		direction_key = "nw"
	var direction := _display_direction_vector(direction_key)
	var perpendicular := Vector2(-direction.y, direction.x)
	var cell: Vector2i = pieces[piece_id]
	var center := _board_cell_center(cell)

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
	return _can_interact() and my_side != "" and piece_id.begins_with(my_side + "_")


# ---------------------------------------------------------------------------
# Вспомогательные элементы интерфейса
# ---------------------------------------------------------------------------

func _render_overlay() -> void:
	_clear(overlay_layer)

	if confirm_exit:
		_draw_exit_confirm_overlay()
		return

	if network_state in ["connecting", "searching", "error", "opponent_left"]:
		_draw_network_overlay()
		return

	if game_over and not result.is_empty():
		_draw_game_over_overlay()


func _draw_exit_confirm_overlay() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.005, 0.012, 0.008, 0.74)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay_layer.add_child(dim)

	var panel := Panel.new()
	panel.position = Vector2(252, 158)
	panel.size = Vector2(520, 260)
	panel.add_theme_stylebox_override("panel", _style_box(Color(0.025, 0.070, 0.048, 0.98), PANEL_BORDER, 2, 14))
	overlay_layer.add_child(panel)

	_label(panel, "ВЫЙТИ ИЗ ИГРЫ?", Vector2(0, 34), Vector2(520, 34), 24, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	var body := _label(
		panel,
		"Сопернику будет засчитана победа.",
		Vector2(40, 94),
		Vector2(440, 40),
		14,
		TEXT_MAIN,
		HORIZONTAL_ALIGNMENT_CENTER
	)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var yes_button := _make_button(panel, "ДА, ВЫЙТИ", Vector2(40, 190), Vector2(190, 38))
	yes_button.pressed.connect(_confirm_exit)
	var no_button := _make_button(panel, "ОТМЕНА", Vector2(290, 190), Vector2(190, 38))
	no_button.pressed.connect(_cancel_exit)


func _draw_network_overlay() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.005, 0.012, 0.008, 0.74)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay_layer.add_child(dim)

	var panel := Panel.new()
	panel.position = Vector2(242, 158)
	panel.size = Vector2(540, 260)
	panel.add_theme_stylebox_override("panel", _style_box(Color(0.025, 0.070, 0.048, 0.98), PANEL_BORDER, 2, 14))
	overlay_layer.add_child(panel)

	var title := "ПОДКЛЮЧЕНИЕ"
	var body := "Подключаемся к серверу..."
	match network_state:
		"searching":
			title = "ПОИСК СОПЕРНИКА"
			body = "Ожидание второго игрока..."
		"error":
			title = "ОШИБКА"
			body = server_error if not server_error.is_empty() else "Не удалось выполнить запрос."
		"opponent_left":
			title = "СОПЕРНИК ВЫШЕЛ"
			body = "Матч завершён. Можно искать нового соперника."

	_label(panel, title, Vector2(0, 34), Vector2(540, 34), 24, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	var body_label := _label(panel, body, Vector2(40, 94), Vector2(460, 80), 14, TEXT_MAIN, HORIZONTAL_ALIGNMENT_CENTER)
	body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var button := _make_button(
		panel,
		"ОТМЕНА" if network_state in ["connecting", "searching"] else "НОВАЯ ИГРА",
		Vector2(175, 196),
		Vector2(190, 38)
	)
	if network_state in ["connecting", "searching"]:
		button.pressed.connect(_cancel_search)
	else:
		button.pressed.connect(_start_matchmaking)


func _draw_game_over_overlay() -> void:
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

	var winner := String(result.get("winner", "draw"))
	var reason := String(result.get("reason", "showdown"))

	if reason == "opponent_left":
		_label(panel, "СОПЕРНИК ПОКИНУЛ ИГРУ", Vector2(0, 30), Vector2(660, 36), 26, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
		var left_text := "ПОБЕДА" if winner == my_side else "ИГРА ЗАВЕРШЕНА"
		var left_color: Color = PLAYER_COLORS.get(my_side, TEXT_MAIN) if winner == my_side else TEXT_MAIN
		_label(panel, left_text, Vector2(0, 78), Vector2(660, 34), 23, left_color, HORIZONTAL_ALIGNMENT_CENTER)
		var left_body := (
			"Соперник покинул игру. Вам засчитана победа."
			if winner == my_side
			else "Вы покинули игру."
		)
		_label(panel, left_body, Vector2(40, 140), Vector2(580, 60), 15, TEXT_MAIN, HORIZONTAL_ALIGNMENT_CENTER)
		var exit_button := _make_button(panel, "НОВАЯ ИГРА", Vector2(235, 330), Vector2(190, 38))
		exit_button.pressed.connect(_on_new_game_pressed)
		return

	_label(panel, "ИГРА ОКОНЧЕНА", Vector2(0, 18), Vector2(660, 36), 28, GOLD, HORIZONTAL_ALIGNMENT_CENTER)

	var winner_text := "НИЧЬЯ"
	var winner_color := GOLD
	if winner == my_side:
		winner_text = "ПОБЕДА"
		winner_color = PLAYER_COLORS[my_side]
	elif winner != "draw":
		winner_text = "ПОРАЖЕНИЕ"
		winner_color = PLAYER_COLORS.get(winner, TEXT_MAIN)
	_label(panel, winner_text, Vector2(0, 54), Vector2(660, 34), 23, winner_color, HORIZONTAL_ALIGNMENT_CENTER)

	var winning_line := "Комбинации обоих игроков равны"
	if winner != "draw":
		winning_line = "Победная комбинация: " + String(result.get("winner_name", ""))
	_label(panel, winning_line, Vector2(0, 92), Vector2(660, 26), 16, GOLD, HORIZONTAL_ALIGNMENT_CENTER)

	var own_result: Dictionary = result.get(my_side, {})
	var opponent_result: Dictionary = result.get(opponent_side, {})
	var own_cards: Array = own_result.get("cards", [])
	var opponent_cards: Array = opponent_result.get("cards", [])
	_draw_result_column(
		panel,
		Rect2(30, 126, 290, 150),
		"ВЫ · " + PLAYER_NAMES.get(my_side, ""),
		my_side,
		String(own_result.get("display_name", "—")),
		own_cards
	)
	_draw_result_column(
		panel,
		Rect2(340, 126, 290, 150),
		"СОПЕРНИК · " + PLAYER_NAMES.get(opponent_side, ""),
		opponent_side,
		String(opponent_result.get("display_name", "—")),
		opponent_cards
	)

	_label(
		panel,
		"Итоговые комбинации открыты",
		Vector2(0, 284),
		Vector2(660, 20),
		11,
		TEXT_DIM,
		HORIZONTAL_ALIGNMENT_CENTER
	)

	var button := _make_button(panel, "НОВАЯ ИГРА", Vector2(235, 330), Vector2(190, 38))
	button.pressed.connect(_on_new_game_pressed)


func _draw_result_column(
	parent: Control,
	rect: Rect2,
	title: String,
	player: String,
	display_name: String,
	cards: Array
) -> void:
	var panel := Panel.new()
	panel.position = rect.position
	panel.size = rect.size
	panel.add_theme_stylebox_override("panel", _style_box(Color(0.035, 0.10, 0.068, 0.92), Color(0.50, 0.44, 0.26, 0.50), 1, 8))
	parent.add_child(panel)

	_label(panel, title, Vector2(12, 8), Vector2(266, 24), 14, PLAYER_COLORS.get(player, TEXT_MAIN))
	_label(panel, display_name, Vector2(12, 36), Vector2(266, 28), 19, TEXT_MAIN)

	var description := _label(panel, _cards_text(cards), Vector2(12, 70), Vector2(266, 70), 12, TEXT_DIM)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _update_status() -> void:
	_update_hearts()
	_update_player_labels()

	match network_state:
		"idle":
			turn_label.text = "НЕТ МАТЧА"
			turn_label.add_theme_color_override("font_color", TEXT_MAIN)
			hint_label.text = "Нажмите «Новая игра» для поиска соперника."
		"connecting":
			turn_label.text = "ПОДКЛЮЧЕНИЕ"
			turn_label.add_theme_color_override("font_color", GOLD)
			hint_label.text = "Соединяемся с сервером..."
		"searching":
			turn_label.text = "ПОИСК СОПЕРНИКА"
			turn_label.add_theme_color_override("font_color", GOLD)
			hint_label.text = "Ожидание второго игрока..."
		"error":
			turn_label.text = "ОШИБКА"
			turn_label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.40))
			hint_label.text = server_error
		"opponent_left":
			turn_label.text = "СОПЕРНИК ВЫШЕЛ"
			turn_label.add_theme_color_override("font_color", Color(1.0, 0.55, 0.40))
			hint_label.text = "Нажмите «Новая игра», чтобы искать нового соперника."
		"playing":
			if game_over:
				turn_label.text = "ИГРА ОКОНЧЕНА"
				turn_label.add_theme_color_override("font_color", GOLD)
				if String(result.get("winner", "draw")) == "draw":
					hint_label.text = "Комбинации обоих игроков равны."
				else:
					hint_label.text = "Победная комбинация: " + String(result.get("winner_name", "")) + "."
			else:
				if current_player == my_side:
					turn_label.text = "ВАШ ХОД"
					turn_label.add_theme_color_override("font_color", PLAYER_COLORS[my_side])
				else:
					turn_label.text = "ХОД СОПЕРНИКА"
					turn_label.add_theme_color_override("font_color", PLAYER_COLORS.get(opponent_side, TEXT_MAIN))

				if not server_error.is_empty():
					hint_label.text = server_error
				elif pending_action:
					hint_label.text = "Ход отправлен. Ожидаем ответ сервера..."
				elif current_player != my_side:
					hint_label.text = "Ожидайте хода соперника."
				else:
					var castle_id := my_side + "_castle"
					if selected_piece_id == castle_id and pieces.has(castle_id):
						hint_label.text = _movement_hint(selected_piece_id) + " Кнопки ◀ ▶ — поворот."
					elif not selected_piece_id.is_empty():
						hint_label.text = _movement_hint(selected_piece_id)
					elif not _has_any_action(my_side):
						hint_label.text = "Нет доступных ходов — пропустите ход."
					elif not _player_has_pieces(opponent_side):
						hint_label.text = "Фигуры соперника потеряны. Заполните 5 общих карт."
					else:
						hint_label.text = "Выберите своего короля или башню, либо возьмите карту."

	var filled := 0
	for card in community:
		if card != null:
			filled += 1
	table_label.text = "Общие карты: %d / 5" % filled
	deck_label.text = "В колоде: %d" % deck_count

	collect_button.disabled = not _can_interact() or not _can_collect_for(my_side)
	skip_button.visible = _can_interact() and not _has_any_action(my_side)
	action_button.text = (
		"ВЫЙТИ ИЗ ИГРЫ"
		if network_state == "playing" and not game_over
		else "НОВАЯ ИГРА"
	)


func _update_player_labels() -> void:
	if my_side.is_empty():
		own_hand_label.text = "ВАША РУКА"
		opponent_info_label.text = "СОПЕРНИК"
		own_hand_label.add_theme_color_override("font_color", TEXT_DIM)
		opponent_info_label.add_theme_color_override("font_color", TEXT_DIM)
		return

	own_hand_label.text = "ВАША РУКА · " + PLAYER_NAMES[my_side]
	opponent_info_label.text = "СОПЕРНИК · " + PLAYER_NAMES.get(opponent_side, "")
	own_hand_label.add_theme_color_override("font_color", PLAYER_COLORS[my_side])
	opponent_info_label.add_theme_color_override("font_color", PLAYER_COLORS.get(opponent_side, TEXT_DIM))


func _movement_hint(piece_id: String) -> String:
	match _movement_mode(piece_id):
		"knight":
			return "Валет: ход коня. Выберите клетку."
		"bishop":
			return "Дама: ход слона. Выберите клетку."
		"rook":
			return "Король: ход ладьи. Выберите клетку."
		"queen":
			return "Туз: ход ферзя. Выберите клетку."
		_:
			return "Выберите соседнюю клетку для хода."


func _update_hearts() -> void:
	own_hearts_label.text = _hearts_text(my_side)
	opponent_hearts_label.text = _hearts_text(opponent_side)


func _hearts_text(player: String) -> String:
	if player.is_empty() or not pieces.has(player + "_king"):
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

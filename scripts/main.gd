extends Control

## Клиент игры «Покерный дворф».
## Состояние матча приходит с FastAPI-сервера; клиент отправляет только команды ходов.

const LOCAL_SERVER_URL := "ws://127.0.0.1:3322/ws"
const GLOBAL_SERVER_URL := "ws://176.53.245.145:3322/ws"
# Формат: 0.x.y. Второе число меняется при изменениях сервера,
# третье — при изменениях только клиента.
const CLIENT_VERSION := "0.6.0"

const VERSION_HISTORY_TEXT := """0.6.0
• Обновление клеток после гибели и телепорта фигур.
• Пушка не стреляет через стены.
• Новый выбор центра стенки.
• Безудержное веселье: таро 23%.

0.5.0
• Уникальные долгие таро.
• Обновление клеток после ликвидации.

0.4.1
• Отступы в полях ввода.

0.4.0
• Обновлятор «Запустить.bat».
• Щиты и ликвидация на поле.
• Крупные картинки комбинаций.

0.3.0
• Таро по клеткам.
• Звук завершения хода соперника.
• Анимация перемещения фигуры.
• Таймер 3+10.
• Никнеймы и Эло в итогах.
• Комбинации с картинками.

0.2.0
• Размер стола вместо общих ячеек.
• Активные карты таро на столе.
• Эффект The Magician: стрит и флеш из 4 карт.
• Пресет «Безудержное веселье».
• Таймер 3+20 по умолчанию.

0.1.0
• Таблица лидеров.
• История версий.
• Пресеты создания матча.

0.0.0
• Базовый релиз: таро, Эло, повторы, таймер, настройки партии."""

const COMBINATION_EXAMPLES := [
	{"name": "Роял-флеш", "cards": ["spades_10", "spades_jack", "spades_queen", "spades_king", "spades_ace"]},
	{"name": "Стрит-флеш", "cards": ["hearts_9", "hearts_10", "hearts_jack", "hearts_queen", "hearts_king"]},
	{"name": "Каре", "cards": ["clubs_8", "diamonds_8", "hearts_8", "spades_8", "clubs_ace"]},
	{"name": "Фулл-хаус", "cards": ["clubs_8", "diamonds_8", "hearts_8", "clubs_7", "diamonds_7"]},
	{"name": "Флеш", "cards": ["hearts_ace", "hearts_king", "hearts_queen", "hearts_9", "hearts_4"]},
	{"name": "Стрит", "cards": ["clubs_5", "diamonds_6", "hearts_7", "spades_8", "clubs_9"]},
	{"name": "Сет", "cards": ["clubs_8", "diamonds_8", "hearts_8", "clubs_ace", "diamonds_king"]},
	{"name": "Две пары", "cards": ["clubs_8", "diamonds_8", "hearts_7", "spades_7", "clubs_ace"]},
	{"name": "Пара", "cards": ["clubs_8", "diamonds_8", "hearts_ace", "spades_king", "clubs_queen"]},
	{"name": "Старшая карта", "cards": ["hearts_ace", "spades_king", "clubs_queen", "diamonds_9", "hearts_4"]},
]
const SETTINGS_PATH := "user://settings.cfg"
const EMPTY_FIELD_TEXTURE := preload("res://sprites/cards/m_0.png")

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
	"white_castle": preload("res://sprites/white_cannon.png"),
	"black_king": preload("res://sprites/black_king.png"),
	"black_castle": preload("res://sprites/black_cannon.png"),
}
const PIECE_NAMES := {
	"white_king": "Белая фигура",
	"white_castle": "Белая пушка",
	"black_king": "Чёрная фигура",
	"black_castle": "Чёрная пушка",
}
const NICKNAME_FORBIDDEN := ",~/'\"\\:<>|?*"
const TAROT_CHOICES := [
	"tarot_fool", "tarot_magician", "tarot_high_priestess", "tarot_empress",
	"tarot_emperor", "tarot_hierophant", "tarot_lovers", "tarot_chariot",
	"tarot_justice", "tarot_hermit", "tarot_wheel", "tarot_strength",
	"tarot_hanged_man", "tarot_death", "tarot_temperance", "tarot_devil",
	"tarot_tower", "tarot_star", "tarot_moon", "tarot_sun",
	"tarot_judgement", "tarot_world",
]
const TAROT_DESCRIPTIONS := {
	"tarot_fool": "The Fool: игрок с самой сильной покерной комбинацией проигрывает. Эффект применяется сразу, но итог меняется при подсчёте очков.",
	"tarot_magician": "The Magician: стрит и флеш собираются из 4 карт вместо 5. Это также касается стрит-флеша и роял-флеша.",
	"tarot_high_priestess": "The High Priestess: карты на поле сбрасываются, поле заново заполняется из колоды и сброса. Руки, общие карты и фигуры остаются на местах.",
	"tarot_empress": "The Empress: начинается партия в крестики-нолики. Применивший играет за X и ходит первым, результат мини-игры решает исход всей игры.",
	"tarot_emperor": "The Emperor: случайно выбирается победитель, игра сразу заканчивается.",
	"tarot_hierophant": "The Hierophant: полный возврат к началу партии — поле, руки, общие карты, колода, сброс, таро, позиции фигур и все изменения.",
	"tarot_lovers": "The Lovers: игроки меняются руками.",
	"tarot_chariot": "The Chariot: король перемещается на любую свободную клетку по выбору игрока.",
	"tarot_justice": "Justice: флеш, стрит-флеш и роял-флеш считаются по цвету (красные/чёрные), а не по одной масти.",
	"tarot_hermit": "The Hermit: в стрите разрешён пропуск одной карты. Если вариантов несколько, выбирается старший стрит.",
	"tarot_wheel": "Wheel of Fortune: обмен одной карты из своей руки на обычную карту с игрового поля.",
	"tarot_strength": "Strength: номинал выбранной карты повышается на 1. Туз становится двойкой. Можно выбрать карту на поле, в своей руке или слева.",
	"tarot_hanged_man": "The Hanged Man: номинал выбранной карты понижается на 1. Двойка становится тузом.",
	"tarot_death": "Death: вражеский король получает 1 единицу урона.",
	"tarot_temperance": "Temperance: свой король получает 1 единицу здоровья, даже сверх максимума.",
	"tarot_devil": "The Devil: создать любую карту (масть и номинал) в свободной общей ячейке.",
	"tarot_tower": "The Tower: создать стенку длиной до 2 клеток. Обычные ходы через неё блокируются, конь стенки игнорирует.",
	"tarot_star": "The Star: сменить масть выбранной общей карты на буби.",
	"tarot_moon": "The Moon: сменить масть выбранной общей карты на крести.",
	"tarot_sun": "The Sun: сменить масть выбранной общей карты на червы.",
	"tarot_judgement": "Judgement: мгновенная победа игрока, применившего карту.",
	"tarot_world": "The World: сменить масть выбранной общей карты на пики.",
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
const PROTECTED_BLUE := Color(0.30, 0.64, 1.0, 0.26)
const PROTECTED_RED := Color(1.0, 0.30, 0.28, 0.24)
const PROTECTED_BOTH := Color(0.76, 0.38, 0.88, 0.25)
const AURA_COLOR := Color(0.30, 0.72, 1.0, 1.0)
const SPECIAL_ELIMINATE_COLOR := Color(1.0, 0.28, 0.22, 0.32)
const SPECIAL_PROTECT_COLOR := Color(0.26, 0.68, 1.0, 0.30)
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

const BOARD_RECT := Rect2(332.0, 104.0, 360.0, 360.0)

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
var discard_count := 0
var board_size := 5
var community_slots := 5
var board: Array = []
var community: Array = [null, null, null, null, null]
var hands: Dictionary = {"white": [], "black": []}
var pieces: Dictionary = {}
var king_hp := {"white": 0, "black": 0}
var castle_hp := {"white": 0, "black": 0}
var hp_max := {"king": 2, "castle": 5}
var castle_directions := {}
var community_auras: Array[int] = []
var board_auras: Array[int] = []
var active_tarots: Array[String] = []
var current_player := ""
var match_cannon_range := 2
var tarot_pending: Dictionary = {}
var tarot_wheel_index := -1
var tarot_devil_suit := ""
var tarot_devil_rank := 0
var tarot_tower_point := Vector2i(-1, -1)
var tarot_tower_orientation := "vertical"
var empress: Dictionary = {}
var walls: Array = []
var debug_tarot_mode := false
var debug_tarot_choice := ""
var debug_tarot_buttons: Dictionary = {}
var tarot_help_visible := false
var tarot_help_id := ""
var replay_browser_open := false
var replay_server_mode := ""
var replay_items: Array = []
var replay_loading := false
var replay_error := ""
var replay_year := ""
var replay_month := ""
var replay_day := ""
var replay_search := ""
var replay_socket: WebSocketPeer = null
var replay_pending_request: Dictionary = {}
var replay_data: Dictionary = {}
var replay_states: Array = []
var replay_index := 0
var replay_mode := false
var replay_rules_visible := false
var replay_rules_text := ""
var replay_view_side := "white"
var replay_year_option: OptionButton
var replay_month_option: OptionButton
var replay_day_option: OptionButton
var selected_piece_id := ""
var special_mode := ""
var pieces_hidden := false
var game_over := false
var result: Dictionary = {}

var my_side := ""
var opponent_side := ""
var network_state := "idle"
var server_error := ""
var socket: WebSocketPeer = null
var pending_request: Dictionary = {}
var pending_action := false
var confirm_exit := false
var show_create_panel := false
var search_role := ""
var game_settings := {"refill_mode": "immediate"}
var refill_mode := "immediate"
var refill_mode_buttons: Dictionary = {}
var refill_delay_choice := 1
var refill_delay_slider: HSlider
var refill_delay_label: Label
var damage_mode := "move"
var damage_mode_buttons: Dictionary = {}
var board_size_choice := 5
var board_size_buttons: Dictionary = {}
var community_slots_choice := 5
var community_slots_buttons: Dictionary = {}
var cannon_range_choice := 2
var cannon_range_buttons: Dictionary = {}
var tarot_enabled := true
var tarot_buttons: Dictionary = {}
var tarot_probabilities: Array[int] = [30, 10, 3, 0, 0]
var tarot_refill_probabilities: Array[int] = [30, 10, 3, 0, 0]
var tarot_spawn_mode := "count"
var tarot_cell_probability := 30
var tarot_spawn_mode_buttons: Dictionary = {}
var tarot_cell_prob_slider: HSlider
var tarot_cell_prob_label: Label
var tarot_prob_sliders: Array = []
var tarot_prob_labels: Array = []
var tarot_prob_sum_label: Label
var tarot_prob_tab := "start"
var tarot_prob_tab_buttons: Dictionary = {}
var server_version := ""
var clock_start_minutes := 3
var clock_increment := 10
var clock_control_enabled := false
var clock_control_move := 40
var clock_control_bonus := 400
var show_timer_panel := false
var show_tarot_prob_panel := false
var show_version_history := false
var show_leaderboard := false
var show_combinations := false
var leaderboard_loading := false
var leaderboard_error := ""
var leaderboard_players: Array = []
var leaderboard_mode := ""
var show_manual_settings := false
var clock_remaining := {"white": 0.0, "black": 0.0}
var clock_current := ""
var clock_move_counts := {"white": 0, "black": 0}
var eliminate_count_choice := 8
var eliminate_count_buttons: Dictionary = {}
var protect_count_choice := 8
var protect_count_buttons: Dictionary = {}
var king_hp_choice := 2
var castle_hp_choice := 5
var king_hp_buttons: Dictionary = {}
var castle_hp_buttons: Dictionary = {}
var server_mode := "global"
var server_url := GLOBAL_SERVER_URL
var nickname := ""
var my_nickname := ""
var opponent_nickname := ""
var my_rating := 1200
var opponent_rating := 1200
var my_rating_change := 0
var opponent_rating_change := 0
var nickname_error := ""
var nickname_input: LineEdit
var auth_username_input: LineEdit
var auth_password_input: LineEdit
var authenticated := false
var auth_token := ""
var auth_username := ""
var auth_rating := 1200
var auth_mode := "login"
var auth_loading := false
var auth_error := ""
var replay_search_input: LineEdit
var front_layer: Control
var card_texture_cache: Dictionary = {}

var board_layer: Control
var slots_layer: Control
var hands_layer: Control
var pieces_layer: Control
var animation_layer: Control
var walls_layer: Control
var help_layer: Control
var ui_layer: Control
var rules_layer: Control
var overlay_layer: Control

var pending_move_animations: Array = []
var move_animations: Array = []
var animated_piece_ids: Dictionary = {}
var turn_sound_player: AudioStreamPlayer

var turn_label: Label
var table_label: Label
var deck_label: Label
var hint_label: Label
var collect_button: Button
var skip_button: Button
var special_random_button: Button
var hide_pieces_button: Button
var action_button: Button
var debug_tarot_button: Button
var own_hand_label: Label
var opponent_info_label: Label
var own_king_icon: TextureRect
var own_castle_icon: TextureRect
var opponent_king_icon: TextureRect
var opponent_castle_icon: TextureRect
var own_king_hearts_label: Label
var own_castle_hearts_label: Label
var opponent_king_hearts_label: Label
var opponent_castle_hearts_label: Label
var own_clock_label: Label
var opponent_clock_label: Label
var rules_button: Button
var rules_panel: Panel
var rules_expanded := false
var piece_material: ShaderMaterial


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_load_server_setting()
	_load_game_settings()
	_load_nickname()
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--server="):
			server_url = argument.substr("--server=".length())
			server_mode = "custom"
	_build_static_ui()
	_clear_game_view()
	_render()
	_center_window()
	_restore_auth()


func _center_window() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var screen_size := DisplayServer.screen_get_size()
	var window_size := DisplayServer.window_get_size()
	DisplayServer.window_set_position(Vector2i(
		maxi(0, (screen_size.x - window_size.x) / 2),
		maxi(0, (screen_size.y - window_size.y) / 2)
	))


func _process(delta: float) -> void:
	_poll_network()
	_poll_replay_socket()
	_update_move_animations(delta)


func _ensure_turn_sound() -> void:
	if turn_sound_player != null:
		return
	turn_sound_player = AudioStreamPlayer.new()
	turn_sound_player.stream = _make_turn_sound()
	turn_sound_player.volume_db = -10.0
	add_child(turn_sound_player)


func _make_turn_sound() -> AudioStreamWAV:
	var rate := 22050
	var duration := 0.13
	var count := int(rate * duration)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in range(count):
		var t := float(i) / float(rate)
		var envelope := exp(-t * 38.0)
		var tone := sin(TAU * 150.0 * t) * 0.70 + sin(TAU * 300.0 * t) * 0.20
		var noise := (randf() * 2.0 - 1.0) * 0.12 * exp(-t * 90.0)
		var sample := int(clamp((tone + noise) * envelope, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, sample)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.stereo = false
	stream.data = data
	return stream


func _play_turn_sound() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_ensure_turn_sound()
	if turn_sound_player != null:
		turn_sound_player.play()


func _start_pending_move_animations() -> void:
	if pending_move_animations.is_empty():
		return
	var entries := pending_move_animations
	pending_move_animations = []
	_cancel_move_animations()
	for entry in entries:
		var piece_id := String(entry.get("piece_id", ""))
		if piece_id.is_empty() or not pieces.has(piece_id):
			continue
		var from_cell: Vector2i = entry["from"]
		var to_cell: Vector2i = entry["to"]
		var is_cannon := piece_id.ends_with("_castle")
		var piece_size := Vector2(38, 38) if is_cannon else Vector2(30, 47)
		var from_position := _board_cell_center(from_cell) - piece_size * 0.5 + Vector2(0, -2)
		var to_position := _board_cell_center(to_cell) - piece_size * 0.5 + Vector2(0, -2)

		var sprite := TextureRect.new()
		sprite.texture = PIECE_TEXTURES.get(piece_id)
		sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		sprite.material = piece_material
		sprite.position = from_position
		sprite.size = piece_size
		sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if is_cannon and match_cannon_range == 2:
			var direction_key := String(castle_directions.get(piece_id, "ne"))
			var direction := _display_direction_vector(direction_key)
			sprite.pivot_offset = piece_size * 0.5
			sprite.rotation = atan2(direction.y, direction.x) + PI / 4.0
		animation_layer.add_child(sprite)
		animated_piece_ids[piece_id] = true
		move_animations.append({
			"piece_id": piece_id,
			"sprite": sprite,
			"from": from_position,
			"to": to_position,
			"elapsed": 0.0,
			"duration": 0.16,
		})


func _update_move_animations(delta: float) -> void:
	if move_animations.is_empty():
		return
	var finished: Array = []
	for animation in move_animations:
		animation["elapsed"] = float(animation["elapsed"]) + delta
		var duration := maxf(0.01, float(animation["duration"]))
		var progress := clampf(float(animation["elapsed"]) / duration, 0.0, 1.0)
		var eased := 1.0 - pow(1.0 - progress, 2.0)
		var sprite = animation["sprite"]
		if is_instance_valid(sprite):
			var from_pos: Vector2 = animation["from"]
			var to_pos: Vector2 = animation["to"]
			sprite.position = from_pos.lerp(to_pos, eased)
		if progress >= 1.0:
			finished.append(animation)
	for animation in finished:
		var sprite = animation["sprite"]
		if is_instance_valid(sprite):
			sprite.queue_free()
		var piece_id := String(animation["piece_id"])
		animated_piece_ids.erase(piece_id)
		move_animations.erase(animation)
	if not finished.is_empty():
		_render_pieces()


func _cancel_move_animations() -> void:
	for animation in move_animations:
		var sprite = animation.get("sprite")
		if is_instance_valid(sprite):
			sprite.queue_free()
	move_animations.clear()
	animated_piece_ids.clear()


func _input(event: InputEvent) -> void:
	if not pieces_hidden:
		return
	if event is InputEventMouseButton and not event.pressed:
		pieces_hidden = false
		_render()
	elif event is InputEventScreenTouch and not event.pressed:
		pieces_hidden = false
		_render()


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
	animation_layer = _make_full_layer("AnimationLayer")
	walls_layer = _make_full_layer("WallsLayer")
	help_layer = _make_full_layer("HelpLayer")
	ui_layer = _make_full_layer("UILayer")
	rules_layer = _make_full_layer("RulesLayer")
	overlay_layer = _make_full_layer("OverlayLayer")
	front_layer = _make_full_layer("FrontLayer")
	_build_profile_inputs()

	# Заголовок и подпись.
	_label(ui_layer, "ПОКЕРНЫЙ ДВОРФ", Vector2(28, 14), Vector2(280, 28), 20, GOLD)
	_label(ui_layer, "ВЕРСИЯ " + CLIENT_VERSION, Vector2(28, 42), Vector2(180, 22), 16, TEXT_DIM)
	var history_button := _make_button(ui_layer, "ИСТОРИЯ ВЕРСИЙ", Vector2(210, 48), Vector2(180, 24))
	history_button.add_theme_font_size_override("font_size", 9)
	history_button.pressed.connect(_open_version_history)
	_label(ui_layer, "сетевая партия", Vector2(30, 68), Vector2(170, 16), 10, TEXT_DIM)

	_label(ui_layer, "ОБЩИЕ КАРТЫ", Vector2(30, 104), Vector2(160, 22), 12, TEXT_DIM)
	opponent_info_label = _label(ui_layer, "СОПЕРНИК", Vector2(130, 84), Vector2(195, 20), 12, TEXT_DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	own_hand_label = _label(ui_layer, "ВАША РУКА", Vector2(130, 466), Vector2(195, 20), 12, TEXT_DIM, HORIZONTAL_ALIGNMENT_RIGHT)

	_build_hp_display()
	_build_status_panel()
	_build_rules_panel()

	collect_button = _make_button(ui_layer, "ВЗЯТЬ КАРТУ", Vector2(28, 468), Vector2(154, 32))
	collect_button.pressed.connect(_on_collect_pressed)

	skip_button = _make_button(ui_layer, "ПРОПУСТИТЬ ХОД", Vector2(190, 506), Vector2(130, 32))
	skip_button.add_theme_font_size_override("font_size", 9)
	skip_button.pressed.connect(_on_skip_pressed)
	skip_button.visible = false

	var combinations_button := _make_button(ui_layer, "КОМБИНАЦИИ", Vector2(28, 506), Vector2(154, 32))
	combinations_button.add_theme_font_size_override("font_size", 10)
	combinations_button.pressed.connect(_open_combinations)

	special_random_button = _make_button(ui_layer, "3 СЛУЧАЙНЫЕ", Vector2(190, 506), Vector2(130, 32))
	special_random_button.add_theme_font_size_override("font_size", 9)
	special_random_button.tooltip_text = "Удалить 3 случайные карты с поля без щитов"
	special_random_button.visible = false
	special_random_button.pressed.connect(_on_random_field_pressed)

	hide_pieces_button = _make_button(ui_layer, "СКРЫТЬ ФИГУРЫ", Vector2(28, 540), Vector2(154, 30))
	hide_pieces_button.tooltip_text = "Нажмите и удерживайте, чтобы увидеть карты под фигурами"
	hide_pieces_button.button_down.connect(_on_hide_pieces_down)
	hide_pieces_button.button_up.connect(_on_hide_pieces_up)

	action_button = _make_button(ui_layer, "НОВАЯ ИГРА", Vector2(710, 528), Vector2(292, 36))
	action_button.pressed.connect(_on_main_action_pressed)

	debug_tarot_button = _make_button(ui_layer, "ЗАМЕНИТЬ НА ТАРО", Vector2(710, 226), Vector2(292, 28))
	debug_tarot_button.add_theme_font_size_override("font_size", 11)
	debug_tarot_button.pressed.connect(_on_debug_tarot_pressed)


func _build_hp_display() -> void:
	opponent_king_icon = _make_hp_icon(Vector2(340, 0))
	opponent_castle_icon = _make_hp_icon(Vector2(620, 0))
	opponent_king_hearts_label = _label(ui_layer, "", Vector2(309, 28), Vector2(90, 18), 10, HEART_COLOR, HORIZONTAL_ALIGNMENT_CENTER)
	opponent_castle_hearts_label = _label(ui_layer, "", Vector2(589, 28), Vector2(90, 18), 10, HEART_COLOR, HORIZONTAL_ALIGNMENT_CENTER)

	own_king_icon = _make_hp_icon(Vector2(340, 488))
	own_castle_icon = _make_hp_icon(Vector2(620, 488))
	own_king_hearts_label = _label(ui_layer, "", Vector2(309, 516), Vector2(90, 18), 10, HEART_COLOR, HORIZONTAL_ALIGNMENT_CENTER)
	own_castle_hearts_label = _label(ui_layer, "", Vector2(589, 516), Vector2(90, 18), 10, HEART_COLOR, HORIZONTAL_ALIGNMENT_CENTER)

	opponent_clock_label = _label(ui_layer, "", Vector2(100, 82), Vector2(70, 20), 15, TEXT_MAIN, HORIZONTAL_ALIGNMENT_RIGHT)
	own_clock_label = _label(ui_layer, "", Vector2(100, 430), Vector2(70, 20), 15, TEXT_MAIN, HORIZONTAL_ALIGNMENT_RIGHT)


func _make_hp_icon(position: Vector2) -> TextureRect:
	var icon := TextureRect.new()
	icon.position = position
	icon.size = Vector2(28, 28)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.material = piece_material
	ui_layer.add_child(icon)
	return icon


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
	rules_button = _make_button(rules_layer, "ПРАВИЛА", Vector2(710, 180), Vector2(292, 38))
	rules_button.pressed.connect(_toggle_rules)

	rules_panel = Panel.new()
	rules_panel.position = Vector2(710, 6)
	rules_panel.size = Vector2(292, 568)
	rules_panel.add_theme_stylebox_override("panel", _style_box(Color(0.015, 0.050, 0.034, 0.985), PANEL_BORDER, 2, 10))
	rules_panel.visible = false
	rules_layer.add_child(rules_panel)

	_label(rules_panel, "ПРАВИЛА", Vector2(16, 14), Vector2(160, 26), 15, GOLD)
	var collapse_button := _make_button(rules_panel, "СВЕРНУТЬ", Vector2(196, 10), Vector2(82, 26))
	collapse_button.add_theme_font_size_override("font_size", 10)
	collapse_button.pressed.connect(_toggle_rules)

	var rules := _label(
		rules_panel,
		"Ходы по очереди.\n\n"
		+ "Фигура и пушка ходят на 1 клетку.\n"
		+ "Карта под фигурой задаёт ход:\n"
		+ "валет — конь, дама — слон,\n"
		+ "K — ладья, туз — ферзь.\n\n"
		+ "Пушка 2×2 защищает 3 клетки,\n"
		+ "3×3 — вокруг себя, без поворота.\n"
		+ "Голубые — ваша защита,\n"
		+ "красные — защита врага.\n\n"
		+ "«Взять карту» отправляет обычную\n"
		+ "карту в общую ячейку слева.\n"
		+ "m_1 — ликвидация, m_s — защита.\n"
		+ "Встаньте на особую карту фигурой\n"
		+ "и выберите общую карту слева.\n"
		+ "Синяя аура снимается при ликвидации.\n\n"
		+ "«Скрыть фигуры» показывает карты\n"
		+ "под фигурами, пока кнопка нажата.\n\n"
		+ "Таро: встаньте на карту и примените\n"
		+ "её кнопкой «Применить таро».\n\n"
		+ "Здоровье фигуры и пушки задаётся\n"
		+ "при создании матча. Если фигура\n"
		+ "гибнет, пушка становится фигурой\n"
		+ "и сохраняет своё здоровье.\n\n"
		+ "5 общих карт — вскрытие:\n"
		+ "2 карты руки + 5 общих.\n"
		+ "Итоговые комбинации открыты.",
		Vector2(16, 46),
		Vector2(260, 520),
		9,
		TEXT_DIM
	)
	rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rules.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	rules.clip_text = true
	rules.add_theme_constant_override("line_spacing", -3)


func _toggle_rules() -> void:
	rules_expanded = not rules_expanded
	rules_panel.visible = rules_expanded
	rules_button.visible = not rules_expanded
	_render()


func _collapse_rules() -> void:
	rules_expanded = false
	if rules_panel != null:
		rules_panel.visible = false
	if rules_button != null:
		rules_button.visible = true


func _make_full_layer(layer_name: String) -> Control:
	var layer := Control.new()
	layer.name = layer_name
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layer)
	return layer


func _build_profile_inputs() -> void:
	nickname_input = LineEdit.new()
	nickname_input.text = nickname
	nickname_input.placeholder_text = "Введите никнейм (1–20 символов)"
	nickname_input.max_length = 20
	nickname_input.editable = false
	nickname_input.size = Vector2(480, 32)
	nickname_input.mouse_filter = Control.MOUSE_FILTER_STOP
	nickname_input.add_theme_font_size_override("font_size", 14)
	nickname_input.add_theme_color_override("font_color", TEXT_MAIN)
	nickname_input.add_theme_color_override("font_placeholder_color", Color(0.62, 0.68, 0.60, 0.65))
	nickname_input.add_theme_stylebox_override("normal", _input_style_box(Color(0.02, 0.06, 0.04, 0.96), Color(0.55, 0.49, 0.29, 0.8), 1, 6))
	nickname_input.add_theme_stylebox_override("focus", _input_style_box(Color(0.035, 0.10, 0.065, 0.98), GOLD, 2, 6))
	nickname_input.text_changed.connect(_on_nickname_changed)
	front_layer.add_child(nickname_input)

	auth_username_input = LineEdit.new()
	auth_username_input.placeholder_text = "Никнейм"
	auth_username_input.max_length = 20
	auth_username_input.size = Vector2(360, 32)
	auth_username_input.mouse_filter = Control.MOUSE_FILTER_STOP
	auth_username_input.add_theme_font_size_override("font_size", 14)
	auth_username_input.add_theme_color_override("font_color", TEXT_MAIN)
	auth_username_input.add_theme_color_override("font_placeholder_color", Color(0.62, 0.68, 0.60, 0.65))
	auth_username_input.add_theme_stylebox_override("normal", _input_style_box(Color(0.02, 0.06, 0.04, 0.96), Color(0.55, 0.49, 0.29, 0.8), 1, 6))
	auth_username_input.add_theme_stylebox_override("focus", _input_style_box(Color(0.035, 0.10, 0.065, 0.98), GOLD, 2, 6))
	front_layer.add_child(auth_username_input)

	auth_password_input = LineEdit.new()
	auth_password_input.placeholder_text = "Пароль"
	auth_password_input.secret = true
	auth_password_input.max_length = 128
	auth_password_input.size = Vector2(360, 32)
	auth_password_input.mouse_filter = Control.MOUSE_FILTER_STOP
	auth_password_input.add_theme_font_size_override("font_size", 14)
	auth_password_input.add_theme_color_override("font_color", TEXT_MAIN)
	auth_password_input.add_theme_color_override("font_placeholder_color", Color(0.62, 0.68, 0.60, 0.65))
	auth_password_input.add_theme_stylebox_override("normal", _input_style_box(Color(0.02, 0.06, 0.04, 0.96), Color(0.55, 0.49, 0.29, 0.8), 1, 6))
	auth_password_input.add_theme_stylebox_override("focus", _input_style_box(Color(0.035, 0.10, 0.065, 0.98), GOLD, 2, 6))
	front_layer.add_child(auth_password_input)

	replay_search_input = LineEdit.new()
	replay_search_input.placeholder_text = "Поиск по никнейму игрока"
	replay_search_input.max_length = 20
	replay_search_input.size = Vector2(420, 30)
	replay_search_input.mouse_filter = Control.MOUSE_FILTER_STOP
	replay_search_input.add_theme_font_size_override("font_size", 12)
	replay_search_input.add_theme_color_override("font_color", TEXT_MAIN)
	replay_search_input.add_theme_stylebox_override("normal", _input_style_box(Color(0.02, 0.06, 0.04, 0.96), Color(0.55, 0.49, 0.29, 0.8), 1, 6))
	replay_search_input.add_theme_stylebox_override("focus", _input_style_box(Color(0.035, 0.10, 0.065, 0.98), GOLD, 2, 6))
	replay_search_input.text_changed.connect(_on_replay_search_changed)
	front_layer.add_child(replay_search_input)


func _load_nickname() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		nickname = String(config.get_value("profile", "nickname", "")).strip_edges()
	if nickname.length() > 20:
		nickname = nickname.substr(0, 20)


func _save_nickname() -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	config.set_value("profile", "nickname", nickname)
	config.save(SETTINGS_PATH)


func _nickname_valid() -> bool:
	var value := nickname.strip_edges()
	if value.length() < 1 or value.length() > 20:
		return false
	for index in range(value.length()):
		var code := value.unicode_at(index)
		if code < 32:
			return false
		if NICKNAME_FORBIDDEN.find(value[index]) != -1:
			return false
	return true


func _on_nickname_changed(_text: String) -> void:
	nickname = nickname_input.text.strip_edges()
	nickname_error = ""
	if not _nickname_valid():
		nickname_error = "Ник: 1–20 символов без , ~ / ' \" \\ : < > | ? *"
	else:
		_save_nickname()
	_render()


func _update_front_controls() -> void:
	if nickname_input == null or replay_search_input == null:
		return
	var lobby_visible := (
		authenticated
		and network_state == "idle"
		and not show_create_panel
		and not replay_browser_open
		and not replay_mode
		and not show_leaderboard
		and not show_version_history
	)
	nickname_input.visible = lobby_visible
	if lobby_visible:
		nickname_input.position = Vector2(272, 252)
		nickname_input.text = nickname
	var auth_visible := not authenticated and not auth_loading
	if auth_username_input != null:
		auth_username_input.visible = auth_visible
		auth_password_input.visible = auth_visible
		if auth_visible:
			auth_username_input.position = Vector2(332, 272)
			auth_password_input.position = Vector2(332, 334)
	replay_search_input.visible = replay_browser_open and not replay_mode
	if replay_search_input.visible:
		replay_search_input.position = Vector2(292, 146)


func _http_base() -> String:
	var base := server_url
	if base.begins_with("wss://"):
		base = "https://" + base.substr(6)
	elif base.begins_with("ws://"):
		base = "http://" + base.substr(5)
	if base.ends_with("/ws"):
		base = base.substr(0, base.length() - 3)
	return base


func _authenticated_ws_url(base: String) -> String:
	var separator := "&" if "?" in base else "?"
	var url := base
	if not auth_token.is_empty():
		url += separator + "token=" + auth_token.uri_encode()
		separator = "&"
	return url + separator + "version=" + CLIENT_VERSION.uri_encode()


func _version_minor(version: String) -> String:
	var parts := version.strip_edges().trim_prefix("v").split(".")
	if parts.size() >= 2:
		return parts[0] + "." + parts[1]
	return version.strip_edges().trim_prefix("v")


func _versions_compatible(server_value: String) -> bool:
	if server_value.strip_edges().is_empty():
		return false
	return _version_minor(server_value) == _version_minor(CLIENT_VERSION)


func _version_mismatch_text(server_value: String) -> String:
	var shown := server_value.strip_edges()
	if shown.is_empty():
		shown = "неизвестна"
	return "Версия сервера %s, версия клиента %s, невозможно подключиться." % [
		shown,
		CLIENT_VERSION,
	]


func _auth_token_key(mode: String) -> String:
	return "token_" + mode


func _load_auth_token_for_mode(mode: String) -> void:
	var config := ConfigFile.new()
	auth_token = ""
	if config.load(SETTINGS_PATH) == OK:
		auth_token = String(config.get_value("auth", _auth_token_key(mode), ""))
	auth_username = ""


func _save_auth_token_for_mode(mode: String, token: String) -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	config.set_value("auth", _auth_token_key(mode), token)
	config.save(SETTINGS_PATH)


func _restore_auth() -> void:
	authenticated = false
	auth_username = ""
	auth_error = ""
	auth_loading = false
	_load_auth_token_for_mode(server_mode)
	if auth_token.is_empty():
		_render()
		return
	auth_loading = true
	_request_auth_me()


func _request_auth_me() -> void:
	var request := HTTPRequest.new()
	add_child(request)
	request.request_completed.connect(_on_auth_me_completed.bind(request))
	var headers := PackedStringArray(["Authorization: Bearer " + auth_token])
	var error := request.request(_http_base() + "/auth/me", headers, HTTPClient.METHOD_GET)
	if error != OK:
		request.queue_free()
		auth_loading = false
		auth_error = "Не удалось подключиться к серверу авторизации."
		_render()


func _on_auth_me_completed(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray, request: HTTPRequest) -> void:
	request.queue_free()
	auth_loading = false
	if result != HTTPRequest.RESULT_SUCCESS:
		auth_error = "Сервер авторизации недоступен."
		_render()
		return
	if code == 200:
		var payload := _parse_json_body(body)
		var server_value := String(payload.get("server_version", ""))
		server_version = server_value
		if not _versions_compatible(server_value):
			auth_error = _version_mismatch_text(server_value)
			_render()
			return
		var user: Dictionary = payload.get("user", {})
		_apply_auth_success(auth_token, String(user.get("username", "")), int(user.get("rating", 1200)))
		return
	if code == 401:
		auth_token = ""
		_save_auth_token_for_mode(server_mode, "")
		auth_error = "Сессия истекла. Войдите снова."
	else:
		auth_error = "Не удалось проверить вход (%d)." % code
	_render()


func _parse_json_body(body: PackedByteArray) -> Dictionary:
	var parsed = JSON.parse_string(body.get_string_from_utf8())
	return parsed if parsed is Dictionary else {}


func _submit_auth() -> void:
	if auth_loading:
		return
	var username := auth_username_input.text.strip_edges()
	var password := auth_password_input.text
	if username.is_empty() or password.is_empty():
		auth_error = "Введите никнейм и пароль."
		_render()
		return
	auth_loading = true
	auth_error = ""
	_render()
	var request := HTTPRequest.new()
	add_child(request)
	request.request_completed.connect(_on_auth_submit_completed.bind(request))
	var headers := PackedStringArray(["Content-Type: application/json"])
	var path := "/auth/login" if auth_mode == "login" else "/auth/register"
	var body := JSON.stringify({"username": username, "password": password})
	var error := request.request(_http_base() + path, headers, HTTPClient.METHOD_POST, body)
	if error != OK:
		request.queue_free()
		auth_loading = false
		auth_error = "Не удалось отправить запрос авторизации."
		_render()


func _on_auth_submit_completed(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray, request: HTTPRequest) -> void:
	request.queue_free()
	auth_loading = false
	var payload := _parse_json_body(body)
	if result != HTTPRequest.RESULT_SUCCESS:
		auth_error = "Сервер авторизации недоступен."
		_render()
		return
	if code == 200:
		var server_value := String(payload.get("server_version", ""))
		server_version = server_value
		if not _versions_compatible(server_value):
			auth_error = _version_mismatch_text(server_value)
			_render()
			return
		var token := String(payload.get("token", ""))
		var user: Dictionary = payload.get("user", {})
		_apply_auth_success(token, String(user.get("username", "")), int(user.get("rating", 1200)))
		return
	var detail := String(payload.get("detail", ""))
	if detail.is_empty():
		detail = "Ошибка авторизации (%d)." % code
	auth_error = detail
	_render()


func _apply_auth_success(token: String, username: String, rating: int = 1200) -> void:
	auth_token = token
	auth_username = username
	auth_rating = rating
	nickname = username
	nickname_error = ""
	auth_loading = false
	auth_error = ""
	authenticated = true
	_save_auth_token_for_mode(server_mode, token)
	if nickname_input != null:
		nickname_input.text = username
	if auth_password_input != null:
		auth_password_input.text = ""
	_enter_lobby()


func _logout() -> void:
	if not auth_token.is_empty():
		var request := HTTPRequest.new()
		add_child(request)
		request.request_completed.connect(_on_logout_completed.bind(request))
		var headers := PackedStringArray(["Authorization: Bearer " + auth_token])
		var error := request.request(_http_base() + "/auth/logout", headers, HTTPClient.METHOD_POST)
		if error != OK:
			request.queue_free()
	_logout_local()


func _on_logout_completed(_result: int, _code: int, _headers: PackedStringArray, _body: PackedByteArray, request: HTTPRequest) -> void:
	request.queue_free()


func _logout_local(message: String = "") -> void:
	if socket != null:
		socket.close()
		socket = null
	if replay_socket != null:
		replay_socket.close()
		replay_socket = null
	auth_token = ""
	auth_username = ""
	auth_rating = 1200
	authenticated = false
	auth_loading = false
	auth_error = message
	auth_mode = "login"
	nickname = ""
	network_state = "idle"
	_save_auth_token_for_mode(server_mode, "")
	if nickname_input != null:
		nickname_input.text = ""
	if auth_username_input != null:
		auth_username_input.text = ""
	if auth_password_input != null:
		auth_password_input.text = ""
	_render()


func _toggle_auth_mode() -> void:
	auth_mode = "register" if auth_mode == "login" else "login"
	auth_error = ""
	_render()


# ---------------------------------------------------------------------------
# Сеть и состояние матча
# ---------------------------------------------------------------------------

func _load_server_setting() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		var saved := String(config.get_value("network", "mode", "global"))
		if saved == "local" or saved == "global":
			server_mode = saved
	server_url = LOCAL_SERVER_URL if server_mode == "local" else GLOBAL_SERVER_URL


func _save_server_setting() -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	config.set_value("network", "mode", server_mode)
	config.save(SETTINGS_PATH)


func _load_game_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		var saved := String(config.get_value("game", "refill_mode", "immediate"))
		if saved in ["immediate", "after_three"]:
			game_settings["refill_mode"] = saved
		var saved_delay := int(config.get_value("game", "refill_delay", 1))
		saved_delay = clamp(saved_delay, 1, 10)
		game_settings["refill_delay"] = saved_delay
		var saved_king := int(config.get_value("game", "king_hp", 2))
		if saved_king != -1 and (saved_king < 1 or saved_king > 10):
			saved_king = 2
		var saved_castle := int(config.get_value("game", "castle_hp", 5))
		if saved_castle != -1 and (saved_castle < 1 or saved_castle > 10):
			saved_castle = 5
		var saved_damage := String(config.get_value("game", "damage_mode", "move"))
		if saved_damage in ["move", "action", "both"]:
			game_settings["damage_mode"] = saved_damage
		var saved_board := int(config.get_value("game", "board_size", 5))
		if saved_board not in [5, 6, 7]:
			saved_board = 5
		var saved_slots := int(config.get_value("game", "community_slots", 5))
		if saved_slots not in [5, 6, 7]:
			saved_slots = 5
		var saved_range := int(config.get_value("game", "cannon_range", 2))
		if saved_range not in [2, 3]:
			saved_range = 2
		var saved_eliminate := int(config.get_value("game", "eliminate_count", 8))
		saved_eliminate = clamp(saved_eliminate, 0, 15)
		var saved_protect := int(config.get_value("game", "protect_count", 8))
		saved_protect = clamp(saved_protect, 0, 15)
		var saved_probs = config.get_value("game", "tarot_probabilities", [30, 10, 3, 0, 0])
		var probs := _normalize_prob_array(saved_probs)
		var saved_refill_probs = config.get_value("game", "tarot_refill_probabilities", probs)
		var refill_probs := _normalize_prob_array(saved_refill_probs)
		var saved_spawn_mode := String(config.get_value("game", "tarot_spawn_mode", "count"))
		if saved_spawn_mode not in ["count", "per_cell"]:
			saved_spawn_mode = "count"
		var saved_cell_prob := int(config.get_value("game", "tarot_cell_probability", 30))
		saved_cell_prob = clamp(saved_cell_prob, 0, 100)
		var saved_start := int(config.get_value("game", "clock_start_minutes", 3))
		saved_start = clamp(saved_start, 1, 60)
		var saved_inc := int(config.get_value("game", "clock_increment", 10))
		saved_inc = clamp(saved_inc, 0, 300)
		var saved_control := bool(config.get_value("game", "clock_control_enabled", false))
		var saved_control_move := int(config.get_value("game", "clock_control_move", 40))
		saved_control_move = clamp(saved_control_move, 1, 100)
		var saved_control_bonus := int(config.get_value("game", "clock_control_bonus", 400))
		saved_control_bonus = clamp(saved_control_bonus, 0, 3600)
		game_settings["king_hp"] = saved_king
		game_settings["castle_hp"] = saved_castle
		game_settings["board_size"] = saved_board
		game_settings["community_slots"] = saved_slots
		game_settings["cannon_range"] = saved_range
		game_settings["tarot_enabled"] = bool(config.get_value("game", "tarot_enabled", true))
		game_settings["eliminate_count"] = saved_eliminate
		game_settings["protect_count"] = saved_protect
		game_settings["tarot_probabilities"] = probs
		game_settings["tarot_refill_probabilities"] = refill_probs
		game_settings["tarot_spawn_mode"] = saved_spawn_mode
		game_settings["tarot_cell_probability"] = saved_cell_prob
		game_settings["clock_start_minutes"] = saved_start
		game_settings["clock_increment"] = saved_inc
		game_settings["clock_control_enabled"] = saved_control
		game_settings["clock_control_move"] = saved_control_move
		game_settings["clock_control_bonus"] = saved_control_bonus
	refill_mode = String(game_settings["refill_mode"])
	refill_delay_choice = int(game_settings.get("refill_delay", 1))
	king_hp_choice = int(game_settings.get("king_hp", 2))
	castle_hp_choice = int(game_settings.get("castle_hp", 5))
	damage_mode = String(game_settings.get("damage_mode", "move"))
	board_size_choice = int(game_settings.get("board_size", 5))
	community_slots_choice = int(game_settings.get("community_slots", 5))
	cannon_range_choice = int(game_settings.get("cannon_range", 2))
	tarot_enabled = bool(game_settings.get("tarot_enabled", true))
	eliminate_count_choice = int(game_settings.get("eliminate_count", 8))
	protect_count_choice = int(game_settings.get("protect_count", 8))
	tarot_probabilities = _normalize_prob_array(game_settings.get("tarot_probabilities", [30, 10, 3, 0, 0]))
	tarot_refill_probabilities = _normalize_prob_array(
		game_settings.get("tarot_refill_probabilities", tarot_probabilities)
	)
	tarot_spawn_mode = String(game_settings.get("tarot_spawn_mode", "count"))
	if tarot_spawn_mode not in ["count", "per_cell"]:
		tarot_spawn_mode = "count"
	tarot_cell_probability = clampi(
		int(game_settings.get("tarot_cell_probability", 30)),
		0,
		100
	)
	clock_start_minutes = int(game_settings.get("clock_start_minutes", 3))
	clock_increment = int(game_settings.get("clock_increment", 10))
	clock_control_enabled = bool(game_settings.get("clock_control_enabled", false))
	clock_control_move = int(game_settings.get("clock_control_move", 40))
	clock_control_bonus = int(game_settings.get("clock_control_bonus", 400))


func _normalize_prob_array(raw) -> Array[int]:
	var result: Array[int] = [30, 10, 3, 0, 0]
	if raw is Array and raw.size() == 5:
		for i in range(5):
			result[i] = clampi(int(raw[i]), 0, 100)
		for i in range(1, 5):
			result[i] = mini(result[i], result[i - 1])
		var remaining := 100
		for i in range(5):
			result[i] = mini(result[i], remaining)
			remaining -= result[i]
	return result


func _save_game_settings() -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	config.set_value("game", "refill_mode", String(game_settings["refill_mode"]))
	config.set_value("game", "refill_delay", int(game_settings.get("refill_delay", 1)))
	config.set_value("game", "king_hp", int(game_settings.get("king_hp", 2)))
	config.set_value("game", "castle_hp", int(game_settings.get("castle_hp", 5)))
	config.set_value("game", "damage_mode", String(game_settings.get("damage_mode", "move")))
	config.set_value("game", "board_size", int(game_settings.get("board_size", 5)))
	config.set_value("game", "community_slots", int(game_settings.get("community_slots", 5)))
	config.set_value("game", "cannon_range", int(game_settings.get("cannon_range", 2)))
	config.set_value("game", "tarot_enabled", bool(game_settings.get("tarot_enabled", true)))
	config.set_value("game", "eliminate_count", int(game_settings.get("eliminate_count", 8)))
	config.set_value("game", "protect_count", int(game_settings.get("protect_count", 8)))
	config.set_value("game", "tarot_probabilities", tarot_probabilities)
	config.set_value("game", "tarot_refill_probabilities", tarot_refill_probabilities)
	config.set_value("game", "tarot_spawn_mode", tarot_spawn_mode)
	config.set_value("game", "tarot_cell_probability", tarot_cell_probability)
	config.set_value("game", "clock_start_minutes", clock_start_minutes)
	config.set_value("game", "clock_increment", clock_increment)
	config.set_value("game", "clock_control_enabled", clock_control_enabled)
	config.set_value("game", "clock_control_move", clock_control_move)
	config.set_value("game", "clock_control_bonus", clock_control_bonus)
	config.save(SETTINGS_PATH)


func _can_change_server() -> bool:
	return network_state == "idle"


func _select_server_mode(mode: String) -> void:
	if not _can_change_server():
		return
	if mode != "local" and mode != "global":
		return
	if mode == server_mode and authenticated:
		return

	if socket != null:
		socket.close()
		socket = null
	if replay_socket != null:
		replay_socket.close()
		replay_socket = null
	server_mode = mode
	server_url = LOCAL_SERVER_URL if mode == "local" else GLOBAL_SERVER_URL
	_save_server_setting()
	_load_auth_token_for_mode(mode)
	_restore_auth()


func _style_server_button(button: Button, mode: String) -> void:
	var active := server_mode == mode
	var color := GOLD if active else TEXT_DIM
	var border := GOLD if active else Color(0.38, 0.34, 0.22, 0.55)
	var bg := Color(0.09, 0.22, 0.14, 0.96) if active else Color(0.035, 0.085, 0.06, 0.88)
	button.add_theme_color_override("font_color", color)
	button.add_theme_color_override("font_hover_color", Color(1.0, 0.96, 0.78))
	button.add_theme_stylebox_override("normal", _style_box(bg, border, 1, 6))
	button.add_theme_stylebox_override("hover", _style_box(Color(0.10, 0.24, 0.15, 0.98), GOLD, 1, 6))
	button.add_theme_stylebox_override("pressed", _style_box(Color(0.05, 0.13, 0.08, 0.98), border, 1, 6))


func _start_matchmaking(request: Dictionary) -> void:
	if not authenticated:
		_render()
		return
	server_error = ""
	pending_action = false
	confirm_exit = false
	show_create_panel = false
	show_timer_panel = false
	show_tarot_prob_panel = false
	search_role = ""
	game_over = false
	_collapse_rules()
	result = {}
	my_side = ""
	opponent_side = ""
	_clear_game_view()
	network_state = "connecting"
	pending_request = request.duplicate(true)
	pending_request["nickname"] = nickname
	_render()

	if socket != null:
		var ready_state := socket.get_ready_state()
		if ready_state == WebSocketPeer.STATE_OPEN:
			_send_pending_request()
			return
		if ready_state == WebSocketPeer.STATE_CONNECTING:
			return
		socket.close()
		socket = null

	socket = WebSocketPeer.new()
	var connect_error := socket.connect_to_url(_authenticated_ws_url(server_url))
	if connect_error != OK:
		socket = null
		pending_request = {}
		network_state = "error"
		server_error = "Не удалось подключиться к серверу."
		_render()


func _send_pending_request() -> void:
	if socket == null or socket.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return
	if pending_request.is_empty():
		return

	var request := pending_request
	pending_request = {}
	var send_error := socket.send_text(JSON.stringify(request))
	if send_error != OK:
		network_state = "error"
		server_error = "Не удалось отправить запрос на матч."
		_render()
		return

	network_state = "searching"
	_render()


func _cancel_search() -> void:
	pending_request = {}
	pending_action = false
	confirm_exit = false
	show_create_panel = false
	if socket != null:
		if socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
			_send_json({"type": "cancel_search"})
		else:
			socket.close()
			socket = null
	network_state = "idle"
	search_role = ""
	my_side = ""
	opponent_side = ""
	_clear_game_view()
	_render()


func _poll_network() -> void:
	if socket == null:
		return

	socket.poll()
	var ready_state := socket.get_ready_state()

	while socket.get_available_packet_count() > 0:
		var packet := socket.get_packet()
		if socket.was_string_packet():
			_handle_server_text(packet.get_string_from_utf8())

	if ready_state == WebSocketPeer.STATE_OPEN:
		if not pending_request.is_empty():
			_send_pending_request()
	elif ready_state == WebSocketPeer.STATE_CLOSED:
		var close_code := socket.get_close_code()
		if close_code == 4401:
			socket = null
			_logout_local("Сессия истекла. Войдите снова.")
			return
		if network_state != "idle" and network_state != "error":
			network_state = "error"
			server_error = "Соединение с сервером потеряно."
			pending_action = false
			pending_request = {}
			_render()
		socket = null


func _handle_server_text(text: String) -> void:
	var parsed = JSON.parse_string(text)
	if not parsed is Dictionary:
		return

	var message: Dictionary = parsed
	var message_type := String(message.get("type", ""))
	match message_type:
		"hello":
			server_version = String(message.get("server_version", ""))
			if not _versions_compatible(server_version):
				server_error = _version_mismatch_text(server_version)
				network_state = "error"
				pending_action = false
				pending_request = {}
				if socket != null:
					socket.close()
				_render()
		"pong":
			pass
		"version_mismatch":
			server_version = String(message.get("server_version", ""))
			server_error = String(message.get("message", _version_mismatch_text(server_version)))
			network_state = "error"
			pending_action = false
			pending_request = {}
			_render()
		"searching":
			network_state = "searching"
			search_role = String(message.get("role", search_role))
			pending_action = false
			_render()
		"clock":
			var clock_value = message.get("clock")
			if clock_value is Dictionary:
				clock_remaining = {
					"white": float(clock_value.get("white", 0.0)),
					"black": float(clock_value.get("black", 0.0)),
				}
				clock_current = String(clock_value.get("current", ""))
				var counts_value = clock_value.get("move_counts", {})
				clock_move_counts = {
					"white": int(counts_value.get("white", 0)) if counts_value is Dictionary else 0,
					"black": int(counts_value.get("black", 0)) if counts_value is Dictionary else 0,
				}
				_update_clock_labels()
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
			auth_rating = int(message.get("rating", auth_rating))
			_enter_lobby()


func _apply_server_state(state: Dictionary) -> void:
	var previous_player := current_player
	var previous_pieces: Dictionary = pieces.duplicate(true)
	my_side = String(state.get("you", ""))
	opponent_side = String(state.get("opponent", _other_player(my_side)))
	my_nickname = String(state.get("nickname", my_side))
	opponent_nickname = String(state.get("opponent_nickname", opponent_side))
	my_rating = int(state.get("rating", 1200))
	opponent_rating = int(state.get("opponent_rating", 1200))
	var rating_changes = state.get("rating_changes", {})
	if rating_changes is Dictionary:
		my_rating_change = int(rating_changes.get(my_side, 0))
		opponent_rating_change = int(rating_changes.get(opponent_side, 0))
	else:
		my_rating_change = 0
		opponent_rating_change = 0
	if not replay_mode:
		auth_rating = my_rating
	var settings_payload = state.get("settings", {})
	if settings_payload is Dictionary:
		match_cannon_range = int(settings_payload.get("cannon_range", 2))
		if match_cannon_range not in [2, 3]:
			match_cannon_range = 2

	var pending_raw = state.get("tarot_pending")
	var new_pending: Dictionary = pending_raw if pending_raw is Dictionary else {}
	var old_effect := String(tarot_pending.get("effect", ""))
	var new_effect := String(new_pending.get("effect", ""))
	if new_effect != old_effect:
		tarot_wheel_index = -1
		tarot_devil_suit = ""
		tarot_devil_rank = 0
		tarot_tower_point = Vector2i(-1, -1)
		tarot_tower_orientation = "vertical"
	tarot_pending = new_pending

	var empress_raw = state.get("empress")
	empress = empress_raw if empress_raw is Dictionary else {}
	var walls_raw = state.get("walls", [])
	walls = []
	if walls_raw is Array:
		for segment in walls_raw:
			if segment is Array and segment.size() >= 3:
				walls.append([String(segment[0]), int(segment[1]), int(segment[2])])
	board_size = int(state.get("board_size", 5))
	if board_size not in [5, 6, 7]:
		board_size = 5
	var board_payload = state.get("board", [])
	board = []
	if board_payload is Array:
		for card_payload in board_payload:
			board.append(_card_from_network(card_payload))
	while board.size() < board_size * board_size:
		board.append(null)

	var community_payload = state.get("community", [])
	community_slots = int(state.get("community_size", 5))
	if community_slots not in [5, 6, 7]:
		community_slots = 5
	community = []
	if community_payload is Array:
		for card_payload in community_payload:
			community.append(_card_from_network(card_payload))
	while community.size() < community_slots:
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

	community_auras.clear()
	var auras_payload = state.get("community_auras", [])
	if auras_payload is Array:
		for slot in auras_payload:
			community_auras.append(int(slot))

	board_auras.clear()
	var board_auras_payload = state.get("board_auras", [])
	if board_auras_payload is Array:
		for index in board_auras_payload:
			board_auras.append(int(index))

	active_tarots.clear()
	var active_payload = state.get("active_tarots", [])
	if active_payload is Array:
		for tarot_id in active_payload:
			var value := String(tarot_id)
			if not value.is_empty() and value not in active_tarots:
				active_tarots.append(value)
	if active_tarots.is_empty():
		if bool(state.get("fool_active", false)):
			active_tarots.append("tarot_fool")
		if bool(state.get("magician_active", false)):
			active_tarots.append("tarot_magician")
		if bool(state.get("justice_active", false)):
			active_tarots.append("tarot_justice")
		if bool(state.get("hermit_active", false)):
			active_tarots.append("tarot_hermit")

	var hp_payload = state.get("hp", {})
	king_hp = {
		"white": _hp_value(hp_payload.get("white", 0) if hp_payload is Dictionary else 0, 0),
		"black": _hp_value(hp_payload.get("black", 0) if hp_payload is Dictionary else 0, 0),
	}
	var castle_hp_payload = state.get("castle_hp", {})
	castle_hp = {
		"white": _hp_value(castle_hp_payload.get("white", 0) if castle_hp_payload is Dictionary else 0, 0),
		"black": _hp_value(castle_hp_payload.get("black", 0) if castle_hp_payload is Dictionary else 0, 0),
	}
	var hp_max_payload = state.get("hp_max", {})
	if hp_max_payload is Dictionary:
		hp_max = {
			"king": _hp_value(hp_max_payload.get("king", 2), 2),
			"castle": _hp_value(hp_max_payload.get("castle", 5), 5),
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
	discard_count = int(state.get("discard_count", 0))
	var clock_value = state.get("clock")
	if clock_value is Dictionary:
		clock_remaining = {
			"white": float(clock_value.get("white", 0.0)),
			"black": float(clock_value.get("black", 0.0)),
		}
		clock_current = String(clock_value.get("current", ""))
		var counts_value = clock_value.get("move_counts", {})
		clock_move_counts = {
			"white": int(counts_value.get("white", 0)) if counts_value is Dictionary else 0,
			"black": int(counts_value.get("black", 0)) if counts_value is Dictionary else 0,
		}
	game_over = bool(state.get("game_over", false))
	if game_over:
		confirm_exit = false
	var result_value = state.get("result")
	result = result_value if result_value is Dictionary else {}

	pending_move_animations = []
	if (
		not replay_mode
		and network_state == "playing"
		and not game_over
		and not previous_pieces.is_empty()
	):
		var moved: Array = []
		for piece_id in pieces.keys():
			if previous_pieces.has(piece_id):
				var old_cell: Vector2i = previous_pieces[piece_id]
				var new_cell: Vector2i = pieces[piece_id]
				if old_cell != new_cell:
					moved.append({
						"piece_id": String(piece_id),
						"from": old_cell,
						"to": new_cell,
					})
		if moved.size() == 1:
			pending_move_animations = moved
			animated_piece_ids[String(moved[0]["piece_id"])] = true

	if (
		not replay_mode
		and my_side != ""
		and previous_player != ""
		and previous_player != my_side
		and current_player == my_side
		and not game_over
	):
		_play_turn_sound()

	selected_piece_id = ""
	special_mode = ""


func _card_from_network(payload):
	if payload == null or not payload is Dictionary:
		return null

	var card_id := String(payload.get("id", ""))
	var rank := int(payload.get("rank", 0))
	var suit := String(payload.get("suit", ""))
	var kind := String(payload.get("kind", "card"))
	if card_id.is_empty():
		return null

	return {
		"id": card_id,
		"rank": rank,
		"suit": suit,
		"kind": kind,
		"texture": _texture_for_card(card_id),
	}


func _texture_for_card(card_id: String) -> Texture2D:
	if not card_texture_cache.has(card_id):
		card_texture_cache[card_id] = load("res://sprites/cards/%s.png" % card_id)
	return card_texture_cache[card_id]


func _clear_game_view() -> void:
	_cancel_move_animations()
	pending_move_animations.clear()
	board_size = 5
	my_nickname = ""
	opponent_nickname = ""
	my_rating = 1200
	opponent_rating = 1200
	my_rating_change = 0
	opponent_rating_change = 0
	board = []
	for _i in range(board_size * board_size):
		board.append(null)
	community_slots = 5
	community = [null, null, null, null, null]
	hands = {"white": [], "black": []}
	pieces = {}
	king_hp = {"white": 0, "black": 0}
	castle_hp = {"white": 0, "black": 0}
	hp_max = {"king": 2, "castle": 5}
	castle_directions = {}
	community_auras.clear()
	board_auras.clear()
	active_tarots.clear()
	current_player = ""
	match_cannon_range = 2
	clock_remaining = {"white": 0.0, "black": 0.0}
	clock_current = ""
	clock_move_counts = {"white": 0, "black": 0}
	tarot_pending = {}
	tarot_wheel_index = -1
	tarot_devil_suit = ""
	tarot_devil_rank = 0
	tarot_tower_point = Vector2i(-1, -1)
	tarot_tower_orientation = "vertical"
	empress = {}
	walls = []
	debug_tarot_mode = false
	debug_tarot_choice = ""
	tarot_help_visible = false
	tarot_help_id = ""
	selected_piece_id = ""
	special_mode = ""
	pieces_hidden = false
	game_over = false
	result = {}
	deck_count = 0
	discard_count = 0


func _send_json(payload: Dictionary) -> bool:
	if socket == null or socket.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return false
	return socket.send_text(JSON.stringify(payload)) == OK


func _send_action(action: String, extra: Dictionary = {}) -> bool:
	if not _can_interact():
		return false

	var payload := {"type": "action", "action": action}
	for key in extra.keys():
		payload[key] = extra[key]

	if not _send_json(payload):
		network_state = "error"
		server_error = "Соединение с сервером потеряно."
		_render()
		return false

	pending_action = true
	selected_piece_id = ""
	special_mode = ""
	server_error = ""
	_render()
	return true


func _send_tarot_choice(extra: Dictionary) -> void:
	if not _can_choose_tarot():
		return
	var payload := {"type": "action", "action": "tarot_choice"}
	for key in extra.keys():
		payload[key] = extra[key]
	if not _send_json(payload):
		network_state = "error"
		server_error = "Соединение с сервером потеряно."
		_render()
		return
	pending_action = true
	server_error = ""
	_render()


func _can_interact() -> bool:
	return (
		network_state == "playing"
		and not game_over
		and not pending_action
		and not replay_mode
		and my_side != ""
		and current_player == my_side
		and tarot_pending.is_empty()
	)


func _can_choose_tarot() -> bool:
	return (
		network_state == "playing"
		and not game_over
		and not pending_action
		and not replay_mode
		and my_side != ""
		and current_player == my_side
		and not tarot_pending.is_empty()
	)


# ---------------------------------------------------------------------------
# Ходы
# ---------------------------------------------------------------------------

func _on_piece_pressed(piece_id: String) -> void:
	if not _can_interact():
		return
	if not special_mode.is_empty():
		var target_cell: Vector2i = pieces[piece_id]
		_try_special_board_target(target_cell)
		return
	if not piece_id.begins_with(my_side + "_"):
		return

	server_error = ""
	selected_piece_id = "" if selected_piece_id == piece_id else piece_id
	_render()


func _on_board_cell_pressed(cell: Vector2i) -> void:
	if debug_tarot_mode:
		if debug_tarot_choice.is_empty():
			return
		if _send_action("debug_tarot", {"cell": [cell.x, cell.y], "tarot": debug_tarot_choice}):
			debug_tarot_mode = false
			debug_tarot_choice = ""
			_render()
		return

	if not tarot_pending.is_empty():
		if _can_choose_tarot():
			_handle_tarot_board_cell(cell)
		return

	if not _can_interact():
		return

	if not special_mode.is_empty():
		_try_special_board_target(cell)
		return

	if selected_piece_id.is_empty():
		return
	if _is_occupied(cell):
		return
	if not _is_move_target(cell):
		return

	_send_action("move", {
		"piece": selected_piece_id,
		"to": [cell.x, cell.y],
	})


func _on_slot_pressed(index: int) -> void:
	if not tarot_pending.is_empty():
		if not _is_tarot_slot_target(index):
			return
		var effect := _tarot_effect()
		if effect in ["star", "moon", "sun", "world"]:
			_send_tarot_choice({"slot": index})
		elif effect in ["strength", "hanged_man"]:
			_send_tarot_choice({"target": "community", "slot": index})
		return

	if not _can_interact() or special_mode.is_empty():
		return
	if not _is_special_target_slot(index):
		return
	_send_action("special", {"slot": index})


func _rotate_castle(step: int) -> void:
	if not _can_interact():
		return

	var castle_id := my_side + "_castle"
	if selected_piece_id != castle_id or not pieces.has(castle_id):
		return

	_send_action("rotate", {"step": step})


func _on_collect_pressed() -> void:
	if not _can_interact():
		return

	if not special_mode.is_empty():
		special_mode = ""
		_render()
		return

	if not _can_collect_for(my_side):
		return

	var card = _card_under_piece(my_side + "_king")
	if card != null:
		var kind := String(card.get("kind", "card"))
		if kind == "eliminate" or kind == "protect":
			special_mode = kind
			selected_piece_id = ""
			server_error = ""
			_render()
			return

	_send_action("collect")


func _on_skip_pressed() -> void:
	if not _can_interact() or _has_any_action(my_side):
		return
	_send_action("skip")


func _on_hide_pieces_down() -> void:
	pieces_hidden = true
	_render()


func _on_hide_pieces_up() -> void:
	if pieces_hidden:
		pieces_hidden = false
		_render()


func _on_main_action_pressed() -> void:
	if network_state == "playing" and not game_over:
		_request_exit()
	else:
		_on_new_game_pressed()


func _on_new_game_pressed() -> void:
	_enter_lobby()


func _on_debug_tarot_pressed() -> void:
	if network_state != "playing" or game_over:
		return
	debug_tarot_mode = not debug_tarot_mode
	debug_tarot_choice = ""
	_render()


func _on_create_match_pressed() -> void:
	if not _nickname_valid():
		nickname_error = "Сначала введите корректный никнейм."
		_render()
		return
	network_state = "idle"
	show_create_panel = true
	show_manual_settings = false
	refill_mode = String(game_settings.get("refill_mode", "immediate"))
	refill_delay_choice = int(game_settings.get("refill_delay", 1))
	damage_mode = String(game_settings.get("damage_mode", "move"))
	board_size_choice = int(game_settings.get("board_size", 5))
	community_slots_choice = int(game_settings.get("community_slots", 5))
	cannon_range_choice = int(game_settings.get("cannon_range", 2))
	tarot_enabled = bool(game_settings.get("tarot_enabled", true))
	tarot_probabilities = _normalize_prob_array(game_settings.get("tarot_probabilities", [30, 10, 3, 0, 0]))
	tarot_refill_probabilities = _normalize_prob_array(
		game_settings.get("tarot_refill_probabilities", tarot_probabilities)
	)
	tarot_spawn_mode = String(game_settings.get("tarot_spawn_mode", "count"))
	if tarot_spawn_mode not in ["count", "per_cell"]:
		tarot_spawn_mode = "count"
	tarot_cell_probability = clampi(
		int(game_settings.get("tarot_cell_probability", 30)),
		0,
		100
	)
	clock_start_minutes = int(game_settings.get("clock_start_minutes", 3))
	clock_increment = int(game_settings.get("clock_increment", 10))
	clock_control_enabled = bool(game_settings.get("clock_control_enabled", false))
	clock_control_move = int(game_settings.get("clock_control_move", 40))
	clock_control_bonus = int(game_settings.get("clock_control_bonus", 400))
	eliminate_count_choice = int(game_settings.get("eliminate_count", 8))
	protect_count_choice = int(game_settings.get("protect_count", 8))
	king_hp_choice = int(game_settings.get("king_hp", 2))
	castle_hp_choice = int(game_settings.get("castle_hp", 5))
	_collapse_rules()
	_render()


func _on_find_match_pressed() -> void:
	if not _nickname_valid():
		nickname_error = "Сначала введите корректный никнейм."
		_render()
		return
	show_create_panel = false
	_start_matchmaking({"type": "find_match"})


func _on_cancel_create_pressed() -> void:
	show_create_panel = false
	show_timer_panel = false
	show_tarot_prob_panel = false
	_render()


func _select_refill_mode(mode: String) -> void:
	if mode != "immediate" and mode != "after_three":
		return
	refill_mode = mode
	game_settings["refill_mode"] = mode
	_save_game_settings()
	_render()


func _on_refill_delay_changed(value: float) -> void:
	refill_delay_choice = clampi(int(value), 1, 10)
	game_settings["refill_delay"] = refill_delay_choice
	if refill_delay_label != null:
		refill_delay_label.text = "Задержка: %d" % refill_delay_choice
	_save_game_settings()


func _select_king_hp(value: int) -> void:
	if value != -1 and (value < 1 or value > 10):
		return
	king_hp_choice = value
	game_settings["king_hp"] = value
	_save_game_settings()
	_render()


func _select_castle_hp(value: int) -> void:
	if value != -1 and (value < 1 or value > 10):
		return
	castle_hp_choice = value
	game_settings["castle_hp"] = value
	_save_game_settings()
	_render()


func _select_damage_mode(mode: String) -> void:
	if mode not in ["move", "action", "both"]:
		return
	damage_mode = mode
	game_settings["damage_mode"] = mode
	_save_game_settings()
	_render()


func _select_board_size(value: int) -> void:
	if value not in [5, 6, 7]:
		return
	board_size_choice = value
	game_settings["board_size"] = value
	_save_game_settings()
	_render()


func _select_community_slots(value: int) -> void:
	if value not in [5, 6, 7]:
		return
	community_slots_choice = value
	game_settings["community_slots"] = value
	_save_game_settings()
	_render()


func _select_cannon_range(value: int) -> void:
	if value not in [2, 3]:
		return
	cannon_range_choice = value
	game_settings["cannon_range"] = value
	_save_game_settings()
	_render()


func _select_tarot(value: bool) -> void:
	tarot_enabled = value
	game_settings["tarot_enabled"] = value
	_save_game_settings()
	_render()


func _select_eliminate_count(value: int) -> void:
	if value < 0 or value > 15:
		return
	eliminate_count_choice = value
	game_settings["eliminate_count"] = value
	_save_game_settings()
	_render()


func _select_protect_count(value: int) -> void:
	if value < 0 or value > 15:
		return
	protect_count_choice = value
	game_settings["protect_count"] = value
	_save_game_settings()
	_render()


func _adjust_clock_start(delta: int) -> void:
	clock_start_minutes = clampi(clock_start_minutes + delta, 1, 60)
	game_settings["clock_start_minutes"] = clock_start_minutes
	_save_game_settings()
	_render()


func _adjust_clock_increment(delta: int) -> void:
	clock_increment = clampi(clock_increment + delta, 0, 300)
	game_settings["clock_increment"] = clock_increment
	_save_game_settings()
	_render()


func _toggle_clock_control() -> void:
	clock_control_enabled = not clock_control_enabled
	game_settings["clock_control_enabled"] = clock_control_enabled
	_save_game_settings()
	_render()


func _adjust_clock_control_move(delta: int) -> void:
	clock_control_move = clampi(clock_control_move + delta, 1, 100)
	game_settings["clock_control_move"] = clock_control_move
	_save_game_settings()
	_render()


func _adjust_clock_control_bonus(delta: int) -> void:
	clock_control_bonus = clampi(clock_control_bonus + delta, 0, 3600)
	game_settings["clock_control_bonus"] = clock_control_bonus
	_save_game_settings()
	_render()


func _main_deck_count() -> int:
	return 52 + eliminate_count_choice + protect_count_choice


func _required_main_deck_count() -> int:
	return board_size_choice * board_size_choice + 8


func _create_settings_error() -> String:
	var available := _main_deck_count()
	var required := _required_main_deck_count()
	if available < required:
		return (
			"Некорректные настройки: для поля %d×%d нужно минимум %d карт в основной колоде, сейчас %d."
			% [board_size_choice, board_size_choice, required, available]
		)
	return ""


func _confirm_create_match() -> void:
	if not _nickname_valid():
		nickname_error = "Сначала введите корректный никнейм."
		_render()
		return
	if not _create_settings_error().is_empty():
		return
	game_settings["refill_mode"] = refill_mode
	game_settings["refill_delay"] = refill_delay_choice
	game_settings["damage_mode"] = damage_mode
	game_settings["board_size"] = board_size_choice
	game_settings["community_slots"] = community_slots_choice
	game_settings["cannon_range"] = cannon_range_choice
	game_settings["tarot_enabled"] = tarot_enabled
	game_settings["tarot_probabilities"] = tarot_probabilities
	game_settings["tarot_refill_probabilities"] = tarot_refill_probabilities
	game_settings["tarot_spawn_mode"] = tarot_spawn_mode
	game_settings["tarot_cell_probability"] = tarot_cell_probability
	game_settings["clock_start_minutes"] = clock_start_minutes
	game_settings["clock_increment"] = clock_increment
	game_settings["clock_control_enabled"] = clock_control_enabled
	game_settings["clock_control_move"] = clock_control_move
	game_settings["clock_control_bonus"] = clock_control_bonus
	game_settings["eliminate_count"] = eliminate_count_choice
	game_settings["protect_count"] = protect_count_choice
	game_settings["king_hp"] = king_hp_choice
	game_settings["castle_hp"] = castle_hp_choice
	_save_game_settings()
	_start_matchmaking({
		"type": "create_match",
		"settings": {
			"refill_mode": refill_mode,
			"refill_delay": refill_delay_choice,
			"damage_mode": damage_mode,
			"board_size": board_size_choice,
			"community_slots": community_slots_choice,
			"cannon_range": cannon_range_choice,
			"tarot_enabled": tarot_enabled,
			"tarot_probabilities": tarot_probabilities,
			"tarot_refill_probabilities": tarot_refill_probabilities,
			"tarot_spawn_mode": tarot_spawn_mode,
			"tarot_cell_probability": tarot_cell_probability,
			"clock_start": clock_start_minutes * 60,
			"clock_increment": clock_increment,
			"clock_control_enabled": clock_control_enabled,
			"clock_control_move": clock_control_move,
			"clock_control_bonus": clock_control_bonus,
			"eliminate_count": eliminate_count_choice,
			"protect_count": protect_count_choice,
			"king_hp": null if king_hp_choice == -1 else king_hp_choice,
			"castle_hp": null if castle_hp_choice == -1 else castle_hp_choice,
		},
	})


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
	pending_request = {}
	confirm_exit = false
	show_create_panel = false
	show_timer_panel = false
	show_tarot_prob_panel = false
	show_version_history = false
	show_leaderboard = false
	show_combinations = false
	_collapse_rules()
	network_state = "idle"
	search_role = ""
	my_side = ""
	opponent_side = ""
	_clear_game_view()
	_render()


func _can_collect_for(player: String) -> bool:
	if not pieces.has(player + "_king"):
		return false
	var king_cell: Vector2i = pieces[player + "_king"]
	var card = board[_cell_index(king_cell)]
	if card == null:
		return false
	if String(card.get("kind", "card")) == "tarot":
		return true
	if _all_slots_filled():
		return false

	for slot in community:
		if slot == null:
			return true
	return false


func _has_any_action(player: String) -> bool:
	if not _player_has_pieces(player):
		return false

	# Пушку 2×2 всегда можно повернуть — это тоже ход.
	if pieces.has(player + "_castle") and match_cannon_range == 2:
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

	if mode == "knight":
		return targets
	var filtered: Array[Vector2i] = []
	for target in targets:
		if _wall_path_clear(origin, target):
			filtered.append(target)
	return filtered


func _has_wall(orient: String, x: int, y: int) -> bool:
	for segment in walls:
		if String(segment[0]) == orient and int(segment[1]) == x and int(segment[2]) == y:
			return true
	return false


func _wall_blocks_step(start: Vector2i, end: Vector2i) -> bool:
	var dx := end.x - start.x
	var dy := end.y - start.y
	if dx != 0 and dy != 0:
		var vx := maxi(start.x, end.x)
		var vy := maxi(start.y, end.y)
		var north := _has_wall("h", vx - 1, vy)
		var south := _has_wall("h", vx, vy)
		var west := _has_wall("v", vx, vy - 1)
		var east := _has_wall("v", vx, vy)
		if dx * dy > 0:
			return (north or east) and (south or west)
		return (north or west) and (south or east)
	if dx != 0:
		return _has_wall("v", maxi(start.x, end.x), start.y)
	return _has_wall("h", start.x, maxi(start.y, end.y))


func _wall_path_clear(origin: Vector2i, target: Vector2i) -> bool:
	var dx := 0 if target.x == origin.x else (1 if target.x > origin.x else -1)
	var dy := 0 if target.y == origin.y else (1 if target.y > origin.y else -1)
	var current := origin
	while current != target:
		var next := current + Vector2i(dx, dy)
		if _wall_blocks_step(current, next):
			return false
		current = next
	return true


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

	# 2×2 — пушка в углу и стреляет по диагонали; 3×3 — пушка в центре.
	if match_cannon_range == 3:
		for dx in [-1, 0, 1]:
			for dy in [-1, 0, 1]:
				if dx == 0 and dy == 0:
					continue
				var target: Vector2i = castle_cell + Vector2i(dx, dy)
				if _in_bounds(target):
					result.append(target)
	else:
		for dx in range(match_cannon_range):
			for dy in range(match_cannon_range):
				if dx == 0 and dy == 0:
					continue
				var target: Vector2i = castle_cell + Vector2i(direction.x * dx, direction.y * dy)
				if _in_bounds(target):
					result.append(target)

	var filtered: Array[Vector2i] = []
	for target in result:
		if _wall_path_clear(castle_cell, target):
			filtered.append(target)
	return filtered


func _is_move_target(cell: Vector2i) -> bool:
	if selected_piece_id.is_empty() or not pieces.has(selected_piece_id):
		return false
	return _movement_targets(selected_piece_id).has(cell)


func _is_special_target_slot(index: int) -> bool:
	if special_mode.is_empty() or my_side.is_empty():
		return false
	if index < 0 or index >= community.size():
		return false
	if community[index] == null:
		return false
	if special_mode == "protect" and community_auras.has(index):
		return false
	return true


func _source_special_index() -> int:
	var king_id := my_side + "_king"
	if not pieces.has(king_id):
		return -1
	var cell: Vector2i = pieces[king_id]
	return _cell_index(cell)


func _is_special_target_board_cell(cell: Vector2i) -> bool:
	if special_mode.is_empty() or my_side.is_empty():
		return false
	if not _in_bounds(cell):
		return false
	var index := _cell_index(cell)
	if board[index] == null:
		return false
	if index == _source_special_index():
		return false
	if special_mode == "protect":
		return not board_auras.has(index)
	if special_mode == "eliminate":
		return board_auras.has(index)
	return false


func _try_special_board_target(cell: Vector2i) -> void:
	if not _can_interact() or not _is_special_target_board_cell(cell):
		return
	_send_action("special", {"cell": [cell.x, cell.y]})


func _has_random_field_targets() -> bool:
	var source_index := _source_special_index()
	var occupied: Dictionary = {}
	for cell in pieces.values():
		occupied[_cell_index(cell)] = true
	for index in range(board.size()):
		if (
			board[index] != null
			and index != source_index
			and not board_auras.has(index)
			and not occupied.has(index)
		):
			return true
	return false


func _on_random_field_pressed() -> void:
	if not _can_interact() or special_mode != "eliminate":
		return
	if not _has_random_field_targets():
		return
	_send_action("special", {"random_field": true})


func _tarot_effect() -> String:
	return String(tarot_pending.get("effect", ""))


func _is_tarot_board_target(cell: Vector2i) -> bool:
	if not _can_choose_tarot() or not _in_bounds(cell):
		return false
	var effect := _tarot_effect()
	if effect == "chariot":
		return not _is_occupied(cell)
	if effect in ["strength", "hanged_man"]:
		var card = board[_cell_index(cell)]
		return card != null and String(card.get("kind", "card")) == "card"
	if effect == "wheel":
		if tarot_wheel_index < 0:
			return false
		var card = board[_cell_index(cell)]
		return card != null and String(card.get("kind", "card")) == "card"
	return false


func _is_tarot_slot_target(index: int) -> bool:
	if not _can_choose_tarot():
		return false
	var effect := _tarot_effect()
	if effect not in ["star", "moon", "sun", "world", "strength", "hanged_man"]:
		return false
	if index < 0 or index >= community.size():
		return false
	if community_auras.has(index):
		return false
	var card = community[index]
	return card != null and String(card.get("kind", "card")) == "card"


func _is_tarot_hand_target(index: int) -> bool:
	if not _can_choose_tarot():
		return false
	var effect := _tarot_effect()
	if effect not in ["strength", "hanged_man", "wheel"]:
		return false
	return index >= 0 and index < hands.get(my_side, []).size()


func _handle_tarot_board_cell(cell: Vector2i) -> void:
	if not _is_tarot_board_target(cell):
		return
	var effect := _tarot_effect()
	if effect == "chariot":
		_send_tarot_choice({"cell": [cell.x, cell.y]})
	elif effect in ["strength", "hanged_man"]:
		_send_tarot_choice({"target": "board", "cell": [cell.x, cell.y]})
	elif effect == "wheel" and tarot_wheel_index >= 0:
		_send_tarot_choice({
			"index": tarot_wheel_index,
			"cell": [cell.x, cell.y],
		})


func _on_hand_card_pressed(index: int) -> void:
	if not _is_tarot_hand_target(index):
		return
	var effect := _tarot_effect()
	if effect == "wheel":
		tarot_wheel_index = index
		_render()
		return
	_send_tarot_choice({"target": "hand", "index": index})


func _is_occupied(cell: Vector2i, except_piece_id := "") -> bool:
	for piece_id in pieces.keys():
		if piece_id == except_piece_id:
			continue
		if pieces[piece_id] == cell:
			return true
	return false


func _in_bounds(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < board_size and cell.y >= 0 and cell.y < board_size


func _cell_index(cell: Vector2i) -> int:
	return cell.y * board_size + cell.x


func _display_cell(cell: Vector2i) -> Vector2i:
	if my_side == "black":
		return Vector2i(board_size - 1 - cell.x, board_size - 1 - cell.y)
	return cell


func _board_cell_size() -> float:
	return BOARD_RECT.size.x / float(board_size)


func _board_cell_center(cell: Vector2i) -> Vector2:
	var shown := _display_cell(cell)
	var cell_size := _board_cell_size()
	return BOARD_RECT.position + Vector2(
		(shown.x + 0.5) * cell_size,
		(shown.y + 0.5) * cell_size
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
	if _empress_active():
		_clear(board_layer)
		_clear(slots_layer)
		_clear(hands_layer)
		_clear(pieces_layer)
		_clear(walls_layer)
		_clear(help_layer)
		_render_empress()
		if replay_mode:
			if replay_rules_visible:
				_draw_replay_rules()
			else:
				_draw_replay_controls()
		_update_front_controls()
		return
	_render_board()
	_render_slots()
	_render_hands()
	_render_pieces()
	_render_walls()
	_render_tarot_help_buttons()
	_render_overlay()
	_update_status()
	_update_front_controls()
	_start_pending_move_animations()


func _empress_active() -> bool:
	return bool(empress.get("active", false)) and not game_over


func _render_empress() -> void:
	_clear(overlay_layer)

	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.008, 0.016, 0.012, 1.0)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay_layer.add_child(backdrop)

	_label(overlay_layer, "THE EMPRESS", Vector2(0, 24), Vector2(1024, 40), 30, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_label(overlay_layer, "Партия в крестики-нолики решает исход всей игры.", Vector2(0, 66), Vector2(1024, 22), 13, TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)

	var x_side := String(empress.get("x_side", ""))
	var my_symbol := "X" if my_side == x_side else "O"
	var turn := String(empress.get("turn", ""))
	var status := "ХОД СОПЕРНИКА"
	if turn == my_side:
		status = "ВАШ ХОД"
	_label(overlay_layer, "Вы играете за %s · %s" % [my_symbol, status], Vector2(0, 94), Vector2(1024, 26), 17, PLAYER_COLORS.get(my_side, TEXT_MAIN), HORIZONTAL_ALIGNMENT_CENTER)

	var board_panel := Panel.new()
	board_panel.position = Vector2(362, 138)
	board_panel.size = Vector2(300, 300)
	board_panel.add_theme_stylebox_override("panel", _style_box(Color(0.02, 0.05, 0.035, 1.0), PANEL_BORDER, 2, 10))
	overlay_layer.add_child(board_panel)

	var marks: Array = empress.get("board", [])
	var cell_px := 100.0
	for index in range(9):
		var col := index % 3
		var row := int(index / 3.0)
		var holder := Control.new()
		holder.position = Vector2(col * cell_px, row * cell_px)
		holder.size = Vector2(cell_px, cell_px)
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		board_panel.add_child(holder)

		var frame := Panel.new()
		frame.position = Vector2(2, 2)
		frame.size = Vector2(cell_px - 4.0, cell_px - 4.0)
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_theme_stylebox_override("panel", _style_box(Color(0.06, 0.12, 0.08, 0.85), Color(0.55, 0.50, 0.30, 0.70), 1, 4))
		holder.add_child(frame)

		var mark := ""
		if index < marks.size() and marks[index] != null:
			mark = String(marks[index])
		if not mark.is_empty():
			var color := GOLD if mark == "X" else Color(0.42, 0.76, 1.0)
			var mark_label := _label(holder, mark, Vector2.ZERO, Vector2(cell_px, cell_px), 58, color, HORIZONTAL_ALIGNMENT_CENTER)
			mark_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

		if mark.is_empty() and _empress_active() and turn == my_side and not pending_action:
			var button := _make_invisible_button(holder, Vector2(cell_px, cell_px))
			button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			button.pressed.connect(_on_empress_cell.bind(index))

	_label(overlay_layer, "X — игрок, применивший The Empress. O — соперник.", Vector2(0, 452), Vector2(1024, 20), 11, TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)


func _on_empress_cell(index: int) -> void:
	if not _empress_active() or pending_action:
		return
	if String(empress.get("turn", "")) != my_side:
		return
	_send_tic_tac_toe(index)


func _send_tic_tac_toe(index: int) -> void:
	if not _send_json({"type": "action", "action": "tic_tac_toe", "cell": index}):
		network_state = "error"
		server_error = "Соединение с сервером потеряно."
		_render()
		return
	pending_action = true
	_render()


func _render_board() -> void:
	_clear(board_layer)
	var white_protected := _protected_cells("white")
	var black_protected := _protected_cells("black")
	var own_protected := black_protected if my_side == "black" else white_protected
	var enemy_protected := white_protected if my_side == "black" else black_protected

	var cell_px := _board_cell_size()
	for y in range(board_size):
		for x in range(board_size):
			var cell := Vector2i(x, y)
			var shown_cell := _display_cell(cell)
			var cell_pos := BOARD_RECT.position + Vector2(shown_cell.x * cell_px, shown_cell.y * cell_px)
			var cell_size := Vector2(cell_px, cell_px)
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

			if _is_tarot_board_target(cell):
				var tarot_highlight := ColorRect.new()
				tarot_highlight.position = Vector2(inset, inset)
				tarot_highlight.size = card_size
				tarot_highlight.color = Color(0.58, 0.35, 1.0, 0.35)
				tarot_highlight.mouse_filter = Control.MOUSE_FILTER_IGNORE
				holder.add_child(tarot_highlight)
				var tarot_frame := Panel.new()
				tarot_frame.position = Vector2(inset, inset)
				tarot_frame.size = card_size
				tarot_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
				tarot_frame.add_theme_stylebox_override("panel", _style_box(Color(0, 0, 0, 0), Color(0.76, 0.55, 1.0, 0.95), 2, 5))
				holder.add_child(tarot_frame)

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
			button.mouse_default_cursor_shape = (
				Control.CURSOR_POINTING_HAND
				if _is_move_target(cell) or _is_tarot_board_target(cell)
				else Control.CURSOR_ARROW
			)
			button.pressed.connect(_on_board_cell_pressed.bind(cell))

	_render_coordinates()


func _render_coordinates() -> void:
	var cell_px := _board_cell_size()
	var board_px := BOARD_RECT.size.x
	for shown_col in range(board_size):
		var actual_x := shown_col if my_side != "black" else board_size - 1 - shown_col
		var file := String.chr(65 + actual_x)
		var x := BOARD_RECT.position.x + shown_col * cell_px
		_label(board_layer, file, Vector2(x, BOARD_RECT.position.y - 16), Vector2(cell_px, 14), 9, TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
		_label(board_layer, file, Vector2(x, BOARD_RECT.position.y + board_px + 2), Vector2(cell_px, 14), 9, TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
	for shown_row in range(board_size):
		var actual_y := shown_row if my_side != "black" else board_size - 1 - shown_row
		var rank := str(board_size - actual_y)
		var y := BOARD_RECT.position.y + shown_row * cell_px + cell_px * 0.5 - 8.0
		_label(board_layer, rank, Vector2(BOARD_RECT.position.x - 18, y), Vector2(16, 16), 9, TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
		_label(board_layer, rank, Vector2(BOARD_RECT.position.x + board_px + 2, y), Vector2(16, 16), 9, TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)


func _community_slot_size() -> float:
	if community_slots == 6:
		return 54.0
	if community_slots >= 7:
		return 48.0
	return 60.0


func _community_slot_gap() -> float:
	if community_slots == 6:
		return 4.0
	if community_slots >= 7:
		return 3.0
	return 6.0


func _active_tarot_x(slot_size: float, slot_gap: float) -> float:
	return SLOT_X + slot_size + slot_gap


func _render_slots() -> void:
	_clear(slots_layer)
	var slot_size := _community_slot_size()
	var slot_gap := _community_slot_gap()

	for i in range(community_slots):
		var slot_pos := Vector2(SLOT_X, SLOT_Y + i * (slot_size + slot_gap))
		var holder := Control.new()
		holder.position = slot_pos
		holder.size = Vector2(slot_size, slot_size)
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slots_layer.add_child(holder)

		var is_empty := community[i] == null
		var has_aura := community_auras.has(i)
		var is_target := _is_special_target_slot(i)
		var is_tarot_target := _is_tarot_slot_target(i)
		var border_color := Color(0.68, 0.72, 0.58, 0.55)
		if has_aura:
			border_color = AURA_COLOR
		if is_target:
			border_color = (
				Color(1.0, 0.30, 0.22, 0.95)
				if special_mode == "eliminate"
				else Color(0.35, 0.75, 1.0, 0.98)
			)
		if is_tarot_target:
			border_color = Color(0.76, 0.55, 1.0, 0.98)
		var bg_color := Color(0.02, 0.06, 0.04, 0.50)
		if has_aura:
			bg_color = Color(0.10, 0.24, 0.38, 0.55)
		if is_tarot_target:
			bg_color = Color(0.22, 0.12, 0.34, 0.55)

		var frame := Panel.new()
		frame.position = Vector2.ZERO
		frame.size = Vector2(slot_size, slot_size)
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_theme_stylebox_override("panel", _style_box(bg_color, border_color, 3 if has_aura or is_target or is_tarot_target else 2, 7))
		holder.add_child(frame)

		if is_empty:
			var mark := _label(holder, "?", Vector2.ZERO, Vector2(slot_size, slot_size), 20 if slot_size >= 54.0 else 17, Color(0.86, 0.89, 0.77, 0.38), HORIZONTAL_ALIGNMENT_CENTER)
			mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		else:
			var texture_rect := TextureRect.new()
			texture_rect.texture = community[i]["texture"]
			texture_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			texture_rect.stretch_mode = TextureRect.STRETCH_SCALE
			texture_rect.position = Vector2(2, 2)
			texture_rect.size = Vector2(slot_size - 4.0, slot_size - 4.0)
			texture_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			holder.add_child(texture_rect)

		if is_target:
			var highlight := ColorRect.new()
			highlight.position = Vector2(2, 2)
			highlight.size = Vector2(slot_size - 4.0, slot_size - 4.0)
			highlight.color = (
				SPECIAL_ELIMINATE_COLOR
				if special_mode == "eliminate"
				else SPECIAL_PROTECT_COLOR
			)
			highlight.mouse_filter = Control.MOUSE_FILTER_IGNORE
			holder.add_child(highlight)

		if has_aura:
			_add_shield_icon(holder, Vector2(slot_size - 12.0, 11.0))

		var button := _make_invisible_button(holder, Vector2(slot_size, slot_size))
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if is_target or is_tarot_target else Control.CURSOR_ARROW
		button.pressed.connect(_on_slot_pressed.bind(i))

	_render_active_tarot_slots(slot_size, slot_gap)


func _render_active_tarot_slots(slot_size: float, slot_gap: float) -> void:
	var active_x := _active_tarot_x(slot_size, slot_gap)
	for i in range(active_tarots.size()):
		var holder := Control.new()
		holder.position = Vector2(active_x, SLOT_Y + i * (slot_size + slot_gap))
		holder.size = Vector2(slot_size, slot_size)
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slots_layer.add_child(holder)

		var frame := Panel.new()
		frame.position = Vector2.ZERO
		frame.size = Vector2(slot_size, slot_size)
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_theme_stylebox_override(
			"panel",
			_style_box(
				Color(0.14, 0.08, 0.24, 0.55),
				Color(0.76, 0.55, 1.0, 0.85),
				2,
				7
			)
		)
		holder.add_child(frame)

		var texture_rect := TextureRect.new()
		texture_rect.texture = _texture_for_card(active_tarots[i])
		texture_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		texture_rect.stretch_mode = TextureRect.STRETCH_SCALE
		texture_rect.position = Vector2(2, 2)
		texture_rect.size = Vector2(slot_size - 4.0, slot_size - 4.0)
		texture_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(texture_rect)


func _add_shield_icon(holder: Control, center: Vector2) -> void:
	var shield_points := PackedVector2Array([
		center + Vector2(-7, -8),
		center + Vector2(7, -8),
		center + Vector2(7, 1),
		center + Vector2(0, 8),
		center + Vector2(-7, 1),
	])
	var inner_points := PackedVector2Array([
		center + Vector2(-4.5, -5.5),
		center + Vector2(4.5, -5.5),
		center + Vector2(4.5, 0),
		center + Vector2(0, 5),
		center + Vector2(-4.5, 0),
	])
	var outline := Polygon2D.new()
	outline.polygon = shield_points
	outline.color = Color(0.035, 0.16, 0.30, 0.98)
	holder.add_child(outline)
	var shield := Polygon2D.new()
	shield.polygon = inner_points
	shield.color = AURA_COLOR
	holder.add_child(shield)


func _render_hands() -> void:
	_clear(hands_layer)

	if opponent_side != "" and not hands.get(opponent_side, []).is_empty():
		_draw_hand(hands[opponent_side], Vector2(HAND_X, HAND_TOP_Y))
	if my_side != "":
		_draw_hand(hands.get(my_side, []), Vector2(HAND_X, HAND_BOTTOM_Y), my_side)


func _draw_hand(cards: Array, origin: Vector2, owner: String = "") -> void:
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

		if owner == my_side and _is_tarot_hand_target(i):
			if _tarot_effect() == "wheel" and i == tarot_wheel_index:
				var selected := Panel.new()
				selected.position = position - Vector2(2, 2)
				selected.size = Vector2(HAND_SIZE + 4.0, HAND_SIZE + 4.0)
				selected.mouse_filter = Control.MOUSE_FILTER_IGNORE
				selected.add_theme_stylebox_override("panel", _style_box(Color(0, 0, 0, 0), GOLD, 3, 6))
				hands_layer.add_child(selected)
			var button := _make_invisible_button(hands_layer, Vector2(HAND_SIZE, HAND_SIZE))
			button.position = position
			button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			button.pressed.connect(_on_hand_card_pressed.bind(i))


func _render_walls() -> void:
	_clear(walls_layer)
	if walls.is_empty():
		return
	var cell_px := _board_cell_size()
	for segment in walls:
		var orient := String(segment[0])
		var gx := int(segment[1])
		var gy := int(segment[2])
		var a := Vector2i(gx, gy)
		var b := Vector2i(gx + 1, gy) if orient == "h" else Vector2i(gx, gy + 1)
		if my_side == "black":
			a = Vector2i(board_size - a.x, board_size - a.y)
			b = Vector2i(board_size - b.x, board_size - b.y)
		var start := BOARD_RECT.position + Vector2(a.x * cell_px, a.y * cell_px)
		var finish := BOARD_RECT.position + Vector2(b.x * cell_px, b.y * cell_px)
		var shadow := Line2D.new()
		shadow.points = PackedVector2Array([start, finish])
		shadow.width = 7.0
		shadow.default_color = Color(0.02, 0.02, 0.02, 0.85)
		walls_layer.add_child(shadow)
		var line := Line2D.new()
		line.points = PackedVector2Array([start, finish])
		line.width = 4.0
		line.default_color = Color(0.88, 0.68, 0.34, 0.95)
		line.antialiased = true
		walls_layer.add_child(line)


func _render_board_special_helpers() -> void:
	if board.is_empty() or board_size <= 0:
		return
	var cell_px := _board_cell_size()
	for index in board_auras:
		if index < 0 or index >= board.size() or board[index] == null:
			continue
		var cell := Vector2i(index % board_size, int(index / float(board_size)))
		var shown := _display_cell(cell)
		var cell_pos := BOARD_RECT.position + Vector2(shown.x * cell_px, shown.y * cell_px)
		_add_shield_icon(help_layer, cell_pos + Vector2(14, cell_px - 14))

	if not _can_interact() or special_mode.is_empty():
		return
	for index in range(board.size()):
		var cell := Vector2i(index % board_size, int(index / float(board_size)))
		if not _is_special_target_board_cell(cell):
			continue
		var shown := _display_cell(cell)
		var cell_pos := BOARD_RECT.position + Vector2(shown.x * cell_px, shown.y * cell_px)
		var frame := Panel.new()
		frame.position = cell_pos
		frame.size = Vector2(cell_px, cell_px)
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var border := (
			Color(0.26, 0.68, 1.0, 0.95)
			if special_mode == "protect"
			else Color(0.85, 0.35, 1.0, 0.95)
		)
		frame.add_theme_stylebox_override("panel", _style_box(Color(0, 0, 0, 0), border, 2, 6))
		help_layer.add_child(frame)


func _render_tarot_help_buttons() -> void:
	_clear(help_layer)
	_render_board_special_helpers()
	var cell_px := _board_cell_size()
	for y in range(board_size):
		for x in range(board_size):
			var cell := Vector2i(x, y)
			var card = board[_cell_index(cell)]
			if card == null or String(card.get("kind", "card")) != "tarot":
				continue
			var shown := _display_cell(cell)
			var cell_pos := BOARD_RECT.position + Vector2(shown.x * cell_px, shown.y * cell_px)
			_add_tarot_help_button(
				cell_pos + Vector2(cell_px - 19.0, 2),
				String(card.get("id", ""))
			)

	var slot_size := _community_slot_size()
	var slot_gap := _community_slot_gap()
	var active_x := _active_tarot_x(slot_size, slot_gap)
	for i in range(active_tarots.size()):
		var card_pos := Vector2(active_x, SLOT_Y + i * (slot_size + slot_gap))
		_add_tarot_help_button(
			card_pos + Vector2(slot_size - 19.0, 2),
			active_tarots[i]
		)


func _add_tarot_help_button(position: Vector2, tarot_id: String) -> void:
	var button := _make_button(help_layer, "?", position, Vector2(17, 17))
	button.add_theme_font_size_override("font_size", 11)
	button.tooltip_text = "Описание карты таро"
	button.add_theme_stylebox_override("normal", _style_box(Color(0.10, 0.05, 0.18, 0.98), Color(0.82, 0.64, 1.0, 0.98), 1, 8))
	button.add_theme_stylebox_override("hover", _style_box(Color(0.20, 0.10, 0.32, 1.0), GOLD, 2, 8))
	button.pressed.connect(_show_tarot_help.bind(tarot_id))


func _render_pieces() -> void:
	_clear(pieces_layer)
	if pieces_hidden:
		return

	for piece_id in pieces.keys():
		if animated_piece_ids.has(String(piece_id)):
			continue
		var is_cannon := String(piece_id).ends_with("_castle")
		var cell: Vector2i = pieces[piece_id]
		var cell_px := _board_cell_size()
		var piece_size := Vector2(38, 38) if is_cannon else Vector2(30, 47)
		var center := _board_cell_center(cell)
		var cell_top_left := center - Vector2(cell_px, cell_px) * 0.5
		var position := center - piece_size * 0.5 + Vector2(0, -2)
		var cannon_rotation := 0.0
		if is_cannon and match_cannon_range == 2:
			var direction_key := String(castle_directions.get(piece_id, "ne"))
			var direction := _display_direction_vector(direction_key)
			cannon_rotation = atan2(direction.y, direction.x) + PI / 4.0

		if piece_id == selected_piece_id:
			var ring := Panel.new()
			ring.position = position - Vector2(4, 4)
			ring.size = piece_size + Vector2(8, 8)
			ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ring.add_theme_stylebox_override("panel", _style_box(Color(1.0, 0.78, 0.22, 0.14), GOLD, 2, 10))
			pieces_layer.add_child(ring)

		var visual := TextureRect.new()
		visual.texture = PIECE_TEXTURES[piece_id]
		visual.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		visual.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		visual.material = piece_material
		visual.position = position
		visual.size = piece_size
		visual.pivot_offset = piece_size * 0.5
		visual.rotation = cannon_rotation
		visual.modulate = Color(1.0, 0.93, 0.62) if piece_id == selected_piece_id else Color.WHITE
		visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pieces_layer.add_child(visual)

		var hitbox := _make_invisible_button(pieces_layer, Vector2(cell_px, cell_px))
		hitbox.position = cell_top_left
		hitbox.tooltip_text = PIECE_NAMES[piece_id]
		var special_target := (
			not special_mode.is_empty()
			and _is_special_target_board_cell(cell)
		)
		hitbox.mouse_default_cursor_shape = (
			Control.CURSOR_POINTING_HAND
			if special_target or _can_select(piece_id)
			else Control.CURSOR_ARROW
		)
		if not tarot_pending.is_empty() or debug_tarot_mode:
			hitbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hitbox.pressed.connect(_on_piece_pressed.bind(piece_id))

	var selected_castle := my_side + "_castle"
	if (
		_can_interact()
		and match_cannon_range == 2
		and selected_piece_id == selected_castle
		and pieces.has(selected_castle)
	):
		_draw_rotate_controls(selected_castle)


func _draw_rotate_controls(castle_id: String) -> void:
	var cell: Vector2i = pieces[castle_id]
	var center := _board_cell_center(cell)
	var direction_key := String(castle_directions.get(castle_id, "ne"))
	var direction := _display_direction_vector(direction_key)
	var perpendicular := Vector2(-direction.y, direction.x)
	var button_size := Vector2(20, 20)
	var offset := perpendicular * 24.0

	_add_rotate_button(center + offset - button_size * 0.5, 1, direction, "Повернуть по часовой стрелке")
	_add_rotate_button(center - offset - button_size * 0.5, -1, direction, "Повернуть против часовой стрелки")


func _add_rotate_button(position: Vector2, step: int, direction: Vector2, tooltip: String) -> void:
	var holder := Control.new()
	holder.position = position
	holder.size = Vector2(20, 20)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pieces_layer.add_child(holder)

	var button := Button.new()
	button.position = Vector2.ZERO
	button.size = Vector2(20, 20)
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.tooltip_text = tooltip
	button.add_theme_stylebox_override("normal", _style_box(Color(0.025, 0.07, 0.05, 0.58), Color(0.55, 0.48, 0.28, 0.55), 1, 10))
	button.add_theme_stylebox_override("hover", _style_box(Color(0.08, 0.20, 0.13, 0.88), GOLD, 1, 10))
	button.add_theme_stylebox_override("pressed", _style_box(Color(0.04, 0.11, 0.072, 0.92), Color(0.80, 0.68, 0.34), 1, 10))
	button.pressed.connect(_rotate_castle.bind(step))
	holder.add_child(button)
	_draw_rotation_arc(holder, direction, step)


func _draw_rotation_arc(holder: Control, direction: Vector2, step: int) -> void:
	var center := Vector2(10, 10)
	var radius := 6.8
	var base_angle := atan2(direction.y, direction.x)
	var sweep := deg_to_rad(120.0) * step

	var arc_points := PackedVector2Array()
	for i in range(10):
		var angle := base_angle + sweep * (float(i) / 9.0)
		arc_points.append(center + Vector2(cos(angle), sin(angle)) * radius)

	var end_angle := base_angle + sweep
	var end_point := center + Vector2(cos(end_angle), sin(end_angle)) * radius
	var tangent_angle := end_angle + (PI * 0.5 if step > 0 else -PI * 0.5)
	var arrow_dir := Vector2(cos(tangent_angle), sin(tangent_angle))
	var arrow_perp := Vector2(-arrow_dir.y, arrow_dir.x)
	var head_base := end_point - arrow_dir * 4.4

	var shadow_line := Line2D.new()
	shadow_line.points = arc_points
	shadow_line.width = 4.4
	shadow_line.default_color = Color(0.01, 0.02, 0.015, 0.9)
	shadow_line.antialiased = true
	holder.add_child(shadow_line)

	var line := Line2D.new()
	line.points = arc_points
	line.width = 2.2
	line.default_color = Color(1.0, 0.96, 0.78)
	line.antialiased = true
	holder.add_child(line)

	var shadow_head := Polygon2D.new()
	shadow_head.polygon = PackedVector2Array([
		end_point + arrow_dir * 1.2,
		head_base + arrow_perp * 5.0,
		head_base - arrow_perp * 5.0,
	])
	shadow_head.color = Color(0.01, 0.02, 0.015, 0.9)
	holder.add_child(shadow_head)

	var head := Polygon2D.new()
	head.polygon = PackedVector2Array([
		end_point,
		head_base + arrow_perp * 3.6,
		head_base - arrow_perp * 3.6,
	])
	head.color = Color(1.0, 0.96, 0.78)
	head.antialiased = true
	holder.add_child(head)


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

	if not authenticated:
		_draw_auth_overlay()
		return

	if tarot_help_visible:
		_draw_tarot_help()
		return

	if show_version_history:
		_draw_version_history()
		return

	if show_leaderboard:
		_draw_leaderboard()
		return

	if show_combinations:
		_draw_combinations()
		return

	if replay_mode:
		if replay_rules_visible:
			_draw_replay_rules()
		else:
			_draw_replay_controls()
		return

	if replay_browser_open:
		_draw_replay_browser()
		return

	if rules_expanded:
		return

	if debug_tarot_mode:
		_draw_debug_tarot_overlay()
		return

	if not tarot_pending.is_empty() and _tarot_effect() == "devil":
		_draw_devil_overlay()
		return

	if not tarot_pending.is_empty() and _tarot_effect() == "tower":
		_draw_tower_overlay()
		return

	if show_timer_panel:
		_draw_timer_panel()
		return

	if show_tarot_prob_panel:
		_draw_tarot_probability_panel()
		return

	if show_create_panel:
		_draw_create_match_overlay()
		return

	if network_state in ["connecting", "searching", "error", "opponent_left"]:
		_draw_network_overlay()
		return

	if network_state == "idle":
		_draw_lobby_overlay()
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


func _open_version_history() -> void:
	show_version_history = true
	show_leaderboard = false
	show_combinations = false
	_render()


func _close_version_history() -> void:
	show_version_history = false
	_render()


func _draw_version_history() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.005, 0.012, 0.008, 0.86)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay_layer.add_child(dim)

	var panel := Panel.new()
	panel.position = Vector2(232, 60)
	panel.size = Vector2(560, 430)
	panel.add_theme_stylebox_override("panel", _style_box(Color(0.025, 0.070, 0.048, 0.99), PANEL_BORDER, 2, 12))
	overlay_layer.add_child(panel)

	_label(panel, "ИСТОРИЯ ВЕРСИЙ", Vector2(0, 14), Vector2(560, 30), 22, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	var text := RichTextLabel.new()
	text.position = Vector2(34, 58)
	text.size = Vector2(492, 306)
	text.bbcode_enabled = false
	text.fit_content = false
	text.scroll_active = true
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_theme_font_size_override("normal_font_size", 13)
	text.add_theme_color_override("default_color", TEXT_MAIN)
	text.text = VERSION_HISTORY_TEXT
	panel.add_child(text)
	var back := _make_button(panel, "НАЗАД", Vector2(190, 376), Vector2(180, 36))
	back.pressed.connect(_close_version_history)


func _open_combinations() -> void:
	show_combinations = true
	show_version_history = false
	show_leaderboard = false
	_render()


func _close_combinations() -> void:
	show_combinations = false
	_render()


func _draw_combinations() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.005, 0.012, 0.008, 0.86)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay_layer.add_child(dim)

	var panel := Panel.new()
	panel.position = Vector2(182, 48)
	panel.size = Vector2(660, 480)
	panel.add_theme_stylebox_override("panel", _style_box(Color(0.025, 0.070, 0.048, 0.99), PANEL_BORDER, 2, 12))
	overlay_layer.add_child(panel)

	_label(panel, "КОМБИНАЦИИ", Vector2(0, 10), Vector2(660, 30), 22, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(24, 50)
	scroll.size = Vector2(612, 340)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 2)
	scroll.add_child(list)
	for entry in COMBINATION_EXAMPLES:
		var row := HBoxContainer.new()
		row.custom_minimum_size = Vector2(0, 92)
		row.add_theme_constant_override("separation", 8)
		list.add_child(row)
		var name_label := _label(row, String(entry["name"]), Vector2.ZERO, Vector2(105, 88), 12, TEXT_MAIN)
		name_label.custom_minimum_size = Vector2(105, 0)
		name_label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		for card_id in entry["cards"]:
			var card := TextureRect.new()
			card.texture = _texture_for_card(String(card_id))
			card.custom_minimum_size = Vector2(89, 89)
			card.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			card.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			card.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(card)
	_label(
		panel,
		"The Magician: для стрита, флеша, стрит-флеша и роял-флеша достаточно 4 карт.",
		Vector2(30, 394),
		Vector2(600, 18),
		9,
		TEXT_DIM,
		HORIZONTAL_ALIGNMENT_CENTER
	)
	var back := _make_button(panel, "НАЗАД", Vector2(240, 420), Vector2(180, 36))
	back.pressed.connect(_close_combinations)


func _open_leaderboard() -> void:
	show_leaderboard = true
	show_version_history = false
	show_combinations = false
	leaderboard_players = []
	leaderboard_error = ""
	leaderboard_mode = server_mode
	leaderboard_loading = true
	_render()
	_request_leaderboard()


func _close_leaderboard() -> void:
	show_leaderboard = false
	leaderboard_loading = false
	_render()


func _request_leaderboard() -> void:
	var request := HTTPRequest.new()
	add_child(request)
	request.request_completed.connect(_on_leaderboard_completed.bind(request))
	var error := request.request(_http_base() + "/leaderboard", PackedStringArray(), HTTPClient.METHOD_GET)
	if error != OK:
		request.queue_free()
		leaderboard_loading = false
		leaderboard_error = "Не удалось подключиться к серверу."
		_render()


func _on_leaderboard_completed(
	result: int,
	code: int,
	_headers: PackedStringArray,
	body: PackedByteArray,
	request: HTTPRequest
) -> void:
	request.queue_free()
	leaderboard_loading = false
	if result != HTTPRequest.RESULT_SUCCESS:
		leaderboard_error = "Сервер недоступен."
		_render()
		return
	var payload := _parse_json_body(body)
	if code != 200:
		var detail := String(payload.get("detail", ""))
		leaderboard_error = detail if not detail.is_empty() else "Не удалось загрузить таблицу (%d)." % code
		_render()
		return
	var server_value := String(payload.get("server_version", ""))
	if not _versions_compatible(server_value):
		leaderboard_error = _version_mismatch_text(server_value)
		_render()
		return
	var players = payload.get("players", [])
	leaderboard_players = players if players is Array else []
	_render()


func _draw_leaderboard() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.005, 0.012, 0.008, 0.86)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay_layer.add_child(dim)

	var panel := Panel.new()
	panel.position = Vector2(202, 54)
	panel.size = Vector2(620, 470)
	panel.add_theme_stylebox_override("panel", _style_box(Color(0.025, 0.070, 0.048, 0.99), PANEL_BORDER, 2, 12))
	overlay_layer.add_child(panel)

	var server_name := "ЛОКАЛ" if leaderboard_mode == "local" else "ГЛОБАЛ"
	_label(panel, "ТАБЛИЦА ЛИДЕРОВ", Vector2(0, 14), Vector2(620, 30), 22, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_label(panel, "СЕРВЕР: " + server_name, Vector2(0, 46), Vector2(620, 18), 11, TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)

	var text := RichTextLabel.new()
	text.position = Vector2(38, 74)
	text.size = Vector2(544, 316)
	text.bbcode_enabled = false
	text.fit_content = false
	text.scroll_active = true
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_theme_font_size_override("normal_font_size", 13)
	text.add_theme_color_override("default_color", TEXT_MAIN)
	if leaderboard_loading:
		text.text = "Загрузка..."
	elif not leaderboard_error.is_empty():
		text.text = leaderboard_error
	elif leaderboard_players.is_empty():
		text.text = "Пока нет игроков."
	else:
		var lines: Array[String] = []
		for i in range(leaderboard_players.size()):
			var item = leaderboard_players[i]
			if not (item is Dictionary):
				continue
			lines.append(
				"%d. %s — %d" % [
					i + 1,
					String(item.get("username", "")),
					int(item.get("rating", 1200)),
				]
			)
		text.text = "\n".join(PackedStringArray(lines))
	panel.add_child(text)
	_label(panel, "Другой сервер — переключите его в лобби.", Vector2(40, 392), Vector2(540, 16), 9, TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
	var back := _make_button(panel, "НАЗАД", Vector2(220, 416), Vector2(180, 36))
	back.pressed.connect(_close_leaderboard)


func _open_timer_panel() -> void:
	show_timer_panel = true
	show_tarot_prob_panel = false
	_render()


func _close_timer_panel() -> void:
	show_timer_panel = false
	_render()


func _open_tarot_prob_panel() -> void:
	show_tarot_prob_panel = true
	show_timer_panel = false
	_render()


func _close_tarot_prob_panel() -> void:
	show_tarot_prob_panel = false
	_render()


func _stepper_row(
	panel: Control,
	y: float,
	title: String,
	value_text: String,
	minus_callback: Callable,
	plus_callback: Callable
) -> void:
	_label(panel, title, Vector2(24, y), Vector2(250, 26), 11, TEXT_MAIN)
	var minus := _make_button(panel, "−", Vector2(290, y), Vector2(34, 28))
	minus.add_theme_font_size_override("font_size", 14)
	minus.pressed.connect(minus_callback)
	var value := _label(panel, value_text, Vector2(330, y), Vector2(110, 28), 12, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var plus := _make_button(panel, "+", Vector2(446, y), Vector2(34, 28))
	plus.add_theme_font_size_override("font_size", 14)
	plus.pressed.connect(plus_callback)


func _draw_timer_panel() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.005, 0.012, 0.008, 0.86)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay_layer.add_child(dim)

	var panel := Panel.new()
	panel.position = Vector2(252, 70)
	panel.size = Vector2(520, 410)
	panel.add_theme_stylebox_override("panel", _style_box(Color(0.025, 0.070, 0.048, 0.99), PANEL_BORDER, 2, 12))
	overlay_layer.add_child(panel)

	_label(panel, "ТАЙМЕР", Vector2(0, 12), Vector2(520, 30), 22, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_stepper_row(panel, 56, "Стартовое время", "%d мин" % clock_start_minutes, _adjust_clock_start.bind(-1), _adjust_clock_start.bind(1))
	_stepper_row(panel, 98, "Добавка за ход", "%d сек" % clock_increment, _adjust_clock_increment.bind(-1), _adjust_clock_increment.bind(1))
	_label(panel, "Контрольный ход", Vector2(24, 140), Vector2(250, 26), 11, TEXT_MAIN)
	var control_button := _make_button(
		panel,
		"ЕСТЬ" if clock_control_enabled else "НЕТ",
		Vector2(290, 140),
		Vector2(190, 28)
	)
	control_button.add_theme_font_size_override("font_size", 10)
	control_button.pressed.connect(_toggle_clock_control)
	_stepper_row(panel, 182, "Номер контрольного хода", str(clock_control_move), _adjust_clock_control_move.bind(-1), _adjust_clock_control_move.bind(1))
	_stepper_row(panel, 224, "Прибавка за контроль", "%d сек" % clock_control_bonus, _adjust_clock_control_bonus.bind(-1), _adjust_clock_control_bonus.bind(1))
	var note := _label(
		panel,
		"По умолчанию: 3 минуты + 10 секунд за ход, без контрольного хода.",
		Vector2(30, 278),
		Vector2(460, 50),
		10,
		TEXT_DIM
	)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var back := _make_button(panel, "НАЗАД", Vector2(170, 348), Vector2(180, 38))
	back.pressed.connect(_close_timer_panel)


func _tarot_prob_values() -> Array[int]:
	if tarot_prob_tab == "refill":
		return tarot_refill_probabilities
	return tarot_probabilities


func _set_tarot_prob_values(values: Array[int]) -> void:
	if tarot_prob_tab == "refill":
		tarot_refill_probabilities = values
		game_settings["tarot_refill_probabilities"] = tarot_refill_probabilities
	else:
		tarot_probabilities = values
		game_settings["tarot_probabilities"] = tarot_probabilities


func _select_tarot_prob_tab(tab: String) -> void:
	if tab != "start" and tab != "refill":
		return
	tarot_prob_tab = tab
	_render()


func _copy_start_tarot_probabilities() -> void:
	var copied: Array[int] = []
	for item in tarot_probabilities:
		copied.append(int(item))
	tarot_refill_probabilities = copied
	game_settings["tarot_refill_probabilities"] = tarot_refill_probabilities
	_save_game_settings()
	_render()


func _select_tarot_spawn_mode(mode: String) -> void:
	if mode != "count" and mode != "per_cell":
		return
	tarot_spawn_mode = mode
	game_settings["tarot_spawn_mode"] = mode
	_save_game_settings()
	_render()


func _on_tarot_cell_probability_changed(value: float) -> void:
	tarot_cell_probability = clampi(int(value), 0, 100)
	game_settings["tarot_cell_probability"] = tarot_cell_probability
	if tarot_cell_prob_label != null:
		tarot_cell_prob_label.text = "%d%%" % tarot_cell_probability
	_save_game_settings()


func _draw_tarot_probability_panel() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.005, 0.012, 0.008, 0.86)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay_layer.add_child(dim)

	var panel := Panel.new()
	panel.position = Vector2(232, 60)
	panel.size = Vector2(560, 450)
	panel.add_theme_stylebox_override("panel", _style_box(Color(0.025, 0.070, 0.048, 0.99), PANEL_BORDER, 2, 12))
	overlay_layer.add_child(panel)

	_label(panel, "ВЕРОЯТНОСТИ ТАРО", Vector2(0, 8), Vector2(560, 28), 21, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	tarot_spawn_mode_buttons = {}
	var count_button := _make_button(panel, "ПО КОЛИЧЕСТВУ", Vector2(80, 38), Vector2(190, 26))
	count_button.add_theme_font_size_override("font_size", 9)
	count_button.pressed.connect(_select_tarot_spawn_mode.bind("count"))
	tarot_spawn_mode_buttons["count"] = count_button
	var cell_button := _make_button(panel, "ПО КЛЕТКАМ", Vector2(290, 38), Vector2(190, 26))
	cell_button.add_theme_font_size_override("font_size", 9)
	cell_button.pressed.connect(_select_tarot_spawn_mode.bind("per_cell"))
	tarot_spawn_mode_buttons["per_cell"] = cell_button
	_style_choice_buttons(tarot_spawn_mode_buttons, tarot_spawn_mode)

	tarot_prob_sliders = []
	tarot_prob_labels = []
	tarot_prob_sum_label = null
	tarot_cell_prob_slider = null
	tarot_cell_prob_label = null

	if tarot_spawn_mode == "per_cell":
		_label(panel, "Каждая пустая клетка независимо становится таро с заданным шансом.", Vector2(30, 72), Vector2(500, 18), 10, TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
		_label(panel, "Вероятность таро на клетку", Vector2(40, 118), Vector2(220, 26), 11, TEXT_MAIN)
		tarot_cell_prob_slider = HSlider.new()
		tarot_cell_prob_slider.position = Vector2(270, 121)
		tarot_cell_prob_slider.size = Vector2(180, 24)
		tarot_cell_prob_slider.min_value = 0
		tarot_cell_prob_slider.max_value = 100
		tarot_cell_prob_slider.step = 1
		tarot_cell_prob_slider.value = tarot_cell_probability
		tarot_cell_prob_slider.mouse_filter = Control.MOUSE_FILTER_STOP
		tarot_cell_prob_slider.value_changed.connect(_on_tarot_cell_probability_changed)
		panel.add_child(tarot_cell_prob_slider)
		tarot_cell_prob_label = _label(panel, "%d%%" % tarot_cell_probability, Vector2(460, 118), Vector2(60, 26), 12, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
		_label(panel, "Лимита на количество таро нет: таро может занять всё поле.", Vector2(40, 166), Vector2(480, 18), 10, TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
		_label(panel, "Настройка применяется при старте и при обновлении клеток.", Vector2(40, 190), Vector2(480, 18), 10, TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
		var cell_back := _make_button(panel, "НАЗАД", Vector2(190, 392), Vector2(180, 36))
		cell_back.pressed.connect(_close_tarot_prob_panel)
		return

	tarot_prob_tab_buttons = {}
	var start_tab := _make_button(panel, "СТАРТ", Vector2(140, 68), Vector2(130, 26))
	start_tab.add_theme_font_size_override("font_size", 10)
	start_tab.pressed.connect(_select_tarot_prob_tab.bind("start"))
	tarot_prob_tab_buttons["start"] = start_tab
	var refill_tab := _make_button(panel, "ПРИ ОБНОВЛЕНИИ", Vector2(290, 68), Vector2(130, 26))
	refill_tab.add_theme_font_size_override("font_size", 10)
	refill_tab.pressed.connect(_select_tarot_prob_tab.bind("refill"))
	tarot_prob_tab_buttons["refill"] = refill_tab
	_style_choice_buttons(tarot_prob_tab_buttons, tarot_prob_tab)

	var subtitle := "Шанс выпадения 1–5 карт на старте. Остаток — шанс, что таро не выпадет."
	if tarot_prob_tab == "refill":
		subtitle = "Шанс выпадения 1–5 карт при обновлении после 3 общих карт."
	_label(panel, subtitle, Vector2(30, 98), Vector2(500, 18), 10, TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)

	var values := _tarot_prob_values()
	for i in range(5):
		var y := 122 + i * 42
		_label(panel, "%d карт(ы)" % (i + 1), Vector2(28, y), Vector2(100, 26), 11, TEXT_MAIN)
		var slider := HSlider.new()
		slider.position = Vector2(140, y + 2)
		slider.size = Vector2(300, 24)
		slider.min_value = 0
		slider.max_value = 100
		slider.step = 1
		slider.value = values[i]
		slider.mouse_filter = Control.MOUSE_FILTER_STOP
		slider.value_changed.connect(_on_tarot_probability_changed.bind(i))
		panel.add_child(slider)
		tarot_prob_sliders.append(slider)
		var value_label := _label(panel, "%d%%" % values[i], Vector2(452, y), Vector2(70, 26), 12, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
		value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		tarot_prob_labels.append(value_label)
	var sum_label := _label(panel, "", Vector2(30, 338), Vector2(500, 20), 11, TEXT_MAIN, HORIZONTAL_ALIGNMENT_CENTER)
	tarot_prob_sum_label = sum_label
	_refresh_tarot_probability_labels(sum_label)
	if tarot_prob_tab == "refill":
		var copy_button := _make_button(panel, "КАК НА СТАРТЕ", Vector2(190, 362), Vector2(180, 28))
		copy_button.add_theme_font_size_override("font_size", 10)
		copy_button.pressed.connect(_copy_start_tarot_probabilities)
	var back_y := 398.0 if tarot_prob_tab == "refill" else 374.0
	var back := _make_button(panel, "НАЗАД", Vector2(190, back_y), Vector2(180, 36))
	back.pressed.connect(_close_tarot_prob_panel)


func _refresh_tarot_probability_labels(sum_label: Label = null) -> void:
	var values := _tarot_prob_values()
	var total := 0
	for i in range(values.size()):
		total += values[i]
		if i < tarot_prob_labels.size() and tarot_prob_labels[i] != null:
			tarot_prob_labels[i].text = "%d%%" % values[i]
	if sum_label != null:
		sum_label.text = "Сумма: %d%%. Остаток на «без таро»: %d%%." % [total, 100 - total]


func _on_tarot_probability_changed(value: float, index: int) -> void:
	var values: Array[int] = []
	for item in _tarot_prob_values():
		values.append(int(item))
	values[index] = int(value)
	if index > 0:
		values[index] = mini(values[index], values[index - 1])
	for i in range(index + 1, 5):
		values[i] = mini(values[i], values[index])
	var total := 0
	for item in values:
		total += item
	if total > 100:
		values[index] = maxi(0, values[index] - (total - 100))
		for i in range(index + 1, 5):
			values[i] = mini(values[i], values[index])
	_set_tarot_prob_values(values)
	_save_game_settings()
	for i in range(tarot_prob_sliders.size()):
		tarot_prob_sliders[i].set_value_no_signal(_tarot_prob_values()[i])
	_refresh_tarot_probability_labels(tarot_prob_sum_label)


func _draw_auth_overlay() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.005, 0.012, 0.008, 0.86)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay_layer.add_child(dim)

	var panel := Panel.new()
	panel.position = Vector2(282, 100)
	panel.size = Vector2(460, 420)
	panel.add_theme_stylebox_override("panel", _style_box(Color(0.025, 0.070, 0.048, 0.99), PANEL_BORDER, 2, 12))
	overlay_layer.add_child(panel)

	var title := "ВХОД" if auth_mode == "login" else "РЕГИСТРАЦИЯ"
	_label(panel, title, Vector2(0, 16), Vector2(460, 32), 24, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	var subtitle := "Войдите в аккаунт для игры." if auth_mode == "login" else "Создайте новый аккаунт."
	_label(panel, subtitle + "  ·  v" + CLIENT_VERSION, Vector2(40, 52), Vector2(380, 20), 11, TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)

	_label(panel, "СЕРВЕР", Vector2(0, 86), Vector2(460, 18), 10, TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
	var local_button := _make_button(panel, "ЛОКАЛ", Vector2(110, 106), Vector2(110, 30))
	local_button.add_theme_font_size_override("font_size", 11)
	local_button.disabled = auth_loading
	local_button.pressed.connect(_select_server_mode.bind("local"))
	_style_server_button(local_button, "local")
	var global_button := _make_button(panel, "ГЛОБАЛ", Vector2(240, 106), Vector2(110, 30))
	global_button.add_theme_font_size_override("font_size", 11)
	global_button.disabled = auth_loading
	global_button.pressed.connect(_select_server_mode.bind("global"))
	_style_server_button(global_button, "global")

	_label(panel, "НИКНЕЙМ", Vector2(50, 150), Vector2(360, 18), 10, TEXT_DIM)
	_label(panel, "ПАРОЛЬ", Vector2(50, 212), Vector2(360, 18), 10, TEXT_DIM)
	if not auth_error.is_empty():
		var error_label := _label(panel, auth_error, Vector2(40, 272), Vector2(380, 30), 10, Color(1.0, 0.45, 0.40), HORIZONTAL_ALIGNMENT_CENTER)
		error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if auth_loading:
		_label(panel, "ПОДОЖДИТЕ...", Vector2(0, 272), Vector2(460, 20), 11, TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)

	var primary_text := "ВОЙТИ" if auth_mode == "login" else "СОЗДАТЬ АККАУНТ"
	var primary := _make_button(panel, primary_text, Vector2(110, 306), Vector2(240, 38))
	primary.add_theme_font_size_override("font_size", 13)
	primary.disabled = auth_loading
	primary.pressed.connect(_submit_auth)
	var secondary_text := "РЕГИСТРАЦИЯ" if auth_mode == "login" else "У МЕНЯ ЕСТЬ АККАУНТ"
	var secondary := _make_button(panel, secondary_text, Vector2(110, 356), Vector2(240, 30))
	secondary.add_theme_font_size_override("font_size", 10)
	secondary.disabled = auth_loading
	secondary.pressed.connect(_toggle_auth_mode)


func _draw_lobby_overlay() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.005, 0.012, 0.008, 0.46)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay_layer.add_child(dim)

	var panel := Panel.new()
	panel.position = Vector2(232, 80)
	panel.size = Vector2(560, 380)
	panel.add_theme_stylebox_override("panel", _style_box(Color(0.025, 0.070, 0.048, 0.98), PANEL_BORDER, 2, 14))
	overlay_layer.add_child(panel)

	_label(panel, "ПОКЕРНЫЙ ДВОРФ", Vector2(0, 18), Vector2(560, 38), 28, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_label(panel, "ВЕРСИЯ " + CLIENT_VERSION, Vector2(332, 20), Vector2(210, 28), 15, TEXT_DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	_label(panel, "Создайте матч или найдите уже созданный.", Vector2(40, 56), Vector2(480, 22), 13, TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
	var logout_button := _make_button(panel, "ВЫЙТИ", Vector2(446, 46), Vector2(96, 24))
	logout_button.add_theme_font_size_override("font_size", 9)
	logout_button.pressed.connect(_logout)

	_label(panel, "СЕРВЕР", Vector2(0, 88), Vector2(560, 20), 11, TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
	var local_button := _make_button(panel, "ЛОКАЛ", Vector2(165, 110), Vector2(110, 32))
	local_button.add_theme_font_size_override("font_size", 12)
	local_button.tooltip_text = "Локальный сервер: 127.0.0.1:3322"
	local_button.pressed.connect(_select_server_mode.bind("local"))
	_style_server_button(local_button, "local")
	var global_button := _make_button(panel, "ГЛОБАЛ", Vector2(285, 110), Vector2(110, 32))
	global_button.add_theme_font_size_override("font_size", 12)
	global_button.tooltip_text = "Глобальный сервер: 176.53.245.145:3322"
	global_button.pressed.connect(_select_server_mode.bind("global"))
	_style_server_button(global_button, "global")

	_label(panel, "НИКНЕЙМ · РЕЙТИНГ %d" % auth_rating, Vector2(0, 150), Vector2(560, 20), 11, TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
	var nick_valid := _nickname_valid()
	var nick_message := nickname_error
	if nick_message.is_empty() and not nick_valid:
		nick_message = "Введите никнейм: 1–20 символов."
	if not nick_message.is_empty():
		_label(panel, nick_message, Vector2(30, 206), Vector2(500, 16), 9, Color(1.0, 0.45, 0.40), HORIZONTAL_ALIGNMENT_CENTER)

	var create_button := _make_button(panel, "СОЗДАТЬ МАТЧ", Vector2(40, 226), Vector2(230, 48))
	create_button.add_theme_font_size_override("font_size", 16)
	create_button.disabled = not nick_valid
	create_button.tooltip_text = "Сначала введите никнейм"
	create_button.pressed.connect(_on_create_match_pressed)
	var find_button := _make_button(panel, "НАЙТИ МАТЧ", Vector2(290, 226), Vector2(230, 48))
	find_button.add_theme_font_size_override("font_size", 16)
	find_button.disabled = not nick_valid
	find_button.tooltip_text = "Сначала введите никнейм"
	find_button.pressed.connect(_on_find_match_pressed)

	var leaderboard_button := _make_button(panel, "ТАБЛИЦА ЛИДЕРОВ", Vector2(40, 286), Vector2(230, 30))
	leaderboard_button.add_theme_font_size_override("font_size", 11)
	leaderboard_button.pressed.connect(_open_leaderboard)
	var history_button := _make_button(panel, "ИСТОРИЯ ВЕРСИЙ", Vector2(290, 286), Vector2(230, 30))
	history_button.add_theme_font_size_override("font_size", 11)
	history_button.pressed.connect(_open_version_history)

	var replay_button := _make_button(panel, "СМОТРЕТЬ ПОВТОР", Vector2(165, 326), Vector2(230, 30))
	replay_button.add_theme_font_size_override("font_size", 11)
	replay_button.pressed.connect(_open_replay_browser)

	_label(panel, "Выбор сервера сохраняется для следующих запусков.", Vector2(40, 362), Vector2(480, 16), 10, Color(0.60, 0.66, 0.58), HORIZONTAL_ALIGNMENT_CENTER)


func _toggle_manual_settings() -> void:
	show_manual_settings = not show_manual_settings
	_render()


func _probs_match(values: Array[int], expected: Array) -> bool:
	if values.size() != expected.size():
		return false
	for i in range(values.size()):
		if int(values[i]) != int(expected[i]):
			return false
	return true


func _set_preset_clock() -> void:
	clock_start_minutes = 3
	clock_increment = 10
	clock_control_enabled = false
	clock_control_move = 40
	clock_control_bonus = 400


func _save_create_choices() -> void:
	game_settings["refill_mode"] = refill_mode
	game_settings["refill_delay"] = refill_delay_choice
	game_settings["damage_mode"] = damage_mode
	game_settings["board_size"] = board_size_choice
	game_settings["community_slots"] = community_slots_choice
	game_settings["cannon_range"] = cannon_range_choice
	game_settings["tarot_enabled"] = tarot_enabled
	game_settings["tarot_probabilities"] = tarot_probabilities
	game_settings["tarot_refill_probabilities"] = tarot_refill_probabilities
	game_settings["tarot_spawn_mode"] = tarot_spawn_mode
	game_settings["tarot_cell_probability"] = tarot_cell_probability
	game_settings["clock_start_minutes"] = clock_start_minutes
	game_settings["clock_increment"] = clock_increment
	game_settings["clock_control_enabled"] = clock_control_enabled
	game_settings["clock_control_move"] = clock_control_move
	game_settings["clock_control_bonus"] = clock_control_bonus
	game_settings["eliminate_count"] = eliminate_count_choice
	game_settings["protect_count"] = protect_count_choice
	game_settings["king_hp"] = king_hp_choice
	game_settings["castle_hp"] = castle_hp_choice


func _apply_create_preset(mode: String) -> void:
	if mode != "standard" and mode != "advanced" and mode != "fun":
		return
	damage_mode = "action"
	tarot_enabled = true
	castle_hp_choice = -1
	eliminate_count_choice = 8
	protect_count_choice = 8
	cannon_range_choice = 2
	tarot_spawn_mode = "count"
	tarot_cell_probability = 30
	_set_preset_clock()
	if mode == "standard":
		board_size_choice = 5
		community_slots_choice = 5
		refill_mode = "after_three"
		refill_delay_choice = 1
		king_hp_choice = 2
		tarot_probabilities = [30, 10, 3, 0, 0]
		tarot_refill_probabilities = [30, 10, 3, 0, 0]
	elif mode == "advanced":
		board_size_choice = 6
		community_slots_choice = 6
		refill_mode = "immediate"
		refill_delay_choice = 3
		king_hp_choice = 2
		tarot_probabilities = [70, 20, 6, 3, 1]
		tarot_refill_probabilities = [70, 20, 6, 3, 1]
	else:
		board_size_choice = 5
		community_slots_choice = 5
		refill_mode = "immediate"
		refill_delay_choice = 2
		king_hp_choice = 2
		castle_hp_choice = 2
		tarot_spawn_mode = "per_cell"
		tarot_cell_probability = 23
		tarot_probabilities = [30, 19, 16, 8, 1]
		tarot_refill_probabilities = [30, 19, 16, 8, 1]
	_save_create_choices()
	_save_game_settings()
	_render()


func _current_create_preset() -> String:
	var common_ok := (
		damage_mode == "action"
		and tarot_enabled
		and eliminate_count_choice == 8
		and protect_count_choice == 8
		and clock_start_minutes == 3
		and clock_increment == 10
		and not clock_control_enabled
	)
	if not common_ok:
		return ""
	if (
		castle_hp_choice == -1
		and tarot_spawn_mode == "count"
		and board_size_choice == 5
		and cannon_range_choice == 2
		and refill_mode == "after_three"
		and king_hp_choice == 2
		and community_slots_choice == 5
		and _probs_match(tarot_probabilities, [30, 10, 3, 0, 0])
		and _probs_match(tarot_refill_probabilities, [30, 10, 3, 0, 0])
	):
		return "standard"
	if (
		castle_hp_choice == -1
		and tarot_spawn_mode == "count"
		and board_size_choice == 6
		and cannon_range_choice == 2
		and refill_mode == "immediate"
		and refill_delay_choice == 3
		and king_hp_choice == 2
		and community_slots_choice == 6
		and _probs_match(tarot_probabilities, [70, 20, 6, 3, 1])
		and _probs_match(tarot_refill_probabilities, [70, 20, 6, 3, 1])
	):
		return "advanced"
	if (
		castle_hp_choice == 2
		and tarot_spawn_mode == "per_cell"
		and tarot_cell_probability == 23
		and board_size_choice == 5
		and cannon_range_choice == 2
		and refill_mode == "immediate"
		and refill_delay_choice == 2
		and king_hp_choice == 2
		and community_slots_choice == 5
	):
		return "fun"
	return ""


func _create_summary_text() -> String:
	var refill := "после ухода"
	if refill_mode == "after_three":
		refill = "после 3 общих карт"
	else:
		refill += ", задержка %d" % refill_delay_choice
	var king_hp := "∞" if king_hp_choice == -1 else str(king_hp_choice)
	var castle_hp := "∞" if castle_hp_choice == -1 else str(castle_hp_choice)
	var probs := "%d/%d/%d/%d/%d" % [
		tarot_probabilities[0],
		tarot_probabilities[1],
		tarot_probabilities[2],
		tarot_probabilities[3],
		tarot_probabilities[4],
	]
	if tarot_spawn_mode == "per_cell":
		probs = "%d%% на клетку" % tarot_cell_probability
	var timer := "%d+%d" % [clock_start_minutes, clock_increment]
	if clock_control_enabled:
		timer += " + контроль на %d-м" % clock_control_move
	return "Поле %d×%d · пушка %d×%d · фигура %s HP · пушка %s HP · стол %d · %s · таро %s · таймер %s" % [
		board_size_choice,
		board_size_choice,
		cannon_range_choice,
		cannon_range_choice,
		king_hp,
		castle_hp,
		community_slots_choice,
		refill,
		probs,
		timer,
	]


func _draw_create_match_overlay() -> void:
	var manual := show_manual_settings
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.005, 0.012, 0.008, 0.82)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay_layer.add_child(dim)

	var panel := Panel.new()
	panel.position = Vector2(22, 2 if manual else 136)
	panel.size = Vector2(980, 570 if manual else 300)
	panel.add_theme_stylebox_override("panel", _style_box(Color(0.025, 0.070, 0.048, 0.99), PANEL_BORDER, 2, 14))
	overlay_layer.add_child(panel)

	_label(panel, "СОЗДАТЬ МАТЧ", Vector2(0, 0), Vector2(980, 30), 24, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_label(panel, "Выберите готовый режим или настройте правила вручную.", Vector2(40, 28), Vector2(900, 18), 11, TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)

	var active_preset := _current_create_preset()
	var selected_preset := active_preset if not active_preset.is_empty() else "manual"
	var preset_buttons: Dictionary = {}
	var standard_button := _make_button(panel, "СТАНДАРТ", Vector2(24, 52), Vector2(220, 32))
	standard_button.add_theme_font_size_override("font_size", 11)
	standard_button.pressed.connect(_apply_create_preset.bind("standard"))
	preset_buttons["standard"] = standard_button
	var advanced_button := _make_button(panel, "ПРОДВИНУТАЯ", Vector2(254, 52), Vector2(220, 32))
	advanced_button.add_theme_font_size_override("font_size", 11)
	advanced_button.pressed.connect(_apply_create_preset.bind("advanced"))
	preset_buttons["advanced"] = advanced_button
	var fun_button := _make_button(panel, "БЕЗУДЕРЖНОЕ ВЕСЕЛЬЕ", Vector2(484, 52), Vector2(220, 32))
	fun_button.add_theme_font_size_override("font_size", 9)
	fun_button.pressed.connect(_apply_create_preset.bind("fun"))
	preset_buttons["fun"] = fun_button
	var manual_button := _make_button(panel, "НАСТРОИТЬ ВРУЧНУЮ", Vector2(714, 52), Vector2(220, 32))
	manual_button.add_theme_font_size_override("font_size", 9)
	manual_button.pressed.connect(_toggle_manual_settings)
	preset_buttons["manual"] = manual_button
	_style_choice_buttons(preset_buttons, selected_preset)

	var settings_root := Control.new()
	settings_root.position = Vector2(0, 42)
	settings_root.size = Vector2(980, 440)
	settings_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	settings_root.visible = manual
	panel.add_child(settings_root)

	# Левая колонка.
	_label(settings_root, "ВОСПОЛНЕНИЕ ПУСТЫХ КЛЕТОК", Vector2(24, 52), Vector2(450, 18), 12, TEXT_MAIN)
	refill_mode_buttons = {}
	var immediate_button := _make_button(settings_root, "ПОСЛЕ УХОДА", Vector2(24, 72), Vector2(220, 28))
	immediate_button.add_theme_font_size_override("font_size", 10)
	immediate_button.pressed.connect(_select_refill_mode.bind("immediate"))
	refill_mode_buttons["immediate"] = immediate_button
	var after_three_button := _make_button(settings_root, "ПОСЛЕ 3 ОБЩИХ КАРТ", Vector2(254, 72), Vector2(220, 28))
	after_three_button.add_theme_font_size_override("font_size", 10)
	after_three_button.pressed.connect(_select_refill_mode.bind("after_three"))
	refill_mode_buttons["after_three"] = after_three_button
	_style_choice_buttons(refill_mode_buttons, refill_mode)
	if refill_mode == "immediate":
		refill_delay_label = _label(
			settings_root,
			"Задержка: %d" % refill_delay_choice,
			Vector2(24, 102),
			Vector2(150, 22),
			9,
			TEXT_DIM
		)
		refill_delay_slider = HSlider.new()
		refill_delay_slider.position = Vector2(178, 103)
		refill_delay_slider.size = Vector2(240, 20)
		refill_delay_slider.min_value = 1
		refill_delay_slider.max_value = 10
		refill_delay_slider.step = 1
		refill_delay_slider.value = refill_delay_choice
		refill_delay_slider.mouse_filter = Control.MOUSE_FILTER_STOP
		refill_delay_slider.value_changed.connect(_on_refill_delay_changed)
		settings_root.add_child(refill_delay_slider)
		refill_delay_label.text = "Задержка: %d" % refill_delay_choice
	else:
		refill_delay_slider = null
		refill_delay_label = null
		_label(settings_root, "При третьей общей карте заполняются все пустые клетки без фигур и пушек.", Vector2(24, 104), Vector2(450, 16), 9, TEXT_DIM)

	_label(settings_root, "НАНЕСЕНИЕ УРОНА", Vector2(24, 126), Vector2(450, 18), 12, TEXT_MAIN)
	damage_mode_buttons = {}
	var move_damage_button := _make_button(settings_root, "ВХОД В ЗОНУ", Vector2(24, 146), Vector2(144, 28))
	move_damage_button.add_theme_font_size_override("font_size", 9)
	move_damage_button.pressed.connect(_select_damage_mode.bind("move"))
	damage_mode_buttons["move"] = move_damage_button
	var action_damage_button := _make_button(settings_root, "ДЕЙСТВИЕ С КАРТОЙ", Vector2(176, 146), Vector2(144, 28))
	action_damage_button.add_theme_font_size_override("font_size", 9)
	action_damage_button.pressed.connect(_select_damage_mode.bind("action"))
	damage_mode_buttons["action"] = action_damage_button
	var both_damage_button := _make_button(settings_root, "ОБА ВАРИАНТА", Vector2(328, 146), Vector2(144, 28))
	both_damage_button.add_theme_font_size_override("font_size", 9)
	both_damage_button.pressed.connect(_select_damage_mode.bind("both"))
	damage_mode_buttons["both"] = both_damage_button
	_style_choice_buttons(damage_mode_buttons, damage_mode)
	var damage_text := "Урон только при входе на клетку, защищённую чужой пушкой."
	if damage_mode == "action":
		damage_text = "Урон только при действии с картой на защищённой клетке. Ходить можно свободно."
	elif damage_mode == "both":
		damage_text = "Урон и при входе на защищённую клетку, и при действии с картой на ней."
	_label(settings_root, damage_text, Vector2(24, 178), Vector2(450, 16), 9, TEXT_DIM)

	_label(settings_root, "КАРТЫ ТАРО", Vector2(24, 198), Vector2(450, 18), 12, TEXT_MAIN)
	tarot_buttons = {}
	var tarot_yes := _make_button(settings_root, "ИСПОЛЬЗОВАТЬ", Vector2(24, 218), Vector2(220, 28))
	tarot_yes.add_theme_font_size_override("font_size", 10)
	tarot_yes.pressed.connect(_select_tarot.bind(true))
	tarot_buttons[true] = tarot_yes
	var tarot_no := _make_button(settings_root, "БЕЗ ТАРО", Vector2(254, 218), Vector2(220, 28))
	tarot_no.add_theme_font_size_override("font_size", 10)
	tarot_no.pressed.connect(_select_tarot.bind(false))
	tarot_buttons[false] = tarot_no
	_style_choice_buttons(tarot_buttons, tarot_enabled)
	_label(settings_root, "Если выключено, таро не замешиваются и не появляются на поле.", Vector2(24, 250), Vector2(450, 16), 9, TEXT_DIM)

	_label(settings_root, "РАЗМЕР ПОЛЯ", Vector2(24, 270), Vector2(450, 18), 12, TEXT_MAIN)
	board_size_buttons = {}
	for value in [5, 6, 7]:
		var idx := board_size_buttons.size()
		var button := _make_button(settings_root, "%d×%d" % [value, value], Vector2(24 + idx * 108, 290), Vector2(100, 28))
		button.add_theme_font_size_override("font_size", 10)
		button.pressed.connect(_select_board_size.bind(value))
		board_size_buttons[value] = button
	_style_choice_buttons(board_size_buttons, board_size_choice)
	_label(settings_root, "Фигуры и пушки всегда стартуют на расстоянии 1 от углов.", Vector2(24, 322), Vector2(450, 16), 9, TEXT_DIM)

	_label(settings_root, "ДАЛЬНОСТЬ ПУШКИ", Vector2(24, 342), Vector2(450, 18), 12, TEXT_MAIN)
	cannon_range_buttons = {}
	for value in [2, 3]:
		var idx := cannon_range_buttons.size()
		var button := _make_button(settings_root, "%d×%d" % [value, value], Vector2(24 + idx * 108, 362), Vector2(100, 28))
		button.add_theme_font_size_override("font_size", 10)
		button.pressed.connect(_select_cannon_range.bind(value))
		cannon_range_buttons[value] = button
	_style_choice_buttons(cannon_range_buttons, cannon_range_choice)
	_label(settings_root, "Пушка контролирует квадрат %d×%d и стоит в его углу." % [cannon_range_choice, cannon_range_choice], Vector2(24, 394), Vector2(450, 16), 9, TEXT_DIM)

	# Правая колонка.
	_label(settings_root, "ЗДОРОВЬЕ", Vector2(500, 52), Vector2(456, 18), 12, TEXT_MAIN)
	_label(settings_root, "ФИГУРА", Vector2(500, 74), Vector2(100, 16), 10, TEXT_MAIN)
	king_hp_buttons = {}
	for value in [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, -1]:
		var idx := king_hp_buttons.size()
		var caption := "∞" if value == -1 else str(value)
		var button := _make_button(settings_root, caption, Vector2(506 + idx * 39, 94), Vector2(36, 24))
		button.add_theme_font_size_override("font_size", 8)
		button.pressed.connect(_select_king_hp.bind(value))
		king_hp_buttons[value] = button
	_style_choice_buttons(king_hp_buttons, king_hp_choice)

	_label(settings_root, "ПУШКА", Vector2(500, 128), Vector2(100, 16), 10, TEXT_MAIN)
	castle_hp_buttons = {}
	for value in [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, -1]:
		var idx := castle_hp_buttons.size()
		var caption := "∞" if value == -1 else str(value)
		var button := _make_button(settings_root, caption, Vector2(506 + idx * 39, 148), Vector2(36, 24))
		button.add_theme_font_size_override("font_size", 8)
		button.pressed.connect(_select_castle_hp.bind(value))
		castle_hp_buttons[value] = button
	_style_choice_buttons(castle_hp_buttons, castle_hp_choice)
	_label(settings_root, "Пушка, став фигурой, сохраняет текущее здоровье (не выше максимума фигуры).", Vector2(500, 182), Vector2(456, 16), 9, TEXT_DIM)

	_label(settings_root, "ОСОБЫЕ КАРТЫ В КОЛОДЕ", Vector2(500, 210), Vector2(456, 18), 12, TEXT_MAIN)
	_label(settings_root, "ЛИКВИДАЦИИ", Vector2(500, 232), Vector2(120, 16), 10, TEXT_MAIN)
	eliminate_count_buttons = {}
	for value in range(16):
		var button := _make_button(settings_root, str(value), Vector2(506 + value * 26, 252), Vector2(24, 24))
		button.add_theme_font_size_override("font_size", 8)
		button.pressed.connect(_select_eliminate_count.bind(value))
		eliminate_count_buttons[value] = button
	_style_choice_buttons(eliminate_count_buttons, eliminate_count_choice)

	_label(settings_root, "ЗАЩИТЫ", Vector2(500, 286), Vector2(120, 16), 10, TEXT_MAIN)
	protect_count_buttons = {}
	for value in range(16):
		var button := _make_button(settings_root, str(value), Vector2(506 + value * 26, 306), Vector2(24, 24))
		button.add_theme_font_size_override("font_size", 8)
		button.pressed.connect(_select_protect_count.bind(value))
		protect_count_buttons[value] = button
	_style_choice_buttons(protect_count_buttons, protect_count_choice)
	_label(settings_root, "Сумма ликвидаций и защит влияет на достаточность основной колоды.", Vector2(500, 340), Vector2(456, 16), 9, TEXT_DIM)

	_label(settings_root, "РАЗМЕР СТОЛА", Vector2(500, 358), Vector2(200, 16), 10, TEXT_MAIN)
	community_slots_buttons = {}
	for value in [5, 6, 7]:
		var idx := community_slots_buttons.size()
		var button := _make_button(settings_root, str(value), Vector2(500 + idx * 70, 376), Vector2(62, 26))
		button.add_theme_font_size_override("font_size", 10)
		button.pressed.connect(_select_community_slots.bind(value))
		community_slots_buttons[value] = button
	_style_choice_buttons(community_slots_buttons, community_slots_choice)

	var timer_button := _make_button(settings_root, "ТАЙМЕР", Vector2(500, 410), Vector2(220, 28))
	timer_button.add_theme_font_size_override("font_size", 10)
	timer_button.pressed.connect(_open_timer_panel)
	var probs_button := _make_button(settings_root, "ВЕРОЯТНОСТИ ТАРО", Vector2(730, 410), Vector2(220, 28))
	probs_button.add_theme_font_size_override("font_size", 10)
	probs_button.pressed.connect(_open_tarot_prob_panel)

	if not manual:
		var preset_title := "Вручную"
		if active_preset == "standard":
			preset_title = "Стандарт"
		elif active_preset == "advanced":
			preset_title = "Продвинутая"
		_label(panel, "РЕЖИМ: " + preset_title.to_upper(), Vector2(24, 100), Vector2(932, 24), 16, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
		var summary := _create_summary_text()
		var summary_label := _label(panel, summary, Vector2(60, 134), Vector2(860, 40), 11, TEXT_MAIN, HORIZONTAL_ALIGNMENT_CENTER)
		summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_label(panel, "Нажмите «Настроить вручную», чтобы изменить параметры.", Vector2(60, 176), Vector2(860, 16), 9, TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)

	var settings_error := _create_settings_error()
	var error_color := Color(1.0, 0.45, 0.40)
	var validation_text := "Настройки корректны."
	if not settings_error.is_empty():
		validation_text = settings_error
		error_color = Color(1.0, 0.42, 0.36)
	else:
		error_color = Color(0.62, 0.82, 0.58)
	var validation_y := 490.0 if manual else 196.0
	var deck_y := 508.0 if manual else 214.0
	var buttons_y := 526.0 if manual else 236.0
	_label(panel, validation_text, Vector2(24, validation_y), Vector2(932, 18), 10, error_color, HORIZONTAL_ALIGNMENT_CENTER)
	_label(panel, "Основная колода: %d карт. Требуется: %d." % [_main_deck_count(), _required_main_deck_count()], Vector2(24, deck_y), Vector2(932, 16), 9, TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)

	var cancel_button := _make_button(panel, "ОТМЕНА", Vector2(250, buttons_y), Vector2(220, 36))
	cancel_button.pressed.connect(_on_cancel_create_pressed)
	var create_button := _make_button(panel, "СОЗДАТЬ И ЖДАТЬ", Vector2(510, buttons_y), Vector2(220, 36))
	create_button.add_theme_font_size_override("font_size", 13)
	create_button.disabled = not settings_error.is_empty()
	create_button.pressed.connect(_confirm_create_match)


func _style_choice_buttons(buttons: Dictionary, selected) -> void:
	for key in buttons:
		var button: Button = buttons[key]
		if key == selected:
			button.add_theme_stylebox_override("normal", _style_box(Color(0.10, 0.26, 0.16, 0.98), GOLD, 2, 8))
			button.add_theme_stylebox_override("hover", _style_box(Color(0.15, 0.34, 0.21, 0.99), GOLD, 2, 8))
			button.add_theme_color_override("font_color", GOLD)
			button.add_theme_color_override("font_hover_color", Color(1.0, 0.96, 0.78))
		else:
			button.add_theme_stylebox_override("normal", _style_box(Color(0.035, 0.09, 0.06, 0.92), Color(0.45, 0.40, 0.25, 0.65), 1, 8))


func _draw_debug_tarot_overlay() -> void:
	var panel := Panel.new()
	panel.position = Vector2(140, 468)
	panel.size = Vector2(744, 104)
	panel.add_theme_stylebox_override("panel", _style_box(Color(0.035, 0.02, 0.06, 0.98), Color(0.76, 0.55, 1.0, 0.95), 2, 8))
	overlay_layer.add_child(panel)

	_label(panel, "ЗАМЕНИТЬ НА ТАРО: выберите карту, затем любую клетку поля.", Vector2(10, 2), Vector2(724, 18), 10, Color(0.88, 0.80, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
	debug_tarot_buttons = {}
	for i in range(TAROT_CHOICES.size()):
		var tarot_id := String(TAROT_CHOICES[i])
		var col := i % 6
		var row := int(i / 6.0)
		var button := _make_button(panel, _tarot_label(tarot_id), Vector2(6 + col * 122, 24 + row * 19), Vector2(116, 17))
		button.add_theme_font_size_override("font_size", 8)
		button.pressed.connect(_on_debug_tarot_choice.bind(tarot_id))
		debug_tarot_buttons[tarot_id] = button
	_style_choice_buttons(debug_tarot_buttons, debug_tarot_choice)


func _tarot_label(tarot_id: String) -> String:
	return tarot_id.trim_prefix("tarot_").replace("_", " ")


func _on_debug_tarot_choice(tarot_id: String) -> void:
	debug_tarot_choice = tarot_id
	_render()


func _draw_devil_overlay() -> void:
	var panel := Panel.new()
	panel.position = Vector2(200, 292)
	panel.size = Vector2(624, 244)
	panel.add_theme_stylebox_override("panel", _style_box(Color(0.035, 0.02, 0.06, 0.99), Color(0.76, 0.55, 1.0, 0.95), 2, 10))
	overlay_layer.add_child(panel)

	_label(panel, "THE DEVIL", Vector2(0, 8), Vector2(624, 24), 20, Color(0.88, 0.72, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
	_label(panel, "Создать любую карту в свободной общей ячейке.", Vector2(20, 34), Vector2(584, 18), 10, TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)

	var suit_buttons := {}
	var suits := [["c", "♣ КРЕСТИ"], ["s", "♠ ПИКИ"], ["h", "♥ ЧЕРВИ"], ["d", "♦ БУБИ"]]
	for i in range(suits.size()):
		var key := String(suits[i][0])
		var button := _make_button(panel, String(suits[i][1]), Vector2(24 + i * 146, 60), Vector2(136, 28))
		button.add_theme_font_size_override("font_size", 10)
		button.pressed.connect(_on_devil_suit.bind(key))
		suit_buttons[key] = button
	_style_choice_buttons(suit_buttons, tarot_devil_suit)

	var rank_buttons := {}
	for i in range(13):
		var rank := i + 2
		var button := _make_button(panel, String(RANK_LABEL[rank]), Vector2(18 + i * 46, 104), Vector2(42, 28))
		button.add_theme_font_size_override("font_size", 9)
		button.pressed.connect(_on_devil_rank.bind(rank))
		rank_buttons[rank] = button
	_style_choice_buttons(rank_buttons, tarot_devil_rank)

	var confirm := _make_button(panel, "ВЫЛОЖИТЬ КАРТУ", Vector2(212, 156), Vector2(200, 36))
	confirm.add_theme_font_size_override("font_size", 12)
	confirm.disabled = tarot_devil_suit.is_empty() or tarot_devil_rank == 0
	confirm.pressed.connect(_confirm_devil)


func _on_devil_suit(suit: String) -> void:
	tarot_devil_suit = suit
	_render()


func _on_devil_rank(rank: int) -> void:
	tarot_devil_rank = rank
	_render()


func _confirm_devil() -> void:
	if tarot_devil_suit.is_empty() or tarot_devil_rank == 0:
		return
	_send_tarot_choice({"suit": tarot_devil_suit, "rank": tarot_devil_rank})


func _display_grid_point(point: Vector2i) -> Vector2i:
	if my_side == "black":
		return Vector2i(board_size - point.x, board_size - point.y)
	return point


func _draw_tower_overlay() -> void:
	var cell_px := _board_cell_size()
	for gy in range(1, board_size):
		for gx in range(1, board_size):
			var point := Vector2i(gx, gy)
			var shown := _display_grid_point(point)
			var center := BOARD_RECT.position + Vector2(shown.x * cell_px, shown.y * cell_px)
			var selected := point == tarot_tower_point
			var size := 24.0 if selected else 16.0
			var button := Button.new()
			button.flat = true
			button.position = center - Vector2(size * 0.5, size * 0.5)
			button.size = Vector2(size, size)
			button.focus_mode = Control.FOCUS_NONE
			button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			button.add_theme_stylebox_override("normal", _style_box(
				Color(1.0, 0.84, 0.35, 0.98) if selected else Color(0.82, 0.68, 0.30, 0.78),
				GOLD if selected else Color(0.60, 0.50, 0.24, 0.90),
				1,
				12
			))
			button.add_theme_stylebox_override("hover", _style_box(Color(1.0, 0.88, 0.45, 1.0), GOLD, 2, 12))
			button.pressed.connect(_on_tower_point_pressed.bind(point))
			overlay_layer.add_child(button)

	if tarot_tower_point.x < 0:
		return

	var shown_point := _display_grid_point(tarot_tower_point)
	var center := BOARD_RECT.position + Vector2(shown_point.x * cell_px, shown_point.y * cell_px)
	var vertical := tarot_tower_orientation == "vertical"
	var start := center + (
		Vector2(0, -cell_px) if vertical else Vector2(-cell_px, 0)
	)
	var finish := center + (
		Vector2(0, cell_px) if vertical else Vector2(cell_px, 0)
	)

	var shadow := Line2D.new()
	shadow.points = PackedVector2Array([start, finish])
	shadow.width = 12.0
	shadow.default_color = Color(0.01, 0.02, 0.015, 0.45)
	shadow.antialiased = true
	overlay_layer.add_child(shadow)

	var outline := Line2D.new()
	outline.points = PackedVector2Array([start, finish])
	outline.width = 7.0
	outline.default_color = Color(1.0, 0.82, 0.30, 0.55)
	outline.antialiased = true
	overlay_layer.add_child(outline)

	var rotate := _make_button(
		overlay_layer,
		"↻" if vertical else "↺",
		center + Vector2(-38, -42),
		Vector2(28, 28)
	)
	rotate.add_theme_font_size_override("font_size", 16)
	rotate.tooltip_text = "Повернуть стенку"
	rotate.pressed.connect(_on_tower_rotate_pressed)

	var confirm := _make_button(
		overlay_layer,
		"✓",
		center + Vector2(10, -42),
		Vector2(28, 28)
	)
	confirm.add_theme_font_size_override("font_size", 16)
	confirm.tooltip_text = "Поставить стенку"
	confirm.pressed.connect(_on_tower_confirm_pressed)


func _on_tower_point_pressed(point: Vector2i) -> void:
	tarot_tower_point = point
	tarot_tower_orientation = "vertical"
	_render()


func _on_tower_rotate_pressed() -> void:
	tarot_tower_orientation = (
		"horizontal" if tarot_tower_orientation == "vertical" else "vertical"
	)
	_render()


func _on_tower_confirm_pressed() -> void:
	if tarot_tower_point.x < 0:
		return
	_send_tarot_choice({
		"point": [tarot_tower_point.x, tarot_tower_point.y],
		"orientation": tarot_tower_orientation,
	})


func _open_replay_browser() -> void:
	if not authenticated:
		_render()
		return
	if socket != null:
		socket.close()
		socket = null
	if replay_socket != null:
		replay_socket.close()
		replay_socket = null
	replay_browser_open = true
	replay_mode = false
	replay_server_mode = server_mode
	replay_items = []
	replay_loading = false
	replay_error = ""
	replay_year = ""
	replay_month = ""
	replay_day = ""
	replay_search = ""
	if replay_search_input != null:
		replay_search_input.text = ""
	network_state = "idle"
	show_create_panel = false
	_replay_connect(server_mode)


func _close_replay_browser() -> void:
	if replay_socket != null:
		replay_socket.close()
		replay_socket = null
	replay_browser_open = false
	replay_loading = false
	replay_error = ""
	replay_server_mode = ""
	replay_items = []
	if replay_search_input != null:
		replay_search_input.text = ""
	replay_search = ""
	_render()


func _replay_connect(mode: String) -> void:
	if mode != "local" and mode != "global":
		return
	if replay_socket != null:
		replay_socket.close()
		replay_socket = null
	replay_server_mode = mode
	replay_items = []
	replay_loading = true
	replay_error = ""
	replay_year = ""
	replay_month = ""
	replay_day = ""
	var url := LOCAL_SERVER_URL if mode == "local" else GLOBAL_SERVER_URL
	replay_socket = WebSocketPeer.new()
	replay_socket.inbound_buffer_size = 8 * 1024 * 1024
	replay_socket.outbound_buffer_size = 8 * 1024 * 1024
	replay_pending_request = {"type": "list_replays"}
	var error := replay_socket.connect_to_url(_authenticated_ws_url(url))
	if error != OK:
		replay_socket = null
		replay_pending_request = {}
		replay_loading = false
		replay_error = "Не удалось подключиться к серверу повторов."
	_render()


func _poll_replay_socket() -> void:
	if replay_socket == null:
		return
	replay_socket.poll()
	var state := replay_socket.get_ready_state()
	if state == WebSocketPeer.STATE_OPEN:
		while replay_socket != null and replay_socket.get_available_packet_count() > 0:
			var packet := replay_socket.get_packet()
			if replay_socket.was_string_packet():
				_handle_replay_text(packet.get_string_from_utf8())
		if replay_socket == null:
			return
		if not replay_pending_request.is_empty():
			var pending := replay_pending_request
			replay_pending_request = {}
			if replay_socket.send_text(JSON.stringify(pending)) != OK:
				replay_loading = false
				replay_error = "Не удалось отправить запрос повторов."
				_render()
	elif state == WebSocketPeer.STATE_CLOSED:
		var close_code := replay_socket.get_close_code()
		replay_socket = null
		if close_code == 4401:
			_logout_local("Сессия истекла. Войдите снова.")
			return
		if replay_loading:
			replay_loading = false
			replay_error = "Соединение с сервером повторов потеряно."
			_render()


func _handle_replay_text(text: String) -> void:
	var parsed = JSON.parse_string(text)
	if not parsed is Dictionary:
		return
	var message: Dictionary = parsed
	match String(message.get("type", "")):
		"replays":
			var items = message.get("items", [])
			replay_items = items if items is Array else []
			replay_loading = false
			replay_error = ""
			_render()
		"replay":
			var data = message.get("replay")
			if data is Dictionary:
				_begin_replay(data)
			else:
				replay_loading = false
				replay_error = "Некорректный файл повтора."
				_render()
		"error":
			replay_loading = false
			replay_error = String(message.get("message", "Ошибка сервера повторов."))
			_render()


func _request_replay(replay_id: String) -> void:
	if replay_socket == null or replay_socket.get_ready_state() != WebSocketPeer.STATE_OPEN:
		replay_error = "Нет соединения с сервером повторов."
		_render()
		return
	replay_pending_request = {"type": "get_replay", "id": replay_id}
	replay_loading = true
	_render()


func _begin_replay(data: Dictionary) -> void:
	var states = data.get("states", [])
	if not states is Array or states.is_empty():
		replay_loading = false
		replay_error = "В повторе нет состояний партии."
		_render()
		return
	if replay_socket != null:
		replay_socket.close()
		replay_socket = null
	if socket != null:
		socket.close()
		socket = null
	replay_data = data
	replay_states = states
	replay_index = 0
	replay_view_side = "white"
	replay_rules_text = String(data.get("rules_text", "Правила партии не сохранены."))
	replay_browser_open = false
	replay_mode = true
	replay_rules_visible = true
	replay_loading = false
	replay_error = ""
	_apply_replay_state(0)


func _apply_replay_state(index: int) -> void:
	if replay_states.is_empty():
		return
	replay_index = clampi(index, 0, replay_states.size() - 1)
	var state_value = replay_states[replay_index]
	if not state_value is Dictionary:
		return
	_apply_server_state(state_value)
	my_side = replay_view_side
	opponent_side = _other_player(my_side)
	if replay_view_side == "black":
		my_nickname = String(state_value.get("opponent_nickname", ""))
		opponent_nickname = String(state_value.get("nickname", ""))
	else:
		my_nickname = String(state_value.get("nickname", ""))
		opponent_nickname = String(state_value.get("opponent_nickname", ""))
	network_state = "playing"
	pending_action = false
	selected_piece_id = ""
	special_mode = ""
	tarot_pending = {}
	_render()


func _replay_step(step: int) -> void:
	_apply_replay_state(replay_index + step)


func _toggle_replay_side() -> void:
	replay_view_side = "black" if replay_view_side == "white" else "white"
	_apply_replay_state(replay_index)


func _close_replay() -> void:
	replay_mode = false
	replay_rules_visible = false
	replay_view_side = "white"
	replay_data = {}
	replay_states = []
	replay_index = 0
	replay_rules_text = ""
	_enter_lobby()


func _draw_replay_rules() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.005, 0.012, 0.008, 0.86)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay_layer.add_child(dim)

	var panel := Panel.new()
	panel.position = Vector2(180, 50)
	panel.size = Vector2(664, 470)
	panel.add_theme_stylebox_override("panel", _style_box(Color(0.025, 0.070, 0.048, 0.99), PANEL_BORDER, 2, 12))
	overlay_layer.add_child(panel)
	_label(panel, "ПРАВИЛА ЭТОЙ ПАРТИИ", Vector2(0, 12), Vector2(664, 30), 22, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	var rules := RichTextLabel.new()
	rules.position = Vector2(24, 50)
	rules.size = Vector2(616, 340)
	rules.bbcode_enabled = false
	rules.fit_content = false
	rules.scroll_active = true
	rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rules.add_theme_font_size_override("normal_font_size", 11)
	rules.add_theme_color_override("default_color", TEXT_MAIN)
	rules.text = replay_rules_text
	panel.add_child(rules)
	var button := _make_button(panel, "ПЕРЕЙТИ К ПАРТИИ", Vector2(212, 404), Vector2(240, 40))
	button.add_theme_font_size_override("font_size", 14)
	button.pressed.connect(_dismiss_replay_rules)


func _dismiss_replay_rules() -> void:
	replay_rules_visible = false
	_render()


func _draw_replay_controls() -> void:
	var strip := ColorRect.new()
	strip.position = Vector2(758, 402)
	strip.size = Vector2(244, 148)
	strip.color = Color(0.012, 0.035, 0.024, 0.92)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay_layer.add_child(strip)
	_label(
		overlay_layer,
		"ПОВТОР · ход %d из %d" % [replay_index, maxi(0, replay_states.size() - 1)],
		Vector2(758, 408),
		Vector2(244, 24),
		14,
		GOLD,
		HORIZONTAL_ALIGNMENT_CENTER
	)
	var rotate := _make_button(overlay_layer, "ПОВЕРНУТЬ ДОСКУ", Vector2(758, 438), Vector2(244, 30))
	rotate.add_theme_font_size_override("font_size", 11)
	rotate.pressed.connect(_toggle_replay_side)
	var back := _make_button(overlay_layer, "<<", Vector2(768, 488), Vector2(100, 52))
	back.add_theme_font_size_override("font_size", 26)
	back.disabled = replay_index <= 0
	back.pressed.connect(_replay_step.bind(-1))
	var forward := _make_button(overlay_layer, ">>", Vector2(878, 488), Vector2(100, 52))
	forward.add_theme_font_size_override("font_size", 26)
	forward.disabled = replay_index >= replay_states.size() - 1
	forward.pressed.connect(_replay_step.bind(1))

	var close := _make_button(overlay_layer, "X", Vector2(958, 24), Vector2(34, 28))
	close.add_theme_font_size_override("font_size", 15)
	close.add_theme_color_override("font_color", Color(1.0, 0.72, 0.62))
	close.add_theme_stylebox_override("normal", _style_box(Color(0.16, 0.045, 0.035, 0.98), Color(0.85, 0.35, 0.28, 0.95), 1, 6))
	close.add_theme_stylebox_override("hover", _style_box(Color(0.28, 0.07, 0.05, 1.0), Color(1.0, 0.55, 0.40), 2, 6))
	close.tooltip_text = "Закрыть повтор"
	close.pressed.connect(_close_replay)


func _add_replay_option(option: OptionButton, all_text: String, values: Array, selected: String) -> void:
	option.add_item(all_text)
	option.set_item_metadata(0, "")
	var selected_index := 0
	for i in range(values.size()):
		var value := String(values[i])
		option.add_item(value)
		option.set_item_metadata(i + 1, value)
		if value == selected:
			selected_index = i + 1
	option.select(selected_index)
	option.add_theme_font_size_override("font_size", 11)


func _replay_years() -> Array:
	var values := {}
	for item in replay_items:
		var started := String(item.get("started_at", ""))
		if started.length() >= 4:
			values[started.substr(0, 4)] = true
	var list := values.keys()
	list.sort()
	list.reverse()
	return list


func _replay_months() -> Array:
	var values := {}
	for item in replay_items:
		var started := String(item.get("started_at", ""))
		if started.length() >= 7 and (replay_year.is_empty() or started.substr(0, 4) == replay_year):
			values[started.substr(5, 2)] = true
	var list := values.keys()
	list.sort()
	list.reverse()
	return list


func _replay_days() -> Array:
	var values := {}
	for item in replay_items:
		var started := String(item.get("started_at", ""))
		if started.length() < 10:
			continue
		if not replay_year.is_empty() and started.substr(0, 4) != replay_year:
			continue
		if not replay_month.is_empty() and started.substr(5, 2) != replay_month:
			continue
		values[started.substr(8, 2)] = true
	var list := values.keys()
	list.sort()
	list.reverse()
	return list


func _filtered_replays() -> Array:
	var result: Array = []
	var needle := replay_search.strip_edges().to_lower()
	for item in replay_items:
		var started := String(item.get("started_at", ""))
		if not replay_year.is_empty() and started.substr(0, 4) != replay_year:
			continue
		if not replay_month.is_empty() and started.substr(5, 2) != replay_month:
			continue
		if not replay_day.is_empty() and started.substr(8, 2) != replay_day:
			continue
		if not needle.is_empty():
			var white := String(item.get("white", "")).to_lower()
			var black := String(item.get("black", "")).to_lower()
			if needle not in white and needle not in black:
				continue
		result.append(item)
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return String(a.get("started_at", "")) > String(b.get("started_at", ""))
	)
	return result


func _on_replay_search_changed(text: String) -> void:
	replay_search = text
	_render()


func _on_replay_year_selected(index: int) -> void:
	replay_year = String(replay_year_option.get_item_metadata(index))
	replay_month = ""
	replay_day = ""
	_render()


func _on_replay_month_selected(index: int) -> void:
	replay_month = String(replay_month_option.get_item_metadata(index))
	replay_day = ""
	_render()


func _on_replay_day_selected(index: int) -> void:
	replay_day = String(replay_day_option.get_item_metadata(index))
	_render()


func _draw_replay_browser() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.005, 0.012, 0.008, 0.82)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay_layer.add_child(dim)

	var panel := Panel.new()
	panel.position = Vector2(112, 40)
	panel.size = Vector2(800, 500)
	panel.add_theme_stylebox_override("panel", _style_box(Color(0.025, 0.070, 0.048, 0.99), PANEL_BORDER, 2, 12))
	overlay_layer.add_child(panel)

	_label(panel, "ПОВТОРЫ", Vector2(0, 10), Vector2(800, 28), 22, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_label(panel, "СЕРВЕР", Vector2(24, 44), Vector2(100, 18), 11, TEXT_DIM)
	var local_button := _make_button(panel, "ЛОКАЛ", Vector2(130, 62), Vector2(100, 30))
	local_button.add_theme_font_size_override("font_size", 10)
	local_button.pressed.connect(_replay_connect.bind("local"))
	_style_server_button(local_button, "local")
	var global_button := _make_button(panel, "ГЛОБАЛ", Vector2(240, 62), Vector2(100, 30))
	global_button.add_theme_font_size_override("font_size", 10)
	global_button.pressed.connect(_replay_connect.bind("global"))
	_style_server_button(global_button, "global")
	if not replay_server_mode.is_empty():
		# Подсветить выбранный в меню повторов сервер.
		var selected_button := local_button if replay_server_mode == "local" else global_button
		selected_button.add_theme_stylebox_override("normal", _style_box(Color(0.10, 0.26, 0.16, 0.98), GOLD, 2, 6))

	var years := _replay_years()
	replay_year_option = OptionButton.new()
	replay_year_option.position = Vector2(390, 62)
	replay_year_option.size = Vector2(120, 30)
	_add_replay_option(replay_year_option, "Все годы", years, replay_year)
	replay_year_option.item_selected.connect(_on_replay_year_selected)
	panel.add_child(replay_year_option)

	var months := _replay_months()
	replay_month_option = OptionButton.new()
	replay_month_option.position = Vector2(520, 62)
	replay_month_option.size = Vector2(120, 30)
	_add_replay_option(replay_month_option, "Все месяцы", months, replay_month)
	replay_month_option.item_selected.connect(_on_replay_month_selected)
	panel.add_child(replay_month_option)

	var days := _replay_days()
	replay_day_option = OptionButton.new()
	replay_day_option.position = Vector2(650, 62)
	replay_day_option.size = Vector2(120, 30)
	_add_replay_option(replay_day_option, "Все дни", days, replay_day)
	replay_day_option.item_selected.connect(_on_replay_day_selected)
	panel.add_child(replay_day_option)

	_label(panel, "Поиск по никнейму игрока:", Vector2(24, 104), Vector2(260, 18), 10, TEXT_DIM)
	if replay_server_mode.is_empty():
		_label(panel, "Выберите сервер, чтобы загрузить список повторов.", Vector2(0, 220), Vector2(800, 30), 14, TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
	elif replay_loading:
		_label(panel, "Загрузка...", Vector2(0, 220), Vector2(800, 30), 14, TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
	elif not replay_error.is_empty():
		_label(panel, replay_error, Vector2(40, 220), Vector2(720, 30), 12, Color(1.0, 0.45, 0.40), HORIZONTAL_ALIGNMENT_CENTER)
	else:
		var filtered := _filtered_replays()
		if filtered.is_empty():
			_label(panel, "Повторы не найдены.", Vector2(0, 220), Vector2(800, 30), 14, TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
		else:
			var scroll := ScrollContainer.new()
			scroll.position = Vector2(20, 146)
			scroll.size = Vector2(760, 280)
			scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
			panel.add_child(scroll)
			var list := VBoxContainer.new()
			list.custom_minimum_size = Vector2(740, 0)
			list.add_theme_constant_override("separation", 4)
			scroll.add_child(list)
			for item in filtered:
				var started := String(item.get("started_at", "")).replace("T", " ")
				if started.length() >= 16:
					started = started.substr(0, 16)
				var label := "%-16s  %s vs %s  ·  %s" % [
					started,
					String(item.get("white", "?")),
					String(item.get("black", "?")),
					String(item.get("result", "")),
				]
				var button := _make_button(list, label, Vector2.ZERO, Vector2(740, 28))
				button.add_theme_font_size_override("font_size", 10)
				button.alignment = HORIZONTAL_ALIGNMENT_LEFT
				button.pressed.connect(_request_replay.bind(String(item.get("id", ""))))

	var close_button := _make_button(panel, "НАЗАД", Vector2(320, 440), Vector2(160, 36))
	close_button.pressed.connect(_close_replay_browser)


func _show_tarot_help(tarot_id: String) -> void:
	tarot_help_id = tarot_id
	tarot_help_visible = true
	_render()


func _close_tarot_help() -> void:
	tarot_help_visible = false
	tarot_help_id = ""
	_render()


func _draw_tarot_help() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.005, 0.012, 0.008, 0.78)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay_layer.add_child(dim)

	var panel := Panel.new()
	panel.position = Vector2(252, 150)
	panel.size = Vector2(520, 270)
	panel.add_theme_stylebox_override("panel", _style_box(Color(0.025, 0.070, 0.048, 0.99), Color(0.76, 0.55, 1.0, 0.95), 2, 12))
	overlay_layer.add_child(panel)

	var title := _tarot_label(tarot_help_id).to_upper()
	_label(panel, title, Vector2(0, 16), Vector2(520, 32), 22, Color(0.90, 0.78, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
	var description := String(TAROT_DESCRIPTIONS.get(tarot_help_id, "Описание пока отсутствует."))
	var text := RichTextLabel.new()
	text.position = Vector2(28, 64)
	text.size = Vector2(464, 130)
	text.bbcode_enabled = false
	text.fit_content = false
	text.scroll_active = false
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_theme_font_size_override("normal_font_size", 11)
	text.add_theme_color_override("default_color", TEXT_MAIN)
	text.text = description
	panel.add_child(text)
	var close := _make_button(panel, "ПОНЯТНО", Vector2(170, 210), Vector2(180, 38))
	close.pressed.connect(_close_tarot_help)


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
			title = "ОЖИДАНИЕ МАТЧА"
			body = (
				"Матч создан. Ожидаем игрока, который нажмёт «Найти матч»..."
				if search_role == "creator"
				else "Ищем созданный матч. Ожидаем создателя..."
			)
		"error":
			title = "ОШИБКА"
			body = server_error if not server_error.is_empty() else "Не удалось выполнить запрос."
		"opponent_left":
			title = "СОПЕРНИК ВЫШЕЛ"
			body = "Матч завершён. Можно создать новый или найти другой."

	_label(panel, title, Vector2(0, 34), Vector2(540, 34), 24, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	var body_label := _label(panel, body, Vector2(40, 94), Vector2(460, 80), 14, TEXT_MAIN, HORIZONTAL_ALIGNMENT_CENTER)
	body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var button := _make_button(
		panel,
		"ОТМЕНА" if network_state in ["connecting", "searching"] else "В ЛОББИ",
		Vector2(175, 196),
		Vector2(190, 38)
	)
	if network_state in ["connecting", "searching"]:
		button.pressed.connect(_cancel_search)
	else:
		button.pressed.connect(_enter_lobby)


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
		_label(
			panel,
			"%s: Эло %d (%s)" % [
				my_nickname if not my_nickname.is_empty() else "ВЫ",
				my_rating,
				_rating_change_text(my_rating_change),
			],
			Vector2(40, 208),
			Vector2(580, 22),
			13,
			PLAYER_COLORS.get(my_side, TEXT_MAIN),
			HORIZONTAL_ALIGNMENT_CENTER
		)
		_label(
			panel,
			"%s: Эло %d (%s)" % [
				opponent_nickname if not opponent_nickname.is_empty() else "СОПЕРНИК",
				opponent_rating,
				_rating_change_text(opponent_rating_change),
			],
			Vector2(40, 236),
			Vector2(580, 22),
			13,
			PLAYER_COLORS.get(opponent_side, TEXT_MAIN),
			HORIZONTAL_ALIGNMENT_CENTER
		)
		var lobby_button := _make_button(panel, "В ЛОББИ", Vector2(100, 330), Vector2(190, 38))
		lobby_button.pressed.connect(_enter_lobby)
		var exit_button := _make_button(panel, "НОВАЯ ИГРА", Vector2(370, 330), Vector2(190, 38))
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
	if reason == "no_pieces":
		winning_line = "Ни у одного игрока не осталось фигур на поле"
	elif reason == "no_moves":
		winning_line = "Ни один из игроков не может сделать ход"
	elif winner != "draw":
		winning_line = "Победная комбинация: " + String(result.get("winner_name", ""))
	var winning_label := _label(panel, winning_line, Vector2(20, 88), Vector2(620, 32), 16, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	var result_note := String(result.get("note", ""))
	if not result_note.is_empty():
		winning_label.text += " · " + result_note
		winning_label.add_theme_font_size_override("font_size", 11)
		winning_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var own_result: Dictionary = result.get(my_side, {})
	var opponent_result: Dictionary = result.get(opponent_side, {})
	var own_cards: Array = own_result.get("cards", [])
	var opponent_cards: Array = opponent_result.get("cards", [])
	_draw_result_column(
		panel,
		Rect2(30, 126, 290, 150),
		my_nickname if not my_nickname.is_empty() else "ВЫ",
		my_side,
		String(own_result.get("display_name", "—")),
		own_cards,
		my_rating,
		my_rating_change
	)
	_draw_result_column(
		panel,
		Rect2(340, 126, 290, 150),
		opponent_nickname if not opponent_nickname.is_empty() else "СОПЕРНИК",
		opponent_side,
		String(opponent_result.get("display_name", "—")),
		opponent_cards,
		opponent_rating,
		opponent_rating_change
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

	var button := _make_button(panel, "НОВАЯ ИГРА", Vector2(370, 330), Vector2(190, 38))
	button.pressed.connect(_on_new_game_pressed)
	var lobby_button := _make_button(panel, "В ЛОББИ", Vector2(100, 330), Vector2(190, 38))
	lobby_button.pressed.connect(_enter_lobby)


func _rating_change_text(value: int) -> String:
	return "+" + str(value) if value > 0 else str(value)


func _draw_result_column(
	parent: Control,
	rect: Rect2,
	title: String,
	player: String,
	display_name: String,
	cards: Array,
	rating: int,
	rating_change: int
) -> void:
	var panel := Panel.new()
	panel.position = rect.position
	panel.size = rect.size
	panel.add_theme_stylebox_override("panel", _style_box(Color(0.035, 0.10, 0.068, 0.92), Color(0.50, 0.44, 0.26, 0.50), 1, 8))
	parent.add_child(panel)

	_label(panel, title, Vector2(12, 6), Vector2(266, 24), 15, PLAYER_COLORS.get(player, TEXT_MAIN))
	_label(panel, display_name, Vector2(12, 32), Vector2(266, 26), 17, TEXT_MAIN)
	_label(panel, "Эло: %d (%s)" % [rating, _rating_change_text(rating_change)], Vector2(12, 58), Vector2(266, 18), 11, TEXT_DIM)

	var description := _label(panel, _cards_text(cards), Vector2(12, 82), Vector2(266, 60), 11, TEXT_DIM)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _update_status() -> void:
	_update_hearts()
	_update_player_labels()

	if replay_mode:
		turn_label.text = "ПОВТОР"
		turn_label.add_theme_color_override("font_color", GOLD)
		hint_label.text = "Ход %d из %d" % [replay_index, maxi(0, replay_states.size() - 1)]
		if game_over and not result.is_empty():
			var replay_winner := String(result.get("winner", ""))
			if replay_winner == my_side:
				hint_label.text += " · победа " + my_nickname
			elif replay_winner == opponent_side:
				hint_label.text += " · победа " + opponent_nickname
			elif replay_winner == "draw":
				hint_label.text += " · ничья"
		var filled_replay := 0
		for card in community:
			if card != null:
				filled_replay += 1
		table_label.text = "Общие карты: %d / %d" % [filled_replay, community_slots]
		deck_label.text = "В колоде: %d · сброс: %d" % [deck_count, discard_count]
		collect_button.visible = false
		skip_button.visible = false
		special_random_button.visible = false
		action_button.visible = false
		debug_tarot_button.visible = false
		hide_pieces_button.visible = true
		return

	collect_button.visible = true

	match network_state:
		"idle":
			turn_label.text = "НЕТ МАТЧА"
			turn_label.add_theme_color_override("font_color", TEXT_MAIN)
			hint_label.text = "Создайте матч или найдите уже созданный."
		"connecting":
			turn_label.text = "ПОДКЛЮЧЕНИЕ"
			turn_label.add_theme_color_override("font_color", GOLD)
			hint_label.text = "Соединяемся с сервером..."
		"searching":
			turn_label.text = "ОЖИДАНИЕ МАТЧА"
			turn_label.add_theme_color_override("font_color", GOLD)
			hint_label.text = (
				"Матч создан. Ждём игрока..."
				if search_role == "creator"
				else "Ищем созданный матч..."
			)
		"error":
			turn_label.text = "ОШИБКА"
			turn_label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.40))
			hint_label.text = server_error
		"opponent_left":
			turn_label.text = "СОПЕРНИК ВЫШЕЛ"
			turn_label.add_theme_color_override("font_color", Color(1.0, 0.55, 0.40))
			hint_label.text = "Создайте новый матч или найдите другой."
		"playing":
			if game_over:
				turn_label.text = "ИГРА ОКОНЧЕНА"
				turn_label.add_theme_color_override("font_color", GOLD)
				var game_reason := String(result.get("reason", ""))
				if String(result.get("winner", "draw")) == "draw":
					if game_reason == "no_pieces":
						hint_label.text = "Ни у одного игрока не осталось фигур."
					elif game_reason == "no_moves":
						hint_label.text = "Ни один из игроков не может сделать ход."
					else:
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
				elif not tarot_pending.is_empty():
					hint_label.text = _tarot_pending_hint()
				elif not special_mode.is_empty():
					if special_mode == "eliminate":
						hint_label.text = (
							"Выберите карту слева или карту со щитом на поле. "
							+ "Можно удалить 3 случайные карты с поля."
						)
					else:
						hint_label.text = "Выберите карту слева или карту на поле для защиты."
				elif current_player != my_side:
					hint_label.text = "Ожидайте хода соперника."
				else:
					var castle_id := my_side + "_castle"
					if selected_piece_id == castle_id and pieces.has(castle_id):
						if match_cannon_range == 2:
							hint_label.text = _movement_hint(selected_piece_id) + " Дуги — поворот."
						else:
							hint_label.text = _movement_hint(selected_piece_id) + " Пушка 3×3 не поворачивается."
					elif not selected_piece_id.is_empty():
						hint_label.text = _movement_hint(selected_piece_id)
					elif not _has_any_action(my_side):
						hint_label.text = "Нет доступных ходов — пропустите ход."
					elif not _player_has_pieces(opponent_side):
						hint_label.text = "Соперник потерял фигуры. Заполните 5 карт."
					else:
						hint_label.text = "Выберите фигуру/пушку или карту."

	var filled := 0
	for card in community:
		if card != null:
			filled += 1
	table_label.text = "Общие карты: %d / %d" % [filled, community_slots]
	deck_label.text = "В колоде: %d · сброс: %d" % [deck_count, discard_count]

	var king_card = _card_under_piece(my_side + "_king")
	var tarot_ready := king_card != null and String(king_card.get("kind", "card")) == "tarot"
	collect_button.text = (
		"ОТМЕНА"
		if not special_mode.is_empty()
		else ("ПРИМЕНИТЬ ТАРО" if tarot_ready else "ВЗЯТЬ КАРТУ")
	)
	collect_button.disabled = (
		not _can_interact()
		or (special_mode.is_empty() and not _can_collect_for(my_side))
	)
	skip_button.visible = _can_interact() and not _has_any_action(my_side)
	special_random_button.visible = (
		special_mode == "eliminate"
		and _can_interact()
		and _has_random_field_targets()
	)
	action_button.text = (
		"ВЫЙТИ ИЗ ИГРЫ"
		if network_state == "playing" and not game_over
		else "НОВАЯ ИГРА"
	)
	action_button.visible = network_state == "playing"
	debug_tarot_button.visible = (
		network_state == "playing"
		and not game_over
		and tarot_pending.is_empty()
	)


func _update_player_labels() -> void:
	if my_side.is_empty():
		own_hand_label.text = "ВАША РУКА"
		opponent_info_label.text = "СОПЕРНИК"
		own_hand_label.add_theme_color_override("font_color", TEXT_DIM)
		opponent_info_label.add_theme_color_override("font_color", TEXT_DIM)
		return

	own_hand_label.text = "%s (%d)" % [
		my_nickname if not my_nickname.is_empty() else "ВАША РУКА",
		my_rating,
	]
	opponent_info_label.text = "%s (%d)" % [
		opponent_nickname if not opponent_nickname.is_empty() else "СОПЕРНИК",
		opponent_rating,
	]
	own_hand_label.add_theme_color_override("font_color", PLAYER_COLORS[my_side])
	opponent_info_label.add_theme_color_override("font_color", PLAYER_COLORS.get(opponent_side, TEXT_DIM))


func _tarot_pending_hint() -> String:
	match _tarot_effect():
		"chariot":
			return "Таро: выберите свободную клетку."
		"strength":
			return "Таро: выберите карту, номинал +1."
		"hanged_man":
			return "Таро: выберите карту, номинал −1."
		"wheel":
			if tarot_wheel_index < 0:
				return "Таро: выберите карту в руке."
			return "Таро: выберите карту на поле."
		"star", "moon", "sun", "world":
			return "Таро: выберите карту слева."
		"devil":
			return "Таро: выберите масть и номинал."
		"tower":
			if tarot_tower_point.x < 0:
				return "Таро: выберите центр стенки."
			return "Таро: поверните стенку и нажмите галочку."
		_:
			return "Выберите цель для эффекта таро."


func _movement_hint(piece_id: String) -> String:	match _movement_mode(piece_id):
		"knight":
			return "Валет: ход коня."
		"bishop":
			return "Дама: ход слона."
		"rook":
			return "K: ход ладьи."
		"queen":
			return "Туз: ход ферзя."
		_:
			return "Соседняя клетка."


func _update_hearts() -> void:
	_update_hp_group(
		opponent_side,
		opponent_king_icon,
		opponent_castle_icon,
		opponent_king_hearts_label,
		opponent_castle_hearts_label
	)
	_update_hp_group(
		my_side,
		own_king_icon,
		own_castle_icon,
		own_king_hearts_label,
		own_castle_hearts_label
	)
	_update_clock_labels()


func _format_clock(seconds: float) -> String:
	var total := maxi(0, int(ceil(seconds)))
	var hours := int(total / 3600.0)
	var minutes := int((total % 3600) / 60.0)
	var secs := total % 60
	if hours > 0:
		return "%d:%02d:%02d" % [hours, minutes, secs]
	return "%02d:%02d" % [minutes, secs]


func _update_clock_labels() -> void:
	if own_clock_label == null or opponent_clock_label == null:
		return
	if my_side.is_empty():
		own_clock_label.text = ""
		opponent_clock_label.text = ""
		return
	own_clock_label.text = _format_clock(float(clock_remaining.get(my_side, 0.0)))
	opponent_clock_label.text = _format_clock(float(clock_remaining.get(opponent_side, 0.0)))
	own_clock_label.add_theme_color_override(
		"font_color",
		GOLD if clock_current == my_side else TEXT_MAIN
	)
	opponent_clock_label.add_theme_color_override(
		"font_color",
		GOLD if clock_current == opponent_side else TEXT_MAIN
	)


func _update_hp_group(
	player: String,
	king_icon: TextureRect,
	castle_icon: TextureRect,
	king_hearts: Label,
	castle_hearts: Label
) -> void:
	var king_id := player + "_king"
	var castle_id := player + "_castle"
	var has_king := not player.is_empty() and pieces.has(king_id)
	var has_castle := not player.is_empty() and pieces.has(castle_id)

	king_icon.visible = has_king
	if has_king:
		king_icon.texture = PIECE_TEXTURES[king_id]
	castle_icon.visible = has_castle
	if has_castle:
		castle_icon.texture = PIECE_TEXTURES[castle_id]

	king_hearts.text = _hp_hearts(player, "king") if has_king else ""
	castle_hearts.text = _hp_hearts(player, "castle") if has_castle else ""


func _hp_hearts(player: String, kind: String) -> String:
	var values := king_hp if kind == "king" else castle_hp
	var count = values.get(player)
	if count == null:
		return "∞"
	var hearts := ""
	for _i in range(int(count)):
		hearts += "♥"
	return hearts


func _hp_value(value, default_value):
	if value == null:
		return null
	return int(value)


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
	if String(card.get("kind", "card")) != "card":
		return String(card.get("id", "?"))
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


func _input_style_box(bg: Color, border: Color, border_width: int, radius: int) -> StyleBoxFlat:
	var box := _style_box(bg, border, border_width, radius)
	box.content_margin_left = 9
	box.content_margin_right = 9
	box.content_margin_top = 2
	box.content_margin_bottom = 2
	return box


func _clear(layer: Node) -> void:
	for child in layer.get_children():
		layer.remove_child(child)
		child.queue_free()

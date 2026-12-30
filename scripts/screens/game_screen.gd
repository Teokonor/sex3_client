class_name GameScreen
extends Control

const BOARD_RECT := Rect2(332.0, 104.0, 360.0, 360.0)
const SLOT_X := 38.0
const SLOT_Y := 132.0
const HAND_SIZE := 60.0
const HAND_TOP_Y := 16.0
const HAND_BOTTOM_Y := 492.0
const HAND_X := 450.0
const HAND_GAP := 4.0
const LUNAR_X := 600.0
const LUNAR_CARD_SIZE := 38.0
const LUNAR_GAP := 6.0
const LUNAR_MOON_AREA := 22.0
const LUNAR_MOON_SIZE := 8.0
const LUNAR_ELIMINATE_TEXTURE := preload("res://sprites/cards/m_1.png")
const LUNAR_PROTECT_TEXTURE := preload("res://sprites/cards/m_s.png")
const LUNAR_MOON_TEXTURE := preload("res://sprites/moon_icon.png")

const PANEL_BG := Color(0.025, 0.075, 0.052, 0.90)
const PANEL_BORDER := Color(0.68, 0.58, 0.34, 0.85)
const TEXT_MAIN := Color(0.95, 0.93, 0.84)
const TEXT_DIM := Color(0.74, 0.79, 0.70)
const GOLD := Color(0.95, 0.79, 0.38)
const PROTECTED_BLUE := Color(0.30, 0.64, 1.0, 0.26)
const PROTECTED_RED := Color(1.0, 0.30, 0.28, 0.24)
const PROTECTED_BOTH := Color(0.76, 0.38, 0.88, 0.25)
const AURA_COLOR := Color(0.30, 0.72, 1.0, 1.0)
const SPECIAL_ELIMINATE_COLOR := Color(1.0, 0.28, 0.22, 0.32)
const SPECIAL_PROTECT_COLOR := Color(0.26, 0.68, 1.0, 0.30)
const HEART_COLOR := Color(1.0, 0.22, 0.24)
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
const RANK_LABEL := {
	2: "2", 3: "3", 4: "4", 5: "5", 6: "6", 7: "7", 8: "8",
	9: "9", 10: "10", 11: "J", 12: "Q", 13: "K", 14: "A",
}
const SUIT_SYMBOL := {"c": "♣", "d": "♦", "h": "♥", "s": "♠"}
const EMPTY_FIELD_TEXTURE := preload("res://sprites/cards/m_0.png")

var app: Control
var client_version := ""

var board_layer: Control
var slots_layer: Control
var hands_layer: Control
var pieces_layer: Control
var animation_layer: Control
var walls_layer: Control
var help_layer: Control
var tarot_actions_layer: Control
var rotate_layer: Control
var ui_layer: Control
var rules_layer: Control

var turn_label: Label
var table_label: Label
var deck_button: Button
var discard_button: Button
var hint_label: Label
var collect_button: Button
var draw_confirm_button: Button
var combinations_button: Button
var special_random_button: Button
var special_cancel_button: Button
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
var own_extra_clock_label: Label
var opponent_extra_clock_label: Label
var own_pause_icon: Control
var opponent_pause_icon: Control
var rules_button: Button
var rules_panel: Panel
var piece_material: ShaderMaterial
var journal_panel: Panel
var journal_scroll: ScrollContainer
var journal_content: HBoxContainer
var journal_last_signature := ""

var deck_count := 0
var discard_count := 0
var board_size := 5
var community_slots := 5
var board: Array = []
var community: Array = []
var hands: Dictionary = {}
var pieces: Dictionary = {}
var king_hp: Dictionary = {}
var castle_hp: Dictionary = {}
var hp_max: Dictionary = {}
var castle_directions: Dictionary = {}
var community_auras: Array = []
var board_auras: Array = []
var pending_refills: Dictionary = {}
var refill_mode := "immediate"
var refill_delay := 4
var active_tarots: Array = []
var current_player := ""
var match_cannon_range := 2
var tarot_pending: Dictionary = {}
var empress: Dictionary = {}
var walls: Array = []
var selected_piece_id := ""
var special_mode := ""
var pieces_hidden := false
var game_over := false
var result: Dictionary = {}
var my_side := ""
var opponent_side := ""
var network_state := "idle"
var server_error := ""
var search_role := ""
var pending_action := false
var clock_remaining: Dictionary = {}
var extra_clock: Dictionary = {}
var clock_current := ""
var clock_move_counts: Dictionary = {}
var my_nickname := ""
var opponent_nickname := ""
var my_rating := 1200
var opponent_rating := 1200
var my_rating_change := 0
var opponent_rating_change := 0
var replay_mode := false
var replay_index := 0
var replay_states: Array = []
var rules_expanded := false
var debug_tarot_mode := false
var _last_tick_second := -1
var tarot_wheel_index := -1
var tarot_tower_point := Vector2i(-1, -1)
var lunar_mode := "deck"
var lunar_energy: Dictionary = {}
var special_from_hand := false
var phase := "play"
var draw_options: Dictionary = {}
var draw_selected: Array = []
var draw_confirmed := false
var draw_remaining := 0.0
var draw_selected_by_side: Dictionary = {}
var draw_confirmed_by_side: Dictionary = {}

var move_effects: MoveEffects


func setup(host: Control, version: String) -> void:
	app = host
	client_version = version
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_piece_material()
	_build_layers()
	_build_hud()
	move_effects = MoveEffects.new(self)


func _build_piece_material() -> void:
	var piece_shader := Shader.new()
	piece_shader.code = ClientData.PIECE_SHADER_CODE
	piece_material = ShaderMaterial.new()
	piece_material.shader = piece_shader


func _build_layers() -> void:
	# Порядок слоёв: карты поля → фигуры → вопросики таро → кнопки поворота пушки.
	board_layer = _make_full_layer("BoardLayer")
	slots_layer = _make_full_layer("SlotsLayer")
	hands_layer = _make_full_layer("HandsLayer")
	pieces_layer = _make_full_layer("PiecesLayer")
	animation_layer = _make_full_layer("AnimationLayer")
	walls_layer = _make_full_layer("WallsLayer")
	help_layer = _make_full_layer("HelpLayer")
	tarot_actions_layer = _make_full_layer("TarotActionsLayer")
	rotate_layer = _make_full_layer("RotateLayer")
	ui_layer = _make_full_layer("UILayer")
	rules_layer = _make_full_layer("RulesLayer")


func _make_full_layer(layer_name: String) -> Control:
	var layer := Control.new()
	layer.name = layer_name
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layer)
	return layer


func _build_hud() -> void:
	_label(ui_layer, "ПОКЕРНЫЙ ДВОРФ", Vector2(28, 14), Vector2(280, 28), 20, GOLD)
	_label(ui_layer, "ВЕРСИЯ " + client_version, Vector2(28, 42), Vector2(180, 22), 16, TEXT_DIM)
	var history_button := _make_button(ui_layer, "ИСТОРИЯ ВЕРСИЙ", Vector2(210, 48), Vector2(180, 24))
	history_button.add_theme_font_size_override("font_size", 9)
	history_button.pressed.connect(app._open_version_history)
	_label(ui_layer, "сетевая партия", Vector2(30, 68), Vector2(98, 16), 10, TEXT_DIM)

	_label(ui_layer, "СТОЛ (ОБЩИЕ КАРТЫ)", Vector2(30, 115), Vector2(200, 16), 10, TEXT_DIM)
	opponent_info_label = _label(ui_layer, "СОПЕРНИК", Vector2(130, 78), Vector2(195, 20), 12, TEXT_DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	own_hand_label = _label(ui_layer, "ВАША РУКА", Vector2(130, 466), Vector2(195, 20), 12, TEXT_DIM, HORIZONTAL_ALIGNMENT_RIGHT)

	_build_hp_display()
	_build_status_panel()
	_build_rules_panel()
	_build_move_journal()

	collect_button = _make_button(ui_layer, "ВЗЯТЬ КАРТУ", Vector2(28, 468), Vector2(154, 32))
	collect_button.pressed.connect(app._on_collect_pressed)

	draw_confirm_button = _make_button(ui_layer, "✓", Vector2(714, HAND_BOTTOM_Y), Vector2(56, HAND_SIZE))
	draw_confirm_button.add_theme_font_size_override("font_size", 26)
	draw_confirm_button.tooltip_text = "Подтвердить выбор"
	draw_confirm_button.visible = false
	draw_confirm_button.pressed.connect(app._on_draw_confirm_pressed)

	combinations_button = _make_button(ui_layer, "КОМБИНАЦИИ", Vector2(28, 506), Vector2(154, 32))
	combinations_button.add_theme_font_size_override("font_size", 10)
	combinations_button.pressed.connect(app._open_combinations)

	special_random_button = _make_button(ui_layer, "3 СЛУЧАЙНЫЕ", Vector2(190, 506), Vector2(130, 32))
	special_random_button.add_theme_font_size_override("font_size", 9)
	special_random_button.tooltip_text = "Удалить 3 случайные карты с поля без щитов"
	special_random_button.visible = false
	special_random_button.pressed.connect(app._on_random_field_pressed)

	special_cancel_button = _make_button(ui_layer, "ОТМЕНА", Vector2(190, 506), Vector2(130, 32))
	special_cancel_button.add_theme_font_size_override("font_size", 9)
	special_cancel_button.visible = false
	special_cancel_button.pressed.connect(app._on_collect_pressed)

	hide_pieces_button = _make_button(ui_layer, "СКРЫТЬ ФИГУРЫ", Vector2(28, 540), Vector2(154, 30))
	hide_pieces_button.tooltip_text = "Нажмите и удерживайте, чтобы увидеть карты под фигурами"
	hide_pieces_button.button_down.connect(app._on_hide_pieces_down)
	hide_pieces_button.button_up.connect(app._on_hide_pieces_up)

	action_button = _make_button(ui_layer, "НОВАЯ ИГРА", Vector2(710, 528), Vector2(292, 36))
	action_button.add_theme_color_override("font_color", Color(1.0, 0.78, 0.72))
	action_button.add_theme_color_override("font_hover_color", Color(1.0, 0.90, 0.84))
	action_button.add_theme_color_override("font_pressed_color", Color(0.88, 0.58, 0.52))
	action_button.add_theme_stylebox_override(
		"normal",
		_style_box(Color(0.22, 0.045, 0.04, 0.98), Color(0.88, 0.30, 0.26, 0.95), 1, 7)
	)
	action_button.add_theme_stylebox_override(
		"hover",
		_style_box(Color(0.34, 0.07, 0.06, 1.0), Color(1.0, 0.45, 0.38, 0.98), 2, 7)
	)
	action_button.add_theme_stylebox_override(
		"pressed",
		_style_box(Color(0.16, 0.03, 0.03, 1.0), Color(0.78, 0.24, 0.20, 0.95), 1, 7)
	)
	action_button.pressed.connect(app._on_main_action_pressed)

	debug_tarot_button = _make_button(ui_layer, "ЗАМЕНИТЬ НА ТАРО", Vector2(710, 276), Vector2(292, 28))
	debug_tarot_button.add_theme_font_size_override("font_size", 11)
	debug_tarot_button.pressed.connect(app._on_debug_tarot_pressed)


func sync_from(host: Control) -> void:
	deck_count = int(host.match_state.deck_count)
	discard_count = int(host.match_state.discard_count)
	board_size = int(host.match_state.board_size)
	community_slots = int(host.match_state.community_slots)
	board = host.match_state.board
	community = host.match_state.community
	hands = host.match_state.hands
	pieces = host.match_state.pieces
	king_hp = host.match_state.king_hp
	castle_hp = host.match_state.castle_hp
	hp_max = host.match_state.hp_max
	castle_directions = host.match_state.castle_directions
	community_auras = host.match_state.community_auras
	board_auras = host.match_state.board_auras
	active_tarots = host.match_state.active_tarots
	current_player = String(host.match_state.current_player)
	match_cannon_range = int(host.match_state.match_cannon_range)
	tarot_pending = host.match_state.tarot_pending
	empress = host.match_state.empress
	walls = host.match_state.walls
	selected_piece_id = String(host.match_state.selected_piece_id)
	special_mode = String(host.match_state.special_mode)
	pieces_hidden = bool(host.match_state.pieces_hidden)
	game_over = bool(host.match_state.game_over)
	result = host.result
	my_side = String(host.match_state.my_side)
	opponent_side = String(host.match_state.opponent_side)
	network_state = String(host.match_state.network_state)
	server_error = String(host.match_state.server_error)
	search_role = String(host.match_state.search_role)
	pending_action = bool(host.match_state.pending_action)
	clock_remaining = host.match_state.clock_remaining
	extra_clock = host.match_state.extra_clock
	clock_current = String(host.match_state.clock_current)
	clock_move_counts = host.match_state.clock_move_counts
	my_nickname = String(host.match_state.my_nickname)
	opponent_nickname = String(host.match_state.opponent_nickname)
	my_rating = int(host.match_state.my_rating)
	opponent_rating = int(host.match_state.opponent_rating)
	my_rating_change = int(host.match_state.my_rating_change)
	opponent_rating_change = int(host.match_state.opponent_rating_change)
	replay_mode = bool(host.match_state.replay_mode)
	replay_index = int(host.match_state.replay_index)
	replay_states = host.match_state.replay_states
	debug_tarot_mode = bool(host.debug_tarot_mode)
	tarot_wheel_index = int(host.match_state.tarot_wheel_index)
	tarot_tower_point = host.tarot_tower_point
	rules_expanded = bool(host.rules_expanded)
	lunar_mode = String(host.match_state.lunar_mode)
	lunar_energy = host.match_state.lunar_energy
	special_from_hand = bool(host.match_state.special_from_hand)
	pending_refills = host.match_state.pending_refills
	refill_mode = String(host.match_state.refill_mode)
	refill_delay = int(host.match_state.refill_delay)
	phase = String(host.match_state.phase)
	draw_options = host.match_state.draw_options
	draw_selected = host.match_state.draw_selected
	draw_confirmed = bool(host.match_state.draw_confirmed)
	draw_remaining = float(host.match_state.draw_remaining)
	draw_selected_by_side = host.match_state.draw_selected_by_side
	draw_confirmed_by_side = host.match_state.draw_confirmed_by_side


func render() -> void:
	_clear(rotate_layer)
	_render_board()
	_render_slots()
	_render_hands()
	_render_pieces()
	_render_walls()
	_render_tarot_help_buttons()
	_render_tarot_actions()
	_update_status()
	_render_journal()
	move_effects.start_pending()


func update(delta: float) -> void:
	move_effects.update(delta)


func update_clock_labels() -> void:
	_update_clock_labels()


func _board_cell_center(cell: Vector2i) -> Vector2:
	return app._board_cell_center(cell)


func _display_direction_vector(direction_key: String) -> Vector2:
	return app._display_direction_vector(direction_key)


func clear_layers() -> void:
	_clear(board_layer)
	_clear(slots_layer)
	_clear(hands_layer)
	_clear(pieces_layer)
	_clear(walls_layer)
	_clear(help_layer)
	_clear(tarot_actions_layer)
	_clear(rotate_layer)


func cancel_moves() -> void:
	move_effects.cancel()
	move_effects.pending_move_animations.clear()


func clear_pending_moves() -> void:
	move_effects.pending_move_animations.clear()


func queue_moves(moves: Array) -> void:
	move_effects.queue_moves(moves)


func play_turn_sound() -> void:
	move_effects.play_turn_sound()


func is_piece_animating(piece_id: String) -> bool:
	return move_effects.is_piece_animating(piece_id)


func collapse_rules() -> void:
	rules_expanded = false
	if rules_panel != null:
		rules_panel.visible = false
	if rules_button != null:
		rules_button.visible = true
	app.rules_expanded = false


func _label(
	parent: Node,
	text: String,
	position: Vector2,
	label_size: Vector2,
	font_size: int,
	color: Color,
	alignment := HORIZONTAL_ALIGNMENT_LEFT
) -> Label:
	return UiFactory.label(parent, text, position, label_size, font_size, color, alignment)


func _make_button(
	parent: Control,
	text: String,
	position: Vector2,
	button_size: Vector2
) -> Button:
	return UiFactory.make_button(parent, text, position, button_size)


func _make_invisible_button(parent: Control, button_size: Vector2) -> Button:
	return UiFactory.make_invisible_button(parent, button_size)


func _style_box(
	bg: Color,
	border: Color,
	border_width: int,
	radius: int
) -> StyleBoxFlat:
	return UiFactory.style_box(bg, border, border_width, radius)


func _clear(layer: Node) -> void:
	UiFactory.clear(layer)


func _build_hp_display() -> void:
	opponent_king_icon = _make_hp_icon(Vector2(340, 0))
	opponent_castle_icon = _make_hp_icon(Vector2(392, 0))
	opponent_king_hearts_label = _label(ui_layer, "", Vector2(303, 28), Vector2(74, 18), 10, HEART_COLOR, HORIZONTAL_ALIGNMENT_CENTER)
	opponent_castle_hearts_label = _label(ui_layer, "", Vector2(355, 28), Vector2(74, 18), 10, HEART_COLOR, HORIZONTAL_ALIGNMENT_CENTER)

	own_king_icon = _make_hp_icon(Vector2(340, 488))
	own_castle_icon = _make_hp_icon(Vector2(392, 488))
	own_king_hearts_label = _label(ui_layer, "", Vector2(303, 516), Vector2(74, 18), 10, HEART_COLOR, HORIZONTAL_ALIGNMENT_CENTER)
	own_castle_hearts_label = _label(ui_layer, "", Vector2(355, 516), Vector2(74, 18), 10, HEART_COLOR, HORIZONTAL_ALIGNMENT_CENTER)

	opponent_clock_label = _label(ui_layer, "", Vector2(100, 82), Vector2(70, 20), 15, TEXT_MAIN, HORIZONTAL_ALIGNMENT_RIGHT)
	own_clock_label = _label(ui_layer, "", Vector2(100, 430), Vector2(70, 20), 15, TEXT_MAIN, HORIZONTAL_ALIGNMENT_RIGHT)
	opponent_extra_clock_label = _label(ui_layer, "", Vector2(106, 101), Vector2(64, 14), 12, GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	own_extra_clock_label = _label(ui_layer, "", Vector2(106, 449), Vector2(64, 14), 12, GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	opponent_extra_clock_label.visible = false
	own_extra_clock_label.visible = false
	opponent_pause_icon = _make_pause_icon(Vector2(84, 86))
	own_pause_icon = _make_pause_icon(Vector2(84, 434))


func _make_pause_icon(position: Vector2) -> Control:
	var holder := Control.new()
	holder.position = position
	holder.size = Vector2(8, 12)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.visible = false
	ui_layer.add_child(holder)
	for x in [0.0, 5.0]:
		var bar := ColorRect.new()
		bar.position = Vector2(x, 0)
		bar.size = Vector2(3, 12)
		bar.color = GOLD
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(bar)
	return holder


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
	table_label = _label(panel, "Стол (общие карты): 0 / 5", Vector2(16, 44), Vector2(260, 22), 13, TEXT_MAIN)
	deck_button = _make_button(panel, "Колода: 0", Vector2(16, 66), Vector2(126, 24))
	deck_button.add_theme_font_size_override("font_size", 10)
	deck_button.tooltip_text = "Посмотреть состав колоды"
	deck_button.pressed.connect(app._open_deck_viewer.bind("deck"))
	discard_button = _make_button(panel, "Сброс: 0", Vector2(150, 66), Vector2(126, 24))
	discard_button.add_theme_font_size_override("font_size", 10)
	discard_button.tooltip_text = "Посмотреть состав сброса"
	discard_button.pressed.connect(app._open_deck_viewer.bind("discard"))
	hint_label = _label(panel, "Нажмите «Новая игра» для поиска соперника.", Vector2(16, 94), Vector2(260, 46), 11, TEXT_DIM)
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _build_move_journal() -> void:
	journal_panel = Panel.new()
	journal_panel.position = Vector2(710, 226)
	journal_panel.size = Vector2(292, 44)
	journal_panel.add_theme_stylebox_override("panel", _style_box(PANEL_BG, PANEL_BORDER, 1, 8))
	journal_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(journal_panel)

	journal_scroll = ScrollContainer.new()
	journal_scroll.position = Vector2(8, 4)
	journal_scroll.size = Vector2(276, 36)
	journal_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	journal_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	journal_scroll.follow_focus = false
	journal_scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	journal_panel.add_child(journal_scroll)

	journal_content = HBoxContainer.new()
	journal_content.add_theme_constant_override("separation", 18)
	journal_content.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	journal_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	journal_scroll.add_child(journal_content)


func _render_journal() -> void:
	if journal_content == null:
		return
	var entries: Array = app.match_state.move_log
	var signature := str(entries.size())
	if not entries.is_empty() and entries[entries.size() - 1] is Dictionary:
		var last: Dictionary = entries[entries.size() - 1]
		signature += "|%s|%s|%s|%s" % [
			String(last.get("side", "")),
			String(last.get("piece", "")),
			String(last.get("kind", "")),
			String(last.get("text", "")),
		]
	if signature == journal_last_signature:
		return
	journal_last_signature = signature
	_clear(journal_content)
	for entry in entries:
		if entry is Dictionary:
			_append_journal_entry(entry)
	_scroll_journal_to_end.call_deferred()


func _append_journal_entry(entry: Dictionary) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	journal_content.add_child(row)

	var side := String(entry.get("side", ""))
	var piece := String(entry.get("piece", "king"))
	var piece_key := side + ("_castle" if piece == "castle" else "_king")
	var icon := TextureRect.new()
	icon.texture = PIECE_TEXTURES.get(piece_key, null)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(16, 18)
	icon.size = Vector2(16, 18)
	icon.material = piece_material
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.tooltip_text = String(PIECE_NAMES.get(piece_key, ""))
	row.add_child(icon)

	var kind := String(entry.get("kind", ""))
	var symbol := ""
	if kind == "rotate":
		symbol = "↻"
	elif kind == "up":
		symbol = "↑"
	if not symbol.is_empty():
		var action_label := _label(
			row, symbol, Vector2.ZERO, Vector2(14, 18), 15, GOLD, HORIZONTAL_ALIGNMENT_CENTER
		)
		action_label.custom_minimum_size = Vector2(14, 18)
		action_label.size = Vector2(14, 18)

	var text := String(entry.get("text", ""))
	if not text.is_empty():
		var move_label := _label(row, text, Vector2.ZERO, Vector2(0, 18), 11, TEXT_MAIN)
		move_label.custom_minimum_size = Vector2(0, 18)
		move_label.size = Vector2(0, 18)


func _scroll_journal_to_end() -> void:
	if journal_scroll == null or journal_content == null or not is_inside_tree():
		return
	await get_tree().process_frame
	if journal_scroll == null or journal_content == null:
		return
	var scroll_bar := journal_scroll.get_h_scroll_bar()
	var target := maxf(
		scroll_bar.max_value if scroll_bar != null else 0.0,
		journal_content.get_combined_minimum_size().x
	)
	journal_scroll.scroll_horizontal = int(target)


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
		+ "валет — конь, дама — ферзь,\n"
		+ "король — слон, туз — ладья.\n\n"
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
	app.rules_expanded = rules_expanded
	rules_panel.visible = rules_expanded
	rules_button.visible = not rules_expanded
	app._render()


func _render_board() -> void:
	_clear(board_layer)
	var white_protected: Array = app.match_state._protected_cells("white")
	var black_protected: Array = app.match_state._protected_cells("black")
	var own_protected: Array = black_protected if my_side == "black" else white_protected
	var enemy_protected: Array = white_protected if my_side == "black" else black_protected

	var cell_px: float = app._board_cell_size()
	for y in range(board_size):
		for x in range(board_size):
			var cell := Vector2i(x, y)
			var shown_cell: Vector2i = app.match_state._display_cell(cell)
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

			var card = board[app.match_state._cell_index(cell)]
			if card != null:
				var texture_rect := TextureRect.new()
				texture_rect.texture = card["texture"]
				texture_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				texture_rect.stretch_mode = TextureRect.STRETCH_SCALE
				texture_rect.position = Vector2(inset, inset)
				texture_rect.size = card_size
				texture_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
				if (
					String(card.get("kind", "card")) == "tarot"
					and not app.match_state._is_board_tarot_playable(
						String(card.get("id", "")), cell
					)
				):
					texture_rect.modulate = Color(0.42, 0.42, 0.42, 0.82)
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
				var actual_index: int = app.match_state._cell_index(cell)
				if (
					refill_mode == "immediate"
					and pending_refills.has(actual_index)
					and not app.match_state._is_occupied(cell)
				):
					var remaining := int(pending_refills[actual_index])
					if remaining > 0:
						_add_refill_countdown(holder, cell_size, remaining, refill_delay)

			var own_here: bool = own_protected.has(cell)
			var enemy_here: bool = enemy_protected.has(cell)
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

			if app.match_state._is_tarot_board_target(cell):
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

			if app.match_state._is_move_target(cell):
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
				if app.match_state._is_move_target(cell) or app.match_state._is_tarot_board_target(cell)
				else Control.CURSOR_ARROW
			)
			button.pressed.connect(app._on_board_cell_pressed.bind(cell))

	_render_coordinates()


func _add_refill_countdown(
	holder: Control,
	cell_size: Vector2,
	remaining: int,
	total_steps: int
) -> void:
	var steps := maxi(1, total_steps)
	var filled := clampi(remaining, 1, steps)
	var center := cell_size * 0.5
	var radius := minf(cell_size.x, cell_size.y) * 0.245
	var ring_width := clampf(minf(cell_size.x, cell_size.y) * 0.0375, 1.5, 2.5)

	# Сплошная серая дуга: логические секции не разделены визуальными промежутками.
	var arc_sweep := TAU * float(filled) / float(steps)
	var point_segments := maxi(4, int(ceil(24.0 * float(filled) / float(steps))))
	var points := PackedVector2Array()
	for point_index in range(point_segments + 1):
		var angle := -PI * 0.5 + arc_sweep * float(point_index) / float(point_segments)
		points.append(center + Vector2(cos(angle), sin(angle)) * radius)
	var arc := Line2D.new()
	arc.points = points
	arc.width = ring_width
	arc.default_color = Color(0.45, 0.45, 0.45, 0.95)
	arc.antialiased = true
	holder.add_child(arc)

	var number := _label(
		holder,
		str(remaining),
		Vector2.ZERO,
		cell_size,
		int(clampf(minf(cell_size.x, cell_size.y) * 0.30, 12.0, 20.0)),
		Color(0.08, 0.08, 0.08, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER
	)
	number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	number.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	number.add_theme_constant_override("shadow_offset_x", 0)
	number.add_theme_constant_override("shadow_offset_y", 0)


func _render_coordinates() -> void:
	var cell_px: float = app._board_cell_size()
	var board_px := BOARD_RECT.size.x
	for shown_col in range(board_size):
		var actual_x := shown_col if my_side != "black" else board_size - 1 - shown_col
		var file := String.chr(65 + actual_x)
		var x: float = BOARD_RECT.position.x + shown_col * cell_px
		_label(board_layer, file, Vector2(x, BOARD_RECT.position.y - 16), Vector2(cell_px, 14), 9, TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
		_label(board_layer, file, Vector2(x, BOARD_RECT.position.y + board_px + 2), Vector2(cell_px, 14), 9, TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
	for shown_row in range(board_size):
		var actual_y := shown_row if my_side != "black" else board_size - 1 - shown_row
		var rank := str(board_size - actual_y)
		var y: float = BOARD_RECT.position.y + shown_row * cell_px + cell_px * 0.5 - 8.0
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
		var is_target: bool = app.match_state._is_special_target_slot(i)
		var is_tarot_target: bool = app.match_state._is_tarot_slot_target(i)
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
		button.pressed.connect(app._on_slot_pressed.bind(i))

	_render_active_tarot_slots(slot_size, slot_gap)


func _render_active_tarot_slots(slot_size: float, slot_gap: float) -> void:
	var active_x := _active_tarot_x(slot_size, slot_gap)
	var judgement_target: bool = (
		not app.match_state.tarot_pending.is_empty()
		and app.match_state._tarot_effect() == "judgement"
		and app.match_state._can_choose_tarot()
	)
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
				Color(0.20, 0.12, 0.04, 0.70) if judgement_target else Color(0.14, 0.08, 0.24, 0.55),
				GOLD if judgement_target else Color(0.76, 0.55, 1.0, 0.85),
				3 if judgement_target else 2,
				7
			)
		)
		holder.add_child(frame)

		var texture_rect := TextureRect.new()
		texture_rect.texture = app._texture_for_card(active_tarots[i])
		texture_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		texture_rect.stretch_mode = TextureRect.STRETCH_SCALE
		texture_rect.position = Vector2(2, 2)
		texture_rect.size = Vector2(slot_size - 4.0, slot_size - 4.0)
		texture_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(texture_rect)

		if judgement_target:
			var button := _make_invisible_button(holder, Vector2(slot_size, slot_size))
			button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			button.tooltip_text = "Сбросить постоянную карту таро"
			button.pressed.connect(app._on_active_tarot_pressed.bind(String(active_tarots[i])))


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

	if phase == "draw":
		_draw_draw_options()
		return

	if opponent_side != "" and not hands.get(opponent_side, []).is_empty():
		_draw_hand(hands[opponent_side], Vector2(HAND_X, HAND_TOP_Y))
	if my_side != "":
		_draw_hand(hands.get(my_side, []), Vector2(HAND_X, HAND_BOTTOM_Y), my_side)
	if lunar_mode == "hand":
		if opponent_side != "":
			_draw_lunar_cards(opponent_side, HAND_TOP_Y, false)
		if my_side != "":
			_draw_lunar_cards(my_side, HAND_BOTTOM_Y, true)


func _draw_draw_options() -> void:
	if opponent_side != "":
		_draw_draw_row(draw_options.get(opponent_side, []), opponent_side, HAND_TOP_Y, false)
	if my_side != "":
		var own_cards: Array = draw_options.get(my_side, [])
		_draw_draw_row(own_cards, my_side, HAND_BOTTOM_Y, true)
		var total_width := own_cards.size() * HAND_SIZE + maxi(0, own_cards.size() - 1) * HAND_GAP
		var start_x := 512.0 - total_width * 0.5
		draw_confirm_button.position = Vector2(start_x + total_width + 12.0, HAND_BOTTOM_Y)


func _draw_draw_row(cards: Array, side: String, y: float, own_row: bool) -> void:
	if cards.is_empty():
		return
	var total_width := cards.size() * HAND_SIZE + maxi(0, cards.size() - 1) * HAND_GAP
	var start_x := 512.0 - total_width * 0.5
	var can_select: bool = own_row and app.match_state._can_select_draw()
	for i in range(cards.size()):
		var position := Vector2(start_x + i * (HAND_SIZE + HAND_GAP), y)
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

		var selected: bool = app.match_state._is_draw_selected(side, i)
		if selected:
			var glow := ColorRect.new()
			glow.position = position
			glow.size = Vector2(HAND_SIZE, HAND_SIZE)
			glow.color = Color(0.18, 0.90, 0.42, 0.26)
			glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hands_layer.add_child(glow)
			var green_frame := Panel.new()
			green_frame.position = position - Vector2(2, 2)
			green_frame.size = Vector2(HAND_SIZE + 4.0, HAND_SIZE + 4.0)
			green_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
			green_frame.add_theme_stylebox_override("panel", _style_box(Color(0, 0, 0, 0), Color(0.35, 0.96, 0.55, 0.98), 3, 7))
			hands_layer.add_child(green_frame)
			_add_check_icon(hands_layer, position + Vector2(HAND_SIZE - 11.0, 11.0))

		if can_select:
			var button := _make_invisible_button(hands_layer, Vector2(HAND_SIZE, HAND_SIZE))
			button.position = position
			button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			button.pressed.connect(app._on_draw_card_pressed.bind(i))


func _add_check_icon(parent: Control, center: Vector2) -> void:
	var badge := Panel.new()
	badge.position = center - Vector2(10, 10)
	badge.size = Vector2(20, 20)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_theme_stylebox_override("panel", _style_box(Color(0.035, 0.16, 0.08, 0.98), Color(0.35, 0.96, 0.55, 0.98), 1, 10))
	parent.add_child(badge)
	var check_shadow := Line2D.new()
	check_shadow.points = PackedVector2Array([
		center + Vector2(-5.0, 0.0),
		center + Vector2(-1.5, 4.0),
		center + Vector2(5.5, -4.5),
	])
	check_shadow.width = 4.0
	check_shadow.default_color = Color(0.02, 0.06, 0.035, 0.85)
	check_shadow.antialiased = true
	parent.add_child(check_shadow)
	var check := Line2D.new()
	check.points = PackedVector2Array([
		center + Vector2(-5.0, 0.0),
		center + Vector2(-1.5, 4.0),
		center + Vector2(5.5, -4.5),
	])
	check.width = 2.2
	check.default_color = Color(0.82, 1.0, 0.86, 1.0)
	check.antialiased = true
	parent.add_child(check)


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

		if owner == my_side and app.match_state._is_tarot_hand_target(i):
			var effect: String = app.match_state._tarot_effect()
			if effect == "wheel" and tarot_wheel_index < 0:
				var highlight := ColorRect.new()
				highlight.position = position
				highlight.size = Vector2(HAND_SIZE, HAND_SIZE)
				highlight.color = Color(0.58, 0.35, 1.0, 0.28)
				highlight.mouse_filter = Control.MOUSE_FILTER_IGNORE
				hands_layer.add_child(highlight)
				var outline := Panel.new()
				outline.position = position - Vector2(2, 2)
				outline.size = Vector2(HAND_SIZE + 4.0, HAND_SIZE + 4.0)
				outline.mouse_filter = Control.MOUSE_FILTER_IGNORE
				outline.add_theme_stylebox_override("panel", _style_box(Color(0, 0, 0, 0), Color(0.76, 0.55, 1.0, 0.95), 3, 6))
				hands_layer.add_child(outline)
			if effect == "wheel" and i == tarot_wheel_index:
				var selected := Panel.new()
				selected.position = position - Vector2(2, 2)
				selected.size = Vector2(HAND_SIZE + 4.0, HAND_SIZE + 4.0)
				selected.mouse_filter = Control.MOUSE_FILTER_IGNORE
				selected.add_theme_stylebox_override("panel", _style_box(Color(0.58, 0.35, 1.0, 0.14), Color(0.76, 0.55, 1.0, 0.98), 3, 6))
				hands_layer.add_child(selected)
			var button := _make_invisible_button(hands_layer, Vector2(HAND_SIZE, HAND_SIZE))
			button.position = position
			button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			button.pressed.connect(app._on_hand_card_pressed.bind(i))


func _draw_lunar_cards(player: String, hand_top_y: float, clickable: bool) -> void:
	var energy := int(lunar_energy.get(player, 0))
	var cards_top := hand_top_y + LUNAR_MOON_AREA
	var entries := [
		["eliminate", LUNAR_ELIMINATE_TEXTURE],
		["protect", LUNAR_PROTECT_TEXTURE],
	]
	for i in range(entries.size()):
		var kind := String(entries[i][0])
		var texture: Texture2D = entries[i][1]
		var card_x := LUNAR_X + i * (LUNAR_CARD_SIZE + LUNAR_GAP)
		var icon := TextureRect.new()
		icon.texture = texture
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.position = Vector2(card_x, cards_top)
		icon.size = Vector2(LUNAR_CARD_SIZE, LUNAR_CARD_SIZE)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.modulate = Color(0.42, 0.42, 0.42, 0.9) if energy <= 0 else Color.WHITE
		hands_layer.add_child(icon)

		if clickable and energy > 0:
			if special_from_hand and special_mode == kind:
				var frame := Panel.new()
				frame.position = Vector2(card_x - 2.0, cards_top - 2.0)
				frame.size = Vector2(LUNAR_CARD_SIZE + 4.0, LUNAR_CARD_SIZE + 4.0)
				frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
				frame.add_theme_stylebox_override(
					"panel",
					_style_box(Color(0, 0, 0, 0), GOLD, 2, 6)
				)
				hands_layer.add_child(frame)
			var button := _make_invisible_button(
				hands_layer, Vector2(LUNAR_CARD_SIZE, LUNAR_CARD_SIZE)
			)
			button.position = Vector2(card_x, cards_top)
			button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			button.pressed.connect(app._on_lunar_card_pressed.bind(kind))

	_draw_lunar_moons(energy, hand_top_y, clickable)


func _draw_lunar_moons(energy: int, hand_top_y: float, clickable: bool) -> void:
	var total := clampi(energy, 0, 20)
	if total <= 0:
		return
	var per_row := 10
	var gap := 1.0
	var area_width := 2.0 * LUNAR_CARD_SIZE + LUNAR_GAP
	var rows := ceili(float(total) / float(per_row))
	var total_height := rows * LUNAR_MOON_SIZE + (rows - 1) * gap
	var start_y := hand_top_y + (LUNAR_MOON_AREA - total_height) * 0.5
	var preview_spend := (
		clickable
		and special_from_hand
		and not special_mode.is_empty()
	)
	for index in range(total):
		var row := int(index / float(per_row))
		var col := index % per_row
		var row_count := mini(per_row, total - row * per_row)
		var row_width := row_count * LUNAR_MOON_SIZE + (row_count - 1) * gap
		var row_x := LUNAR_X + (area_width - row_width) * 0.5
		var moon_pos := Vector2(
			row_x + col * (LUNAR_MOON_SIZE + gap),
			start_y + row * (LUNAR_MOON_SIZE + gap)
		)
		var crossed := preview_spend and index == total - 1
		var moon := TextureRect.new()
		moon.texture = LUNAR_MOON_TEXTURE
		moon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		moon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		moon.position = moon_pos
		moon.size = Vector2(LUNAR_MOON_SIZE, LUNAR_MOON_SIZE)
		moon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		moon.modulate = Color(1, 1, 1, 0.35) if crossed else Color.WHITE
		hands_layer.add_child(moon)
		if crossed:
			var slash := Line2D.new()
			slash.points = PackedVector2Array([
				moon_pos + Vector2(1, 1),
				moon_pos + Vector2(LUNAR_MOON_SIZE - 1, LUNAR_MOON_SIZE - 1),
			])
			slash.width = 1.5
			slash.default_color = Color(0.9, 0.3, 0.25, 0.95)
			slash.antialiased = true
			hands_layer.add_child(slash)


func _render_walls() -> void:
	_clear(walls_layer)
	if walls.is_empty():
		return
	var cell_px: float = app._board_cell_size()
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
	var cell_px: float = app._board_cell_size()
	for index in board_auras:
		if index < 0 or index >= board.size() or board[index] == null:
			continue
		var cell := Vector2i(index % board_size, int(index / float(board_size)))
		var shown: Vector2i = app.match_state._display_cell(cell)
		var cell_pos := BOARD_RECT.position + Vector2(shown.x * cell_px, shown.y * cell_px)
		_add_shield_icon(help_layer, cell_pos + Vector2(14, cell_px - 14))

	if not app.match_state._can_interact() or special_mode.is_empty():
		return
	for index in range(board.size()):
		var cell := Vector2i(index % board_size, int(index / float(board_size)))
		if not app.match_state._is_special_target_board_cell(cell):
			continue
		var shown: Vector2i = app.match_state._display_cell(cell)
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
	var cell_px: float = app._board_cell_size()
	for y in range(board_size):
		for x in range(board_size):
			var cell := Vector2i(x, y)
			var card = board[app.match_state._cell_index(cell)]
			if card == null or String(card.get("kind", "card")) != "tarot":
				continue
			var shown: Vector2i = app.match_state._display_cell(cell)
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
	button.pressed.connect(app._show_tarot_help.bind(tarot_id))


func _render_tarot_actions() -> void:
	_clear(tarot_actions_layer)
	var effect: String = app.match_state._tarot_effect()
	if app.match_state.tarot_pending.is_empty() or effect not in ["star", "sun"]:
		return
	if not app.match_state._can_choose_tarot():
		return
	var slot_size := _community_slot_size()
	var slot_gap := _community_slot_gap()
	for index in range(community_slots):
		if not app.match_state._is_tarot_slot_target(index):
			continue
		var slot_pos := Vector2(SLOT_X, SLOT_Y + index * (slot_size + slot_gap))
		var card_pos := slot_pos + Vector2(2, 2)
		var card_size := Vector2(slot_size - 4.0, slot_size - 4.0)
		if effect == "star":
			_add_moon_rank_buttons(card_pos, card_size, index)
		elif effect == "sun":
			var card = community[index]
			var current_suit := ""
			if card != null:
				current_suit = String(card.get("suit", ""))
			_add_sun_suit_buttons(card_pos, card_size, index, current_suit)


func _add_moon_rank_buttons(
	card_pos: Vector2,
	card_size: Vector2,
	slot_index: int
) -> void:
	var button_h := clampf(card_size.y * 0.27, 15.0, 20.0)
	var button_w := clampf((card_size.x - 6.0) * 0.5, 18.0, 30.0)
	var gap := 2.0
	var total_w := button_w * 2.0 + gap
	var start_x := card_pos.x + (card_size.x - total_w) * 0.5
	var button_y := card_pos.y + card_size.y - button_h - 3.0
	for delta_value in [-1, 1]:
		var delta := int(delta_value)
		var column := 0 if delta < 0 else 1
		var label_text := "−1" if delta < 0 else "+1"
		var adjust := _make_button(
			tarot_actions_layer,
			label_text,
			Vector2(start_x + column * (button_w + gap), button_y),
			Vector2(button_w, button_h)
		)
		adjust.add_theme_font_size_override("font_size", 9 if button_h >= 17.0 else 8)
		adjust.tooltip_text = (
			"Уменьшить номинал на 1" if delta < 0 else "Увеличить номинал на 1"
		)
		adjust.add_theme_color_override("font_color", Color(1.0, 0.96, 0.78))
		adjust.add_theme_stylebox_override(
			"normal",
			_style_box(Color(0.12, 0.07, 0.20, 0.96), Color(0.76, 0.55, 1.0, 0.95), 1, 5)
		)
		adjust.add_theme_stylebox_override(
			"hover",
			_style_box(Color(0.22, 0.12, 0.34, 1.0), GOLD, 2, 5)
		)
		adjust.pressed.connect(app._on_strength_adjust.bind(delta, "community", slot_index))


func _add_sun_suit_buttons(
	card_pos: Vector2,
	card_size: Vector2,
	slot_index: int,
	current_suit: String
) -> void:
	var suit_entries := [
		["h", "♥", "черви", Color(1.0, 0.52, 0.52)],
		["d", "♦", "бубны", Color(1.0, 0.62, 0.40)],
		["c", "♣", "крести", Color(0.88, 0.96, 1.0)],
		["s", "♠", "пики", Color(0.88, 0.96, 1.0)],
	]
	var available: Array = []
	for entry in suit_entries:
		if String(entry[0]) != current_suit:
			available.append(entry)
	if available.is_empty():
		return
	var gap := 1.5
	var margin := 2.0
	var button_w := (card_size.x - margin * 2.0 - gap * float(available.size() - 1)) / float(available.size())
	button_w = maxf(button_w, 10.0)
	var button_h := clampf(card_size.y * 0.27, 15.0, 20.0)
	var total_w := button_w * float(available.size()) + gap * float(available.size() - 1)
	var start_x := card_pos.x + (card_size.x - total_w) * 0.5
	var button_y := card_pos.y + card_size.y - button_h - 3.0
	for i in range(available.size()):
		var suit := String(available[i][0])
		var symbol := String(available[i][1])
		var suit_name := String(available[i][2])
		var color: Color = available[i][3]
		var suit_button := _make_button(
			tarot_actions_layer,
			symbol,
			Vector2(start_x + i * (button_w + gap), button_y),
			Vector2(button_w, button_h)
		)
		suit_button.add_theme_font_size_override("font_size", 12 if button_w >= 15.0 else 10)
		suit_button.add_theme_color_override("font_color", color)
		suit_button.add_theme_color_override("font_hover_color", Color(1.0, 0.98, 0.86))
		suit_button.tooltip_text = "Поменять масть на: %s" % suit_name
		suit_button.add_theme_stylebox_override(
			"normal",
			_style_box(Color(0.12, 0.07, 0.20, 0.96), Color(0.76, 0.55, 1.0, 0.95), 1, 5)
		)
		suit_button.add_theme_stylebox_override(
			"hover",
			_style_box(Color(0.22, 0.12, 0.34, 1.0), GOLD, 2, 5)
		)
		suit_button.pressed.connect(app._on_sun_card_suit_pressed.bind(slot_index, suit))


func _render_pieces() -> void:
	_clear(pieces_layer)
	if pieces_hidden:
		return

	for piece_id in pieces.keys():
		if move_effects.is_piece_animating(String(piece_id)):
			continue
		var is_cannon := String(piece_id).ends_with("_castle")
		var cell: Vector2i = pieces[piece_id]
		var cell_px: float = app._board_cell_size()
		var piece_size := Vector2(38, 38) if is_cannon else Vector2(30, 47)
		var center: Vector2 = app._board_cell_center(cell)
		var cell_top_left: Vector2 = center - Vector2(cell_px, cell_px) * 0.5
		var position: Vector2 = center - piece_size * 0.5 + Vector2(0, -2)
		var cannon_rotation := 0.0
		if is_cannon and match_cannon_range == 2:
			var direction_key := String(castle_directions.get(piece_id, "ne"))
			var direction: Vector2 = app._display_direction_vector(direction_key)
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
		var special_target: bool = (
			not special_mode.is_empty()
			and app.match_state._is_special_target_board_cell(cell)
		)
		hitbox.mouse_default_cursor_shape = (
			Control.CURSOR_POINTING_HAND
			if special_target or _can_select(piece_id)
			else Control.CURSOR_ARROW
		)
		if not tarot_pending.is_empty() or debug_tarot_mode:
			hitbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hitbox.pressed.connect(app._on_piece_pressed.bind(piece_id))

	var selected_castle := my_side + "_castle"
	if (
		app.match_state._can_interact()
		and match_cannon_range == 2
		and selected_piece_id == selected_castle
		and pieces.has(selected_castle)
	):
		_draw_rotate_controls(selected_castle)


func _draw_rotate_controls(castle_id: String) -> void:
	_clear(rotate_layer)
	var cell: Vector2i = pieces[castle_id]
	var center: Vector2 = app._board_cell_center(cell)
	var direction_key := String(castle_directions.get(castle_id, "ne"))
	var direction: Vector2 = app._display_direction_vector(direction_key)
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
	rotate_layer.add_child(holder)

	var button := Button.new()
	button.position = Vector2.ZERO
	button.size = Vector2(20, 20)
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.tooltip_text = tooltip
	button.add_theme_stylebox_override("normal", _style_box(Color(0.025, 0.07, 0.05, 0.58), Color(0.55, 0.48, 0.28, 0.55), 1, 10))
	button.add_theme_stylebox_override("hover", _style_box(Color(0.08, 0.20, 0.13, 0.88), GOLD, 1, 10))
	button.add_theme_stylebox_override("pressed", _style_box(Color(0.04, 0.11, 0.072, 0.92), Color(0.80, 0.68, 0.34), 1, 10))
	button.pressed.connect(app._rotate_castle.bind(step))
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
	return app.match_state._can_interact() and my_side != "" and piece_id.begins_with(my_side + "_")


func _update_status() -> void:
	_update_hearts()
	_update_player_labels()

	if replay_mode:
		draw_confirm_button.visible = false
		combinations_button.visible = phase != "draw"
		if phase == "draw":
			turn_label.text = "ВЫБОР КАРТ"
			turn_label.add_theme_color_override("font_color", GOLD)
			hint_label.text = "Повтор: выбор карт · шаг %d из %d · выбрано %d / 2" % [
				replay_index,
				maxi(0, replay_states.size() - 1),
				app.match_state._draw_selection_for(my_side).size(),
			]
			table_label.text = "Таймер выбора: %s" % _format_clock(draw_remaining)
		else:
			turn_label.text = "ПРОСМОТР" if bool(app.match_state.spectating) else "ПОВТОР"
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
			table_label.text = "Стол (общие карты): %d / %d" % [filled_replay, community_slots]
		deck_button.text = "Колода: %d" % deck_count
		discard_button.text = "Сброс: %d" % discard_count
		collect_button.visible = false
		special_random_button.visible = false
		special_cancel_button.visible = false
		action_button.visible = false
		debug_tarot_button.visible = false
		hide_pieces_button.visible = phase != "draw"
		return

	draw_confirm_button.visible = false
	combinations_button.visible = true
	hide_pieces_button.visible = true
	collect_button.visible = true
	special_cancel_button.visible = false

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
					elif game_reason == "stalemate" or game_reason == "no_moves":
						hint_label.text = "Пат: ни один из игроков не может сделать ход."
					elif game_reason == "threefold_repetition":
						hint_label.text = "Ничья: троекратное повторение позиции."
					elif game_reason == "fifty_moves":
						hint_label.text = "Ничья: 50 ходов без взятия или применения карт."
					elif game_reason.begins_with("emperor_"):
						hint_label.text = "Мини-игра The Emperor решила исход партии."
					else:
						hint_label.text = "Комбинации обоих игроков равны."
				else:
					hint_label.text = "Победная комбинация: " + String(result.get("winner_name", "")) + "."
			elif phase == "draw":
				turn_label.text = "ВЫБОР КАРТ"
				turn_label.add_theme_color_override("font_color", GOLD)
				if pending_action:
					hint_label.text = "Подтверждаем выбор..."
				elif draw_confirmed:
					hint_label.text = "Выбор подтверждён. Ожидаем соперника."
				elif draw_selected.size() == 2:
					hint_label.text = "Нажмите галочку, чтобы подтвердить выбор, или снимите выбор карты."
				else:
					hint_label.text = "Выберите две карты из своего списка (выбрано %d / 2)." % draw_selected.size()
				table_label.text = "Таймер выбора: %s" % _format_clock(draw_remaining)
				deck_button.text = "Колода: %d" % deck_count
				discard_button.text = "Сброс: %d" % discard_count
				collect_button.visible = false
				special_random_button.visible = false
				special_cancel_button.visible = false
				action_button.visible = false
				debug_tarot_button.visible = false
				hide_pieces_button.visible = false
				combinations_button.visible = false
				draw_confirm_button.visible = true
				draw_confirm_button.disabled = not app.match_state._can_confirm_draw()
				return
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
				elif not app.match_state.world_hidden.is_empty():
					var world_side := String(app.match_state.world_hidden.get("side", ""))
					var world_remaining := int(app.match_state.world_hidden.get("remaining", 0))
					if world_side == my_side:
						hint_label.text = "The World: осталось ходов подряд: %d." % world_remaining
					else:
						hint_label.text = "Соперник применяет The World..."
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
					elif not app.match_state._has_any_action(my_side):
						hint_label.text = "Нет доступных ходов — пат."
					elif not app.match_state._player_has_pieces(opponent_side):
						hint_label.text = "Соперник потерял фигуры. Заполните 5 карт."
					else:
						hint_label.text = "Выберите фигуру/пушку или карту."

	var filled := 0
	for card in community:
		if card != null:
			filled += 1
	table_label.text = "Стол (общие карты): %d / %d" % [filled, community_slots]
	deck_button.text = "Колода: %d" % deck_count
	discard_button.text = "Сброс: %d" % discard_count

	var king_card = app.match_state._card_under_piece(my_side + "_king")
	var tarot_ready := king_card != null and String(king_card.get("kind", "card")) == "tarot"
	var hand_special := special_from_hand and not special_mode.is_empty()
	collect_button.visible = not hand_special
	collect_button.text = (
		"ОТМЕНА"
		if not special_mode.is_empty()
		else ("ПРИМЕНИТЬ ТАРО" if tarot_ready else "ВЗЯТЬ КАРТУ")
	)
	collect_button.disabled = (
		not app.match_state._can_interact()
		or (special_mode.is_empty() and not app.match_state._can_collect_for(my_side))
	)
	special_cancel_button.visible = hand_special and app.match_state._can_interact()
	if special_mode == "eliminate":
		special_random_button.position = Vector2(190, 468) if hand_special else Vector2(190, 506)
	else:
		special_random_button.position = Vector2(190, 506)
	special_random_button.visible = (
		special_mode == "eliminate"
		and app.match_state._can_interact()
		and app.match_state._has_random_field_targets()
	)
	action_button.text = (
		"Сдаться (Выйти из игры)"
		if network_state == "playing" and not game_over
		else "НОВАЯ ИГРА"
	)
	action_button.visible = network_state == "playing" and not game_over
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
	if phase == "draw":
		own_hand_label.text = "ВАШ ВЫБОР"
		opponent_info_label.text = "ВЫБОР СОПЕРНИКА"
		own_hand_label.add_theme_color_override("font_color", PLAYER_COLORS[my_side])
		opponent_info_label.add_theme_color_override("font_color", PLAYER_COLORS.get(opponent_side, TEXT_DIM))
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
	match app.match_state._tarot_effect():
		"chariot":
			return "Таро: выберите свободную клетку."
		"star":
			return "The Star: нажмите −1 или +1 на карте в столе."
		"moon":
			return "The Moon: выберите карту на поле без щита."
		"judgement":
			return "Judgement: выберите активную постоянную карту слева."
		"wheel":
			if tarot_wheel_index < 0:
				return "Wheel of Fortune: выберите подсвеченную карту в руке."
			return "Wheel of Fortune: выберите подсвеченную карту на поле."
		"sun":
			return "The Sun: выберите новую масть на карте в столе."
		"devil":
			return "Таро: выберите масть и номинал."
		"tower":
			if tarot_tower_point.x < 0:
				return "The Tower: выберите точку между клетками."
			return "The Tower: поверните стенку и нажмите галочку."
		"hanged_man":
			if tarot_tower_point.x < 0:
				return "The Hanged Man: выберите точку между клетками."
			return "The Hanged Man: нажмите галочку, чтобы оградить область 2×2."
		_:
			return "Выберите цель для эффекта таро."


func _movement_hint(piece_id: String) -> String:	match app.match_state._movement_mode(piece_id):
		"knight":
			return "Валет: ход коня."
		"bishop":
			return "Король: ход слона."
		"rook":
			return "Туз: ход ладьи."
		"queen":
			return "Дама: ход ферзя."
		_:
			return "Соседняя клетка."


func _update_hearts() -> void:
	if phase == "draw":
		for icon in [opponent_king_icon, opponent_castle_icon, own_king_icon, own_castle_icon]:
			if icon != null:
				icon.visible = false
		for hearts_label in [
			opponent_king_hearts_label,
			opponent_castle_hearts_label,
			own_king_hearts_label,
			own_castle_hearts_label,
		]:
			if hearts_label != null:
				hearts_label.text = ""
		_update_clock_labels()
		return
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


func _resolved_extra_clock() -> Dictionary:
	if not extra_clock.is_empty():
		return extra_clock
	if phase == "draw":
		return {
			"kind": "draw",
			"remaining": float(draw_remaining),
			"side": "both",
			"active": true,
		}
	return {}


func _update_clock_labels() -> void:
	if own_clock_label == null or opponent_clock_label == null:
		return
	var draw_phase := phase == "draw"
	own_clock_label.visible = true
	opponent_clock_label.visible = true
	if my_side.is_empty():
		_last_tick_second = -1
		own_clock_label.text = ""
		opponent_clock_label.text = ""
		_set_extra_clock_ui(false, false, 0.0)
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

	var extra := _resolved_extra_clock()
	var own_extra := false
	var opponent_extra := false
	var extra_remaining := 0.0
	if not extra.is_empty() and bool(extra.get("active", true)):
		extra_remaining = maxf(0.0, float(extra.get("remaining", 0.0)))
		var extra_side := String(extra.get("side", ""))
		var kind := String(extra.get("kind", ""))
		if kind == "draw" or extra_side == "both":
			own_extra = true
			opponent_extra = true
		elif extra_side == my_side:
			own_extra = true
		elif extra_side == opponent_side:
			opponent_extra = true
	_set_extra_clock_ui(own_extra, opponent_extra, extra_remaining)
	if draw_phase and table_label != null:
		table_label.text = "Таймер выбора: %s" % _format_clock(draw_remaining)
	_maybe_play_clock_tick()


func _set_extra_clock_ui(own_extra: bool, opponent_extra: bool, remaining: float) -> void:
	if own_extra_clock_label == null or opponent_extra_clock_label == null:
		return
	own_extra_clock_label.visible = own_extra
	opponent_extra_clock_label.visible = opponent_extra
	if own_pause_icon != null:
		own_pause_icon.visible = own_extra
	if opponent_pause_icon != null:
		opponent_pause_icon.visible = opponent_extra
	if own_extra:
		own_extra_clock_label.text = _format_clock(remaining)
	if opponent_extra:
		opponent_extra_clock_label.text = _format_clock(remaining)


func _maybe_play_clock_tick() -> void:
	if game_over or replay_mode or network_state != "playing" or app.match_state.reconnecting:
		_last_tick_second = -1
		return
	var remaining := 0.0
	if phase == "draw":
		remaining = float(draw_remaining)
	else:
		var extra := _resolved_extra_clock()
		if not extra.is_empty() and bool(extra.get("active", true)):
			var extra_side := String(extra.get("side", ""))
			if extra_side == "both" or extra_side == my_side:
				remaining = float(extra.get("remaining", 0.0))
			else:
				_last_tick_second = -1
				return
		else:
			remaining = float(clock_remaining.get(my_side, 0.0))
	if remaining <= 0.0 or remaining > 10.0:
		_last_tick_second = -1
		return
	var second := ceili(remaining)
	if second == _last_tick_second:
		return
	_last_tick_second = second
	move_effects.play_clock_tick()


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



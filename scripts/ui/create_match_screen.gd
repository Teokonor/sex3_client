class_name CreateMatchScreen
extends OverlayBase

const PANEL_BORDER := UiTheme.PANEL_BORDER
const TEXT_MAIN := UiTheme.TEXT_MAIN
const TEXT_DIM := UiTheme.TEXT_DIM
const GOLD := UiTheme.GOLD

var overlay_layer: Control
var refill_mode_buttons := {}
var refill_delay_slider: HSlider
var refill_delay_label: Label
var damage_mode_buttons := {}
var board_size_buttons := {}
var community_slots_buttons := {}
var cannon_range_buttons := {}
var tarot_buttons := {}
var eliminate_count_buttons := {}
var protect_count_buttons := {}
var king_hp_buttons := {}
var castle_hp_buttons := {}


func _build() -> void:
	overlay_layer = self
	_draw_create_match_overlay()


func _on_refill_delay_changed(value: float) -> void:
	app.settings_store.refill_delay_choice = clampi(int(value), 1, 10)
	app.settings_store.game_settings["refill_delay"] = app.settings_store.refill_delay_choice
	if refill_delay_label != null:
		refill_delay_label.text = "Задержка: %d" % app.settings_store.refill_delay_choice
	app.settings_store.save_game()


func _label(
	parent: Node,
	text_value: String,
	position: Vector2,
	label_size: Vector2,
	font_size: int,
	color: Color,
	alignment := HORIZONTAL_ALIGNMENT_LEFT
) -> Label:
	return UiFactory.label(
		parent, text_value, position, label_size, font_size, color, alignment
	)


func _make_button(
	parent: Control,
	text_value: String,
	position: Vector2,
	button_size: Vector2
) -> Button:
	return UiFactory.make_button(parent, text_value, position, button_size)


func _style_choice_buttons(buttons: Dictionary, selected) -> void:
	UiFactory.style_choice_buttons(buttons, selected, UiTheme.GOLD)


func _style_box(
	bg: Color,
	border: Color,
	border_width: int,
	radius: int
) -> StyleBoxFlat:
	return UiFactory.style_box(bg, border, border_width, radius)


func _toggle_manual_settings() -> void:
	app.show_manual_settings = not app.show_manual_settings
	app._render()


func _probs_match(values: Array[int], expected: Array) -> bool:
	if values.size() != expected.size():
		return false
	for i in range(values.size()):
		if int(values[i]) != int(expected[i]):
			return false
	return true


func _set_preset_clock() -> void:
	app.settings_store.clock_start_minutes = 3
	app.settings_store.clock_increment = 10
	app.settings_store.clock_control_enabled = false
	app.settings_store.clock_control_move = 40
	app.settings_store.clock_control_bonus = 400


func _save_create_choices() -> void:
	app.settings_store.game_settings["refill_mode"] = app.settings_store.refill_mode
	app.settings_store.game_settings["refill_delay"] = app.settings_store.refill_delay_choice
	app.settings_store.game_settings["damage_mode"] = app.settings_store.damage_mode
	app.settings_store.game_settings["board_size"] = app.settings_store.board_size_choice
	app.settings_store.game_settings["community_slots"] = app.settings_store.community_slots_choice
	app.settings_store.game_settings["cannon_range"] = app.settings_store.cannon_range_choice
	app.settings_store.game_settings["tarot_enabled"] = app.settings_store.tarot_enabled
	app.settings_store.game_settings["tarot_probabilities"] = app.settings_store.tarot_probabilities
	app.settings_store.game_settings["tarot_refill_probabilities"] = app.settings_store.tarot_refill_probabilities
	app.settings_store.game_settings["tarot_spawn_mode"] = app.settings_store.tarot_spawn_mode
	app.settings_store.game_settings["tarot_cell_probability"] = app.settings_store.tarot_cell_probability
	app.settings_store.game_settings["clock_start_minutes"] = app.settings_store.clock_start_minutes
	app.settings_store.game_settings["clock_increment"] = app.settings_store.clock_increment
	app.settings_store.game_settings["clock_control_enabled"] = app.settings_store.clock_control_enabled
	app.settings_store.game_settings["clock_control_move"] = app.settings_store.clock_control_move
	app.settings_store.game_settings["clock_control_bonus"] = app.settings_store.clock_control_bonus
	app.settings_store.game_settings["eliminate_count"] = app.settings_store.eliminate_count_choice
	app.settings_store.game_settings["protect_count"] = app.settings_store.protect_count_choice
	app.settings_store.game_settings["king_hp"] = app.settings_store.king_hp_choice
	app.settings_store.game_settings["castle_hp"] = app.settings_store.castle_hp_choice


func _apply_create_preset(mode: String) -> void:
	if mode != "standard" and mode != "advanced" and mode != "fun":
		return
	app.settings_store.damage_mode = "action"
	app.settings_store.tarot_enabled = true
	app.settings_store.castle_hp_choice = -1
	app.settings_store.eliminate_count_choice = 8
	app.settings_store.protect_count_choice = 8
	app.settings_store.cannon_range_choice = 2
	app.settings_store.tarot_spawn_mode = "count"
	app.settings_store.tarot_cell_probability = 30
	_set_preset_clock()
	if mode == "standard":
		app.settings_store.board_size_choice = 5
		app.settings_store.community_slots_choice = 5
		app.settings_store.refill_mode = "after_three"
		app.settings_store.refill_delay_choice = 1
		app.settings_store.king_hp_choice = 2
		app.settings_store.tarot_probabilities = [30, 10, 3, 0, 0]
		app.settings_store.tarot_refill_probabilities = [30, 10, 3, 0, 0]
	elif mode == "advanced":
		app.settings_store.board_size_choice = 6
		app.settings_store.community_slots_choice = 6
		app.settings_store.refill_mode = "immediate"
		app.settings_store.refill_delay_choice = 3
		app.settings_store.king_hp_choice = 2
		app.settings_store.tarot_probabilities = [70, 20, 6, 3, 1]
		app.settings_store.tarot_refill_probabilities = [70, 20, 6, 3, 1]
	else:
		app.settings_store.board_size_choice = 5
		app.settings_store.community_slots_choice = 5
		app.settings_store.refill_mode = "immediate"
		app.settings_store.refill_delay_choice = 2
		app.settings_store.king_hp_choice = 2
		app.settings_store.castle_hp_choice = 2
		app.settings_store.tarot_spawn_mode = "per_cell"
		app.settings_store.tarot_cell_probability = 23
		app.settings_store.tarot_probabilities = [30, 19, 16, 8, 1]
		app.settings_store.tarot_refill_probabilities = [30, 19, 16, 8, 1]
	_save_create_choices()
	app.settings_store.save_game()
	app._render()


func _current_create_preset() -> String:
	var common_ok: bool = (
		app.settings_store.damage_mode == "action"
		and app.settings_store.tarot_enabled
		and app.settings_store.eliminate_count_choice == 8
		and app.settings_store.protect_count_choice == 8
		and app.settings_store.clock_start_minutes == 3
		and app.settings_store.clock_increment == 10
		and not app.settings_store.clock_control_enabled
	)
	if not common_ok:
		return ""
	if (
		app.settings_store.castle_hp_choice == -1
		and app.settings_store.tarot_spawn_mode == "count"
		and app.settings_store.board_size_choice == 5
		and app.settings_store.cannon_range_choice == 2
		and app.settings_store.refill_mode == "after_three"
		and app.settings_store.king_hp_choice == 2
		and app.settings_store.community_slots_choice == 5
		and _probs_match(app.settings_store.tarot_probabilities, [30, 10, 3, 0, 0])
		and _probs_match(app.settings_store.tarot_refill_probabilities, [30, 10, 3, 0, 0])
	):
		return "standard"
	if (
		app.settings_store.castle_hp_choice == -1
		and app.settings_store.tarot_spawn_mode == "count"
		and app.settings_store.board_size_choice == 6
		and app.settings_store.cannon_range_choice == 2
		and app.settings_store.refill_mode == "immediate"
		and app.settings_store.refill_delay_choice == 3
		and app.settings_store.king_hp_choice == 2
		and app.settings_store.community_slots_choice == 6
		and _probs_match(app.settings_store.tarot_probabilities, [70, 20, 6, 3, 1])
		and _probs_match(app.settings_store.tarot_refill_probabilities, [70, 20, 6, 3, 1])
	):
		return "advanced"
	if (
		app.settings_store.castle_hp_choice == 2
		and app.settings_store.tarot_spawn_mode == "per_cell"
		and app.settings_store.tarot_cell_probability == 23
		and app.settings_store.board_size_choice == 5
		and app.settings_store.cannon_range_choice == 2
		and app.settings_store.refill_mode == "immediate"
		and app.settings_store.refill_delay_choice == 2
		and app.settings_store.king_hp_choice == 2
		and app.settings_store.community_slots_choice == 5
	):
		return "fun"
	return ""


func _create_summary_text() -> String:
	var refill := "после ухода"
	if app.settings_store.refill_mode == "after_three":
		refill = "после 3 общих карт"
	else:
		refill += ", задержка %d" % app.settings_store.refill_delay_choice
	var king_hp := "∞" if app.settings_store.king_hp_choice == -1 else str(app.settings_store.king_hp_choice)
	var castle_hp := "∞" if app.settings_store.castle_hp_choice == -1 else str(app.settings_store.castle_hp_choice)
	var probs := "%d/%d/%d/%d/%d" % [
		app.settings_store.tarot_probabilities[0],
		app.settings_store.tarot_probabilities[1],
		app.settings_store.tarot_probabilities[2],
		app.settings_store.tarot_probabilities[3],
		app.settings_store.tarot_probabilities[4],
	]
	if app.settings_store.tarot_spawn_mode == "per_cell":
		probs = "%d%% на клетку" % app.settings_store.tarot_cell_probability
	var timer := "%d+%d" % [app.settings_store.clock_start_minutes, app.settings_store.clock_increment]
	if app.settings_store.clock_control_enabled:
		timer += " + контроль на %d-м" % app.settings_store.clock_control_move
	return "Поле %d×%d · пушка %d×%d · фигура %s HP · пушка %s HP · стол %d · %s · таро %s · таймер %s" % [
		app.settings_store.board_size_choice,
		app.settings_store.board_size_choice,
		app.settings_store.cannon_range_choice,
		app.settings_store.cannon_range_choice,
		king_hp,
		castle_hp,
		app.settings_store.community_slots_choice,
		refill,
		probs,
		timer,
	]


func _draw_create_match_overlay() -> void:
	var manual: bool = app.show_manual_settings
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
	immediate_button.pressed.connect(app._select_refill_mode.bind("immediate"))
	refill_mode_buttons["immediate"] = immediate_button
	var after_three_button := _make_button(settings_root, "ПОСЛЕ 3 ОБЩИХ КАРТ", Vector2(254, 72), Vector2(220, 28))
	after_three_button.add_theme_font_size_override("font_size", 10)
	after_three_button.pressed.connect(app._select_refill_mode.bind("after_three"))
	refill_mode_buttons["after_three"] = after_three_button
	_style_choice_buttons(refill_mode_buttons, app.settings_store.refill_mode)
	if app.settings_store.refill_mode == "immediate":
		refill_delay_label = _label(
			settings_root,
			"Задержка: %d" % app.settings_store.refill_delay_choice,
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
		refill_delay_slider.value = app.settings_store.refill_delay_choice
		refill_delay_slider.mouse_filter = Control.MOUSE_FILTER_STOP
		refill_delay_slider.value_changed.connect(_on_refill_delay_changed)
		settings_root.add_child(refill_delay_slider)
		refill_delay_label.text = "Задержка: %d" % app.settings_store.refill_delay_choice
	else:
		refill_delay_slider = null
		refill_delay_label = null
		_label(settings_root, "При третьей общей карте заполняются все пустые клетки без фигур и пушек.", Vector2(24, 104), Vector2(450, 16), 9, TEXT_DIM)

	_label(settings_root, "НАНЕСЕНИЕ УРОНА", Vector2(24, 126), Vector2(450, 18), 12, TEXT_MAIN)
	damage_mode_buttons = {}
	var move_damage_button := _make_button(settings_root, "ВХОД В ЗОНУ", Vector2(24, 146), Vector2(144, 28))
	move_damage_button.add_theme_font_size_override("font_size", 9)
	move_damage_button.pressed.connect(app._select_damage_mode.bind("move"))
	damage_mode_buttons["move"] = move_damage_button
	var action_damage_button := _make_button(settings_root, "ДЕЙСТВИЕ С КАРТОЙ", Vector2(176, 146), Vector2(144, 28))
	action_damage_button.add_theme_font_size_override("font_size", 9)
	action_damage_button.pressed.connect(app._select_damage_mode.bind("action"))
	damage_mode_buttons["action"] = action_damage_button
	var both_damage_button := _make_button(settings_root, "ОБА ВАРИАНТА", Vector2(328, 146), Vector2(144, 28))
	both_damage_button.add_theme_font_size_override("font_size", 9)
	both_damage_button.pressed.connect(app._select_damage_mode.bind("both"))
	damage_mode_buttons["both"] = both_damage_button
	_style_choice_buttons(damage_mode_buttons, app.settings_store.damage_mode)
	var damage_text := "Урон только при входе на клетку, защищённую чужой пушкой."
	if app.settings_store.damage_mode == "action":
		damage_text = "Урон только при действии с картой на защищённой клетке. Ходить можно свободно."
	elif app.settings_store.damage_mode == "both":
		damage_text = "Урон и при входе на защищённую клетку, и при действии с картой на ней."
	_label(settings_root, damage_text, Vector2(24, 178), Vector2(450, 16), 9, TEXT_DIM)

	_label(settings_root, "КАРТЫ ТАРО", Vector2(24, 198), Vector2(450, 18), 12, TEXT_MAIN)
	tarot_buttons = {}
	var tarot_yes := _make_button(settings_root, "ИСПОЛЬЗОВАТЬ", Vector2(24, 218), Vector2(220, 28))
	tarot_yes.add_theme_font_size_override("font_size", 10)
	tarot_yes.pressed.connect(app._select_tarot.bind(true))
	tarot_buttons[true] = tarot_yes
	var tarot_no := _make_button(settings_root, "БЕЗ ТАРО", Vector2(254, 218), Vector2(220, 28))
	tarot_no.add_theme_font_size_override("font_size", 10)
	tarot_no.pressed.connect(app._select_tarot.bind(false))
	tarot_buttons[false] = tarot_no
	_style_choice_buttons(tarot_buttons, app.settings_store.tarot_enabled)
	_label(settings_root, "Если выключено, таро не замешиваются и не появляются на поле.", Vector2(24, 250), Vector2(450, 16), 9, TEXT_DIM)

	_label(settings_root, "РАЗМЕР ПОЛЯ", Vector2(24, 270), Vector2(450, 18), 12, TEXT_MAIN)
	board_size_buttons = {}
	for value in [5, 6, 7]:
		var idx := board_size_buttons.size()
		var button := _make_button(settings_root, "%d×%d" % [value, value], Vector2(24 + idx * 108, 290), Vector2(100, 28))
		button.add_theme_font_size_override("font_size", 10)
		button.pressed.connect(app._select_board_size.bind(value))
		board_size_buttons[value] = button
	_style_choice_buttons(board_size_buttons, app.settings_store.board_size_choice)
	_label(settings_root, "Фигуры и пушки всегда стартуют на расстоянии 1 от углов.", Vector2(24, 322), Vector2(450, 16), 9, TEXT_DIM)

	_label(settings_root, "ДАЛЬНОСТЬ ПУШКИ", Vector2(24, 342), Vector2(450, 18), 12, TEXT_MAIN)
	cannon_range_buttons = {}
	for value in [2, 3]:
		var idx := cannon_range_buttons.size()
		var button := _make_button(settings_root, "%d×%d" % [value, value], Vector2(24 + idx * 108, 362), Vector2(100, 28))
		button.add_theme_font_size_override("font_size", 10)
		button.pressed.connect(app._select_cannon_range.bind(value))
		cannon_range_buttons[value] = button
	_style_choice_buttons(cannon_range_buttons, app.settings_store.cannon_range_choice)
	_label(settings_root, "Пушка контролирует квадрат %d×%d и стоит в его углу." % [app.settings_store.cannon_range_choice, app.settings_store.cannon_range_choice], Vector2(24, 394), Vector2(450, 16), 9, TEXT_DIM)

	# Правая колонка.
	_label(settings_root, "ЗДОРОВЬЕ", Vector2(500, 52), Vector2(456, 18), 12, TEXT_MAIN)
	_label(settings_root, "ФИГУРА", Vector2(500, 74), Vector2(100, 16), 10, TEXT_MAIN)
	king_hp_buttons = {}
	for value in [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, -1]:
		var idx := king_hp_buttons.size()
		var caption := "∞" if value == -1 else str(value)
		var button := _make_button(settings_root, caption, Vector2(506 + idx * 39, 94), Vector2(36, 24))
		button.add_theme_font_size_override("font_size", 8)
		button.pressed.connect(app._select_king_hp.bind(value))
		king_hp_buttons[value] = button
	_style_choice_buttons(king_hp_buttons, app.settings_store.king_hp_choice)

	_label(settings_root, "ПУШКА", Vector2(500, 128), Vector2(100, 16), 10, TEXT_MAIN)
	castle_hp_buttons = {}
	for value in [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, -1]:
		var idx := castle_hp_buttons.size()
		var caption := "∞" if value == -1 else str(value)
		var button := _make_button(settings_root, caption, Vector2(506 + idx * 39, 148), Vector2(36, 24))
		button.add_theme_font_size_override("font_size", 8)
		button.pressed.connect(app._select_castle_hp.bind(value))
		castle_hp_buttons[value] = button
	_style_choice_buttons(castle_hp_buttons, app.settings_store.castle_hp_choice)
	_label(settings_root, "Пушка, став фигурой, сохраняет текущее здоровье (не выше максимума фигуры).", Vector2(500, 182), Vector2(456, 16), 9, TEXT_DIM)

	_label(settings_root, "ОСОБЫЕ КАРТЫ В КОЛОДЕ", Vector2(500, 210), Vector2(456, 18), 12, TEXT_MAIN)
	_label(settings_root, "ЛИКВИДАЦИИ", Vector2(500, 232), Vector2(120, 16), 10, TEXT_MAIN)
	eliminate_count_buttons = {}
	for value in range(16):
		var button := _make_button(settings_root, str(value), Vector2(506 + value * 26, 252), Vector2(24, 24))
		button.add_theme_font_size_override("font_size", 8)
		button.pressed.connect(app._select_eliminate_count.bind(value))
		eliminate_count_buttons[value] = button
	_style_choice_buttons(eliminate_count_buttons, app.settings_store.eliminate_count_choice)

	_label(settings_root, "ЗАЩИТЫ", Vector2(500, 286), Vector2(120, 16), 10, TEXT_MAIN)
	protect_count_buttons = {}
	for value in range(16):
		var button := _make_button(settings_root, str(value), Vector2(506 + value * 26, 306), Vector2(24, 24))
		button.add_theme_font_size_override("font_size", 8)
		button.pressed.connect(app._select_protect_count.bind(value))
		protect_count_buttons[value] = button
	_style_choice_buttons(protect_count_buttons, app.settings_store.protect_count_choice)
	_label(settings_root, "Сумма ликвидаций и защит влияет на достаточность основной колоды.", Vector2(500, 340), Vector2(456, 16), 9, TEXT_DIM)

	_label(settings_root, "РАЗМЕР СТОЛА", Vector2(500, 358), Vector2(200, 16), 10, TEXT_MAIN)
	community_slots_buttons = {}
	for value in [5, 6, 7]:
		var idx := community_slots_buttons.size()
		var button := _make_button(settings_root, str(value), Vector2(500 + idx * 70, 376), Vector2(62, 26))
		button.add_theme_font_size_override("font_size", 10)
		button.pressed.connect(app._select_community_slots.bind(value))
		community_slots_buttons[value] = button
	_style_choice_buttons(community_slots_buttons, app.settings_store.community_slots_choice)

	var timer_button := _make_button(settings_root, "ТАЙМЕР", Vector2(500, 410), Vector2(220, 28))
	timer_button.add_theme_font_size_override("font_size", 10)
	timer_button.pressed.connect(app._open_timer_panel)
	var probs_button := _make_button(settings_root, "ВЕРОЯТНОСТИ ТАРО", Vector2(730, 410), Vector2(220, 28))
	probs_button.add_theme_font_size_override("font_size", 10)
	probs_button.pressed.connect(app._open_tarot_prob_panel)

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

	var settings_error: String = app.settings_store.settings_error()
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
	_label(panel, "Основная колода: %d карт. Требуется: %d." % [app.settings_store.main_deck_count(), app.settings_store.required_main_deck_count()], Vector2(24, deck_y), Vector2(932, 16), 9, TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)

	var cancel_button := _make_button(panel, "ОТМЕНА", Vector2(250, buttons_y), Vector2(220, 36))
	cancel_button.pressed.connect(app._on_cancel_create_pressed)
	var create_button := _make_button(panel, "СОЗДАТЬ И ЖДАТЬ", Vector2(510, buttons_y), Vector2(220, 36))
	create_button.add_theme_font_size_override("font_size", 13)
	create_button.disabled = not settings_error.is_empty()
	create_button.pressed.connect(app._confirm_create_match)



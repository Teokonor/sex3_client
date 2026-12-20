class_name ArchiveSettingsScreen
extends OverlayBase

const PANEL_BORDER := UiTheme.PANEL_BORDER
const TEXT_MAIN := UiTheme.TEXT_MAIN
const TEXT_DIM := UiTheme.TEXT_DIM
const GOLD := UiTheme.GOLD

var damage_mode_buttons := {}
var tarot_buttons := {}
var board_size_buttons := {}
var cannon_range_buttons := {}
var king_hp_buttons := {}
var castle_hp_buttons := {}
var community_slots_buttons := {}


func _build() -> void:
	add_backdrop(0.86)
	var panel := add_panel(Vector2(202, 18), Vector2(600, 540))

	label(
		panel,
		"АРХИВНЫЕ НАСТРОЙКИ",
		Vector2(0, 8),
		Vector2(600, 28),
		22,
		GOLD,
		HORIZONTAL_ALIGNMENT_CENTER
	)
	label(
		panel,
		"Скрытые параметры партии. Они сохраняются и применяются при создании матча.",
		Vector2(28, 36),
		Vector2(544, 16),
		9,
		TEXT_DIM,
		HORIZONTAL_ALIGNMENT_CENTER
	)

	label(panel, "НАНЕСЕНИЕ УРОНА", Vector2(28, 60), Vector2(544, 18), 12, TEXT_MAIN)
	damage_mode_buttons = {}
	var move_button := _choice_button(panel, "ВХОД В ЗОНУ", Vector2(28, 80), Vector2(176, 26))
	move_button.pressed.connect(app._select_damage_mode.bind("move"))
	damage_mode_buttons["move"] = move_button
	var action_button := _choice_button(panel, "ДЕЙСТВИЕ С КАРТОЙ", Vector2(212, 80), Vector2(176, 26))
	action_button.pressed.connect(app._select_damage_mode.bind("action"))
	damage_mode_buttons["action"] = action_button
	var both_button := _choice_button(panel, "ОБА ВАРИАНТА", Vector2(396, 80), Vector2(176, 26))
	both_button.pressed.connect(app._select_damage_mode.bind("both"))
	damage_mode_buttons["both"] = both_button
	UiFactory.style_choice_buttons(damage_mode_buttons, app.settings_store.damage_mode, GOLD)
	var damage_text := "Урон при входе на клетку, защищённую чужой пушкой."
	if app.settings_store.damage_mode == "action":
		damage_text = "Урон только при действии с картой на защищённой клетке. Ходить можно свободно."
	elif app.settings_store.damage_mode == "both":
		damage_text = "Урон и при входе на защищённую клетку, и при действии с картой на ней."
	label(panel, damage_text, Vector2(28, 110), Vector2(544, 16), 9, TEXT_DIM)

	label(panel, "КАРТЫ ТАРО", Vector2(28, 132), Vector2(544, 18), 12, TEXT_MAIN)
	tarot_buttons = {}
	var tarot_yes := _choice_button(panel, "ИСПОЛЬЗОВАТЬ", Vector2(28, 152), Vector2(268, 26))
	tarot_yes.pressed.connect(app._select_tarot.bind(true))
	tarot_buttons[true] = tarot_yes
	var tarot_no := _choice_button(panel, "БЕЗ ТАРО", Vector2(304, 152), Vector2(268, 26))
	tarot_no.pressed.connect(app._select_tarot.bind(false))
	tarot_buttons[false] = tarot_no
	UiFactory.style_choice_buttons(tarot_buttons, app.settings_store.tarot_enabled, GOLD)
	label(
		panel,
		"Если выключено, таро не замешиваются и не появляются на поле.",
		Vector2(28, 180),
		Vector2(544, 16),
		9,
		TEXT_DIM
	)

	label(panel, "РАЗМЕР ПОЛЯ", Vector2(28, 204), Vector2(544, 18), 12, TEXT_MAIN)
	board_size_buttons = {}
	for value in [5, 6, 7]:
		var idx := board_size_buttons.size()
		var board_button := _choice_button(
			panel,
			"%d×%d" % [value, value],
			Vector2(28 + idx * 184, 224),
			Vector2(176, 26)
		)
		board_button.pressed.connect(app._select_board_size.bind(value))
		board_size_buttons[value] = board_button
	UiFactory.style_choice_buttons(board_size_buttons, app.settings_store.board_size_choice, GOLD)
	label(
		panel,
		"Фигуры и пушки всегда стартуют на расстоянии 1 от углов.",
		Vector2(28, 252),
		Vector2(544, 16),
		9,
		TEXT_DIM
	)

	label(panel, "ДАЛЬНОСТЬ ПУШКИ", Vector2(28, 276), Vector2(544, 18), 12, TEXT_MAIN)
	cannon_range_buttons = {}
	for value in [2, 3]:
		var idx := cannon_range_buttons.size()
		var range_button := _choice_button(
			panel,
			"%d×%d" % [value, value],
			Vector2(28 + idx * 276, 296),
			Vector2(268, 26)
		)
		range_button.pressed.connect(app._select_cannon_range.bind(value))
		cannon_range_buttons[value] = range_button
	UiFactory.style_choice_buttons(cannon_range_buttons, app.settings_store.cannon_range_choice, GOLD)
	label(
		panel,
		"Пушка контролирует квадрат %d×%d и стоит в его углу." % [
			app.settings_store.cannon_range_choice,
			app.settings_store.cannon_range_choice,
		],
		Vector2(28, 324),
		Vector2(544, 16),
		9,
		TEXT_DIM
	)

	label(panel, "ЗДОРОВЬЕ", Vector2(28, 348), Vector2(544, 18), 12, TEXT_MAIN)
	label(panel, "ФИГУРА", Vector2(28, 370), Vector2(96, 24), 10, TEXT_MAIN)
	king_hp_buttons = _hp_buttons(panel, 370, app._select_king_hp)
	UiFactory.style_choice_buttons(king_hp_buttons, app.settings_store.king_hp_choice, GOLD)
	label(panel, "ПУШКА", Vector2(28, 398), Vector2(96, 24), 10, TEXT_MAIN)
	castle_hp_buttons = _hp_buttons(panel, 398, app._select_castle_hp)
	UiFactory.style_choice_buttons(castle_hp_buttons, app.settings_store.castle_hp_choice, GOLD)

	label(panel, "РАЗМЕР СТОЛА", Vector2(28, 430), Vector2(544, 18), 12, TEXT_MAIN)
	community_slots_buttons = {}
	for value in [5, 6, 7]:
		var idx := community_slots_buttons.size()
		var slots_button := _choice_button(
			panel,
			str(value),
			Vector2(28 + idx * 184, 448),
			Vector2(176, 26)
		)
		slots_button.pressed.connect(app._select_community_slots.bind(value))
		community_slots_buttons[value] = slots_button
	UiFactory.style_choice_buttons(community_slots_buttons, app.settings_store.community_slots_choice, GOLD)

	var back := button(panel, "НАЗАД", Vector2(210, 484), Vector2(180, 38))
	back.pressed.connect(app._close_archive_settings)


func _choice_button(
	panel: Control, text_value: String, position: Vector2, button_size: Vector2
) -> Button:
	var result := button(panel, text_value, position, button_size)
	result.add_theme_font_size_override("font_size", 9)
	return result


func _hp_buttons(panel: Control, y: float, callback: Callable) -> Dictionary:
	var buttons := {}
	for value in [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, -1]:
		var idx := buttons.size()
		var caption := "∞" if value == -1 else str(value)
		var hp_button := button(
			panel,
			caption,
			Vector2(132 + idx * 38, y),
			Vector2(34, 24)
		)
		hp_button.add_theme_font_size_override("font_size", 8)
		hp_button.pressed.connect(callback.bind(value))
		buttons[value] = hp_button
	return buttons

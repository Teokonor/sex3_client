class_name TimerPanelScreen
extends OverlayBase


func _build() -> void:
	add_backdrop(0.86)
	var panel := add_panel(Vector2(252, 70), Vector2(520, 410))

	label(
		panel,
		"ТАЙМЕР",
		Vector2(0, 12),
		Vector2(520, 30),
		22,
		UiTheme.GOLD,
		HORIZONTAL_ALIGNMENT_CENTER
	)
	_stepper_row(
		panel,
		56,
		"Стартовое время",
		"%d мин" % int(app.settings_store.clock_start_minutes),
		app._adjust_clock_start.bind(-1),
		app._adjust_clock_start.bind(1)
	)
	_stepper_row(
		panel,
		98,
		"Добавка за ход",
		"%d сек" % int(app.settings_store.clock_increment),
		app._adjust_clock_increment.bind(-1),
		app._adjust_clock_increment.bind(1)
	)
	label(
		panel,
		"Контрольный ход",
		Vector2(24, 140),
		Vector2(250, 26),
		11,
		UiTheme.TEXT_MAIN
	)
	var control_button := button(
		panel,
		"ЕСТЬ" if app.settings_store.clock_control_enabled else "НЕТ",
		Vector2(290, 140),
		Vector2(190, 28)
	)
	control_button.add_theme_font_size_override("font_size", 10)
	control_button.pressed.connect(app._toggle_clock_control)
	_stepper_row(
		panel,
		182,
		"Номер контрольного хода",
		str(int(app.settings_store.clock_control_move)),
		app._adjust_clock_control_move.bind(-1),
		app._adjust_clock_control_move.bind(1)
	)
	_stepper_row(
		panel,
		224,
		"Прибавка за контроль",
		"%d сек" % int(app.settings_store.clock_control_bonus),
		app._adjust_clock_control_bonus.bind(-1),
		app._adjust_clock_control_bonus.bind(1)
	)
	var note := label(
		panel,
		"По умолчанию: 3 минуты + 10 секунд за ход, без контрольного хода.",
		Vector2(30, 278),
		Vector2(460, 50),
		10,
		UiTheme.TEXT_DIM
	)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var back := button(panel, "НАЗАД", Vector2(170, 348), Vector2(180, 38))
	back.pressed.connect(app._close_timer_panel)


func _stepper_row(
	panel: Control,
	y: float,
	title: String,
	value_text: String,
	minus_callback: Callable,
	plus_callback: Callable
) -> void:
	label(panel, title, Vector2(24, y), Vector2(250, 26), 11, UiTheme.TEXT_MAIN)
	var minus := button(panel, "−", Vector2(290, y), Vector2(34, 28))
	minus.add_theme_font_size_override("font_size", 14)
	minus.pressed.connect(minus_callback)
	var value := label(
		panel,
		value_text,
		Vector2(330, y),
		Vector2(110, 28),
		12,
		UiTheme.GOLD,
		HORIZONTAL_ALIGNMENT_CENTER
	)
	value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var plus := button(panel, "+", Vector2(446, y), Vector2(34, 28))
	plus.add_theme_font_size_override("font_size", 14)
	plus.pressed.connect(plus_callback)

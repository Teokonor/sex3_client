class_name LobbyScreen
extends OverlayBase


func _build() -> void:
	var dim := add_backdrop(0.46)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel := add_panel(Vector2(232, 74), Vector2(560, 420), 14)

	label(
		panel,
		"ПОКЕРНЫЙ ДВОРФ",
		Vector2(0, 14),
		Vector2(560, 38),
		28,
		UiTheme.GOLD,
		HORIZONTAL_ALIGNMENT_CENTER
	)
	label(
		panel,
		"ВЕРСИЯ " + version,
		Vector2(332, 16),
		Vector2(210, 28),
		15,
		UiTheme.TEXT_DIM,
		HORIZONTAL_ALIGNMENT_RIGHT
	)
	label(
		panel,
		"Создайте матч или найдите уже созданный.",
		Vector2(40, 50),
		Vector2(480, 22),
		13,
		UiTheme.TEXT_DIM,
		HORIZONTAL_ALIGNMENT_CENTER
	)
	var logout_button := button(panel, "ВЫЙТИ", Vector2(446, 42), Vector2(96, 24))
	logout_button.add_theme_font_size_override("font_size", 9)
	logout_button.pressed.connect(app._logout)

	label(
		panel,
		"СЕРВЕР",
		Vector2(0, 82),
		Vector2(560, 20),
		11,
		UiTheme.TEXT_DIM,
		HORIZONTAL_ALIGNMENT_CENTER
	)
	var local_button := button(panel, "ЛОКАЛ", Vector2(165, 104), Vector2(110, 32))
	local_button.add_theme_font_size_override("font_size", 12)
	local_button.tooltip_text = "Локальный сервер: 127.0.0.1:3322"
	local_button.pressed.connect(app._select_server_mode.bind("local"))
	app._style_server_button(local_button, "local")
	var global_button := button(panel, "ГЛОБАЛ", Vector2(285, 104), Vector2(110, 32))
	global_button.add_theme_font_size_override("font_size", 12)
	global_button.tooltip_text = "Глобальный сервер: 176.53.245.145:3322"
	global_button.pressed.connect(app._select_server_mode.bind("global"))
	app._style_server_button(global_button, "global")

	label(
		panel,
		"НИКНЕЙМ · РЕЙТИНГ %d" % int(app.auth_client.auth_rating),
		Vector2(0, 142),
		Vector2(560, 20),
		11,
		UiTheme.TEXT_DIM,
		HORIZONTAL_ALIGNMENT_CENTER
	)
	var nick_valid: bool = app._nickname_valid()
	var nick_message := String(app.nickname_error)
	if nick_message.is_empty() and not nick_valid:
		nick_message = "Введите никнейм: 1–20 символов."
	if not nick_message.is_empty():
		label(
			panel,
			nick_message,
			Vector2(30, 164),
			Vector2(500, 16),
			9,
			Color(1.0, 0.45, 0.40),
			HORIZONTAL_ALIGNMENT_CENTER
		)

	var create_button := button(panel, "СОЗДАТЬ МАТЧ", Vector2(40, 190), Vector2(230, 48))
	create_button.add_theme_font_size_override("font_size", 16)
	create_button.disabled = not nick_valid
	create_button.tooltip_text = "Сначала введите никнейм"
	create_button.pressed.connect(app._on_create_match_pressed)
	var find_button := button(panel, "НАЙТИ МАТЧ", Vector2(290, 190), Vector2(230, 48))
	find_button.add_theme_font_size_override("font_size", 16)
	find_button.disabled = not nick_valid
	find_button.tooltip_text = "Сначала введите никнейм"
	find_button.pressed.connect(app._open_find_match_panel)

	var watch_button := button(panel, "СМОТРЕТЬ МАТЧ", Vector2(165, 248), Vector2(230, 48))
	watch_button.add_theme_font_size_override("font_size", 16)
	watch_button.disabled = not nick_valid
	watch_button.tooltip_text = "Сначала введите никнейм"
	watch_button.pressed.connect(app._open_spectate_browser)

	var leaderboard_button := button(
		panel, "ТАБЛИЦА ЛИДЕРОВ", Vector2(40, 306), Vector2(230, 30)
	)
	leaderboard_button.add_theme_font_size_override("font_size", 11)
	leaderboard_button.pressed.connect(app._open_leaderboard)
	var history_button := button(
		panel, "ИСТОРИЯ ВЕРСИЙ", Vector2(290, 306), Vector2(230, 30)
	)
	history_button.add_theme_font_size_override("font_size", 11)
	history_button.pressed.connect(app._open_version_history)

	var replay_button := button(
		panel, "СМОТРЕТЬ ПОВТОР", Vector2(165, 344), Vector2(230, 30)
	)
	replay_button.add_theme_font_size_override("font_size", 11)
	replay_button.pressed.connect(app._open_replay_browser)

	label(
		panel,
		"Выбор сервера сохраняется для следующих запусков.",
		Vector2(40, 386),
		Vector2(480, 16),
		10,
		Color(0.60, 0.66, 0.58),
		HORIZONTAL_ALIGNMENT_CENTER
	)

class_name AuthScreen
extends OverlayBase


func _build() -> void:
	add_backdrop(0.86)
	var panel := add_panel(Vector2(282, 100), Vector2(460, 420))

	var title := "ВХОД" if app.auth_client.auth_mode == "login" else "РЕГИСТРАЦИЯ"
	label(
		panel,
		title,
		Vector2(0, 16),
		Vector2(460, 32),
		24,
		UiTheme.GOLD,
		HORIZONTAL_ALIGNMENT_CENTER
	)
	var subtitle := (
		"Войдите в аккаунт для игры."
		if app.auth_client.auth_mode == "login"
		else "Создайте новый аккаунт."
	)
	label(
		panel,
		subtitle + "  ·  v" + version,
		Vector2(40, 52),
		Vector2(380, 20),
		11,
		UiTheme.TEXT_DIM,
		HORIZONTAL_ALIGNMENT_CENTER
	)

	label(
		panel,
		"СЕРВЕР",
		Vector2(0, 86),
		Vector2(460, 18),
		10,
		UiTheme.TEXT_DIM,
		HORIZONTAL_ALIGNMENT_CENTER
	)
	var local_button := button(panel, "ЛОКАЛ", Vector2(110, 106), Vector2(110, 30))
	local_button.add_theme_font_size_override("font_size", 11)
	local_button.disabled = bool(app.auth_client.auth_loading)
	local_button.pressed.connect(app._select_server_mode.bind("local"))
	app._style_server_button(local_button, "local")
	var global_button := button(panel, "ГЛОБАЛ", Vector2(240, 106), Vector2(110, 30))
	global_button.add_theme_font_size_override("font_size", 11)
	global_button.disabled = bool(app.auth_client.auth_loading)
	global_button.pressed.connect(app._select_server_mode.bind("global"))
	app._style_server_button(global_button, "global")

	label(panel, "НИКНЕЙМ", Vector2(50, 150), Vector2(360, 18), 10, UiTheme.TEXT_DIM)
	label(panel, "ПАРОЛЬ", Vector2(50, 212), Vector2(360, 18), 10, UiTheme.TEXT_DIM)
	if not String(app.auth_client.auth_error).is_empty():
		var error_label := label(
			panel,
			String(app.auth_client.auth_error),
			Vector2(40, 272),
			Vector2(380, 30),
			10,
			Color(1.0, 0.45, 0.40),
			HORIZONTAL_ALIGNMENT_CENTER
		)
		error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if app.auth_client.auth_loading:
		label(
			panel,
			"ПОДОЖДИТЕ...",
			Vector2(0, 272),
			Vector2(460, 20),
			11,
			UiTheme.TEXT_DIM,
			HORIZONTAL_ALIGNMENT_CENTER
		)

	var primary_text := "ВОЙТИ" if app.auth_client.auth_mode == "login" else "СОЗДАТЬ АККАУНТ"
	var primary := button(panel, primary_text, Vector2(110, 306), Vector2(240, 38))
	primary.add_theme_font_size_override("font_size", 13)
	primary.disabled = bool(app.auth_client.auth_loading)
	primary.pressed.connect(app._submit_auth)
	var secondary_text := (
		"РЕГИСТРАЦИЯ" if app.auth_client.auth_mode == "login" else "У МЕНЯ ЕСТЬ АККАУНТ"
	)
	var secondary := button(panel, secondary_text, Vector2(110, 356), Vector2(240, 30))
	secondary.add_theme_font_size_override("font_size", 10)
	secondary.disabled = bool(app.auth_client.auth_loading)
	secondary.pressed.connect(app._toggle_auth_mode)

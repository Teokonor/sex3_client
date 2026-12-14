class_name NetworkStatusOverlay
extends OverlayBase


func _build() -> void:
	add_backdrop(0.74)
	var panel := add_panel(Vector2(242, 158), Vector2(540, 260), 14)

	var title := "ПОДКЛЮЧЕНИЕ"
	var body := "Подключаемся к серверу..."
	match String(app.match_state.network_state):
		"searching":
			title = "ОЖИДАНИЕ МАТЧА"
			body = (
				"Матч создан. Ожидаем игрока, который нажмёт «Найти матч»..."
				if app.match_state.search_role == "creator"
				else "Ищем созданный матч. Ожидаем создателя..."
			)
		"error":
			title = "ОШИБКА"
			body = (
				app.match_state.server_error
				if not String(app.match_state.server_error).is_empty()
				else "Не удалось выполнить запрос."
			)
		"opponent_left":
			title = "СОПЕРНИК ВЫШЕЛ"
			body = "Матч завершён. Можно создать новый или найти другой."

	label(
		panel,
		title,
		Vector2(0, 34),
		Vector2(540, 34),
		24,
		UiTheme.GOLD,
		HORIZONTAL_ALIGNMENT_CENTER
	)
	var body_label := label(
		panel,
		body,
		Vector2(40, 94),
		Vector2(460, 80),
		14,
		UiTheme.TEXT_MAIN,
		HORIZONTAL_ALIGNMENT_CENTER
	)
	body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var waiting := String(app.match_state.network_state) in ["connecting", "searching"]
	var action := button(
		panel,
		"ОТМЕНА" if waiting else "В ЛОББИ",
		Vector2(175, 196),
		Vector2(190, 38)
	)
	if waiting:
		action.pressed.connect(app._cancel_search)
	else:
		action.pressed.connect(app._enter_lobby)

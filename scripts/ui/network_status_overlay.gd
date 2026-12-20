class_name NetworkStatusOverlay
extends OverlayBase

const COPY_ICON := preload("res://sprites/copy_icon.svg")


func _build() -> void:
	add_backdrop(0.74)
	var network_state := String(app.match_state.network_state)
	var search_role := String(app.match_state.search_role)
	var private_code := String(app.match_state.private_room_code)
	var private_creator := network_state == "searching" and search_role == "private_creator"
	var panel_height := 320.0 if private_creator else 260.0
	var panel_y := 128.0 if private_creator else 158.0
	var panel := add_panel(Vector2(242, panel_y), Vector2(540, panel_height), 14)

	var title := "ПОДКЛЮЧЕНИЕ"
	var body := "Подключаемся к серверу..."
	match network_state:
		"searching":
			if search_role == "private_creator":
				title = "ЗАКРЫТАЯ КОМНАТА"
				body = (
					"Комната создана. Передайте сопернику код для подключения:"
					if not private_code.is_empty()
					else "Создаём закрытую комнату..."
				)
			elif search_role == "private_join":
				title = "ПОДКЛЮЧЕНИЕ"
				body = "Подключаемся к закрытой комнате..."
			else:
				title = "ОЖИДАНИЕ МАТЧА"
				body = (
					"Матч создан. Ожидаем игрока, который нажмёт «Найти матч»..."
					if search_role == "creator"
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
		Vector2(40, 88 if private_creator else 94),
		Vector2(460, 44 if private_creator else 80),
		14,
		UiTheme.TEXT_MAIN,
		HORIZONTAL_ALIGNMENT_CENTER
	)
	body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	if private_creator and not private_code.is_empty():
		label(
			panel,
			private_code,
			Vector2(140, 138),
			Vector2(210, 44),
			30,
			UiTheme.GOLD,
			HORIZONTAL_ALIGNMENT_CENTER
		)
		var copy_button := button(panel, "", Vector2(358, 138), Vector2(46, 44))
		var copy_icon := TextureRect.new()
		copy_icon.texture = COPY_ICON
		copy_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		copy_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		copy_icon.position = Vector2(12, 11)
		copy_icon.size = Vector2(22, 22)
		copy_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		copy_button.add_child(copy_icon)
		copy_button.tooltip_text = "Скопировать код комнаты"
		copy_button.pressed.connect(app._copy_private_room_code)
		if bool(app.private_code_copied):
			label(
				panel,
				"Код скопирован в буфер обмена",
				Vector2(40, 186),
				Vector2(460, 18),
				10,
				Color(0.62, 0.82, 0.58),
				HORIZONTAL_ALIGNMENT_CENTER
			)

	var waiting := network_state in ["connecting", "searching"]
	var action_y := 238.0 if private_creator else 196.0
	var action := button(
		panel,
		"ОТМЕНА" if waiting else "В ЛОББИ",
		Vector2(175, action_y),
		Vector2(190, 38)
	)
	if waiting:
		action.pressed.connect(app._cancel_search)
	else:
		action.pressed.connect(app._enter_lobby)

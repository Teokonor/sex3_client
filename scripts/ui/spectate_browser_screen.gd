class_name SpectateBrowserScreen
extends OverlayBase

const PANEL_BORDER := UiTheme.PANEL_BORDER
const TEXT_MAIN := UiTheme.TEXT_MAIN
const TEXT_DIM := UiTheme.TEXT_DIM
const GOLD := UiTheme.GOLD


func _build() -> void:
	add_backdrop(0.82)
	var panel := add_panel(Vector2(182, 48), Vector2(660, 480))

	label(
		panel,
		"АКТИВНЫЕ МАТЧИ",
		Vector2(0, 12),
		Vector2(660, 30),
		22,
		GOLD,
		HORIZONTAL_ALIGNMENT_CENTER
	)
	var server_name := "ЛОКАЛ" if app.server_mode == "local" else "ГЛОБАЛ"
	label(
		panel,
		"СЕРВЕР: " + server_name,
		Vector2(0, 44),
		Vector2(660, 18),
		11,
		TEXT_DIM,
		HORIZONTAL_ALIGNMENT_CENTER
	)

	if bool(app.spectate_loading):
		label(
			panel,
			"Загрузка...",
			Vector2(40, 160),
			Vector2(580, 30),
			15,
			TEXT_DIM,
			HORIZONTAL_ALIGNMENT_CENTER
		)
	elif not String(app.spectate_error).is_empty():
		var error_label := label(
			panel,
			String(app.spectate_error),
			Vector2(40, 120),
			Vector2(580, 100),
			13,
			Color(1.0, 0.45, 0.40),
			HORIZONTAL_ALIGNMENT_CENTER
		)
		error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	elif app.spectate_matches.is_empty():
		label(
			panel,
			"Активных матчей нет.",
			Vector2(40, 160),
			Vector2(580, 30),
			15,
			TEXT_DIM,
			HORIZONTAL_ALIGNMENT_CENTER
		)
	else:
		label(
			panel,
			"Выберите матч, чтобы смотреть его вживую. Сверху — самый ранний.",
			Vector2(40, 68),
			Vector2(580, 18),
			10,
			TEXT_DIM,
			HORIZONTAL_ALIGNMENT_CENTER
		)
		var scroll := ScrollContainer.new()
		scroll.position = Vector2(40, 94)
		scroll.size = Vector2(580, 320)
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		panel.add_child(scroll)
		var list := VBoxContainer.new()
		list.custom_minimum_size = Vector2(560, 0)
		list.add_theme_constant_override("separation", 6)
		scroll.add_child(list)
		for item in app.spectate_matches:
			if not item is Dictionary:
				continue
			var title := "%s vs %s" % [
				String(item.get("white", "Игрок")),
				String(item.get("black", "Игрок")),
			]
			var match_button := button(list, title, Vector2.ZERO, Vector2(560, 40))
			match_button.add_theme_font_size_override("font_size", 14)
			match_button.pressed.connect(
				app._request_spectate_match.bind(String(item.get("id", "")))
			)

	var back := button(panel, "НАЗАД", Vector2(240, 424), Vector2(180, 36))
	back.pressed.connect(app._close_spectate_browser)

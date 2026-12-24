class_name LeaderboardOverlay
extends OverlayBase


func _build() -> void:
	add_backdrop(0.86)
	var panel := add_panel(Vector2(202, 54), Vector2(620, 470))

	var server_name := "ЛОКАЛ" if app.leaderboard_mode == "local" else "ГЛОБАЛ"
	label(
		panel,
		"ТАБЛИЦА ЛИДЕРОВ",
		Vector2(0, 14),
		Vector2(620, 30),
		22,
		UiTheme.GOLD,
		HORIZONTAL_ALIGNMENT_CENTER
	)
	label(
		panel,
		"СЕРВЕР: " + server_name,
		Vector2(0, 46),
		Vector2(620, 18),
		11,
		UiTheme.TEXT_DIM,
		HORIZONTAL_ALIGNMENT_CENTER
	)

	var text := RichTextLabel.new()
	text.position = Vector2(38, 74)
	text.size = Vector2(544, 316)
	text.bbcode_enabled = false
	text.fit_content = false
	text.scroll_active = true
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_theme_font_size_override("normal_font_size", 13)
	text.add_theme_color_override("default_color", UiTheme.TEXT_MAIN)

	if app.leaderboard_loading:
		text.text = "Обновление статистики..." if bool(app.leaderboard_recalculating) else "Загрузка..."
	elif not String(app.leaderboard_error).is_empty():
		text.text = String(app.leaderboard_error)
	elif app.leaderboard_players.is_empty():
		text.text = "Пока нет игроков."
	else:
		var lines: Array[String] = []
		for i in range(app.leaderboard_players.size()):
			var item = app.leaderboard_players[i]
			if not (item is Dictionary):
				continue
			var wins := int(item.get("wins", 0))
			var draws := int(item.get("draws", 0))
			var losses := int(item.get("losses", 0))
			var total := wins + draws + losses
			var winrate := float(item.get("winrate", 0.0))
			if total == 0:
				winrate = 0.0
			lines.append(
				"%d. %s — %d · %.1f%% (%d/%d/%d)" % [
					i + 1,
					String(item.get("username", "")),
					int(item.get("rating", 1200)),
					winrate,
					wins,
					draws,
					losses,
				]
			)
		text.text = "\n".join(PackedStringArray(lines))
	panel.add_child(text)

	label(
		panel,
		"Другой сервер — переключите его в лобби.",
		Vector2(40, 392),
		Vector2(540, 16),
		9,
		UiTheme.TEXT_DIM,
		HORIZONTAL_ALIGNMENT_CENTER
	)
	var back := button(panel, "НАЗАД", Vector2(220, 416), Vector2(180, 36))
	back.pressed.connect(app._close_leaderboard)
	var refresh := button(panel, "↻", Vector2(410, 416), Vector2(36, 36))
	refresh.add_theme_font_size_override("font_size", 22)
	refresh.tooltip_text = "Пересчитать статистику по файлам повторов"
	refresh.disabled = bool(app.leaderboard_loading)
	refresh.pressed.connect(app._refresh_leaderboard_from_replays)

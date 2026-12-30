class_name GameOverOverlay
extends OverlayBase


func _build() -> void:
	add_backdrop(0.74)
	var panel := add_panel(Vector2(182, 88), Vector2(660, 400), 14)

	var winner := String(app.result.get("winner", "draw"))
	var reason := String(app.result.get("reason", "showdown"))
	var spectator := bool(app.match_state.spectating)

	if reason == "opponent_left" and not spectator:
		_build_opponent_left(panel, winner)
		return

	label(
		panel,
		"ИГРА ОКОНЧЕНА",
		Vector2(0, 18),
		Vector2(660, 36),
		28,
		UiTheme.GOLD,
		HORIZONTAL_ALIGNMENT_CENTER
	)

	var winner_text := "НИЧЬЯ"
	var winner_color: Color = UiTheme.GOLD
	if spectator:
		if winner == "draw":
			winner_text = "Ничья"
		else:
			var winner_nick := String(app.match_state.nicknames.get(winner, ""))
			if winner_nick.is_empty():
				winner_nick = String(app.result.get("winner_name", ""))
			if winner_nick.is_empty():
				winner_nick = winner
			winner_text = "Победитель " + winner_nick
			winner_color = UiTheme.PLAYER_COLORS.get(winner, UiTheme.GOLD)
	elif winner == app.match_state.my_side:
		winner_text = "ПОБЕДА"
		winner_color = UiTheme.PLAYER_COLORS.get(app.match_state.my_side, UiTheme.TEXT_MAIN)
	elif winner != "draw":
		winner_text = "ПОРАЖЕНИЕ"
		winner_color = UiTheme.PLAYER_COLORS.get(winner, UiTheme.TEXT_MAIN)
	label(
		panel,
		winner_text,
		Vector2(0, 54),
		Vector2(660, 34),
		23,
		winner_color,
		HORIZONTAL_ALIGNMENT_CENTER
	)

	var winning_line := "Комбинации обоих игроков равны"
	if reason == "no_pieces":
		winning_line = "Ни у одного игрока не осталось фигур на поле"
	elif reason == "stalemate" or reason == "no_moves":
		winning_line = "Пат: ни один из игроков не может сделать ход"
	elif reason == "threefold_repetition":
		winning_line = "Ничья по правилам"
	elif reason == "fifty_moves":
		winning_line = "Ничья по правилам"
	elif reason.begins_with("emperor_"):
		winning_line = "Мини-игра The Emperor"
	elif reason == "opponent_left":
		winning_line = "Соперник сдался"
	elif winner != "draw":
		winning_line = "Победная комбинация: " + String(app.result.get("winner_name", ""))
	var winning_label := label(
		panel,
		winning_line,
		Vector2(20, 88),
		Vector2(620, 32),
		16,
		UiTheme.GOLD,
		HORIZONTAL_ALIGNMENT_CENTER
	)
	var result_note := String(app.result.get("note", ""))
	if not result_note.is_empty():
		winning_label.text += " · " + result_note
		winning_label.add_theme_font_size_override("font_size", 11)
		winning_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var own_result: Dictionary = app.result.get(app.match_state.my_side, {})
	var opponent_result: Dictionary = app.result.get(app.match_state.opponent_side, {})
	var own_fallback := "ВЫ" if not spectator else ("БЕЛЫЕ" if app.match_state.my_side == "white" else "ЧЁРНЫЕ")
	var opponent_fallback := "СОПЕРНИК" if not spectator else ("БЕЛЫЕ" if app.match_state.opponent_side == "white" else "ЧЁРНЫЕ")
	_draw_result_column(
		panel,
		Rect2(30, 126, 290, 150),
		app.match_state.my_nickname if not String(app.match_state.my_nickname).is_empty() else own_fallback,
		app.match_state.my_side,
		String(own_result.get("display_name", "—")),
		own_result.get("cards", []),
		app.match_state.my_rating,
		app.match_state.my_rating_change
	)
	_draw_result_column(
		panel,
		Rect2(340, 126, 290, 150),
		app.match_state.opponent_nickname if not String(app.match_state.opponent_nickname).is_empty() else opponent_fallback,
		app.match_state.opponent_side,
		String(opponent_result.get("display_name", "—")),
		opponent_result.get("cards", []),
		app.match_state.opponent_rating,
		app.match_state.opponent_rating_change
	)

	label(
		panel,
		"Итоговые комбинации открыты",
		Vector2(0, 284),
		Vector2(660, 20),
		11,
		UiTheme.TEXT_DIM,
		HORIZONTAL_ALIGNMENT_CENTER
	)

	if spectator:
		var controls := button(panel, "К УПРАВЛЕНИЮ", Vector2(145, 330), Vector2(180, 38))
		controls.add_theme_font_size_override("font_size", 11)
		controls.pressed.connect(app._dismiss_spectate_result)
		var spectator_lobby := button(panel, "В ЛОББИ", Vector2(335, 330), Vector2(180, 38))
		spectator_lobby.pressed.connect(app._enter_lobby)
	else:
		var lobby := button(panel, "В ЛОББИ", Vector2(235, 330), Vector2(190, 38))
		lobby.pressed.connect(app._enter_lobby)


func _build_opponent_left(panel: Panel, winner: String) -> void:
	label(
		panel,
		"СОПЕРНИК ПОКИНУЛ ИГРУ",
		Vector2(0, 30),
		Vector2(660, 36),
		26,
		UiTheme.GOLD,
		HORIZONTAL_ALIGNMENT_CENTER
	)
	var left_text := "ПОБЕДА" if winner == app.match_state.my_side else "ИГРА ЗАВЕРШЕНА"
	var left_color: Color = (
		UiTheme.PLAYER_COLORS.get(app.match_state.my_side, UiTheme.TEXT_MAIN)
		if winner == app.match_state.my_side
		else UiTheme.TEXT_MAIN
	)
	label(
		panel,
		left_text,
		Vector2(0, 78),
		Vector2(660, 34),
		23,
		left_color,
		HORIZONTAL_ALIGNMENT_CENTER
	)
	var left_body := (
		"Соперник покинул игру. Вам засчитана победа."
		if winner == app.match_state.my_side
		else "Вы покинули игру."
	)
	label(
		panel,
		left_body,
		Vector2(40, 140),
		Vector2(580, 60),
		15,
		UiTheme.TEXT_MAIN,
		HORIZONTAL_ALIGNMENT_CENTER
	)
	label(
		panel,
		"%s: Эло %d (%s)" % [
			app.match_state.my_nickname if not String(app.match_state.my_nickname).is_empty() else "ВЫ",
			app.match_state.my_rating,
			_rating_change_text(app.match_state.my_rating_change),
		],
		Vector2(40, 208),
		Vector2(580, 22),
		13,
		UiTheme.PLAYER_COLORS.get(app.match_state.my_side, UiTheme.TEXT_MAIN),
		HORIZONTAL_ALIGNMENT_CENTER
	)
	label(
		panel,
		"%s: Эло %d (%s)" % [
			app.match_state.opponent_nickname if not String(app.match_state.opponent_nickname).is_empty() else "СОПЕРНИК",
			app.match_state.opponent_rating,
			_rating_change_text(app.match_state.opponent_rating_change),
		],
		Vector2(40, 236),
		Vector2(580, 22),
		13,
		UiTheme.PLAYER_COLORS.get(app.match_state.opponent_side, UiTheme.TEXT_MAIN),
		HORIZONTAL_ALIGNMENT_CENTER
	)
	var lobby := button(panel, "В ЛОББИ", Vector2(235, 330), Vector2(190, 38))
	lobby.pressed.connect(app._enter_lobby)


func _rating_change_text(value: int) -> String:
	return "+" + str(value) if value > 0 else str(value)


func _draw_result_column(
	parent: Control,
	rect: Rect2,
	title: String,
	player: String,
	display_name: String,
	cards: Array,
	rating: int,
	rating_change: int
) -> void:
	var panel := Panel.new()
	panel.position = rect.position
	panel.size = rect.size
	panel.add_theme_stylebox_override(
		"panel",
		UiFactory.style_box(
			Color(0.035, 0.10, 0.068, 0.92),
			Color(0.50, 0.44, 0.26, 0.50),
			1,
			8
		)
	)
	parent.add_child(panel)

	label(
		panel,
		title,
		Vector2(12, 6),
		Vector2(266, 24),
		15,
		UiTheme.PLAYER_COLORS.get(player, UiTheme.TEXT_MAIN)
	)
	label(panel, display_name, Vector2(12, 32), Vector2(266, 26), 17, UiTheme.TEXT_MAIN)
	label(
		panel,
		"Эло: %d (%s)" % [rating, _rating_change_text(rating_change)],
		Vector2(12, 58),
		Vector2(266, 18),
		11,
		UiTheme.TEXT_DIM
	)
	var description := label(
		panel,
		app._cards_text(cards),
		Vector2(12, 82),
		Vector2(266, 60),
		11,
		UiTheme.TEXT_DIM
	)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

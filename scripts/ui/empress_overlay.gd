class_name EmpressOverlay
extends OverlayBase

const TTT_CELL := 100.0
const GRID8_CELL := 44.0
const GAME_TITLES := {
	"chess": "ШАХМАТЫ",
	"checkers": "ШАШКИ",
	"tictactoe": "КРЕСТИКИ-НОЛИКИ",
}
const CHESS_LETTERS := {
	"k": "Кр", "q": "Ф", "r": "Л", "b": "С", "n": "К", "p": "П",
}
const PROMOTION_LABELS := {
	"q": "Ферзь", "r": "Ладья", "b": "Слон", "n": "Конь",
}


func _build() -> void:
	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.008, 0.016, 0.012, 1.0)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(backdrop)

	var empress: Dictionary = app.match_state.empress
	var game_type := String(empress.get("game", "tictactoe"))
	if not GAME_TITLES.has(game_type):
		game_type = "tictactoe"

	label(
		self,
		"THE EMPEROR",
		Vector2(0, 14),
		Vector2(1024, 36),
		28,
		UiTheme.GOLD,
		HORIZONTAL_ALIGNMENT_CENTER
	)
	label(
		self,
		"Мини-игра: %s. Её результат решает исход всей партии." % String(GAME_TITLES[game_type]),
		Vector2(0, 50),
		Vector2(1024, 22),
		13,
		UiTheme.TEXT_DIM,
		HORIZONTAL_ALIGNMENT_CENTER
	)

	var turn := String(empress.get("turn", ""))
	var active: bool = bool(empress.get("active", false)) and not bool(app.match_state.game_over)
	var status := ""
	var status_color: Color = UiTheme.TEXT_MAIN
	if not active:
		status = "ПАРТИЯ ЗАВЕРШЕНА"
		status_color = UiTheme.GOLD
	elif bool(app.match_state.spectating) or bool(app.match_state.replay_mode):
		status = "Ход: %s" % _side_label(empress, game_type, turn)
		status_color = UiTheme.GOLD
	else:
		var mine := _side_label(empress, game_type, app.match_state.my_side)
		status = "Вы играете за %s · %s" % [
			mine,
			"ВАШ ХОД" if turn == app.match_state.my_side else "ХОД СОПЕРНИКА",
		]
		status_color = UiTheme.PLAYER_COLORS.get(app.match_state.my_side, UiTheme.TEXT_MAIN)
	label(
		self,
		status,
		Vector2(0, 76),
		Vector2(1024, 26),
		17,
		status_color,
		HORIZONTAL_ALIGNMENT_CENTER
	)

	if game_type == "tictactoe":
		_build_tictactoe(empress)
	else:
		_build_grid8(empress, game_type)

	var footer_text := "X — игрок, применивший The Emperor. O — соперник."
	if game_type == "chess":
		footer_text = "Белые — игрок, применивший The Emperor, чёрные — соперник."
	elif game_type == "checkers":
		footer_text = "Белые — игрок, применивший The Emperor. Взятие обязательно, дамка ходит на любое расстояние."
	label(
		self,
		footer_text,
		Vector2(0, 552),
		Vector2(1024, 20),
		11,
		UiTheme.TEXT_DIM,
		HORIZONTAL_ALIGNMENT_CENTER
	)


func _side_label(empress: Dictionary, game_type: String, side: String) -> String:
	if game_type == "tictactoe":
		return "X" if side == String(empress.get("x_side", "")) else "O"
	if side == String(empress.get("white_side", "")):
		return "белых" if not bool(app.match_state.spectating) and not bool(app.match_state.replay_mode) else "белые"
	return "чёрных" if not bool(app.match_state.spectating) and not bool(app.match_state.replay_mode) else "чёрные"


func _build_tictactoe(empress: Dictionary) -> void:
	var board_panel := Panel.new()
	board_panel.position = Vector2(362, 138)
	board_panel.size = Vector2(300, 300)
	board_panel.add_theme_stylebox_override(
		"panel",
		UiFactory.style_box(Color(0.02, 0.05, 0.035, 1.0), UiTheme.PANEL_BORDER, 2, 10)
	)
	add_child(board_panel)

	var marks: Array = empress.get("board", [])
	for index in range(9):
		var col := index % 3
		var row := int(index / 3.0)
		var holder := Control.new()
		holder.position = Vector2(col * TTT_CELL, row * TTT_CELL)
		holder.size = Vector2(TTT_CELL, TTT_CELL)
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		board_panel.add_child(holder)

		var frame := Panel.new()
		frame.position = Vector2(2, 2)
		frame.size = Vector2(TTT_CELL - 4.0, TTT_CELL - 4.0)
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_theme_stylebox_override(
			"panel",
			UiFactory.style_box(
				Color(0.06, 0.12, 0.08, 0.85),
				Color(0.55, 0.50, 0.30, 0.70),
				1,
				4
			)
		)
		holder.add_child(frame)

		var mark := ""
		if index < marks.size() and marks[index] != null:
			mark = String(marks[index])
		if not mark.is_empty():
			var color := UiTheme.GOLD if mark == "X" else Color(0.42, 0.76, 1.0)
			var mark_label := label(
				holder,
				mark,
				Vector2.ZERO,
				Vector2(TTT_CELL, TTT_CELL),
				58,
				color,
				HORIZONTAL_ALIGNMENT_CENTER
			)
			mark_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

		if mark.is_empty() and app.match_state._can_empress_act():
			var button := UiFactory.make_invisible_button(holder, Vector2(TTT_CELL, TTT_CELL))
			button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			button.pressed.connect(app._on_empress_cell.bind(index))


func _build_grid8(empress: Dictionary, game_type: String) -> void:
	var board_panel := Panel.new()
	board_panel.position = Vector2(336, 112)
	board_panel.size = Vector2(GRID8_CELL * 8.0, GRID8_CELL * 8.0)
	board_panel.add_theme_stylebox_override(
		"panel",
		UiFactory.style_box(Color(0.02, 0.05, 0.035, 1.0), UiTheme.PANEL_BORDER, 2, 8)
	)
	add_child(board_panel)

	var board: Array = empress.get("board", [])
	var legal_moves: Dictionary = empress.get("legal_moves", {})
	var selected := int(app.match_state.empress_square)
	var targets: Array = []
	if selected >= 0 and legal_moves.has(str(selected)):
		targets = legal_moves.get(str(selected), [])
	var can_act: bool = app.match_state._can_empress_act()

	for index in range(64):
		var row := int(index / 8.0)
		var col := index % 8
		var holder := Control.new()
		holder.position = Vector2(col * GRID8_CELL, row * GRID8_CELL)
		holder.size = Vector2(GRID8_CELL, GRID8_CELL)
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		board_panel.add_child(holder)

		var square := Panel.new()
		square.position = Vector2.ZERO
		square.size = Vector2(GRID8_CELL, GRID8_CELL)
		square.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var square_color: Color
		if game_type == "checkers":
			var dark_square := (row + col) % 2 == 1
			square_color = Color(0.20, 0.14, 0.09, 1.0) if dark_square else Color(0.78, 0.71, 0.56, 1.0)
		else:
			square_color = Color(0.82, 0.77, 0.62, 1.0) if (row + col) % 2 == 0 else Color(0.38, 0.31, 0.22, 1.0)
		square.add_theme_stylebox_override(
			"panel",
			UiFactory.style_box(square_color, Color(0.05, 0.04, 0.03, 0.45), 1, 0)
		)
		holder.add_child(square)

		if index == selected:
			var select_frame := Panel.new()
			select_frame.position = Vector2.ZERO
			select_frame.size = Vector2(GRID8_CELL, GRID8_CELL)
			select_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
			select_frame.add_theme_stylebox_override(
				"panel",
				UiFactory.style_box(Color(1.0, 0.82, 0.25, 0.22), Color(1.0, 0.84, 0.30, 0.98), 2, 0)
			)
			holder.add_child(select_frame)
		elif targets.has(index):
			var dot_size := 14.0
			var target_dot := Panel.new()
			target_dot.position = Vector2((GRID8_CELL - dot_size) * 0.5, (GRID8_CELL - dot_size) * 0.5)
			target_dot.size = Vector2(dot_size, dot_size)
			target_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
			target_dot.add_theme_stylebox_override(
				"panel",
				UiFactory.style_box(Color(0.40, 0.92, 0.48, 0.72), Color(0.10, 0.30, 0.14, 0.90), 1, int(dot_size * 0.5))
			)
			holder.add_child(target_dot)

		if index < board.size() and board[index] is Dictionary:
			_draw_piece(holder, board[index], game_type)

		if can_act:
			var button := UiFactory.make_invisible_button(holder, Vector2(GRID8_CELL, GRID8_CELL))
			button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			button.pressed.connect(app._on_empress_cell.bind(index))

	# Превращение пешки в шахматах.
	if (
		game_type == "chess"
		and can_act
		and int(app.match_state.empress_promotion_from) >= 0
	):
		_build_promotion_buttons()


func _draw_piece(holder: Control, piece: Dictionary, game_type: String) -> void:
	var token_size := GRID8_CELL * 0.82
	var token := Panel.new()
	token.position = Vector2((GRID8_CELL - token_size) * 0.5, (GRID8_CELL - token_size) * 0.5)
	token.size = Vector2(token_size, token_size)
	token.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var color := String(piece.get("color", "w"))
	var is_white := color == "w"
	var bg := Color(0.94, 0.90, 0.78, 1.0) if is_white else Color(0.16, 0.18, 0.24, 1.0)
	var border := Color(0.24, 0.20, 0.12, 0.95) if is_white else Color(0.82, 0.74, 0.45, 0.95)
	token.add_theme_stylebox_override(
		"panel",
		UiFactory.style_box(bg, border, 2, int(token_size * 0.5))
	)
	holder.add_child(token)

	var mark := ""
	if game_type == "chess":
		mark = String(CHESS_LETTERS.get(String(piece.get("piece", "p")), ""))
	elif bool(piece.get("king", false)):
		mark = "Д"
	if not mark.is_empty():
		var font_size := 13 if mark.length() >= 2 else 15
		var text_label := label(
			token,
			mark,
			Vector2.ZERO,
			Vector2(token_size, token_size),
			font_size,
			Color(0.12, 0.10, 0.07) if is_white else Color(0.96, 0.93, 0.80),
			HORIZONTAL_ALIGNMENT_CENTER
		)
		text_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		text_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))


func _build_promotion_buttons() -> void:
	var panel := Panel.new()
	panel.position = Vector2(236, 472)
	panel.size = Vector2(552, 52)
	panel.add_theme_stylebox_override(
		"panel",
		UiFactory.style_box(Color(0.025, 0.07, 0.048, 0.98), UiTheme.PANEL_BORDER, 2, 8)
	)
	add_child(panel)
	label(
		panel,
		"ПРЕВРАЩЕНИЕ:",
		Vector2(12, 12),
		Vector2(136, 28),
		12,
		UiTheme.GOLD
	)
	var choices := ["q", "r", "b", "n"]
	for i in range(choices.size()):
		var key := String(choices[i])
		var choice_button := button(
			panel,
			String(PROMOTION_LABELS[key]),
			Vector2(150 + i * 98, 9),
			Vector2(90, 34)
		)
		choice_button.add_theme_font_size_override("font_size", 12)
		choice_button.pressed.connect(app._on_empress_promotion.bind(key))

class_name EmpressOverlay
extends OverlayBase

const CELL_PX := 100.0


func _build() -> void:
	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.008, 0.016, 0.012, 1.0)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(backdrop)

	label(
		self,
		"THE EMPRESS",
		Vector2(0, 24),
		Vector2(1024, 40),
		30,
		UiTheme.GOLD,
		HORIZONTAL_ALIGNMENT_CENTER
	)
	label(
		self,
		"Партия в крестики-нолики решает исход всей игры.",
		Vector2(0, 66),
		Vector2(1024, 22),
		13,
		UiTheme.TEXT_DIM,
		HORIZONTAL_ALIGNMENT_CENTER
	)

	var x_side := String(app.match_state.empress.get("x_side", ""))
	var my_symbol := "X" if app.match_state.my_side == x_side else "O"
	var turn := String(app.match_state.empress.get("turn", ""))
	var status := "ХОД СОПЕРНИКА"
	if turn == app.match_state.my_side:
		status = "ВАШ ХОД"
	label(
		self,
		"Вы играете за %s · %s" % [my_symbol, status],
		Vector2(0, 94),
		Vector2(1024, 26),
		17,
		UiTheme.PLAYER_COLORS.get(app.match_state.my_side, UiTheme.TEXT_MAIN),
		HORIZONTAL_ALIGNMENT_CENTER
	)

	var board_panel := Panel.new()
	board_panel.position = Vector2(362, 138)
	board_panel.size = Vector2(300, 300)
	board_panel.add_theme_stylebox_override(
		"panel",
		UiFactory.style_box(
			Color(0.02, 0.05, 0.035, 1.0), UiTheme.PANEL_BORDER, 2, 10
		)
	)
	add_child(board_panel)

	var marks: Array = app.match_state.empress.get("board", [])
	for index in range(9):
		var col := index % 3
		var row := int(index / 3.0)
		var holder := Control.new()
		holder.position = Vector2(col * CELL_PX, row * CELL_PX)
		holder.size = Vector2(CELL_PX, CELL_PX)
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		board_panel.add_child(holder)

		var frame := Panel.new()
		frame.position = Vector2(2, 2)
		frame.size = Vector2(CELL_PX - 4.0, CELL_PX - 4.0)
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
				Vector2(CELL_PX, CELL_PX),
				58,
				color,
				HORIZONTAL_ALIGNMENT_CENTER
			)
			mark_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

		if mark.is_empty() and _active() and turn == app.match_state.my_side and not app.match_state.pending_action:
			var button := UiFactory.make_invisible_button(
				holder, Vector2(CELL_PX, CELL_PX)
			)
			button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			button.pressed.connect(app._on_empress_cell.bind(index))

	label(
		self,
		"X — игрок, применивший The Empress. O — соперник.",
		Vector2(0, 452),
		Vector2(1024, 20),
		11,
		UiTheme.TEXT_DIM,
		HORIZONTAL_ALIGNMENT_CENTER
	)


func _active() -> bool:
	return bool(app.match_state.empress.get("active", false)) and not app.match_state.game_over

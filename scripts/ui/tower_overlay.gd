class_name TowerOverlay
extends OverlayBase

const BOARD_RECT := Rect2(332.0, 104.0, 360.0, 360.0)


func _build() -> void:
	var cell_px: float = app._board_cell_size()
	var board_size := int(app.match_state.board_size)
	for gy in range(1, board_size):
		for gx in range(1, board_size):
			var point := Vector2i(gx, gy)
			var shown: Vector2i = app._display_grid_point(point)
			var center := BOARD_RECT.position + Vector2(
				shown.x * cell_px, shown.y * cell_px
			)
			var selected: bool = point == app.tarot_tower_point
			var marker_size := 24.0 if selected else 16.0
			var button := Button.new()
			button.flat = true
			button.position = center - Vector2(marker_size * 0.5, marker_size * 0.5)
			button.size = Vector2(marker_size, marker_size)
			button.focus_mode = Control.FOCUS_NONE
			button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			button.add_theme_stylebox_override(
				"normal",
				UiFactory.style_box(
					Color(1.0, 0.84, 0.35, 0.98)
					if selected
					else Color(0.82, 0.68, 0.30, 0.78),
					UiTheme.GOLD if selected else Color(0.60, 0.50, 0.24, 0.90),
					1,
					12
				)
			)
			button.add_theme_stylebox_override(
				"hover",
				UiFactory.style_box(Color(1.0, 0.88, 0.45, 1.0), UiTheme.GOLD, 2, 12)
			)
			button.pressed.connect(app._on_tower_point_pressed.bind(point))
			add_child(button)

	if app.tarot_tower_point.x < 0:
		return

	var shown_point: Vector2i = app._display_grid_point(app.tarot_tower_point)
	var center := BOARD_RECT.position + Vector2(
		shown_point.x * cell_px, shown_point.y * cell_px
	)
	var vertical: bool = app.tarot_tower_orientation == "vertical"
	var start := center + (
		Vector2(0, -cell_px) if vertical else Vector2(-cell_px, 0)
	)
	var finish := center + (
		Vector2(0, cell_px) if vertical else Vector2(cell_px, 0)
	)

	var shadow := Line2D.new()
	shadow.points = PackedVector2Array([start, finish])
	shadow.width = 12.0
	shadow.default_color = Color(0.01, 0.02, 0.015, 0.45)
	shadow.antialiased = true
	add_child(shadow)

	var outline := Line2D.new()
	outline.points = PackedVector2Array([start, finish])
	outline.width = 7.0
	outline.default_color = Color(1.0, 0.82, 0.30, 0.55)
	outline.antialiased = true
	add_child(outline)

	var rotate := button(
		self,
		"↻" if vertical else "↺",
		center + Vector2(-38, -42),
		Vector2(28, 28)
	)
	rotate.add_theme_font_size_override("font_size", 16)
	rotate.tooltip_text = "Повернуть стенку"
	rotate.pressed.connect(app._on_tower_rotate_pressed)

	var confirm := button(
		self,
		"✓",
		center + Vector2(10, -42),
		Vector2(28, 28)
	)
	confirm.add_theme_font_size_override("font_size", 16)
	confirm.tooltip_text = "Поставить стенку"
	confirm.pressed.connect(app._on_tower_confirm_pressed)

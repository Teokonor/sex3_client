class_name TowerOverlay
extends OverlayBase

const BOARD_RECT := Rect2(332.0, 104.0, 360.0, 360.0)
const PREVIEW_GOLD := Color(1.0, 0.82, 0.30, 0.58)


func _is_hanged_man() -> bool:
	return app.match_state._tarot_effect() == "hanged_man"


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
			_add_point_marker(center, selected, point)

	if app.tarot_tower_point.x < 0:
		return

	var shown_point: Vector2i = app._display_grid_point(app.tarot_tower_point)
	var center := BOARD_RECT.position + Vector2(
		shown_point.x * cell_px, shown_point.y * cell_px
	)
	if _is_hanged_man():
		_draw_hanged_man_preview(center, cell_px, board_size, shown_point)
		_add_confirm_button(center)
		return

	var vertical: bool = app.tarot_tower_orientation == "vertical"
	var start := center + (
		Vector2(0, -cell_px) if vertical else Vector2(-cell_px, 0)
	)
	var finish := center + (
		Vector2(0, cell_px) if vertical else Vector2(cell_px, 0)
	)
	_add_preview_line(start, finish)

	var rotate := button(
		self,
		"↻" if vertical else "↺",
		center + Vector2(-42, -44),
		Vector2(30, 30)
	)
	rotate.add_theme_font_size_override("font_size", 17)
	rotate.tooltip_text = "Повернуть стенку"
	rotate.pressed.connect(app._on_tower_rotate_pressed)
	_add_confirm_button(center)


func _add_point_marker(center: Vector2, selected: bool, point: Vector2i) -> void:
	var halo_size := 46.0 if selected else 36.0
	var halo := Panel.new()
	halo.position = center - Vector2(halo_size * 0.5, halo_size * 0.5)
	halo.size = Vector2(halo_size, halo_size)
	halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	halo.add_theme_stylebox_override(
		"panel",
		UiFactory.style_box(
			Color(1.0, 0.84, 0.24, 0.34 if selected else 0.22),
			Color(1.0, 0.94, 0.60, 0.85 if selected else 0.50),
			2 if selected else 1,
			int(halo_size * 0.5)
		)
	)
	add_child(halo)

	var marker_size := 32.0 if selected else 24.0
	var marker_radius := int(marker_size * 0.5)
	var button := Button.new()
	button.position = center - Vector2(marker_size * 0.5, marker_size * 0.5)
	button.size = Vector2(marker_size, marker_size)
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.tooltip_text = (
		"Центр области 2×2" if _is_hanged_man() else "Точка установки стенки"
	)
	button.add_theme_stylebox_override(
		"normal",
		UiFactory.style_box(
			Color(1.0, 0.86, 0.22, 1.0) if not selected else Color(1.0, 0.95, 0.55, 1.0),
			Color(0.30, 0.17, 0.02, 1.0),
			2,
			marker_radius
		)
	)
	button.add_theme_stylebox_override(
		"hover",
		UiFactory.style_box(Color(1.0, 0.98, 0.72, 1.0), Color(1.0, 1.0, 0.90, 1.0), 2, marker_radius)
	)
	button.add_theme_stylebox_override(
		"pressed",
		UiFactory.style_box(Color(1.0, 0.68, 0.10, 1.0), Color(0.35, 0.20, 0.02, 1.0), 2, marker_radius)
	)
	button.pressed.connect(app._on_tower_point_pressed.bind(point))
	add_child(button)


func _add_preview_line(start: Vector2, finish: Vector2) -> void:
	var shadow := Line2D.new()
	shadow.points = PackedVector2Array([start, finish])
	shadow.width = 12.0
	shadow.default_color = Color(0.01, 0.02, 0.015, 0.45)
	shadow.antialiased = true
	add_child(shadow)

	var outline := Line2D.new()
	outline.points = PackedVector2Array([start, finish])
	outline.width = 7.0
	outline.default_color = PREVIEW_GOLD
	outline.antialiased = true
	add_child(outline)


func _draw_hanged_man_preview(
	center: Vector2,
	cell_px: float,
	board_size: int,
	shown_point: Vector2i
) -> void:
	var top_y := center.y - cell_px
	var bottom_y := center.y + cell_px
	var left_x := center.x - cell_px
	var right_x := center.x + cell_px
	if shown_point.y > 1:
		_add_preview_line(Vector2(left_x, top_y), Vector2(right_x, top_y))
	if shown_point.y < board_size - 1:
		_add_preview_line(Vector2(left_x, bottom_y), Vector2(right_x, bottom_y))
	if shown_point.x > 1:
		_add_preview_line(Vector2(left_x, top_y), Vector2(left_x, bottom_y))
	if shown_point.x < board_size - 1:
		_add_preview_line(Vector2(right_x, top_y), Vector2(right_x, bottom_y))


func _add_confirm_button(center: Vector2) -> void:
	var confirm := button(
		self,
		"✓",
		center + Vector2(12, -44),
		Vector2(30, 30)
	)
	confirm.add_theme_font_size_override("font_size", 18)
	confirm.tooltip_text = "Установить"
	confirm.pressed.connect(app._on_tower_confirm_pressed)

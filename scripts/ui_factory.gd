class_name UiFactory
extends RefCounted


static func style_box(
	bg: Color,
	border: Color,
	border_width: int,
	radius: int
) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.border_width_left = border_width
	box.border_width_top = border_width
	box.border_width_right = border_width
	box.border_width_bottom = border_width
	box.corner_radius_top_left = radius
	box.corner_radius_top_right = radius
	box.corner_radius_bottom_left = radius
	box.corner_radius_bottom_right = radius
	return box


static func input_style_box(
	bg: Color,
	border: Color,
	border_width: int,
	radius: int
) -> StyleBoxFlat:
	var box := style_box(bg, border, border_width, radius)
	box.content_margin_left = 9
	box.content_margin_right = 9
	box.content_margin_top = 2
	box.content_margin_bottom = 2
	return box


static func make_invisible_button(parent: Control, button_size: Vector2) -> Button:
	var button := Button.new()
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	button.position = Vector2.ZERO
	button.size = button_size
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(button)
	return button


static func make_button(
	parent: Control,
	text: String,
	position: Vector2,
	button_size: Vector2
) -> Button:
	var button := Button.new()
	button.text = text
	button.position = position
	button.size = button_size
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 13)
	button.add_theme_color_override("font_color", Color(0.97, 0.93, 0.78))
	button.add_theme_color_override("font_hover_color", Color(1.0, 0.98, 0.86))
	button.add_theme_color_override("font_pressed_color", Color(0.82, 0.78, 0.62))
	button.add_theme_color_override("font_disabled_color", Color(0.52, 0.56, 0.50, 0.65))
	button.add_theme_stylebox_override(
		"normal",
		style_box(Color(0.055, 0.15, 0.095, 0.96), Color(0.66, 0.56, 0.30, 0.85), 1, 7)
	)
	button.add_theme_stylebox_override(
		"hover",
		style_box(Color(0.085, 0.22, 0.14, 0.98), Color(0.92, 0.78, 0.40, 0.95), 1, 7)
	)
	button.add_theme_stylebox_override(
		"pressed",
		style_box(Color(0.04, 0.11, 0.072, 0.98), Color(0.80, 0.68, 0.34, 0.95), 1, 7)
	)
	button.add_theme_stylebox_override(
		"disabled",
		style_box(Color(0.04, 0.08, 0.06, 0.72), Color(0.35, 0.32, 0.22, 0.55), 1, 7)
	)
	parent.add_child(button)
	return button


static func label(
	parent: Node,
	text: String,
	position: Vector2,
	label_size: Vector2,
	font_size: int,
	color: Color,
	alignment := HORIZONTAL_ALIGNMENT_LEFT
) -> Label:
	var label := Label.new()
	label.text = text
	label.position = position
	label.size = label_size
	label.horizontal_alignment = alignment
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.72))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


static func clear(layer: Node) -> void:
	for child in layer.get_children():
		layer.remove_child(child)
		child.queue_free()


static func style_choice_buttons(buttons: Dictionary, selected, gold: Color) -> void:
	for key in buttons:
		var button: Button = buttons[key]
		if key == selected:
			button.add_theme_stylebox_override(
				"normal",
				style_box(Color(0.10, 0.26, 0.16, 0.98), gold, 2, 8)
			)
			button.add_theme_stylebox_override(
				"hover",
				style_box(Color(0.15, 0.34, 0.21, 0.99), gold, 2, 8)
			)
			button.add_theme_color_override("font_color", gold)
			button.add_theme_color_override("font_hover_color", Color(1.0, 0.96, 0.78))
		else:
			button.add_theme_stylebox_override(
				"normal",
				style_box(
					Color(0.035, 0.09, 0.06, 0.92),
					Color(0.45, 0.40, 0.25, 0.65),
					1,
					8
				)
			)

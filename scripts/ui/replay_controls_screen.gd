class_name ReplayControlsScreen
extends OverlayBase

const PANEL_BORDER := UiTheme.PANEL_BORDER
const TEXT_MAIN := UiTheme.TEXT_MAIN
const TEXT_DIM := UiTheme.TEXT_DIM
const GOLD := UiTheme.GOLD

var overlay_layer: Control


func _build() -> void:
	overlay_layer = self
	_draw_replay_controls()


func _label(
	parent: Node,
	text_value: String,
	position: Vector2,
	label_size: Vector2,
	font_size: int,
	color: Color,
	alignment := HORIZONTAL_ALIGNMENT_LEFT
) -> Label:
	return UiFactory.label(
		parent, text_value, position, label_size, font_size, color, alignment
	)


func _make_button(
	parent: Control,
	text_value: String,
	position: Vector2,
	button_size: Vector2
) -> Button:
	return UiFactory.make_button(parent, text_value, position, button_size)


func _style_box(
	bg: Color,
	border: Color,
	border_width: int,
	radius: int
) -> StyleBoxFlat:
	return UiFactory.style_box(bg, border, border_width, radius)


func _draw_replay_controls() -> void:
	var strip := ColorRect.new()
	strip.position = Vector2(758, 402)
	strip.size = Vector2(244, 148)
	strip.color = Color(0.012, 0.035, 0.024, 0.92)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay_layer.add_child(strip)
	_label(
		overlay_layer,
		"ПОВТОР · ход %d из %d" % [app.match_state.replay_index, maxi(0, app.match_state.replay_states.size() - 1)],
		Vector2(758, 408),
		Vector2(244, 24),
		14,
		GOLD,
		HORIZONTAL_ALIGNMENT_CENTER
	)
	var rotate := _make_button(overlay_layer, "ПОВЕРНУТЬ ДОСКУ", Vector2(758, 438), Vector2(244, 30))
	rotate.add_theme_font_size_override("font_size", 11)
	rotate.pressed.connect(app._toggle_replay_side)
	var back := _make_button(overlay_layer, "<<", Vector2(768, 488), Vector2(100, 52))
	back.add_theme_font_size_override("font_size", 26)
	back.disabled = app.match_state.replay_index <= 0
	back.pressed.connect(app._replay_step.bind(-1))
	var forward := _make_button(overlay_layer, ">>", Vector2(878, 488), Vector2(100, 52))
	forward.add_theme_font_size_override("font_size", 26)
	forward.disabled = app.match_state.replay_index >= app.match_state.replay_states.size() - 1
	forward.pressed.connect(app._replay_step.bind(1))

	var close := _make_button(overlay_layer, "X", Vector2(958, 24), Vector2(34, 28))
	close.add_theme_font_size_override("font_size", 15)
	close.add_theme_color_override("font_color", Color(1.0, 0.72, 0.62))
	close.add_theme_stylebox_override("normal", _style_box(Color(0.16, 0.045, 0.035, 0.98), Color(0.85, 0.35, 0.28, 0.95), 1, 6))
	close.add_theme_stylebox_override("hover", _style_box(Color(0.28, 0.07, 0.05, 1.0), Color(1.0, 0.55, 0.40), 2, 6))
	close.tooltip_text = "Закрыть повтор"
	close.pressed.connect(app._close_replay)



class_name ReplayControlsScreen
extends OverlayBase

const PANEL_BORDER := UiTheme.PANEL_BORDER
const TEXT_MAIN := UiTheme.TEXT_MAIN
const TEXT_DIM := UiTheme.TEXT_DIM
const GOLD := UiTheme.GOLD

var overlay_layer: Control
var speed_value_label: Label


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


func _on_speed_changed(value: float) -> void:
	app.replay_speed = clampf(value, 0.1, 2.0)
	app.replay_autoplay_elapsed = 0.0
	if speed_value_label != null:
		speed_value_label.text = "%.1f с" % app.replay_speed


func _draw_replay_controls() -> void:
	var strip := ColorRect.new()
	strip.position = Vector2(758, 402)
	strip.size = Vector2(244, 148)
	strip.color = Color(0.012, 0.035, 0.024, 0.92)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay_layer.add_child(strip)
	var mode_title := "ПРОСМОТР" if bool(app.match_state.spectating) else "ПОВТОР"
	_label(
		overlay_layer,
		"%s · ход %d из %d" % [
			mode_title,
			app.match_state.replay_index,
			maxi(0, app.match_state.replay_states.size() - 1),
		],
		Vector2(758, 403),
		Vector2(244, 20),
		13,
		GOLD,
		HORIZONTAL_ALIGNMENT_CENTER
	)
	var rotate := _make_button(overlay_layer, "ПОВЕРНУТЬ ДОСКУ", Vector2(758, 424), Vector2(244, 26))
	rotate.add_theme_font_size_override("font_size", 10)
	rotate.pressed.connect(app._toggle_replay_side)

	_label(
		overlay_layer,
		"СКОРОСТЬ",
		Vector2(766, 452),
		Vector2(120, 14),
		9,
		TEXT_DIM
	)
	speed_value_label = _label(
		overlay_layer,
		"%.1f с" % float(app.replay_speed),
		Vector2(906, 452),
		Vector2(70, 14),
		9,
		GOLD,
		HORIZONTAL_ALIGNMENT_RIGHT
	)
	var speed_slider := HSlider.new()
	speed_slider.position = Vector2(766, 467)
	speed_slider.size = Vector2(212, 16)
	speed_slider.min_value = 0.1
	speed_slider.max_value = 2.0
	speed_slider.step = 0.1
	speed_slider.value = float(app.replay_speed)
	speed_slider.mouse_filter = Control.MOUSE_FILTER_STOP
	speed_slider.tooltip_text = "Время между ходами при автопроигрывании, секунды"
	speed_slider.value_changed.connect(_on_speed_changed)
	overlay_layer.add_child(speed_slider)

	var back := _make_button(overlay_layer, "<<", Vector2(768, 486), Vector2(66, 52))
	back.add_theme_font_size_override("font_size", 22)
	back.disabled = app.match_state.replay_index <= 0
	back.pressed.connect(app._replay_step.bind(-1))
	var play_text := "II" if bool(app.replay_playing) else "▶"
	var play := _make_button(overlay_layer, play_text, Vector2(840, 486), Vector2(66, 52))
	play.add_theme_font_size_override("font_size", 22 if bool(app.replay_playing) else 20)
	play.tooltip_text = (
		"Остановить автопроигрывание" if bool(app.replay_playing) else "Запустить автопроигрывание"
	)
	play.pressed.connect(app._toggle_replay_autoplay)
	var forward := _make_button(overlay_layer, ">>", Vector2(912, 486), Vector2(66, 52))
	forward.add_theme_font_size_override("font_size", 22)
	forward.disabled = app.match_state.replay_index >= app.match_state.replay_states.size() - 1
	forward.pressed.connect(app._replay_step.bind(1))

	var close := _make_button(overlay_layer, "X", Vector2(958, 24), Vector2(34, 28))
	close.add_theme_font_size_override("font_size", 15)
	close.add_theme_color_override("font_color", Color(1.0, 0.72, 0.62))
	close.add_theme_stylebox_override("normal", _style_box(Color(0.16, 0.045, 0.035, 0.98), Color(0.85, 0.35, 0.28, 0.95), 1, 6))
	close.add_theme_stylebox_override("hover", _style_box(Color(0.28, 0.07, 0.05, 1.0), Color(1.0, 0.55, 0.40), 2, 6))
	close.tooltip_text = "Закрыть просмотр" if bool(app.match_state.spectating) else "Закрыть повтор"
	close.pressed.connect(app._close_replay)

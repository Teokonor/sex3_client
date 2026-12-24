class_name ReconnectOverlay
extends OverlayBase

var spinner: Control
var spinner_angle := 0.0


func _build() -> void:
	add_backdrop(0.58)

	spinner = Control.new()
	spinner.position = Vector2(448, 150)
	spinner.size = Vector2(128, 128)
	spinner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spinner.draw.connect(_draw_spinner)
	add_child(spinner)

	var message := label(
		self,
		"Потеряно соединение с сервером. Восстанавливаем",
		Vector2(62, 318),
		Vector2(900, 120),
		32,
		UiTheme.GOLD,
		HORIZONTAL_ALIGNMENT_CENTER
	)
	message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _process(delta: float) -> void:
	spinner_angle = fmod(spinner_angle + delta * 4.2, TAU)
	if spinner != null:
		spinner.queue_redraw()


func _draw_spinner() -> void:
	if spinner == null:
		return
	var center := spinner.size * 0.5
	var radius := 46.0
	spinner.draw_arc(
		center,
		radius,
		0.0,
		TAU,
		72,
		Color(0.95, 0.93, 0.84, 0.16),
		10.0,
		true
	)
	spinner.draw_arc(
		center,
		radius,
		spinner_angle,
		spinner_angle + PI * 1.55,
		56,
		UiTheme.GOLD,
		10.0,
		true
	)

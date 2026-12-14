class_name ExitConfirmOverlay
extends OverlayBase


func _build() -> void:
	add_backdrop(0.74)
	var panel := add_panel(Vector2(252, 158), Vector2(520, 260), 14)

	label(
		panel,
		"ВЫЙТИ ИЗ ИГРЫ?",
		Vector2(0, 34),
		Vector2(520, 34),
		24,
		UiTheme.GOLD,
		HORIZONTAL_ALIGNMENT_CENTER
	)
	var body := label(
		panel,
		"Сопернику будет засчитана победа.",
		Vector2(40, 94),
		Vector2(440, 40),
		14,
		UiTheme.TEXT_MAIN,
		HORIZONTAL_ALIGNMENT_CENTER
	)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var yes_button := button(panel, "ДА, ВЫЙТИ", Vector2(40, 190), Vector2(190, 38))
	yes_button.pressed.connect(app._confirm_exit)
	var no_button := button(panel, "ОТМЕНА", Vector2(290, 190), Vector2(190, 38))
	no_button.pressed.connect(app._cancel_exit)

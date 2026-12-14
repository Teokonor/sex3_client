class_name StrengthChoiceScreen
extends OverlayBase


func _build() -> void:
	add_backdrop(0.55)
	var panel := add_panel(Vector2(302, 220), Vector2(420, 200), 12)

	label(
		panel,
		"STRENGTH",
		Vector2(0, 12),
		Vector2(420, 28),
		22,
		UiTheme.GOLD,
		HORIZONTAL_ALIGNMENT_CENTER
	)
	label(
		panel,
		"Повысить или понизить номинал выбранной карты?",
		Vector2(20, 46),
		Vector2(380, 20),
		11,
		UiTheme.TEXT_DIM,
		HORIZONTAL_ALIGNMENT_CENTER
	)
	var increase := button(panel, "+1", Vector2(50, 92), Vector2(140, 48))
	increase.add_theme_font_size_override("font_size", 20)
	increase.pressed.connect(app._on_strength_delta.bind(1))
	var decrease := button(panel, "−1", Vector2(230, 92), Vector2(140, 48))
	decrease.add_theme_font_size_override("font_size", 20)
	decrease.pressed.connect(app._on_strength_delta.bind(-1))

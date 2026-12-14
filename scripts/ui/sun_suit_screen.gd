class_name SunSuitScreen
extends OverlayBase


func _build() -> void:
	add_backdrop(0.55)
	var panel := add_panel(Vector2(262, 190), Vector2(500, 240), 12)

	label(
		panel,
		"THE SUN",
		Vector2(0, 12),
		Vector2(500, 28),
		22,
		UiTheme.GOLD,
		HORIZONTAL_ALIGNMENT_CENTER
	)
	label(
		panel,
		"Выберите новую масть для общей карты",
		Vector2(20, 46),
		Vector2(460, 20),
		11,
		UiTheme.TEXT_DIM,
		HORIZONTAL_ALIGNMENT_CENTER
	)
	var suits := [["c", "♣ КРЕСТИ"], ["s", "♠ ПИКИ"], ["h", "♥ ЧЕРВИ"], ["d", "♦ БУБИ"]]
	for i in range(suits.size()):
		var key := String(suits[i][0])
		var suit_button := button(
			panel,
			String(suits[i][1]),
			Vector2(35 + (i % 2) * 235, 92 + (i / 2) * 54),
			Vector2(195, 40)
		)
		suit_button.add_theme_font_size_override("font_size", 13)
		suit_button.pressed.connect(app._on_sun_suit.bind(key))

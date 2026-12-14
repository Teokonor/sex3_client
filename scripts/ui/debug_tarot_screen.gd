class_name DebugTarotScreen
extends OverlayBase


func _build() -> void:
	var panel := add_panel(
		Vector2(140, 468),
		Vector2(744, 104),
		8,
		Color(0.76, 0.55, 1.0, 0.95),
		Color(0.035, 0.02, 0.06, 0.98)
	)

	label(
		panel,
		"РЕЖИМ ОТЛАДКИ ТАРО: выберите клетку, затем любую карту таро.",
		Vector2(10, 2),
		Vector2(724, 18),
		10,
		Color(0.88, 0.80, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER
	)
	var buttons := {}
	for i in range(ClientData.TAROT_CHOICES.size()):
		var tarot_id := String(ClientData.TAROT_CHOICES[i])
		var col := i % 6
		var row := int(i / 6.0)
		var tarot_button := button(
			panel,
			app._tarot_label(tarot_id),
			Vector2(6 + col * 122, 24 + row * 19),
			Vector2(116, 17)
		)
		tarot_button.add_theme_font_size_override("font_size", 8)
		tarot_button.pressed.connect(app._on_debug_tarot_choice.bind(tarot_id))
		buttons[tarot_id] = tarot_button
	app.debug_tarot_buttons = buttons
	UiFactory.style_choice_buttons(buttons, app.debug_tarot_choice, UiTheme.GOLD)

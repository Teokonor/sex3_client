class_name TarotHelpOverlay
extends OverlayBase


func _build() -> void:
	add_backdrop(0.78)
	var panel := add_panel(
		Vector2(252, 150),
		Vector2(520, 270),
		12,
		Color(0.76, 0.55, 1.0, 0.95),
		Color(0.025, 0.070, 0.048, 0.99)
	)

	var title: String = app._tarot_label(app.tarot_help_id).to_upper()
	label(
		panel,
		title,
		Vector2(0, 16),
		Vector2(520, 32),
		22,
		Color(0.90, 0.78, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER
	)
	var description := String(
		ClientData.TAROT_DESCRIPTIONS.get(
			app.tarot_help_id, "Описание пока отсутствует."
		)
	)
	var text := RichTextLabel.new()
	text.position = Vector2(28, 64)
	text.size = Vector2(464, 130)
	text.bbcode_enabled = false
	text.fit_content = false
	text.scroll_active = false
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_theme_font_size_override("normal_font_size", 11)
	text.add_theme_color_override("default_color", UiTheme.TEXT_MAIN)
	text.text = description
	panel.add_child(text)

	var close := button(panel, "ПОНЯТНО", Vector2(170, 210), Vector2(180, 38))
	close.pressed.connect(app._close_tarot_help)

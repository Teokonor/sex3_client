class_name VersionHistoryOverlay
extends OverlayBase


func _build() -> void:
	add_backdrop(0.86)
	var panel := add_panel(Vector2(232, 60), Vector2(560, 430))

	label(
		panel,
		"ИСТОРИЯ ВЕРСИЙ",
		Vector2(0, 14),
		Vector2(560, 30),
		22,
		UiTheme.GOLD,
		HORIZONTAL_ALIGNMENT_CENTER
	)
	var text := RichTextLabel.new()
	text.position = Vector2(34, 58)
	text.size = Vector2(492, 306)
	text.bbcode_enabled = false
	text.fit_content = false
	text.scroll_active = true
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_theme_font_size_override("normal_font_size", 13)
	text.add_theme_color_override("default_color", UiTheme.TEXT_MAIN)
	text.text = ClientData.VERSION_HISTORY_TEXT
	panel.add_child(text)

	var back := button(panel, "НАЗАД", Vector2(190, 376), Vector2(180, 36))
	back.pressed.connect(app._close_version_history)

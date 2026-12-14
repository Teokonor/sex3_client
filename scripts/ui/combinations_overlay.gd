class_name CombinationsOverlay
extends OverlayBase


func _build() -> void:
	add_backdrop(0.86)
	var panel := add_panel(Vector2(182, 48), Vector2(660, 480))

	label(
		panel,
		"КОМБИНАЦИИ",
		Vector2(0, 10),
		Vector2(660, 30),
		22,
		UiTheme.GOLD,
		HORIZONTAL_ALIGNMENT_CENTER
	)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(24, 50)
	scroll.size = Vector2(612, 340)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)

	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 2)
	scroll.add_child(list)

	for entry in ClientData.COMBINATION_EXAMPLES:
		var row := HBoxContainer.new()
		row.custom_minimum_size = Vector2(0, 92)
		row.add_theme_constant_override("separation", 8)
		list.add_child(row)
		var name_label := label(
			row,
			String(entry["name"]),
			Vector2.ZERO,
			Vector2(105, 88),
			12,
			UiTheme.TEXT_MAIN
		)
		name_label.custom_minimum_size = Vector2(105, 0)
		name_label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		for card_id in entry["cards"]:
			var card := TextureRect.new()
			card.texture = app._texture_for_card(String(card_id))
			card.custom_minimum_size = Vector2(89, 89)
			card.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			card.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			card.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(card)

	label(
		panel,
		"The Magician: для стрита, флеша, стрит-флеша и роял-флеша достаточно 4 карт.",
		Vector2(30, 394),
		Vector2(600, 18),
		9,
		UiTheme.TEXT_DIM,
		HORIZONTAL_ALIGNMENT_CENTER
	)
	var back := button(panel, "НАЗАД", Vector2(240, 420), Vector2(180, 36))
	back.pressed.connect(app._close_combinations)

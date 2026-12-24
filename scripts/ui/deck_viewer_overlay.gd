class_name DeckViewerOverlay
extends OverlayBase

const SUIT_ORDER := ["h", "d", "c", "s"]
const GRID_VIEW_SIZE := Vector2(584, 342)
const CARD_GAP := 6


func _build() -> void:
	add_backdrop(0.86)
	var is_deck: bool = String(app.deck_viewer_mode) == "deck"
	var cards: Array = app.match_state.deck_cards if is_deck else app.match_state.discard_cards
	var ordered := _ordered_cards(cards)
	var panel := add_panel(Vector2(182, 48), Vector2(660, 480))

	label(
		panel,
		"КОЛОДА" if is_deck else "СБРОС",
		Vector2(0, 12),
		Vector2(660, 30),
		22,
		UiTheme.GOLD,
		HORIZONTAL_ALIGNMENT_CENTER
	)
	label(
		panel,
		"Карт в стопке: %d" % ordered.size(),
		Vector2(0, 44),
		Vector2(660, 18),
		11,
		UiTheme.TEXT_DIM,
		HORIZONTAL_ALIGNMENT_CENTER
	)

	if ordered.is_empty():
		label(
			panel,
			"Стопка пуста.",
			Vector2(38, 74),
			Vector2(584, 342),
			15,
			UiTheme.TEXT_DIM,
			HORIZONTAL_ALIGNMENT_CENTER
		)
	else:
		_build_cards_grid(panel, ordered)

	var back := button(panel, "НАЗАД", Vector2(240, 424), Vector2(180, 36))
	back.pressed.connect(app._close_deck_viewer)


func _build_cards_grid(panel: Panel, cards: Array) -> void:
	# Размер карт — как у карт на игровом поле при текущем размере поля.
	var card_size: float = maxf(24.0, app._board_cell_size() - 3.0)
	var columns := maxi(1, int(floor((GRID_VIEW_SIZE.x + CARD_GAP) / (card_size + CARD_GAP))))

	var scroll := ScrollContainer.new()
	scroll.position = Vector2(38, 74)
	scroll.size = GRID_VIEW_SIZE
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	panel.add_child(scroll)

	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", CARD_GAP)
	grid.add_theme_constant_override("v_separation", CARD_GAP)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	scroll.add_child(grid)

	for card in cards:
		if not card is Dictionary:
			continue
		var texture_rect := TextureRect.new()
		texture_rect.texture = card.get("texture", null)
		texture_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		texture_rect.stretch_mode = TextureRect.STRETCH_SCALE
		texture_rect.custom_minimum_size = Vector2(card_size, card_size)
		texture_rect.size = Vector2(card_size, card_size)
		texture_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_rect.tooltip_text = app._card_label(card)
		grid.add_child(texture_rect)


func _ordered_cards(cards: Array) -> Array:
	# Сначала двойки, затем тройки и так до тузов; внутри номинала —
	# черви, бубны, крести, пики. В конце ликвидации, затем защиты.
	var ordered: Array = []
	for rank in range(2, 15):
		for suit in SUIT_ORDER:
			for card in cards:
				if not card is Dictionary:
					continue
				if String(card.get("kind", "card")) != "card":
					continue
				if int(card.get("rank", 0)) == rank and String(card.get("suit", "")) == suit:
					ordered.append(card)
	for special_kind in ["eliminate", "protect"]:
		for card in cards:
			if card is Dictionary and String(card.get("kind", "card")) == special_kind:
				ordered.append(card)
	return ordered

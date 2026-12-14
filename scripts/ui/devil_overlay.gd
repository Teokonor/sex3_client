class_name DevilOverlay
extends OverlayBase

const RANKS := ["2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K", "A"]


func _build() -> void:
	var panel := add_panel(
		Vector2(200, 292),
		Vector2(624, 244),
		10,
		Color(0.76, 0.55, 1.0, 0.95),
		Color(0.035, 0.02, 0.06, 0.99)
	)

	label(
		panel,
		"THE DEVIL",
		Vector2(0, 8),
		Vector2(624, 24),
		20,
		Color(0.88, 0.72, 1.0),
		HORIZONTAL_ALIGNMENT_CENTER
	)
	label(
		panel,
		"Создать любую карту в свободной общей ячейке.",
		Vector2(20, 34),
		Vector2(584, 18),
		10,
		UiTheme.TEXT_DIM,
		HORIZONTAL_ALIGNMENT_CENTER
	)

	var suit_buttons := {}
	var suits := [["c", "♣ КРЕСТИ"], ["s", "♠ ПИКИ"], ["h", "♥ ЧЕРВИ"], ["d", "♦ БУБИ"]]
	for i in range(suits.size()):
		var key := String(suits[i][0])
		var suit_button := button(
			panel,
			String(suits[i][1]),
			Vector2(24 + i * 146, 60),
			Vector2(136, 28)
		)
		suit_button.add_theme_font_size_override("font_size", 10)
		suit_button.pressed.connect(app._on_devil_suit.bind(key))
		suit_buttons[key] = suit_button
	UiFactory.style_choice_buttons(suit_buttons, app.tarot_devil_suit, UiTheme.GOLD)

	var rank_buttons := {}
	for i in range(13):
		var rank := i + 2
		var rank_button := button(
			panel,
			RANKS[i],
			Vector2(18 + i * 46, 104),
			Vector2(42, 28)
		)
		rank_button.add_theme_font_size_override("font_size", 9)
		rank_button.pressed.connect(app._on_devil_rank.bind(rank))
		rank_buttons[rank] = rank_button
	UiFactory.style_choice_buttons(rank_buttons, app.tarot_devil_rank, UiTheme.GOLD)

	var confirm := button(panel, "ВЫЛОЖИТЬ КАРТУ", Vector2(212, 156), Vector2(200, 36))
	confirm.add_theme_font_size_override("font_size", 12)
	confirm.disabled = (
		String(app.tarot_devil_suit).is_empty() or int(app.tarot_devil_rank) == 0
	)
	confirm.pressed.connect(app._confirm_devil)

class_name FindMatchScreen
extends OverlayBase

const PASTE_ICON := preload("res://sprites/paste_icon.svg")


func _build() -> void:
	add_backdrop(0.78)
	var panel := add_panel(Vector2(182, 108), Vector2(660, 350), 14)

	label(
		panel,
		"ПОИСК МАТЧА",
		Vector2(0, 12),
		Vector2(660, 32),
		22,
		UiTheme.GOLD,
		HORIZONTAL_ALIGNMENT_CENTER
	)
	label(
		panel,
		"Подключитесь к открытой комнате или введите код закрытой.",
		Vector2(30, 46),
		Vector2(600, 18),
		10,
		UiTheme.TEXT_DIM,
		HORIZONTAL_ALIGNMENT_CENTER
	)

	var open_button := button(
		panel,
		"ПОДКЛЮЧИТЬСЯ К ОТКРЫТОЙ КОМНАТЕ",
		Vector2(30, 80),
		Vector2(600, 42)
	)
	open_button.add_theme_font_size_override("font_size", 13)
	open_button.pressed.connect(app._on_find_open_match_pressed)

	label(
		panel,
		"ЗАКРЫТАЯ КОМНАТА · ШЕСТИЗНАЧНЫЙ КОД",
		Vector2(30, 132),
		Vector2(600, 18),
		10,
		UiTheme.TEXT_DIM,
		HORIZONTAL_ALIGNMENT_CENTER
	)

	var code_input := LineEdit.new()
	code_input.position = Vector2(30, 160)
	code_input.size = Vector2(190, 40)
	code_input.max_length = 6
	code_input.text = String(app.find_match_code)
	code_input.placeholder_text = "000000"
	code_input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	code_input.mouse_filter = Control.MOUSE_FILTER_STOP
	code_input.add_theme_font_size_override("font_size", 18)
	code_input.add_theme_color_override("font_color", UiTheme.TEXT_MAIN)
	code_input.add_theme_color_override("font_placeholder_color", Color(0.62, 0.68, 0.60, 0.65))
	code_input.add_theme_stylebox_override(
		"normal",
		UiFactory.input_style_box(Color(0.02, 0.06, 0.04, 0.96), Color(0.55, 0.49, 0.29, 0.8), 1, 6)
	)
	code_input.add_theme_stylebox_override(
		"focus",
		UiFactory.input_style_box(Color(0.035, 0.10, 0.065, 0.98), UiTheme.GOLD, 2, 6)
	)
	code_input.text_changed.connect(app._on_find_match_code_changed)
	panel.add_child(code_input)

	var paste_button := button(panel, "", Vector2(228, 160), Vector2(44, 40))
	_add_button_icon(paste_button, PASTE_ICON)
	paste_button.tooltip_text = "Вставить из буфера обмена"
	paste_button.pressed.connect(app._paste_find_match_code)

	var private_button := button(
		panel,
		"ПОДКЛЮЧИТЬСЯ К ЗАКРЫТОЙ КОМНАТЕ",
		Vector2(280, 160),
		Vector2(350, 40)
	)
	private_button.add_theme_font_size_override("font_size", 10)
	private_button.pressed.connect(app._on_find_private_match_pressed)

	if not String(app.find_match_error).is_empty():
		label(
			panel,
			String(app.find_match_error),
			Vector2(30, 210),
			Vector2(600, 22),
			11,
			Color(1.0, 0.45, 0.40),
			HORIZONTAL_ALIGNMENT_CENTER
		)

	label(
		panel,
		"Код создаётся при выборе «Создать приватный» и состоит из 6 цифр.",
		Vector2(30, 240),
		Vector2(600, 18),
		9,
		UiTheme.TEXT_DIM,
		HORIZONTAL_ALIGNMENT_CENTER
	)
	var back := button(panel, "НАЗАД", Vector2(240, 286), Vector2(180, 38))
	back.pressed.connect(app._close_find_match_panel)


func _add_button_icon(target: Button, texture: Texture2D) -> void:
	var icon := TextureRect.new()
	icon.texture = texture
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.position = Vector2(11, 9)
	icon.size = Vector2(22, 22)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	target.add_child(icon)

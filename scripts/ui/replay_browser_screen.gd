class_name ReplayBrowserScreen
extends OverlayBase

const PANEL_BORDER := UiTheme.PANEL_BORDER
const TEXT_MAIN := UiTheme.TEXT_MAIN
const TEXT_DIM := UiTheme.TEXT_DIM
const GOLD := UiTheme.GOLD

var overlay_layer: Control


func _build() -> void:
	overlay_layer = self
	_draw_replay_browser()


func _label(
	parent: Node,
	text_value: String,
	position: Vector2,
	label_size: Vector2,
	font_size: int,
	color: Color,
	alignment := HORIZONTAL_ALIGNMENT_LEFT
) -> Label:
	return UiFactory.label(
		parent, text_value, position, label_size, font_size, color, alignment
	)


func _make_button(
	parent: Control,
	text_value: String,
	position: Vector2,
	button_size: Vector2
) -> Button:
	return UiFactory.make_button(parent, text_value, position, button_size)


func _style_box(
	bg: Color,
	border: Color,
	border_width: int,
	radius: int
) -> StyleBoxFlat:
	return UiFactory.style_box(bg, border, border_width, radius)


func _add_replay_option(option: OptionButton, all_text: String, values: Array, selected: String) -> void:
	option.add_item(all_text)
	option.set_item_metadata(0, "")
	var selected_index := 0
	for i in range(values.size()):
		var value := String(values[i])
		option.add_item(value)
		option.set_item_metadata(i + 1, value)
		if value == selected:
			selected_index = i + 1
	option.select(selected_index)
	option.add_theme_font_size_override("font_size", 11)


func _draw_replay_browser() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.005, 0.012, 0.008, 0.82)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay_layer.add_child(dim)

	var panel := Panel.new()
	panel.position = Vector2(112, 40)
	panel.size = Vector2(800, 500)
	panel.add_theme_stylebox_override("panel", _style_box(Color(0.025, 0.070, 0.048, 0.99), PANEL_BORDER, 2, 12))
	overlay_layer.add_child(panel)

	_label(panel, "ПОВТОРЫ", Vector2(0, 10), Vector2(800, 28), 22, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_label(panel, "СЕРВЕР", Vector2(24, 44), Vector2(100, 18), 11, TEXT_DIM)
	var local_button := _make_button(panel, "ЛОКАЛ", Vector2(130, 62), Vector2(100, 30))
	local_button.add_theme_font_size_override("font_size", 10)
	local_button.pressed.connect(app._replay_connect.bind("local"))
	app._style_server_button(local_button, "local")
	var global_button := _make_button(panel, "ГЛОБАЛ", Vector2(240, 62), Vector2(100, 30))
	global_button.add_theme_font_size_override("font_size", 10)
	global_button.pressed.connect(app._replay_connect.bind("global"))
	app._style_server_button(global_button, "global")
	if not app.replay_server_mode.is_empty():
		# Подсветить выбранный в меню повторов сервер.
		var selected_button := local_button if app.replay_server_mode == "local" else global_button
		selected_button.add_theme_stylebox_override("normal", _style_box(Color(0.10, 0.26, 0.16, 0.98), GOLD, 2, 6))

	var years: Array = app._replay_years()
	app.replay_year_option = OptionButton.new()
	app.replay_year_option.position = Vector2(390, 62)
	app.replay_year_option.size = Vector2(120, 30)
	_add_replay_option(app.replay_year_option, "Все годы", years, app.replay_year)
	app.replay_year_option.item_selected.connect(app._on_replay_year_selected)
	panel.add_child(app.replay_year_option)

	var months: Array = app._replay_months()
	app.replay_month_option = OptionButton.new()
	app.replay_month_option.position = Vector2(520, 62)
	app.replay_month_option.size = Vector2(120, 30)
	_add_replay_option(app.replay_month_option, "Все месяцы", months, app.replay_month)
	app.replay_month_option.item_selected.connect(app._on_replay_month_selected)
	panel.add_child(app.replay_month_option)

	var days: Array = app._replay_days()
	app.replay_day_option = OptionButton.new()
	app.replay_day_option.position = Vector2(650, 62)
	app.replay_day_option.size = Vector2(120, 30)
	_add_replay_option(app.replay_day_option, "Все дни", days, app.replay_day)
	app.replay_day_option.item_selected.connect(app._on_replay_day_selected)
	panel.add_child(app.replay_day_option)

	_label(panel, "Поиск по никнейму игрока:", Vector2(24, 104), Vector2(260, 18), 10, TEXT_DIM)
	if app.replay_server_mode.is_empty():
		_label(panel, "Выберите сервер, чтобы загрузить список повторов.", Vector2(0, 220), Vector2(800, 30), 14, TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
	elif app.replay_loading:
		_label(panel, "Загрузка...", Vector2(0, 220), Vector2(800, 30), 14, TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
	elif not app.replay_error.is_empty():
		_label(panel, app.replay_error, Vector2(40, 220), Vector2(720, 30), 12, Color(1.0, 0.45, 0.40), HORIZONTAL_ALIGNMENT_CENTER)
	else:
		var filtered: Array = app._filtered_replays()
		if filtered.is_empty():
			_label(panel, "Повторы не найдены.", Vector2(0, 220), Vector2(800, 30), 14, TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
		else:
			var scroll := ScrollContainer.new()
			scroll.position = Vector2(20, 146)
			scroll.size = Vector2(760, 280)
			scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
			panel.add_child(scroll)
			var list := VBoxContainer.new()
			list.custom_minimum_size = Vector2(740, 0)
			list.add_theme_constant_override("separation", 4)
			scroll.add_child(list)
			for item in filtered:
				var started := String(item.get("started_at", "")).replace("T", " ")
				if started.length() >= 16:
					started = started.substr(0, 16)
				var label := "%-16s  %s vs %s  ·  %s" % [
					started,
					String(item.get("white", "?")),
					String(item.get("black", "?")),
					String(item.get("result", "")),
				]
				var button := _make_button(list, label, Vector2.ZERO, Vector2(740, 28))
				button.add_theme_font_size_override("font_size", 10)
				button.alignment = HORIZONTAL_ALIGNMENT_LEFT
				button.pressed.connect(app._request_replay.bind(String(item.get("id", ""))))

	var close_button := _make_button(panel, "НАЗАД", Vector2(320, 440), Vector2(160, 36))
	close_button.pressed.connect(app._close_replay_browser)



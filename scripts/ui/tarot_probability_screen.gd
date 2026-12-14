class_name TarotProbabilityScreen
extends OverlayBase

const PANEL_BORDER := UiTheme.PANEL_BORDER
const TEXT_MAIN := UiTheme.TEXT_MAIN
const TEXT_DIM := UiTheme.TEXT_DIM
const GOLD := UiTheme.GOLD

var overlay_layer: Control
var tarot_spawn_mode_buttons := {}
var tarot_prob_tab_buttons := {}
var tarot_cell_prob_slider: HSlider
var tarot_cell_prob_label: Label
var tarot_prob_sliders: Array = []
var tarot_prob_labels: Array = []
var tarot_prob_sum_label: Label


func _build() -> void:
	overlay_layer = self
	_draw_tarot_probability_panel()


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


func _style_choice_buttons(buttons: Dictionary, selected) -> void:
	UiFactory.style_choice_buttons(buttons, selected, UiTheme.GOLD)


func _style_box(
	bg: Color,
	border: Color,
	border_width: int,
	radius: int
) -> StyleBoxFlat:
	return UiFactory.style_box(bg, border, border_width, radius)


func _tarot_prob_values() -> Array[int]:
	if app.tarot_prob_tab == "refill":
		return app.settings_store.tarot_refill_probabilities
	return app.settings_store.tarot_probabilities


func _set_tarot_prob_values(values: Array[int]) -> void:
	if app.tarot_prob_tab == "refill":
		app.settings_store.tarot_refill_probabilities = values
		app.settings_store.game_settings["tarot_refill_probabilities"] = app.settings_store.tarot_refill_probabilities
	else:
		app.settings_store.tarot_probabilities = values
		app.settings_store.game_settings["tarot_probabilities"] = app.settings_store.tarot_probabilities


func _select_tarot_prob_tab(tab: String) -> void:
	if tab != "start" and tab != "refill":
		return
	app.tarot_prob_tab = tab
	app._render()


func _copy_start_tarot_probabilities() -> void:
	var copied: Array[int] = []
	for item in app.settings_store.tarot_probabilities:
		copied.append(int(item))
	app.settings_store.tarot_refill_probabilities = copied
	app.settings_store.game_settings["tarot_refill_probabilities"] = app.settings_store.tarot_refill_probabilities
	app.settings_store.save_game()
	app._render()


func _select_tarot_spawn_mode(mode: String) -> void:
	if mode != "count" and mode != "per_cell":
		return
	app.settings_store.tarot_spawn_mode = mode
	app.settings_store.game_settings["tarot_spawn_mode"] = mode
	app.settings_store.save_game()
	app._render()


func _on_tarot_cell_probability_changed(value: float) -> void:
	app.settings_store.tarot_cell_probability = clampi(int(value), 0, 100)
	app.settings_store.game_settings["tarot_cell_probability"] = app.settings_store.tarot_cell_probability
	if tarot_cell_prob_label != null:
		tarot_cell_prob_label.text = "%d%%" % app.settings_store.tarot_cell_probability
	app.settings_store.save_game()


func _draw_tarot_probability_panel() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.005, 0.012, 0.008, 0.86)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay_layer.add_child(dim)

	var panel := Panel.new()
	panel.position = Vector2(232, 60)
	panel.size = Vector2(560, 450)
	panel.add_theme_stylebox_override("panel", _style_box(Color(0.025, 0.070, 0.048, 0.99), PANEL_BORDER, 2, 12))
	overlay_layer.add_child(panel)

	_label(panel, "ВЕРОЯТНОСТИ ТАРО", Vector2(0, 8), Vector2(560, 28), 21, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	tarot_spawn_mode_buttons = {}
	var count_button := _make_button(panel, "ПО КОЛИЧЕСТВУ", Vector2(80, 38), Vector2(190, 26))
	count_button.add_theme_font_size_override("font_size", 9)
	count_button.pressed.connect(_select_tarot_spawn_mode.bind("count"))
	tarot_spawn_mode_buttons["count"] = count_button
	var cell_button := _make_button(panel, "ПО КЛЕТКАМ", Vector2(290, 38), Vector2(190, 26))
	cell_button.add_theme_font_size_override("font_size", 9)
	cell_button.pressed.connect(_select_tarot_spawn_mode.bind("per_cell"))
	tarot_spawn_mode_buttons["per_cell"] = cell_button
	_style_choice_buttons(tarot_spawn_mode_buttons, app.settings_store.tarot_spawn_mode)

	tarot_prob_sliders = []
	tarot_prob_labels = []
	tarot_prob_sum_label = null
	tarot_cell_prob_slider = null
	tarot_cell_prob_label = null

	if app.settings_store.tarot_spawn_mode == "per_cell":
		_label(panel, "Каждая пустая клетка независимо становится таро с заданным шансом.", Vector2(30, 72), Vector2(500, 18), 10, TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
		_label(panel, "Вероятность таро на клетку", Vector2(40, 118), Vector2(220, 26), 11, TEXT_MAIN)
		tarot_cell_prob_slider = HSlider.new()
		tarot_cell_prob_slider.position = Vector2(270, 121)
		tarot_cell_prob_slider.size = Vector2(180, 24)
		tarot_cell_prob_slider.min_value = 0
		tarot_cell_prob_slider.max_value = 100
		tarot_cell_prob_slider.step = 1
		tarot_cell_prob_slider.value = app.settings_store.tarot_cell_probability
		tarot_cell_prob_slider.mouse_filter = Control.MOUSE_FILTER_STOP
		tarot_cell_prob_slider.value_changed.connect(_on_tarot_cell_probability_changed)
		panel.add_child(tarot_cell_prob_slider)
		tarot_cell_prob_label = _label(panel, "%d%%" % app.settings_store.tarot_cell_probability, Vector2(460, 118), Vector2(60, 26), 12, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
		_label(panel, "Лимита на количество таро нет: таро может занять всё поле.", Vector2(40, 166), Vector2(480, 18), 10, TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
		_label(panel, "Настройка применяется при старте и при обновлении клеток.", Vector2(40, 190), Vector2(480, 18), 10, TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
		var cell_back := _make_button(panel, "НАЗАД", Vector2(190, 392), Vector2(180, 36))
		cell_back.pressed.connect(app._close_tarot_prob_panel)
		return

	tarot_prob_tab_buttons = {}
	var start_tab := _make_button(panel, "СТАРТ", Vector2(140, 68), Vector2(130, 26))
	start_tab.add_theme_font_size_override("font_size", 10)
	start_tab.pressed.connect(_select_tarot_prob_tab.bind("start"))
	tarot_prob_tab_buttons["start"] = start_tab
	var refill_tab := _make_button(panel, "ПРИ ОБНОВЛЕНИИ", Vector2(290, 68), Vector2(130, 26))
	refill_tab.add_theme_font_size_override("font_size", 10)
	refill_tab.pressed.connect(_select_tarot_prob_tab.bind("refill"))
	tarot_prob_tab_buttons["refill"] = refill_tab
	_style_choice_buttons(tarot_prob_tab_buttons, app.tarot_prob_tab)

	var subtitle := "Шанс выпадения 1–5 карт на старте. Остаток — шанс, что таро не выпадет."
	if app.tarot_prob_tab == "refill":
		subtitle = "Шанс выпадения 1–5 карт при обновлении после 3 общих карт."
	_label(panel, subtitle, Vector2(30, 98), Vector2(500, 18), 10, TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)

	var values := _tarot_prob_values()
	for i in range(5):
		var y := 122 + i * 42
		_label(panel, "%d карт(ы)" % (i + 1), Vector2(28, y), Vector2(100, 26), 11, TEXT_MAIN)
		var slider := HSlider.new()
		slider.position = Vector2(140, y + 2)
		slider.size = Vector2(300, 24)
		slider.min_value = 0
		slider.max_value = 100
		slider.step = 1
		slider.value = values[i]
		slider.mouse_filter = Control.MOUSE_FILTER_STOP
		slider.value_changed.connect(_on_tarot_probability_changed.bind(i))
		panel.add_child(slider)
		tarot_prob_sliders.append(slider)
		var value_label := _label(panel, "%d%%" % values[i], Vector2(452, y), Vector2(70, 26), 12, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
		value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		tarot_prob_labels.append(value_label)
	var sum_label := _label(panel, "", Vector2(30, 338), Vector2(500, 20), 11, TEXT_MAIN, HORIZONTAL_ALIGNMENT_CENTER)
	tarot_prob_sum_label = sum_label
	_refresh_tarot_probability_labels(sum_label)
	if app.tarot_prob_tab == "refill":
		var copy_button := _make_button(panel, "КАК НА СТАРТЕ", Vector2(190, 362), Vector2(180, 28))
		copy_button.add_theme_font_size_override("font_size", 10)
		copy_button.pressed.connect(_copy_start_tarot_probabilities)
	var back_y := 398.0 if app.tarot_prob_tab == "refill" else 374.0
	var back := _make_button(panel, "НАЗАД", Vector2(190, back_y), Vector2(180, 36))
	back.pressed.connect(app._close_tarot_prob_panel)


func _refresh_tarot_probability_labels(sum_label: Label = null) -> void:
	var values := _tarot_prob_values()
	var total := 0
	for i in range(values.size()):
		total += values[i]
		if i < tarot_prob_labels.size() and tarot_prob_labels[i] != null:
			tarot_prob_labels[i].text = "%d%%" % values[i]
	if sum_label != null:
		sum_label.text = "Сумма: %d%%. Остаток на «без таро»: %d%%." % [total, 100 - total]


func _on_tarot_probability_changed(value: float, index: int) -> void:
	var values: Array[int] = []
	for item in _tarot_prob_values():
		values.append(int(item))
	values[index] = int(value)
	if index > 0:
		values[index] = mini(values[index], values[index - 1])
	for i in range(index + 1, 5):
		values[i] = mini(values[i], values[index])
	var total := 0
	for item in values:
		total += item
	if total > 100:
		values[index] = maxi(0, values[index] - (total - 100))
		for i in range(index + 1, 5):
			values[i] = mini(values[i], values[index])
	_set_tarot_prob_values(values)
	app.settings_store.save_game()
	for i in range(tarot_prob_sliders.size()):
		tarot_prob_sliders[i].set_value_no_signal(_tarot_prob_values()[i])
	_refresh_tarot_probability_labels(tarot_prob_sum_label)



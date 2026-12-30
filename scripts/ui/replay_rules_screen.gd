class_name ReplayRulesScreen
extends OverlayBase

const PANEL_BORDER := UiTheme.PANEL_BORDER
const TEXT_MAIN := UiTheme.TEXT_MAIN
const TEXT_DIM := UiTheme.TEXT_DIM
const GOLD := UiTheme.GOLD

var overlay_layer: Control


func _build() -> void:
	overlay_layer = self
	_draw_replay_rules()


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


func _draw_replay_rules() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.005, 0.012, 0.008, 0.86)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay_layer.add_child(dim)

	var panel := Panel.new()
	panel.position = Vector2(180, 50)
	panel.size = Vector2(664, 470)
	panel.add_theme_stylebox_override("panel", _style_box(Color(0.025, 0.070, 0.048, 0.99), PANEL_BORDER, 2, 12))
	overlay_layer.add_child(panel)
	_label(panel, "ПРАВИЛА ЭТОЙ ПАРТИИ", Vector2(0, 12), Vector2(664, 30), 22, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	var rules := RichTextLabel.new()
	rules.position = Vector2(24, 50)
	rules.size = Vector2(616, 340)
	rules.bbcode_enabled = false
	rules.fit_content = false
	rules.scroll_active = true
	rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rules.add_theme_font_size_override("normal_font_size", 11)
	rules.add_theme_color_override("default_color", TEXT_MAIN)
	rules.text = app.replay_rules_text
	panel.add_child(rules)
	var go_text := "ПЕРЕЙТИ К МАТЧУ" if bool(app.match_state.spectating) else "ПЕРЕЙТИ К ПАРТИИ"
	var button := _make_button(panel, go_text, Vector2(212, 404), Vector2(240, 40))
	button.add_theme_font_size_override("font_size", 14)
	button.pressed.connect(app._dismiss_replay_rules)



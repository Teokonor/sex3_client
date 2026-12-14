class_name OverlayBase
extends Control

var app: Control
var version := ""


func setup(host: Control, app_version: String = "") -> void:
	app = host
	if not app_version.is_empty():
		version = app_version
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()


func _build() -> void:
	pass


func add_backdrop(alpha: float = 0.86) -> ColorRect:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.005, 0.012, 0.008, alpha)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	return dim


func add_panel(
	position: Vector2,
	panel_size: Vector2,
	radius: int = 12,
	border: Color = UiTheme.PANEL_BORDER,
	bg: Color = UiTheme.PANEL_BG
) -> Panel:
	var panel := Panel.new()
	panel.position = position
	panel.size = panel_size
	panel.add_theme_stylebox_override(
		"panel", UiFactory.style_box(bg, border, 2, radius)
	)
	add_child(panel)
	return panel


func label(
	parent: Node,
	text: String,
	position: Vector2,
	label_size: Vector2,
	font_size: int,
	color: Color,
	alignment := HORIZONTAL_ALIGNMENT_LEFT
) -> Label:
	return UiFactory.label(
		parent, text, position, label_size, font_size, color, alignment
	)


func button(
	parent: Control,
	text: String,
	position: Vector2,
	button_size: Vector2
) -> Button:
	return UiFactory.make_button(parent, text, position, button_size)

extends CanvasLayer

signal finished

const PAGE := preload("res://story/INTRO_PAGE_0.png")
# Read the eight panels left-to-right, top-to-bottom: city, escape, gate,
# entry, courtyard, welcome, and dawn. Keep this order aligned with INTRO.md.
const PANELS := [
	Rect2(14, 35, 996, 238),
	Rect2(12, 282, 490, 306),
	Rect2(518, 282, 492, 306),
	Rect2(10, 594, 490, 312),
	Rect2(514, 594, 498, 312),
	Rect2(10, 916, 1004, 284),
	Rect2(10, 1208, 484, 318),
	Rect2(500, 1208, 514, 318),
]
var panel_index := 0
var advancing := false
var root_control: Control
var stage: Control
var page_image: TextureRect
var bottom_bar: ColorRect
var progress_label: Label
var skip_button: Button
var next_button: Button
var black: ColorRect
var active_tween: Tween


func _ready() -> void:
	layer = 30
	root_control = Control.new()
	root_control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_control.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root_control)
	stage = Control.new()
	stage.clip_contents = true
	root_control.add_child(stage)
	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color("#101e24")
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(backdrop)
	page_image = TextureRect.new()
	page_image.texture = PAGE
	page_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	page_image.position = Vector2.ZERO
	page_image.size = Vector2(1024, 1536)
	page_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(page_image)
	var tap_area := Button.new()
	tap_area.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tap_area.flat = true
	tap_area.focus_mode = Control.FOCUS_NONE
	tap_area.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tap_area.add_theme_stylebox_override("normal", _clear_style())
	tap_area.add_theme_stylebox_override("hover", _clear_style())
	tap_area.add_theme_stylebox_override("pressed", _clear_style())
	tap_area.pressed.connect(_advance)
	stage.add_child(tap_area)
	bottom_bar = ColorRect.new()
	bottom_bar.color = Color("#101e24", 0.78)
	bottom_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_control.add_child(bottom_bar)
	progress_label = _label(root_control, Rect2(24, 0, 150, 48), 13, Color("#f5f0de"))
	progress_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	skip_button = _button(root_control, Rect2(0, 0, 112, 42), "Skip", Color("#f5f0de"))
	skip_button.pressed.connect(_finish)
	next_button = _button(root_control, Rect2(0, 0, 128, 42), "Next  ›", Color("#7fe4bc"))
	next_button.pressed.connect(_advance)
	get_viewport().size_changed.connect(_layout)
	_layout()
	black = ColorRect.new()
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	black.color = Color(0, 0, 0, 1)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_control.add_child(black)
	var opening := create_tween()
	opening.tween_property(black, "color:a", 0.0, 0.65)
	opening.tween_callback(_show_panel)


func _layout() -> void:
	if not is_instance_valid(root_control):
		return
	var viewport_size := get_viewport().get_visible_rect().size
	root_control.size = viewport_size
	stage.position = Vector2.ZERO
	stage.size = viewport_size
	bottom_bar.position = Vector2(0, viewport_size.y - 56)
	bottom_bar.size = Vector2(viewport_size.x, 56)
	progress_label.position = Vector2(20, viewport_size.y - 50)
	skip_button.position = Vector2(viewport_size.x - 276, viewport_size.y - 49)
	next_button.position = Vector2(viewport_size.x - 150, viewport_size.y - 49)


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_finish()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_right"):
		_advance()
		get_viewport().set_input_as_handled()


func _show_panel() -> void:
	if panel_index >= PANELS.size():
		_finish()
		return
	var panel: Rect2 = PANELS[panel_index]
	var stage_aspect: float = stage.size.x / stage.size.y
	var panel_aspect: float = panel.size.x / panel.size.y
	var scale_factor: float
	if panel_aspect > stage_aspect:
		scale_factor = minf(stage.size.x / panel.size.x, stage.size.y / panel.size.y)
	else:
		scale_factor = maxf(stage.size.x / panel.size.x, stage.size.y / panel.size.y)
	var target_scale := Vector2.ONE * scale_factor
	var target_position := stage.size * 0.5 - panel.get_center() * scale_factor
	progress_label.text = "STORY  %02d / %02d" % [panel_index + 1, PANELS.size()]
	next_button.text = "Begin  ›" if panel_index == PANELS.size() - 1 else "Next  ›"
	if active_tween and active_tween.is_running():
		active_tween.kill()
	active_tween = create_tween()
	active_tween.set_parallel(true)
	active_tween.tween_property(page_image, "position", target_position, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	active_tween.tween_property(page_image, "scale", target_scale, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	active_tween.set_parallel(false)
	active_tween.tween_interval(3.7)
	active_tween.tween_callback(_auto_advance)


func _auto_advance() -> void:
	active_tween = null
	_advance()


func _advance() -> void:
	if advancing:
		return
	if active_tween and active_tween.is_running():
		active_tween.kill()
	panel_index += 1
	if panel_index >= PANELS.size():
		_finish()
	else:
		_show_panel()


func _finish() -> void:
	if advancing:
		return
	advancing = true
	if active_tween and active_tween.is_running():
		active_tween.kill()
	skip_button.disabled = true
	next_button.disabled = true
	var outro := create_tween()
	outro.tween_property(black, "color:a", 1.0, 0.8)
	outro.tween_interval(0.45)
	outro.tween_callback(func(): finished.emit())


func reveal_game() -> void:
	var reveal := create_tween()
	reveal.tween_property(black, "color:a", 0.0, 0.8)
	reveal.tween_callback(queue_free)


func _label(parent: Control, rect: Rect2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.position = rect.position
	label.size = rect.size
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color("#101e24"))
	label.add_theme_constant_override("outline_size", 3)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


func _button(parent: Control, rect: Rect2, caption: String, color: Color) -> Button:
	var button := Button.new()
	button.position = rect.position
	button.size = rect.size
	button.text = caption
	button.add_theme_font_size_override("font_size", 15)
	button.add_theme_color_override("font_color", Color("#101e24"))
	button.add_theme_stylebox_override("normal", _button_style(color))
	button.add_theme_stylebox_override("hover", _button_style(color.lightened(0.12)))
	button.add_theme_stylebox_override("pressed", _button_style(color.darkened(0.12)))
	parent.add_child(button)
	return button


func _button_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(8)
	style.content_margin_left = 10
	style.content_margin_right = 10
	return style


func _clear_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0)
	style.set_border_width_all(0)
	return style

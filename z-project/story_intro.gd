extends CanvasLayer

signal finished

const PAGE := preload("res://story/INTRO_PAGE_0.png")
const PANELS := [
	Rect2(20, 30, 984, 235),
	Rect2(15, 280, 520, 312),
	Rect2(553, 280, 456, 312),
	Rect2(15, 595, 994, 310),
	Rect2(15, 910, 994, 308),
	Rect2(15, 1228, 468, 292),
	Rect2(491, 1228, 518, 292),
]
const COPY := [
	["BARCELONA  /  ASH MARKET", "When the lights went out, the city didn't go quiet. It stopped pretending everything was fine."],
	["THE RUN  /  MARA", "Come on. Just one more block."],
	["A BAD CROSSING", "The streets she knew were still there. The safe ones weren't."],
	["C3  /  HOME BLOCK", "Eli: Mara!\nMara: The avenue's gone. We need another way out."],
	["THE PEOPLE INSIDE", "Jo: Sit down before you fall down.\nCal: It's not much. It's hot."],
	["THE GATE", "Vic: Something's at the gate!\nEli: Then help me finish it!\nMara: On three."],
	["BARCELONA  /  ASH MARKET", "No one could make the city safe tonight. They could make this block safer."],
]

var panel_index := 0
var advancing := false
var stage: Control
var page_image: TextureRect
var panel_count: Label
var location: Label
var subtitle: Label
var skip_button: Button
var next_button: Button
var black: ColorRect
var active_tween: Tween


func _ready() -> void:
	layer = 30
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)
	stage = Control.new()
	stage.position = Vector2(0, 42)
	stage.size = Vector2(960, 438)
	stage.clip_contents = true
	root.add_child(stage)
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
	var top := ColorRect.new()
	top.position = Vector2(0, 0)
	top.size = Vector2(960, 42)
	top.color = Color("#101e24")
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top)
	location = _label(root, Rect2(18, 5, 650, 32), 15, Color("#ffd273"))
	panel_count = _label(root, Rect2(846, 5, 92, 32), 14, Color("#f5f0de"))
	panel_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var caption_back := ColorRect.new()
	caption_back.position = Vector2(0, 480)
	caption_back.size = Vector2(960, 120)
	caption_back.color = Color("#101e24")
	caption_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(caption_back)
	subtitle = _label(root, Rect2(24, 482, 912, 72), 17, Color("#f5f0de"))
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var controls := _label(root, Rect2(24, 556, 620, 28), 12, Color("#a9bbb7"))
	controls.text = "TAP TO CONTINUE  ·  SPACE / ENTER TO ADVANCE"
	skip_button = _button(root, Rect2(694, 548, 112, 42), "Skip", Color("#f5f0de"))
	skip_button.pressed.connect(_finish)
	next_button = _button(root, Rect2(816, 548, 128, 42), "Next  ›", Color("#7fe4bc"))
	next_button.pressed.connect(_advance)
	black = ColorRect.new()
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	black.color = Color(0, 0, 0, 1)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(black)
	var opening := create_tween()
	opening.tween_property(black, "color:a", 0.0, 0.65)
	opening.tween_callback(_show_panel)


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
	location.text = COPY[panel_index][0]
	panel_count.text = "%02d / %02d" % [panel_index + 1, PANELS.size()]
	subtitle.text = COPY[panel_index][1]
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

extends CanvasLayer

signal zoom(factor: float)
var world_button: Button
var claim_button: Button
var link_button: Button
var box_button: Button
var minus_button: Button
var plus_button: Button
const RELATIONS := [Color("#ff9944"), Color("#bf9bfe"), Color("#62d6e6")]
signal travel(tile: Vector2i)
signal choose(id: int)
signal restart
signal start_campaign
signal replay_story
signal focus_block(block: Vector2i)
signal toggle_music
signal toggle_effects
signal music_volume_changed(value: float)
signal effects_volume_changed(value: float)
signal music_mode_changed(mode: String)
signal time_scale_changed(scale: int)
signal control_scheme_changed(scheme: int)
signal camera_view_changed(perspective: bool)
signal inspector_dismissed
signal sound_effect(kind: String)
signal build_city_from_location
signal build_city_from_coordinates(latitude: float, longitude: float)
signal save_slot_action(slot: int, action: String)

const INK := Color("#101e24")
const PAPER := Color("#f5f0de")
const GOLD := Color("#ffd273")
const RED := Color("#ff796b")
const MINT := Color("#7fe4bc")
const BLUE := Color("#85caff")
const LOADS := ["Empty", "Food", "Wood", "Medicine", "Water", "Armor", "Firearm", "Ammo", "Medical manual", "Repair manual", "Knife", "Machete", "Baseball bat", "Paperback", "Batteries", "Handheld game", "Music CD", "Playing cards"]
const PAGE_SIZE := 6
const SaveSlotsScript = preload("res://save_slots.gd")
const CityMapPreviewScript = preload("res://city_map_preview.gd")
var save_slots := SaveSlotsScript.new()
var symbols := preload("res://symbols.gd").new()
var health: Array[ColorRect] = []
var amounts: Array[Label] = []
var resource_badges: Array[Panel] = []

func _image(parent: Node, texture: Texture2D, rect: Rect2, tint := Color.WHITE) -> void:
	var image := TextureRect.new()
	image.texture = texture
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.position = rect.position
	image.size = rect.size
	image.modulate = tint
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(image)


var field := preload("res://field_panel.gd").new()
var pack_button: Button
var groups_button: Button
var roster: Array[Button] = []
var multi: Button
var all_button: Button
var marquee := ColorRect.new()
var pack: Label
var hint: Label
var heading: Label
var home_button: Button
var pause_button: Button
var overlay: Panel
var title: Label
var note: Label
var action: Button
var story_button: Button
var menu_option: Button
var exit_button: Button
var music_button: Button
var effects_button: Button
var options_panel: Panel
var options_backdrop: ColorRect
var options_close_button: Button
var controls_button: Button
var controls_info: Label
var music_volume_slider: HSlider
var effects_volume_slider: HSlider
var music_volume_label: Label
var effects_volume_label: Label
var control_scheme := 0
var perspective_camera := true
var camera_view_button: Button
var time_scale := 1
var time_scale_button: OptionButton
var character_panel: Panel
var character_name: Label
var character_role: Label
var character_detail: Label
var character_health_fill: ColorRect
var character_health_track: ColorRect
var character_icon: TextureRect
var city_button: Button
var city_status: Label
var city_setup_panel: Panel
var city_setup_status: Label
var city_preview_panel: Panel
var city_preview_canvas: Control
var city_preview_summary: Label
var latitude_input: LineEdit
var longitude_input: LineEdit
var save_menu: Panel
var save_backdrop: ColorRect
var save_close_button: Button
var save_menu_return_visibility: Dictionary = {}
var save_menu_labels: Array[Label] = []
var save_load_buttons: Array[Button] = []
var save_delete_buttons: Array[Button] = []
var toast_backing: ColorRect
var toast_label: Label
var toast_generation := 0
var controller_cursor := ColorRect.new()
var stopped := true
var ended := false
var in_main_menu := true
var started := false
var map := preload("res://district_map.gd").new()
var inspected := -1
var bars: Array[ColorRect] = []
var page := 0
var next_button: Button
var crew_panel: Panel
var crew_button: Button
var territory_panel: Panel
var territory_button: Button
var territory_detail: Label
var panel_close: Button

const WORK := ["Garden", "Workshop", "Clinic", "Kitchen", "Lookout"]
const POI_NAMES := ["", "", "", "GROCERY", "GAS", "POLICE", "HOSPITAL", "HARDWARE"]
const POI_COLORS := [PAPER, PAPER, PAPER, MINT, GOLD, BLUE, RED, GOLD]
const GEAR := ["None", "Sparrow pistol", "Rook rifle", "Kestrel rifle", "Knife", "Machete", "Baseball bat"]
const BENEFITS := ["Harvest every 40 s", "Repair walls every 20 s", "Heal crew in C3", "Stretch dinner supplies", "Extend walls across C3"]
var base_panel: Panel
var jobs: Array[Button] = []
var job_labels: Array[Label] = []
var resources: Label
var instructions: Label
var upgrade_button: Button
var base_button: Button
var back: Button
var roof_tags: Array[Label] = []
var lots: Array
var building_types: Array = []
signal assign_worker(id: int, job: int)
signal upgrade_block


func _build_base() -> void:
	base_panel = Panel.new()
	base_panel.position = Vector2(20, 0)
	base_panel.size = Vector2(920, 600)
	base_panel.add_theme_stylebox_override("panel", _style(Color("#0d1c23")))
	add_child(base_panel)
	base_panel.hide()
	_label(base_panel, Rect2(20, 12, 880, 43), 26, GOLD).text = "C3    /    HOME BLOCK"
	resources = _label(base_panel, Rect2(20, 58, 880, 32), 18, PAPER)
	instructions = _label(base_panel, Rect2(20, 93, 880, 35), 17, MINT)
	for i in WORK.size():
		var y := 142 + i * 66
		var row := ColorRect.new()
		row.position = Vector2(40, y)
		row.size = Vector2(840, 59)
		row.color = Color("#172e34")
		base_panel.add_child(row)
		_label(base_panel, Rect2(43, y, 150, 59), 19, GOLD).text = WORK[i]
		job_labels.append(_label(base_panel, Rect2(195, y, 470, 59), 17, PAPER))
		jobs.append(_button(base_panel, Rect2(680, y + 6, 200, 47), "", MINT, _staff.bind(i)))
	upgrade_button = _button(base_panel, Rect2(40, 480, 440, 54), "", GOLD, _upgrade)
	back = _button(base_panel, Rect2(620, 480, 280, 54), "Return to streets", PAPER, _close_base)
	_label(base_panel, Rect2(25, 546, 870, 35), 16, PAPER).text = "Upgrades add a garden plot and 4 wall points. Each plot yields 2 meals."


func _open_base() -> void:
	if stopped:
		return
	_close_drawers()
	stopped = true
	base_panel.show()
	_base_status(map.state)


func _close_base() -> void:
	base_panel.hide()
	stopped = false


func _staff(job: int) -> void:
	if highlighted.size() == 1:
		assign_worker.emit(highlighted[0], job)


func _upgrade() -> void:
	upgrade_block.emit()


func _base_status(s: Dictionary) -> void:
	resources.text = "Level %d    /    %d wood    /    %d meals    /    %d wall points    /    Dinner in %ds" % [
		s.level, s.wood, s.food, s.walls, s.time]
	var id := highlighted[0] if highlighted.size() == 1 else -1
	instructions.text = "Select one survivor on the street before assigning a job."
	if id >= 0:
		var person: Dictionary = s.units[id]
		instructions.text = "Assign %s  •  Best fit: %s. A new movement order ends the assignment." % [person.name, WORK[_favored_job(person)]]
	for i in WORK.size():
		var job: Dictionary = s.jobs[i]
		var assigned_names := PackedStringArray()
		for worker_id in job.workers:
			assigned_names.append(s.units[int(worker_id)].name)
		var status := "Vacant"
		if not assigned_names.is_empty():
			status = ", ".join(assigned_names) + "  /  %d of 2" % int(job.count)
			if job.working:
				status += " working"
		var benefit: String = BENEFITS[i]
		if i == 0:
			benefit = "%d plots  /  %d%% grown" % [s.level, s.growth]
		job_labels[i].text = benefit + "    •    " + status
		var mine: bool = id >= 0 and job.workers.has(id)
		jobs[i].disabled = id < 0 or (not mine and (job.blocked or int(job.count) >= 2))
		jobs[i].text = "Add survivor"
		if mine:
			jobs[i].text = "Recall"
		elif job.blocked:
			jobs[i].text = "Clear infected"
		elif int(job.count) >= 2:
			jobs[i].text = "Fully staffed"
	upgrade_button.disabled = s.cost == 0 or s.wood < s.cost
	upgrade_button.text = "Upgrade to level %d   /   %d wood" % [s.level + 1, s.cost] if s.cost else "Fully upgraded"


func _style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(12)
	style.set_border_width_all(1)
	style.border_color = Color(PAPER.r, PAPER.g, PAPER.b, 0.22)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.36)
	style.shadow_size = 5
	return style


func _label(parent: Node, rect: Rect2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.position = rect.position
	label.size = rect.size
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


func _button(parent: Node, rect: Rect2, caption: String, color: Color, callback: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.position = rect.position
	button.size = rect.size
	button.focus_mode = Control.FOCUS_ALL
	if symbols.PATHS.has(caption):
		button.icon = symbols.get_icon(caption)
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_constant_override("h_separation", 8)
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var active: bool = state in ["pressed", "hover_pressed"]
		var tint := color if active else INK.lerp(color, 0.28 if state == "hover" else 0.14)
		var text_color := INK if active else color
		if state == "disabled":
			text_color = INK.lerp(color, 0.52)
			tint = INK.lerp(color, 0.04)
		if caption in ["Start patrol", "Resume patrol", "Play again"]:
			tint = color.lightened(0.18) if state == "hover" else color
			text_color = INK
		var style := _style(tint)
		style.set_border_width_all(1)
		if button.icon:
			style.content_margin_left = 9
			style.content_margin_right = 6
		style.border_color = INK.lerp(color, 0.4)
		button.add_theme_stylebox_override(state, style)
		button.add_theme_color_override("font_" + state + "_color", text_color)
		button.add_theme_color_override("icon_" + state + "_color", text_color)
		if state == "normal":
			button.add_theme_color_override("font_color", text_color)
	var focus := _style(Color(0.0, 0.0, 0.0, 0.0))
	focus.set_border_width_all(2)
	focus.border_color = GOLD
	button.add_theme_stylebox_override("focus", focus)
	button.pressed.connect(func(): sound_effect.emit("ui"))
	button.pressed.connect(callback)
	parent.add_child(button)
	return button


func build(state: Dictionary, buildings: Array, types: Array) -> void:
	lots = buildings
	building_types = types
	var top_backing := ColorRect.new()
	top_backing.position = Vector2.ZERO
	top_backing.size = Vector2(960, 64)
	top_backing.color = Color(INK.r * 0.45, INK.g * 0.58, INK.b * 0.64, 0.94)
	top_backing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top_backing)
	var bottom_backing := ColorRect.new()
	bottom_backing.position = Vector2(0, 540)
	bottom_backing.size = Vector2(960, 60)
	bottom_backing.color = Color(INK.r * 0.45, INK.g * 0.58, INK.b * 0.64, 0.96)
	bottom_backing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bottom_backing)
	world_button = _button(self, Rect2(10, 9, 82, 46), "Map", GOLD, func(): zoom.emit(10.0))
	world_button.icon = symbols.get_icon("Scout")
	heading = _label(self, Rect2(104, 5, 222, 52), 16, PAPER)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	base_button = _button(self, Rect2(714, 9, 94, 46), "Home", GOLD, _open_base)
	base_button.icon = symbols.get_icon("Home block")
	pause_button = _button(self, Rect2(816, 9, 124, 46), "Pause", PAPER, pause_game)
	for i in lots.size():
		var tag := _label(self, Rect2(0, 0, 120, 23), 13, PAPER)
		tag.add_theme_color_override("font_outline_color", INK)
		tag.add_theme_constant_override("outline_size", 5)
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		roof_tags.append(tag)
	map.position = Vector2(12, 72)
	map.size = Vector2(164, 132)
	map.focus_block.connect(func(block): focus_block.emit(block))
	add_child(map)
	for i in 4:
		var key: String = ["Crew", "Meals", "Wood", "Walls"][i]
		var x := 336 + i * 93
		var badge := Panel.new()
		badge.position = Vector2(x, 10)
		badge.size = Vector2(88, 44)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_theme_stylebox_override("panel", _style(Color("#192b32", 0.98)))
		add_child(badge)
		resource_badges.append(badge)
		var icon := TextureRect.new()
		icon.texture = symbols.get_icon(key)
		icon.position = Vector2(7, 11)
		icon.size = Vector2(22, 22)
		icon.modulate = [MINT, GOLD, GOLD, BLUE][i]
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_child(icon)
		var amount := _label(badge, Rect2(31, 5, 52, 34), 16, PAPER)
		amount.tooltip_text = ["Survivors", "Food", "Construction wood", "Home defenses"][i]
		amounts.append(amount)
	crew_panel = Panel.new()
	crew_panel.position = Vector2(170, 70)
	crew_panel.size = Vector2(620, 460)
	crew_panel.add_theme_stylebox_override("panel", _style(Color("#0a171d", 0.985)))
	add_child(crew_panel)
	crew_panel.hide()
	_label(crew_panel, Rect2(18, 10, 300, 38), 22, GOLD).text = "SURVIVORS"
	_label(crew_panel, Rect2(18, 48, 550, 25), 14, PAPER).text = "Select a person. Issue an order or open their field pack."
	for i in PAGE_SIZE:
		var card := _button(crew_panel, Rect2(18 + (i % 2) * 296, 80 + int(i / 2) * 64, 286, 58), "", MINT, _choose_slot.bind(i))
		card.toggle_mode = true
		card.add_theme_font_size_override("font_size", 13)
		card.alignment = HORIZONTAL_ALIGNMENT_LEFT
		card.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		card.expand_icon = true
		roster.append(card)
		var meter := ColorRect.new()
		meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
		meter.position = Vector2(8, 51)
		card.add_child(meter)
		health.append(meter)
	next_button = _button(crew_panel, Rect2(414, 12, 140, 38), "Next team", BLUE, _next)
	panel_close = _button(crew_panel, Rect2(562, 10, 48, 40), "Close", PAPER, _close_drawers)
	multi = _button(crew_panel, Rect2(18, 280, 142, 44), "Multi   OFF", PAPER, _toggle_multi)
	multi.toggle_mode = true
	all_button = _button(crew_panel, Rect2(170, 280, 142, 44), "Select all", PAPER, _all)
	all_button.tooltip_text = "Select active crew while excluding people assigned to home jobs."
	home_button = _button(crew_panel, Rect2(322, 280, 142, 44), "Go home", GOLD, _return_home)
	var crew_order_button := _button(crew_panel, Rect2(18, 332, 142, 44), "Road Crew", MINT, _select_road_crew)
	crew_order_button.icon = symbols.get_icon("Road Crew")
	var find_button := _button(crew_panel, Rect2(170, 332, 142, 44), "Find unit", BLUE, _find)
	find_button.icon = symbols.get_icon("Find unit")
	pack_button = _button(crew_panel, Rect2(322, 332, 142, 44), "Pack & jobs", GOLD, _open_pack)
	pack_button.icon = symbols.get_icon("Pack & jobs")
	groups_button = _button(crew_panel, Rect2(474, 332, 142, 44), "Neighbors", BLUE, _open_neighbors)
	groups_button.icon = symbols.get_icon("Neighbors")
	pack = _label(crew_panel, Rect2(20, 390, 596, 52), 13, MINT)
	crew_button = _button(self, Rect2(12, 548, 112, 44), "Crew", MINT, open_crew_panel)
	crew_button.icon = symbols.get_icon("Crew")
	territory_button = _button(self, Rect2(132, 548, 128, 44), "Block", GOLD, open_territory_panel)
	territory_button.icon = symbols.get_icon("Settle block")
	box_button = _button(self, Rect2(272, 548, 108, 44), "Box", MINT, _toggle_box)
	box_button.toggle_mode = true
	box_button.icon = symbols.get_icon("Box select")
	box_button.tooltip_text = "Drag across survivors to select multiple. Shift-drag also works."
	minus_button = _button(self, Rect2(812, 548, 48, 44), "–", PAPER, func(): zoom.emit(1.25))
	plus_button = _button(self, Rect2(868, 548, 48, 44), "+", PAPER, func(): zoom.emit(0.8))
	hint = _label(self, Rect2(388, 545, 242, 48), 13, PAPER)
	time_scale_button = OptionButton.new()
	time_scale_button.position = Vector2(642, 548)
	time_scale_button.size = Vector2(150, 44)
	time_scale_button.focus_mode = Control.FOCUS_ALL
	time_scale_button.add_theme_font_size_override("font_size", 16)
	time_scale_button.tooltip_text = "Simulation speed. Normal time is 1×."
	for speed in range(1, 11):
		time_scale_button.add_item("Time  %d×" % speed, speed)
	time_scale_button.select(0)
	time_scale_button.item_selected.connect(_select_time_scale)
	add_child(time_scale_button)
	_build_territory_panel(state)
	_build_character_panel()
	for unit in state.units:
		var bar := ColorRect.new()
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bar)
		bars.append(bar)
	marquee.color = Color(0.45, 1, 0.8, 0.35)
	marquee.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(marquee)
	marquee.hide()
	add_child(field)
	field.build(self)
	_build_base()
	overlay = Panel.new()
	overlay.size = Vector2(960, 600)
	overlay.add_theme_stylebox_override("panel", _style(Color(0.02, 0.06, 0.08, 0.0)))
	add_child(overlay)
	var menu_art := TextureRect.new()
	menu_art.texture = preload("res://boot-background-comic.png")
	menu_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	menu_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	menu_art.size = Vector2(960, 600)
	menu_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(menu_art)
	var shade := ColorRect.new()
	shade.position = Vector2.ZERO
	shade.size = Vector2(960, 600)
	shade.color = Color(0.015, 0.025, 0.03, 0.48)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(shade)
	var menu_backing := Panel.new()
	menu_backing.position = Vector2(630, 45)
	menu_backing.size = Vector2(290, 510)
	menu_backing.add_theme_stylebox_override("panel", _style(Color(0.035, 0.07, 0.08, 0.82)))
	overlay.add_child(menu_backing)
	title = _label(overlay, Rect2(58, 84, 510, 180), 54, GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.add_theme_color_override("font_outline_color", INK)
	title.add_theme_constant_override("outline_size", 6)
	title.text = "Z–DAY\nFRONTIER"
	var edition := _label(overlay, Rect2(65, 264, 490, 38), 18, MINT)
	edition.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	edition.text = "BARCELONA    /    ASH MARKET    /    DEFAULT SCENARIO"
	note = _label(overlay, Rect2(65, 354, 490, 90), 19, PAPER)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.text = "Build a refuge. Bring people home.\nEvery street is already occupied."
	action = _button(overlay, Rect2(660, 105, 230, 54), "Start patrol", MINT, _start_or_resume)
	city_button = _button(overlay, Rect2(660, 169, 230, 52), "Build current city", GOLD, _open_city_setup)
	_button(overlay, Rect2(660, 224, 230, 46), "Save slots", GOLD, open_save_menu)
	menu_option = _button(overlay, Rect2(660, 280, 230, 48), "Options", PAPER, _menu_option_pressed)
	menu_option.icon = symbols.get_icon("Options")
	story_button = _button(overlay, Rect2(660, 334, 230, 44), "Story recap", BLUE, func(): replay_story.emit())
	story_button.tooltip_text = "Replay the illustrated opening."
	city_status = _label(overlay, Rect2(652, 388, 246, 74), 12, MINT)
	city_status.text = "Sends one bounded approximate-area query to OpenStreetMap. No background tracking. Ash Market stays playable if you skip or decline."
	city_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_build_city_setup()
	_build_city_preview()
	exit_button = _button(overlay, Rect2(660, 482, 230, 46), "Exit game", GOLD, func(): get_tree().quit())
	_build_save_menu()
	_build_options_panel()
	_build_toast()
	controller_cursor.color = GOLD
	controller_cursor.size = Vector2(22, 22)
	controller_cursor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	controller_cursor.visible = false
	add_child(controller_cursor)


func _build_territory_panel(state: Dictionary) -> void:
	territory_panel = Panel.new()
	territory_panel.position = Vector2(292, 150)
	territory_panel.size = Vector2(376, 300)
	territory_panel.add_theme_stylebox_override("panel", _style(Color("#0b1a21", 0.97)))
	add_child(territory_panel)
	territory_panel.hide()
	_label(territory_panel, Rect2(18, 12, 260, 40), 22, GOLD).text = "BLOCK STATUS"
	_button(territory_panel, Rect2(310, 12, 48, 38), "Close", PAPER, _close_drawers)
	territory_detail = _label(territory_panel, Rect2(22, 62, 332, 145), 16, PAPER)
	territory_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	territory_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	claim_button = _button(territory_panel, Rect2(20, 220, 210, 56), "Settle block", GOLD, func(): choose.emit(-3))
	link_button = _button(territory_panel, Rect2(240, 220, 116, 56), "Link", MINT, func(): choose.emit(-4))
	territory_detail.text = "Tap a block on the minimap to inspect control, threats, and requirements."


func _build_character_panel() -> void:
	character_panel = Panel.new()
	character_panel.position = Vector2(704, 72)
	character_panel.size = Vector2(244, 458)
	character_panel.z_index = 4
	character_panel.add_theme_stylebox_override("panel", _style(Color("#0a171d", 0.965)))
	add_child(character_panel)
	character_panel.hide()
	character_icon = TextureRect.new()
	character_icon.position = Vector2(13, 14)
	character_icon.size = Vector2(30, 30)
	character_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	character_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	character_panel.add_child(character_icon)
	character_name = _label(character_panel, Rect2(50, 10, 144, 32), 18, GOLD)
	character_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var close := _button(character_panel, Rect2(200, 9, 32, 34), "Close", PAPER, func(): inspector_dismissed.emit())
	close.tooltip_text = "Close survivor details and recenter the camera."
	character_role = _label(character_panel, Rect2(14, 48, 216, 31), 13, MINT)
	character_role.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	character_health_track = ColorRect.new()
	character_health_track.position = Vector2(14, 87)
	character_health_track.size = Vector2(216, 9)
	character_health_track.color = Color("#273941")
	character_health_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	character_panel.add_child(character_health_track)
	character_health_fill = ColorRect.new()
	character_health_fill.position = character_health_track.position
	character_health_fill.size = character_health_track.size
	character_health_fill.color = MINT
	character_health_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	character_panel.add_child(character_health_fill)
	character_detail = _label(character_panel, Rect2(14, 105, 216, 340), 13, PAPER)
	character_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	character_detail.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	character_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	character_detail.add_theme_constant_override("line_spacing", 3)


func _refresh_character(u: Dictionary) -> void:
	character_name.text = u.name
	character_role.text = _character_role(u)
	character_icon.texture = symbols.get_icon("Fighter" if u.infected else _specialist(u))
	character_health_fill.size.x = 216.0 * clampf(float(u.hp) / 100.0, 0.0, 1.0)
	character_health_fill.color = RED if u.hp < 40 or u.turning else MINT
	var gender := "Infected" if u.infected else str(u.gender)
	var location := "Street"
	if u.room >= 0 and int(u.building_type) >= 0 and int(u.building_type) < field.BUILDINGS.size():
		location = field.BUILDINGS[int(u.building_type)]
	var contents := PackedStringArray()
	for item in u.pack:
		if int(item) > 0:
			contents.append(LOADS[int(item)])
	var pack_text := ", ".join(contents) if not contents.is_empty() else "Empty"
	var xp: PackedInt32Array = u.skill_xp
	var text := "%s  •  %s\nLEVEL %d   /   XP %d\nHP %d / 100   •   FATIGUE %d%%\nMORALE %d   •   %s\n\nSKILLS  /  XP TO NEXT LEVEL\nFight %d   %d/100\nPerception %d   %d/100\nForaging %d   %d/100\nCarpentry %d   %d/100\nCooking %d   %d/100\nMedicine %d   %d/100\nShooting %d   %d/100" % [
		gender, location, u.level, u.experience, u.hp, u.fatigue, u.morale,
		"Turning in %ds" % u.turning if u.turning else ("Exhausted" if u.tired else "Stable"),
		u.fighting, maxi(0, xp[0] - u.fighting * 100), u.perception, maxi(0, xp[1] - u.perception * 100),
		u.foraging, maxi(0, xp[2] - u.foraging * 100), u.carpentry, maxi(0, xp[3] - u.carpentry * 100),
		u.cooking, maxi(0, xp[4] - u.cooking * 100), u.medicine, maxi(0, xp[5] - u.medicine * 100),
		u.shooting, maxi(0, xp[6] - u.shooting * 100)]
	text += "\n\nEQUIPMENT\nWeapon %s   /   Armor %d/3\nAmmo %d   /   Load %s /6" % [GEAR[int(u.weapon)], u.armor, u.ammo if int(u.weapon) <= 3 else 0, 6 - u.pack.count(0)]
	text += "\nPack: " + pack_text
	character_detail.text = text


func _character_role(u: Dictionary) -> String:
	if u.infected:
		return "INFECTED  /  WANDERING"
	if u.group >= 0:
		return "%s  /  FACTION" % field.GROUPS[u.group].to_upper()
	if u.job >= 0 and not u.leisure:
		return "%s  /  HOME STAFF" % WORK[u.job].to_upper()
	if u.road:
		return "ROAD CREW" if not u.road_returning else "ROAD CREW  /  RETURNING"
	return "RESTING  /  HOME" if u.leisure else "HOME  /  AVAILABLE"


func open_crew_panel() -> void:
	territory_panel.hide()
	crew_panel.visible = not crew_panel.visible
	if crew_panel.visible:
		crew_panel.move_to_front()


func open_territory_panel() -> void:
	crew_panel.hide()
	territory_panel.visible = not territory_panel.visible
	if territory_panel.visible:
		territory_panel.move_to_front()
		_update_territory_detail(map.state)


func _close_drawers() -> void:
	crew_panel.hide()
	territory_panel.hide()


func _toggle_box() -> void:
	box_button.text = "Box ON" if box_button.button_pressed else "Box"
	box_button.icon = symbols.get_icon("Box select")
	crew_panel.hide()
	territory_panel.hide()


func _return_home() -> void:
	_travel(map.state.home)
	_close_drawers()


func _select_road_crew() -> void:
	choose.emit(-2)
	_close_drawers()


func _open_pack() -> void:
	_close_drawers()
	field.open(false)


func _open_neighbors() -> void:
	_close_drawers()
	field.open(true)


func _update_territory_detail(s: Dictionary, details := "") -> void:
	if not territory_detail or s.is_empty():
		return
	var block := map.current.x + map.current.y * 5
	var type: int = s.specialty[block]
	var owner: int = s.block_owner[block]
	var zone: String = ["Residential", "Commercial", "Industrial"][type]
	var block_name := "%s%d" % [char(65 + map.current.x), map.current.y + 1]
	var status := "Unclaimed"
	if owner == 0:
		status = "Your territory  •  Outpost %d/3" % s.block_fortification[block]
	elif owner > 0:
		status = "%s territory  •  %d survivors" % [field.GROUPS[owner - 1], s.groups[owner - 1].count]
	if s.zombie_strongholds[block]:
		status += "  •  ZOMBIE STRONGHOLD"
	var bonus: String = ["Gardens and better indoor rest", "Medical and equipment loot", "Timber and ammunition production"][type]
	var requirements := ""
	if owner != 0:
		requirements = "\nClaim: %d survivors • 10 food • 10 wood • clear infected and defenders" % s.crew_required
	else:
		requirements = "\nFortify: %d wood • 2 food" % (4 + 2 * int(s.block_fortification[block]))
	territory_detail.text = "%s   /   %s\n%s\n%s" % [block_name, zone, status, details if not details.is_empty() else bonus + requirements]
	territory_detail.add_theme_color_override("font_color", RED if s.block_infected[block] > 0 else PAPER)


func _build_city_setup() -> void:
	city_setup_panel = Panel.new()
	city_setup_panel.position = Vector2(230, 120)
	city_setup_panel.size = Vector2(500, 360)
	city_setup_panel.add_theme_stylebox_override("panel", _style(Color("#102129")))
	overlay.add_child(city_setup_panel)
	city_setup_panel.hide()
	_label(city_setup_panel, Rect2(24, 16, 450, 40), 24, GOLD).text = "BUILD A LOCAL CITY"
	_label(city_setup_panel, Rect2(24, 60, 450, 50), 15, PAPER).text = "Fetch a bounded OpenStreetMap area. Ash Market remains the playable world in this prototype."
	_button(city_setup_panel, Rect2(28, 123, 444, 50), "Use device location", MINT, func(): build_city_from_location.emit())
	_label(city_setup_panel, Rect2(28, 184, 444, 25), 14, PAPER).text = "Or enter coordinates (latitude, longitude)"
	latitude_input = LineEdit.new()
	latitude_input.position = Vector2(28, 214)
	latitude_input.size = Vector2(205, 42)
	latitude_input.placeholder_text = "Latitude  •  39.1031"
	latitude_input.text = "39.1031"
	city_setup_panel.add_child(latitude_input)
	longitude_input = LineEdit.new()
	longitude_input.position = Vector2(267, 214)
	longitude_input.size = Vector2(205, 42)
	longitude_input.placeholder_text = "Longitude  •  -84.5120"
	longitude_input.text = "-84.5120"
	city_setup_panel.add_child(longitude_input)
	_button(city_setup_panel, Rect2(28, 274, 270, 48), "Fetch this area", GOLD, _submit_city_coordinates)
	_button(city_setup_panel, Rect2(315, 274, 157, 48), "Back", PAPER, _close_city_setup)
	city_setup_status = _label(city_setup_panel, Rect2(28, 326, 444, 30), 12, MINT)
	city_setup_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _open_city_setup() -> void:
	city_setup_panel.show()
	set_city_status("Choose device location or enter coordinates. Ash Market stays available as the playable scenario.")


func _close_city_setup() -> void:
	city_setup_panel.hide()


func _build_city_preview() -> void:
	city_preview_panel = Panel.new()
	city_preview_panel.position = Vector2(130, 34)
	city_preview_panel.size = Vector2(700, 532)
	city_preview_panel.z_index = 20
	city_preview_panel.add_theme_stylebox_override("panel", _style(Color("#102129", 0.98)))
	overlay.add_child(city_preview_panel)
	city_preview_panel.hide()
	_label(city_preview_panel, Rect2(20, 12, 500, 38), 22, GOLD).text = "LOCAL CITY MAP PREVIEW"
	_button(city_preview_panel, Rect2(574, 12, 106, 38), "Back", PAPER, _close_city_preview)
	city_preview_canvas = CityMapPreviewScript.new()
	city_preview_canvas.position = Vector2(20, 62)
	city_preview_canvas.size = Vector2(660, 410)
	city_preview_canvas.clip_contents = true
	city_preview_panel.add_child(city_preview_canvas)
	city_preview_summary = _label(city_preview_panel, Rect2(20, 480, 660, 34), 13, MINT)


func show_local_map_preview(chunk: Dictionary) -> void:
	city_setup_panel.hide()
	city_preview_canvas.set_chunk(chunk)
	var counts: Vector2i = city_preview_canvas.feature_counts()
	city_preview_summary.text = "%d buildings  •  %d roads  •  local metric coordinates  •  © OpenStreetMap contributors" % [counts.x, counts.y]
	city_preview_panel.show()


func _close_city_preview() -> void:
	city_preview_panel.hide()
	city_setup_panel.show()


func _submit_city_coordinates() -> void:
	if not latitude_input.text.strip_edges().is_valid_float() or not longitude_input.text.strip_edges().is_valid_float():
		set_city_status("Enter numeric latitude and longitude values.")
		return
	var latitude := latitude_input.text.strip_edges().to_float()
	var longitude := longitude_input.text.strip_edges().to_float()
	build_city_from_coordinates.emit(latitude, longitude)


func show_controller_cursor(point: Vector2) -> void:
	controller_cursor.position = point - controller_cursor.size * 0.5
	controller_cursor.visible = true


func _build_save_menu() -> void:
	save_backdrop = ColorRect.new()
	save_backdrop.color = Color(0.015, 0.025, 0.03, 0.78)
	save_backdrop.position = Vector2.ZERO
	save_backdrop.size = Vector2(960, 600)
	save_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_child(save_backdrop)
	save_backdrop.hide()
	save_menu = Panel.new()
	save_menu.position = Vector2(155, 48)
	save_menu.size = Vector2(650, 504)
	save_menu.add_theme_stylebox_override("panel", _style(Color("#102129")))
	overlay.add_child(save_menu)
	save_menu.hide()
	_label(save_menu, Rect2(24, 15, 550, 43), 25, GOLD).text = "CAMPAIGN    /    SAVE SLOTS"
	_label(save_menu, Rect2(25, 59, 576, 35), 15, PAPER).text = "Three offline saves. Your current campaign stays on this device."
	save_close_button = _button(save_menu, Rect2(588, 14, 42, 42), "Close", PAPER, close_save_menu)
	save_close_button.tooltip_text = "Close save slots and return to the previous screen. Escape also closes this menu."
	for slot in 3:
		var y := 105 + slot * 104
		var row := Panel.new()
		row.position = Vector2(24, y)
		row.size = Vector2(602, 94)
		row.add_theme_stylebox_override("panel", _style(Color("#172e34")))
		save_menu.add_child(row)
		var label := _label(row, Rect2(15, 5, 574, 36), 15, MINT)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		label.text = "SLOT %d   /   EMPTY" % (slot + 1)
		save_menu_labels.append(label)
		_button(row, Rect2(14, 46, 176, 42), "Save here", GOLD, func(): save_slot_action.emit(slot, "save"))
		var load_button := _button(row, Rect2(202, 46, 176, 42), "Resume", MINT, func(): save_slot_action.emit(slot, "load"))
		var delete_button := _button(row, Rect2(390, 46, 196, 42), "Delete", RED, func(): save_slot_action.emit(slot, "delete"))
		save_load_buttons.append(load_button)
		save_delete_buttons.append(delete_button)
	var save_note := _label(save_menu, Rect2(28, 425, 450, 48), 13, PAPER)
	save_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	save_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	save_note.text = "Save records the current simulation and routes. Loading replaces the active world."
	_button(save_menu, Rect2(482, 425, 144, 48), "Return", PAPER, close_save_menu)


func _build_options_panel() -> void:
	options_backdrop = ColorRect.new()
	options_backdrop.color = Color(0.015, 0.025, 0.03, 0.84)
	options_backdrop.size = Vector2(960, 600)
	options_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	options_backdrop.z_index = 20
	overlay.add_child(options_backdrop)
	options_backdrop.hide()
	options_panel = Panel.new()
	options_panel.position = Vector2(180, 50)
	options_panel.size = Vector2(600, 500)
	options_panel.z_index = 21
	options_panel.add_theme_stylebox_override("panel", _style(Color("#0a171d", 0.995)))
	overlay.add_child(options_panel)
	options_panel.hide()
	_label(options_panel, Rect2(24, 14, 420, 42), 25, GOLD).text = "OPTIONS"
	options_close_button = _button(options_panel, Rect2(530, 12, 48, 42), "Close", PAPER, _close_options_panel)
	_label(options_panel, Rect2(24, 63, 200, 28), 15, MINT).text = "CONTROL SCHEME"
	controls_button = _button(options_panel, Rect2(24, 94, 198, 48), "", BLUE, _cycle_control_scheme)
	controls_button.icon = symbols.get_icon("Touch controls")
	controls_info = _label(options_panel, Rect2(240, 91, 338, 58), 13, PAPER)
	controls_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	controls_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_label(options_panel, Rect2(24, 164, 300, 28), 15, MINT).text = "AUDIO MIXER"
	_label(options_panel, Rect2(24, 200, 120, 42), 15, PAPER).text = "Music"
	music_volume_slider = HSlider.new()
	music_volume_slider.position = Vector2(142, 200)
	music_volume_slider.size = Vector2(326, 42)
	music_volume_slider.min_value = 0.0
	music_volume_slider.max_value = 1.0
	music_volume_slider.step = 0.05
	music_volume_slider.focus_mode = Control.FOCUS_ALL
	music_volume_slider.value = 0.72
	music_volume_slider.value_changed.connect(_set_music_volume)
	options_panel.add_child(music_volume_slider)
	music_volume_label = _label(options_panel, Rect2(478, 200, 86, 42), 15, GOLD)
	_label(options_panel, Rect2(24, 258, 120, 42), 15, PAPER).text = "Sound effects"
	effects_volume_slider = HSlider.new()
	effects_volume_slider.position = Vector2(142, 258)
	effects_volume_slider.size = Vector2(326, 42)
	effects_volume_slider.min_value = 0.0
	effects_volume_slider.max_value = 1.0
	effects_volume_slider.step = 0.05
	effects_volume_slider.focus_mode = Control.FOCUS_ALL
	effects_volume_slider.value = 0.72
	effects_volume_slider.value_changed.connect(_set_effects_volume)
	options_panel.add_child(effects_volume_slider)
	effects_volume_label = _label(options_panel, Rect2(478, 258, 86, 42), 15, GOLD)
	music_button = _button(options_panel, Rect2(24, 328, 260, 48), "Music: On", GOLD, func(): toggle_music.emit())
	effects_button = _button(options_panel, Rect2(296, 328, 282, 48), "Sound FX: On", BLUE, func(): toggle_effects.emit())
	_label(options_panel, Rect2(24, 382, 220, 26), 15, MINT).text = "CAMERA VIEW"
	camera_view_button = _button(options_panel, Rect2(24, 410, 270, 42), "", GOLD, _toggle_camera_view)
	var note_label := _label(options_panel, Rect2(24, 458, 548, 24), 13, PAPER)
	note_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	note_label.text = "Zoom with pinch, mouse wheel, +/−, or controller triggers."


func _open_options_panel() -> void:
	options_backdrop.show()
	options_panel.show()
	options_close_button.grab_focus()


func _close_options_panel() -> void:
	options_panel.hide()
	options_backdrop.hide()
	menu_option.grab_focus()


func _cycle_control_scheme() -> void:
	control_scheme = (control_scheme + 1) % 3
	_update_control_scheme()
	control_scheme_changed.emit(control_scheme)


func _toggle_camera_view() -> void:
	perspective_camera = not perspective_camera
	_update_camera_view()
	camera_view_changed.emit(perspective_camera)


func set_camera_view(perspective: bool) -> void:
	perspective_camera = perspective
	_update_camera_view()


func _update_camera_view() -> void:
	if is_instance_valid(camera_view_button):
		camera_view_button.text = "Perspective" if perspective_camera else "Orthographic"


func _update_control_scheme() -> void:
	var names := ["Touch controls", "PC controls", "Controller controls"]
	var icons := ["Touch controls", "PC controls", "Controller"]
	var help := [
		"Tap to select/order, drag to pan, and pinch to zoom.",
		"Left click selects; right click orders. Shift adds people; wheel or +/− zooms.",
		"Left stick pans; right stick points. A selects, B backs out, X toggles groups; RT/LT zoom."
	]
	controls_button.text = names[control_scheme]
	controls_button.icon = symbols.get_icon(icons[control_scheme])
	controls_info.text = help[control_scheme]


func _set_music_volume(value: float) -> void:
	music_volume_label.text = "%d%%" % roundi(value * 100.0)
	music_volume_changed.emit(value)


func _set_effects_volume(value: float) -> void:
	effects_volume_label.text = "%d%%" % roundi(value * 100.0)
	effects_volume_changed.emit(value)


func _select_time_scale(index: int) -> void:
	set_time_scale(time_scale_button.get_item_id(index))


func set_time_scale(value: int) -> void:
	time_scale = clampi(value, 1, 10)
	for index in time_scale_button.item_count:
		if time_scale_button.get_item_id(index) == time_scale:
			time_scale_button.select(index)
			break
	time_scale_changed.emit(time_scale)


func _build_toast() -> void:
	toast_backing = ColorRect.new()
	toast_backing.position = Vector2(220, 64)
	toast_backing.size = Vector2(520, 48)
	toast_backing.color = Color(INK.r, INK.g, INK.b, 0.94)
	toast_backing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(toast_backing)
	toast_label = _label(self, Rect2(229, 67, 502, 42), 15, PAPER)
	toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast_backing.hide()
	toast_label.hide()


func show_feedback(message: String, success := false) -> void:
	toast_generation += 1
	var generation := toast_generation
	toast_label.text = message
	toast_label.add_theme_color_override("font_color", MINT if success else GOLD)
	toast_backing.show()
	toast_label.show()
	get_tree().create_timer(5.0).timeout.connect(func():
		if generation == toast_generation:
			toast_backing.hide()
			toast_label.hide())


func open_save_menu() -> void:
	_refresh_save_menu()
	save_menu_return_visibility.clear()
	for control in overlay.get_children():
		save_menu_return_visibility[control] = control.visible
		control.hide()
	save_backdrop.show()
	save_menu.show()
	save_close_button.grab_focus()


func close_save_menu() -> void:
	save_menu.hide()
	save_backdrop.hide()
	for control in save_menu_return_visibility:
		if is_instance_valid(control):
			control.visible = save_menu_return_visibility[control]
	save_menu_return_visibility.clear()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if options_panel.visible:
		_close_options_panel()
	elif save_menu.visible:
		close_save_menu()
	elif city_setup_panel.visible:
		_close_city_setup()
	elif field.visible:
		field.dismiss()
	elif base_panel.visible:
		_close_base()
	elif crew_panel.visible or territory_panel.visible:
		_close_drawers()
	else:
		return
	get_viewport().set_input_as_handled()


func _refresh_save_menu() -> void:
	for i in save_menu_labels.size():
		var entry: Dictionary = save_slots.slots()[i]
		var meta: Dictionary = entry.metadata
		if entry.occupied:
			var date := Time.get_datetime_string_from_unix_time(int(meta.get("saved_unix", 0)), true)
			save_menu_labels[i].text = "SLOT %d  /  %s\n%s  •  DAY %d" % [i + 1, str(meta.get("world", "Saved world")).to_upper(), date, int(meta.get("tick", 0)) / (90 * 20) + 1]
		else:
			save_menu_labels[i].text = "SLOT %d  /  EMPTY\nReady for a new world" % (i + 1)
		save_load_buttons[i].disabled = not entry.occupied
		save_delete_buttons[i].disabled = not entry.occupied


func _next() -> void:
	page = (page + 1) % ceili(map.state.crew.size() / float(PAGE_SIZE))
	_update_roster()


func _find() -> void:
	if inspected >= 0:
		focus_block.emit(Vector2i((map.state.units[inspected].tile - Vector2i(32, 32)) / map.state.block))
	else:
		focus_block.emit(Vector2i(2, 2))


func _choose_slot(slot: int) -> void:
	choose.emit(map.state.crew[page * PAGE_SIZE + slot])
	_close_drawers()


func _all() -> void:
	choose.emit(-1)
	_close_drawers()


func _toggle_multi() -> void:
	multi.text = "Multi   ON" if multi.button_pressed else "Multi   OFF"
	_close_drawers()


func _travel(tile: Vector2i) -> void:
	travel.emit(tile)


func resume_game() -> void:
	if ended:
		page = 0
		inspected = -1
		restart.emit()
	ended = false
	started = true
	in_main_menu = false
	_close_options_panel()
	city_button.hide()
	stopped = false
	overlay.hide()
	music_mode_changed.emit("gameplay")


func _start_or_resume() -> void:
	if started:
		resume_game()
	else:
		start_campaign.emit()


func resume_loaded_game() -> void:
	ended = false
	started = true
	in_main_menu = false
	stopped = false
	overlay.hide()
	music_mode_changed.emit("gameplay")


func pause_game() -> void:
	if stopped:
		return
	stopped = true
	title.text = "Patrol paused"
	note.text = "Game paused. Return to the title for Options, or open Save slots to preserve this run."
	action.text = "Resume patrol"
	menu_option.text = "Main menu"
	exit_button.text = "Exit game"
	city_button.hide()
	story_button.hide()
	overlay.show()
	in_main_menu = false


func set_audio_settings(music: bool, effects: bool, music_level: float, effects_level: float, scheme: int) -> void:
	music_button.text = "Music: On" if music else "Music: Off"
	effects_button.text = "Sound FX: On" if effects else "Sound FX: Off"
	music_volume_slider.set_value_no_signal(music_level)
	effects_volume_slider.set_value_no_signal(effects_level)
	music_volume_label.text = "%d%%" % roundi(music_level * 100.0)
	effects_volume_label.text = "%d%%" % roundi(effects_level * 100.0)
	control_scheme = clampi(scheme, 0, 2)
	_update_control_scheme()


func _menu_option_pressed() -> void:
	if in_main_menu:
		_open_options_panel()
		return
	_close_options_panel()
	title.text = "Z–DAY\nFRONTIER"
	note.text = "Build a refuge. Bring people home.\nEvery street is already occupied."
	action.text = "Resume patrol" if started else "Start patrol"
	menu_option.text = "Options"
	menu_option.icon = symbols.get_icon("Options")
	exit_button.text = "Exit game"
	in_main_menu = true
	city_button.show()
	story_button.show()
	music_mode_changed.emit("menu")


func set_city_status(message: String, good := false) -> void:
	city_status.text = message
	city_status.add_theme_color_override("font_color", MINT if good else GOLD)
	if city_setup_status:
		city_setup_status.text = message
		city_setup_status.add_theme_color_override("font_color", MINT if good else GOLD)


var highlighted: Array[int] = []


func _update_roster() -> void:
	var s := map.state
	var pages := maxi(1, ceili(s.crew.size() / float(PAGE_SIZE)))
	page = mini(page, pages - 1)
	next_button.disabled = pages == 1
	next_button.text = "Team %d/%d  >" % [page + 1, pages] if pages > 1 else "CREW    /    %d" % s.crew.size()
	for slot in roster.size():
		var index := page * PAGE_SIZE + slot
		roster[slot].visible = index < s.crew.size()
		if index >= s.crew.size():
			continue
		var u: Dictionary = s.units[s.crew[index]]
		var card := roster[slot]
		card.set_pressed_no_signal(u.id in highlighted)
		var detail: String = WORK[u.job] if u.job >= 0 else "Home"
		if u.leisure:
			detail = "Rest"
		if u.road:
			detail = "Returning" if u.road_returning else "Road"
		if u.cargo:
			detail = "Carrying %s" % LOADS[u.cargo]
		if u.danger >= 0:
			detail = "THREAT NEARBY"
		if u.turning:
			detail = "TURNING IN %ds" % u.turning
		var specialist := _specialist(u)
		card.icon = symbols.get_icon(specialist)
		card.text = "%s  •  Lv %d\n%s   •   HP %d   •   F %d%%   •   M %d" % [
			u.name, u.level, detail, u.hp, u.fatigue, u.morale]
		card.tooltip_text = "%s • %s\nLevel %d / %d XP\nHP %d  •  fatigue %d%%  •  morale %d\nMedicine %d  •  carpentry %d  •  shooting %d\nCooking %d  •  foraging %d  •  fighting %d  •  perception %d" % [
			u.name, specialist, u.level, u.experience, u.hp, u.fatigue, u.morale,
			u.medicine, u.carpentry, u.shooting, u.cooking, u.foraging, u.fighting, u.perception]
		health[slot].size = Vector2((card.size.x - 16) * clampf(float(u.hp) / 100.0, 0.0, 1.0), 3)
		health[slot].color = RED if u.hp < 40 or u.turning else (INK if card.button_pressed else MINT)


func _specialist(u: Dictionary) -> String:
	var scores := [
		["Doctor", int(u.medicine)],
		["Mechanic", int(u.carpentry)],
		["Marksman", int(u.shooting)],
		["Cook", int(u.cooking)],
		["Scout", int(u.perception) + int(u.foraging)],
		["Fighter", int(u.fighting)]
	]
	var best_name := "Generalist"
	var best_score := 3
	for score in scores:
		if int(score[1]) > best_score:
			best_name = str(score[0])
			best_score = int(score[1])
	return best_name


func _favored_job(u: Dictionary) -> int:
	var scores := [int(u.foraging), int(u.carpentry), int(u.medicine), int(u.cooking), int(u.perception)]
	var best := 0
	for i in range(1, scores.size()):
		if scores[i] > scores[best]:
			best = i
	return best


func _has_level2_carpenter(s: Dictionary) -> bool:
	for person in s.units:
		if person.active and person.job == 1 and int(person.carpentry) >= 2:
			return true
	return false


func _profile(u: Dictionary) -> String:
	var kind: String = "Infected" if u.infected else u.gender
	var place := "Street" if u.room < 0 else "Building %d" % (u.room + 1)
	var lines := "%s / %s\n%s\nHP %d" % [u.name, kind, place, u.hp]
	if u.infected:
		return lines + "\nNo fatigue limit\nNo skills"
	var role := "Unaligned"
	if u.group >= 0:
		role = field.GROUPS[u.group]
	elif u.active:
		role = "Road Crew" if u.road else ("Free time" if u.leisure else "Home")
		if u.job >= 0 and not u.leisure:
			role = WORK[u.job]
	lines += "\n%s\nLevel %d   XP %d\nMorale %d\nFatigue %d%%\nPack %d / 6" % [role, u.level, u.experience, u.morale, u.fatigue, 6 - u.pack.count(0)]
	if u.turning:
		lines += "\nTurning in %ds" % u.turning
	elif u.tired:
		lines += "\nExhausted"
	return lines


func refresh(s: Dictionary, selected: Array[int], camera: Camera3D) -> void:
	map.state = s
	map.queue_redraw()
	highlighted = selected
	pack_button.disabled = selected.size() != 1
	if field.visible:
		field.refresh(s)
	_update_roster()
	if base_panel.visible:
		_base_status(s)
	var show_character: bool = inspected >= 0 and inspected < s.units.size() and s.units[inspected].hp > 0 \
		and not stopped and not field.visible and not base_panel.visible and not crew_panel.visible and not territory_panel.visible
	character_panel.visible = show_character
	if show_character:
		_refresh_character(s.units[inspected])
	heading.text = "%s%d  •  DAY %d\n%s  •  %ds  •  INF %d" % [
		char(65 + map.current.x), map.current.y + 1, s.day, s.season.to_upper(), s.time, s.infected]
	heading.tooltip_text = "Winter fuel need: %d wood per day" % s.winter_fuel if s.winter_fuel else "Seasonal gardens yield more in summer and rest in winter."
	amounts[0].text = "%d/%d" % [s.crew.size(), s.people]
	amounts[1].text = str(s.food)
	amounts[1].add_theme_color_override("font_color", RED if s.food < s.crew.size() else GOLD)
	amounts[2].text = str(s.wood)
	amounts[3].text = str(s.walls)
	for index in roof_tags.size():
		var lot: Rect2i = lots[index]
		var tag := roof_tags[index]
		var point := camera.unproject_position(Vector3(lot.position.x + lot.size.x * 0.5, 0, lot.end.y))
		tag.visible = Rect2(217, 83, 526, 452).has_point(point) and camera.size < 24
		if not tag.visible:
			continue
		var i: int = index - s.first_room
		tag.text = "" if s.searched[index] == 7 else "?"
		var building_type: int = building_types[index]
		if building_type >= 3:
			tag.text = POI_NAMES[building_type]
			tag.add_theme_color_override("font_color", POI_COLORS[building_type])
		else:
			tag.add_theme_color_override("font_color", PAPER)
		if i >= 0 and i < WORK.size():
			tag.text += ("  /  " if building_type >= 3 else " ") + WORK[i]
			if i == 0:
				tag.text += " %d%%" % s.growth
		tag.position = point - Vector2(60, 24)
	var target := map.current.x + map.current.y * 5
	var owner: int = s.block_owner[target]
	var fort: int = s.block_fortification[target]
	var adjacent := false
	var linkable := false
	var faction_occupants := 0
	var infected_in_block: int = s.block_infected[target]
	var zombie_stronghold: bool = s.zombie_strongholds[target]
	var block_name := "%s%d" % [char(65 + map.current.x), map.current.y + 1]
	var territory_hint := ""
	for n in 25:
		var near := absi(int(n % 5) - map.current.x) + absi(int(n / 5) - map.current.y) == 1
		if near and s.block_owner[n] == 0:
			adjacent = true
			if owner == 0 and fort > 0 and s.block_fortification[n] > 0 and not (s.block_links[target] & (1 << n)):
				linkable = true
	for person in s.units:
		if not person.hp:
			continue
		var at: Vector2i = person.tile
		if int((at.x - 32) / s.block.x) == map.current.x and int((at.y - 32) / s.block.y) == map.current.y:
			if not person.infected and person.group >= 0 and not person.active:
				faction_occupants += 1
	if owner == 0:
		var wood_cost := 4 + 2 * fort
		claim_button.text = "Maxed" if fort >= 3 else "Fortify %s" % block_name
		claim_button.icon = symbols.get_icon("Fortify")
		claim_button.tooltip_text = "Upgrade perimeter: %d wood and 2 food. Requires a Workshop carpenter with Carpentry 2+." % wood_cost
		claim_button.disabled = fort >= 3
		var connected: bool = s.connected_blocks[target] != 0
		var type: int = s.specialty[target]
		territory_hint = "Your %s block • Outpost %d/3 • %s" % [["residential", "commercial", "industrial"][type], fort, "Home network shares zone resources." if connected else "Link an adjacent block to share its zone yield."]
		territory_hint += " " + ["Gardens, chickens, and better indoor rest.", "Better food, medicine, and equipment loot.", "Timber and ammunition production."][type]
		if zombie_stronghold:
			territory_hint += " ⚠ Zombie stronghold: %d infected are inside your territory." % infected_in_block
	elif owner > 0:
		var group: Dictionary = s.groups[owner - 1]
		claim_button.text = "Take %s" % block_name
		claim_button.icon = symbols.get_icon("Take rival")
		claim_button.disabled = false
		claim_button.tooltip_text = "Take %s for 10 food and 10 wood after clearing infected and rival defenders." % block_name
		territory_hint = "%s territory • %d survivors. Clear infected and defenders, then spend 10 food + 10 wood." % [field.GROUPS[owner - 1], group.count]
		if zombie_stronghold:
			territory_hint += " ⚠ Zombie stronghold: %d infected contest this block." % infected_in_block
	else:
		claim_button.text = "Settle %s" % block_name
		claim_button.icon = symbols.get_icon("Settle block")
		claim_button.disabled = false
		claim_button.tooltip_text = "Claim %s: needs a connected frontier, %d survivors, 10 food, 10 wood, and a cleared block." % [block_name, s.crew_required]
		var type: int = s.specialty[target]
		territory_hint = ["Residential: +10 food, with gardens, chickens, and better indoor rest.", "Commercial: +1 medicine and ammunition.", "Industrial: +10 wood and +4 wall points."][type]
		if zombie_stronghold:
			territory_hint = "%s is a zombie stronghold with %d infected. Scout first, bring weapons, ammunition, medical support, and a retreat route. Clear it before settling." % [block_name, infected_in_block]
		elif infected_in_block > 0:
			territory_hint = "%s has %d infected. Clear the buildings and streets before settling." % [block_name, infected_in_block]
		elif faction_occupants > 0:
			territory_hint = "%s has %d rival defenders. Defeat them before taking the block." % [block_name, faction_occupants]
		elif not adjacent:
			territory_hint = "%s is outside your frontier. Settle a neighboring block first." % block_name
		elif s.crew_count < s.crew_required:
			territory_hint = "%s needs %d survivors; you have %d." % [block_name, s.crew_required, s.crew_count]
		elif s.wood < s.claim_wood or s.food < s.claim_food:
			territory_hint = "%s costs 10 food and 10 wood. You have %d food and %d wood." % [block_name, s.food, s.wood]
	link_button.disabled = owner != 0 or not linkable or s.wood < 5 or s.food < 5
	link_button.text = "Link base"
	link_button.icon = symbols.get_icon("Link base")
	link_button.tooltip_text = "Connect neighboring outposts. Costs five wood and five food; linked blocks share specialty yields."
	_update_territory_detail(s, territory_hint)
	home_button.disabled = selected.is_empty()
	pack.text = "Green • Your crew\nBlue • Unaligned\nRed • Infected\n\nRoad Crew  %d / %d\nSelect all skips\nhome job staff." % [s.road_crew_count, s.road_crew_limit]
	if inspected >= 0 and s.units[inspected].hp:
		pack.text = "SPECIALIST\n%s" % _specialist(s.units[inspected])
	elif selected.size():
		pack.text = "%d selected" % selected.size()
	else:
		pack.text = "CREW  %d\nROAD  %d / %d\n\nTap a survivor for a quick readout. Open Pack & jobs for full stats." % [s.crew.size(), s.road_crew_count, s.road_crew_limit]
	hint.text = "Tap a survivor to select • Box to drag-select • Tap ground to move."
	if selected.size():
		hint.text = "%d selected • Tap a destination to move." % selected.size()
	if inspected >= 0:
		var person: Dictionary = s.units[inspected]
		if person.search:
			hint.text = "Searching  %d%%" % person.search
		elif person.room >= 0 and person.active and s.searched[person.room] != 7:
			hint.text = "Open Crew → Pack & jobs to search containers."
		elif person.cargo:
			hint.text = "Found %s. Go home to deliver." % LOADS[person.cargo]
	if camera.size >= 60:
		hint.text = "Tap a block on the minimap to zoom in."
	if s.missed and s.time > 82:
		hint.text = "%d missed dinner and lost 20 HP." % s.missed
	for id in s.crew:
		var u: Dictionary = s.units[id]
		if u.danger >= 0:
			hint.text = "%s spotted %s in %s%d." % [
				u.name, "infected" if s.units[u.danger].infected else "rivals", char(65 + int((u.tile.x - 32) / s.block.x)), 1 + int((u.tile.y - 32) / s.block.y)]
		if u.turning:
			hint.text = "%s will turn in %ds. Separate the group." % [u.name, u.turning]
			break
	if camera.size >= 60:
		hint.text = "Tap a colored block on the minimap to inspect ownership, threats, and expansion requirements."
	elif selected.is_empty():
		hint.text = territory_hint
	if s.outcome:
		ended = true
		stopped = true
		title.text = "District cleared" if s.outcome == 1 else "Crew lost"
		note.text = "All infected are gone." if s.outcome == 1 else "No one remains under your command."
		action.text = "Play again"
		overlay.show()

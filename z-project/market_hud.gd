extends CanvasLayer

signal zoom(factor: float)
var box_button: Button
var minus_button: Button
var plus_button: Button
const RELATIONS := [Color("#ff9944"), Color("#bf9bfe"), Color("#62d6e6")]
signal travel(tile: Vector2i)
signal choose(id: int)
signal restart
signal focus_block(block: Vector2i)

const INK := Color("#101e24")
const PAPER := Color("#f5f0de")
const GOLD := Color("#ffd273")
const RED := Color("#ff796b")
const MINT := Color("#7fe4bc")
const BLUE := Color("#85caff")
const LOADS := ["Empty", "Food", "Wood"]
const GUIDE := "Drag the map to pan. Use + and – to zoom. Box selects a group.\nTap a name, then a roof. Open Pack & jobs to search more containers.\nGo home delivers resources and returns the crew to automatic duties.\n\nRecruit blue survivors. Trade with independent groups in Neighbors.\nKeep everyone fed and clear the infected."
var field := preload("res://field_panel.gd").new()
var pack_button: Button
var groups_button: Button
var roster: Array[Button] = []
var multi: Button
var all_button: Button
var marquee := ColorRect.new()
var stats: Label
var pack: Label
var hint: Label
var heading: Label
var home_button: Button
var pause_button: Button
var overlay: Panel
var title: Label
var note: Label
var action: Button
var markers := {}
var stopped := true
var ended := false
var map := preload("res://district_map.gd").new()
var inspected := -1
var bars: Array[ColorRect] = []
var page := 0
var next_button: Button

const WORK := ["Garden", "Workshop", "Clinic", "Kitchen", "Lookout"]
const GEAR := ["None", "Sparrow", "Rook", "Kestrel"]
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
signal assign_worker(id: int, job: int)
signal upgrade_block


func _build_base() -> void:
	base_panel = Panel.new()
	base_panel.size = Vector2(960, 600)
	base_panel.add_theme_stylebox_override("panel", _style(Color("#0d1c23")))
	add_child(base_panel)
	base_panel.hide()
	_label(base_panel, Rect2(30, 12, 900, 43), 26, GOLD).text = "C3    /    HOME BLOCK"
	resources = _label(base_panel, Rect2(20, 58, 920, 32), 18, PAPER)
	instructions = _label(base_panel, Rect2(20, 93, 920, 35), 17, MINT)
	for i in WORK.size():
		var y := 142 + i * 66
		var row := ColorRect.new()
		row.position = Vector2(40, y)
		row.size = Vector2(880, 59)
		row.color = Color("#172e34")
		base_panel.add_child(row)
		_label(base_panel, Rect2(43, y, 150, 59), 19, GOLD).text = WORK[i]
		job_labels.append(_label(base_panel, Rect2(195, y, 490, 59), 17, PAPER))
		jobs.append(_button(base_panel, Rect2(700, y + 6, 200, 47), "", MINT, _staff.bind(i)))
	upgrade_button = _button(base_panel, Rect2(40, 480, 450, 54), "", GOLD, _upgrade)
	back = _button(base_panel, Rect2(640, 480, 280, 54), "Return to streets", PAPER, _close_base)
	_label(base_panel, Rect2(25, 546, 910, 35), 16, PAPER).text = "Upgrades add a garden plot and 4 wall points. Each plot yields 2 meals."


func _open_base() -> void:
	if stopped:
		return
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
		instructions.text = "Assign %s to one building. A new movement order ends the assignment." % s.units[id].name
	for i in WORK.size():
		var job: Dictionary = s.jobs[i]
		var status := "Vacant"
		if job.id >= 0:
			status = s.units[job.id].name + (" working" if job.working else " assigned")
		var benefit: String = BENEFITS[i]
		if i == 0:
			benefit = "%d plots  /  %d%% grown" % [s.level, s.growth]
		job_labels[i].text = benefit + "    •    " + status
		var mine: bool = id >= 0 and job.id == id
		jobs[i].disabled = id < 0 or (not mine and (job.blocked or job.id >= 0))
		jobs[i].text = "Assign"
		if mine:
			jobs[i].text = "Recall"
		elif job.blocked:
			jobs[i].text = "Clear infected"
		elif job.id >= 0:
			jobs[i].text = "Staffed"
	upgrade_button.disabled = s.cost == 0 or s.wood < s.cost
	upgrade_button.text = "Upgrade to level %d   /   %d wood" % [s.level + 1, s.cost] if s.cost else "Fully upgraded"


func _style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(6)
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
	button.focus_mode = Control.FOCUS_NONE
	for state in ["normal", "hover", "pressed", "disabled"]:
		var tint := color
		if state == "hover":
			tint = color.lightened(0.25)
		if state == "pressed" or state == "disabled":
			tint = color.darkened(0.36)
		button.add_theme_stylebox_override(state, _style(tint))
		button.add_theme_color_override("font_" + state + "_color", INK)
	button.add_theme_color_override("font_color", INK)
	button.pressed.connect(callback)
	parent.add_child(button)
	return button


func build(state: Dictionary, buildings: Array) -> void:
	lots = buildings
	for rect in [Rect2(0,0,160,600), Rect2(800,0,160,600), Rect2(160,0,640,60), Rect2(160,540,640,60)]:
		var panel := ColorRect.new()
		panel.color = INK
		panel.position = rect.position
		panel.size = rect.size
		add_child(panel)
	_label(self, Rect2(0, 4, 160, 46), 21, GOLD).text = "Z–DAY"
	heading = _label(self, Rect2(160, 6, 478, 45), 17, PAPER)
	base_button = _button(self, Rect2(636, 8, 154, 44), "Home block", GOLD, _open_base)
	for i in lots.size():
		var tag := _label(self, Rect2(0, 0, 120, 23), 13, PAPER)
		tag.add_theme_color_override("font_outline_color", INK)
		tag.add_theme_constant_override("outline_size", 5)
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		roof_tags.append(tag)
	map.position = Vector2(8, 53)
	map.size = Vector2(144, 114)
	map.focus_block.connect(func(block): focus_block.emit(block))
	add_child(map)
	stats = _label(self, Rect2(0, 170, 159, 108), 15, PAPER)
	pack = _label(self, Rect2(0, 273, 159, 200), 14, MINT)
	for i in 4:
		roster.append(_button(self, Rect2(809, 9 + i * 55, 142, 49), "", MINT, _choose_slot.bind(i)))
	next_button = _button(self, Rect2(809, 232, 142, 46), "Next team", BLUE, _next)
	multi = _button(self, Rect2(809, 290, 142, 46), "Multi   OFF", PAPER, _toggle_multi)
	multi.toggle_mode = true
	all_button = _button(self, Rect2(809, 344, 142, 46), "Select all", PAPER, _all)
	home_button = _button(self, Rect2(809, 398, 142, 46), "Go home", GOLD, _travel.bind(state.home))
	_button(self, Rect2(809, 752, 142, 46), "Find unit", BLUE, _find)
	pause_button = _button(self, Rect2(809, 534, 142, 52), "Pause", PAPER, pause_game)
	minus_button = _button(self, Rect2(168, 548, 48, 44), "–", PAPER, func(): zoom.emit(1.25))
	plus_button = _button(self, Rect2(224, 548, 48, 44), "+", PAPER, func(): zoom.emit(0.8))
	box_button = _button(self, Rect2(710, 548, 82, 44), "Box", MINT, func(): pass)
	box_button.toggle_mode = true
	box_button.toggled.connect(func(on): box_button.text = "Box ON" if on else "Box")
	hint = _label(self, Rect2(275, 544, 432, 52), 14, PAPER)
	_button(self, Rect2(809, 500, 142, 40), "Road Crew", MINT, func(): choose.emit(-2))
	pause_button.position.y = 546
	pause_button.size.y = 44
	for tile in state.sites:
		var food: bool = state.sites[tile] == 1
		markers[tile] = _button(self, Rect2(0,0,56,36), "FOOD" if food else "WOOD",
			MINT if food else GOLD, _travel.bind(tile))
	for unit in state.units:
		var bar := ColorRect.new()
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bar)
		bars.append(bar)
	marquee.color = Color(0.45, 1, 0.8, 0.35)
	marquee.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(marquee)
	marquee.hide()
	pack_button = _button(self, Rect2(9, 479, 142, 48), "Pack & jobs", GOLD, field.open.bind(false))
	groups_button = _button(self, Rect2(9, 535, 142, 48), "Neighbors", BLUE, field.open.bind(true))
	add_child(field)
	field.build(self)
	_build_base()
	overlay = Panel.new()
	overlay.size = Vector2(960, 600)
	overlay.add_theme_stylebox_override("panel", _style(Color(0.02, 0.06, 0.08, 0.9)))
	add_child(overlay)
	title = _label(overlay, Rect2(0, 82, 960, 72), 40, GOLD)
	note = _label(overlay, Rect2(0, 170, 960, 190), 19, PAPER)
	action = _button(overlay, Rect2(355, 405, 250, 60), "Start patrol", MINT, resume_game)
	title.text = "ASH MARKET"
	note.text = GUIDE


func _next() -> void:
	page = (page + 1) % ceili(map.state.crew.size() / 4.0)
	_update_roster()


func _find() -> void:
	if inspected >= 0:
		focus_block.emit(map.state.units[inspected].tile / map.state.block)
	else:
		focus_block.emit(Vector2i(2, 2))


func _choose_slot(slot: int) -> void:
	choose.emit(map.state.crew[page * 4 + slot])


func _all() -> void:
	choose.emit(-1)


func _toggle_multi() -> void:
	multi.text = "Multi   ON" if multi.button_pressed else "Multi   OFF"


func _travel(tile: Vector2i) -> void:
	travel.emit(tile)


func resume_game() -> void:
	if ended:
		page = 0
		inspected = -1
		restart.emit()
	ended = false
	stopped = false
	overlay.hide()


func pause_game() -> void:
	if stopped:
		return
	stopped = true
	title.text = "Patrol paused"
	note.text = GUIDE
	action.text = "Resume"
	overlay.show()


var highlighted: Array[int] = []


func _update_roster() -> void:
	var s := map.state
	var pages := maxi(1, ceili(s.crew.size() / 4.0))
	page = mini(page, pages - 1)
	next_button.disabled = pages == 1
	next_button.text = "Team %d/%d  >" % [page + 1, pages]
	for slot in roster.size():
		var index := page * 4 + slot
		roster[slot].visible = index < s.crew.size()
		if index >= s.crew.size():
			continue
		var u: Dictionary = s.units[s.crew[index]]
		var label := "> " if u.id in highlighted else ""
		var detail := "%d HP" % u.hp
		if u.road:
			detail = "Road"
		elif u.cargo:
			detail = LOADS[u.cargo]
		if u.turning:
			detail = "! %ds" % u.turning
		roster[slot].text = label + u.name + "  " + detail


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
	lines += "\n%s\nMorale %d\nFatigue %d%%\nPack %d / 6" % [role, u.morale, u.fatigue, 6 - u.pack.count(0)]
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
	heading.text = "%s%d    /    DAY %d    /    DINNER %ds    /    %d INFECTED" % [
		char(65 + map.current.x), map.current.y + 1, s.day, s.time, s.infected]
	stats.text = "Crew   %d / %d\nMeals   %d\nWood   %d\nWalls   %d" % [s.crew.size(), s.people, s.food, s.wood, s.walls]
	for index in roof_tags.size():
		var lot: Rect2i = lots[index]
		var tag := roof_tags[index]
		var point := camera.unproject_position(Vector3(lot.position.x + lot.size.x * 0.5, 0, lot.end.y))
		tag.visible = Rect2(217, 83, 526, 452).has_point(point) and camera.size < 24
		if not tag.visible:
			continue
		var i: int = index - s.first_room
		tag.text = "" if s.searched[index] == 7 else "?"
		if i >= 0 and i < WORK.size():
			tag.text += " " + WORK[i]
			if i == 0:
				tag.text += " %d%%" % s.growth
		tag.position = point - Vector2(60, 24)
	home_button.disabled = selected.is_empty()
	pack.text = "Green • Crew\nBlue • Survivors\nRed • Infected\n\nTap the map\nto explore."
	if inspected >= 0 and s.units[inspected].hp:
		pack.text = _profile(s.units[inspected])
	elif selected.size():
		pack.text = "%d selected" % selected.size()
	for tile: Vector2i in markers:
		var button: Button = markers[tile]
		var point := camera.unproject_position(Vector3(tile.x + 0.5, 0, tile.y + 0.5))
		button.visible = s.sites.has(tile) and Rect2(189,79,582,442).has_point(point) and camera.size < 20
		if button.visible:
			button.position = point - button.size / 2
	hint.text = "? Unsearched roof    /    Select a survivor, then tap to loot."
	if selected.size():
		hint.text = "%d selected   /   Tap a destination or Go home." % selected.size()
	if inspected >= 0:
		var person: Dictionary = s.units[inspected]
		if person.search:
			hint.text = "Searching  %d%%" % person.search
		elif person.room >= 0 and person.active and s.searched[person.room] != 7:
			hint.text = "Open Pack & jobs to search individual containers."
		elif person.cargo:
			hint.text = "Found %s. Go home to deliver." % LOADS[person.cargo]
	if s.missed and s.time > 82:
		hint.text = "%d missed dinner and lost 20 HP." % s.missed
	for id in s.crew:
		var u: Dictionary = s.units[id]
		if u.danger >= 0:
			hint.text = "%s spotted %s in %s%d." % [
				u.name, "infected" if s.units[u.danger].infected else "rivals", char(65 + int(u.tile.x / s.block.x)), 1 + int(u.tile.y / s.block.y)]
		if u.turning:
			hint.text = "%s will turn in %ds. Separate the group." % [u.name, u.turning]
			break
	if s.outcome:
		ended = true
		stopped = true
		title.text = "District cleared" if s.outcome == 1 else "Crew lost"
		note.text = "All infected are gone." if s.outcome == 1 else "No one remains under your command."
		action.text = "Play again"
		overlay.show()

extends CanvasLayer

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
const GUIDE := "Tap a name or green unit, then a street, building or supply.\nDrag to select a group. Tap the district map to change blocks.\n\nFind blue survivors and approach them to recruit. Clear all red infected.\nRest indoors. Go home to deliver supplies and heal.\nA hit has a 3% chance to infect you. Turning takes 15 seconds."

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


func build(state: Dictionary) -> void:
	for rect in [Rect2(0,0,160,600), Rect2(800,0,160,600), Rect2(160,0,640,60), Rect2(160,540,640,60)]:
		var panel := ColorRect.new()
		panel.color = INK
		panel.position = rect.position
		panel.size = rect.size
		add_child(panel)
	_label(self, Rect2(0, 4, 160, 46), 21, GOLD).text = "Z–DAY"
	heading = _label(self, Rect2(160, 6, 640, 45), 19, PAPER)
	map.position = Vector2(8, 53)
	map.size = Vector2(144, 114)
	map.focus_block.connect(func(block): focus_block.emit(block))
	add_child(map)
	stats = _label(self, Rect2(0, 172, 159, 98), 16, PAPER)
	pack = _label(self, Rect2(0, 277, 159, 310), 15, MINT)
	for i in 4:
		roster.append(_button(self, Rect2(809, 9 + i * 55, 142, 49), "", MINT, _choose_slot.bind(i)))
	next_button = _button(self, Rect2(809, 232, 142, 46), "Next team", BLUE, _next)
	multi = _button(self, Rect2(809, 290, 142, 46), "Multi   OFF", PAPER, _toggle_multi)
	multi.toggle_mode = true
	all_button = _button(self, Rect2(809, 344, 142, 46), "Select all", PAPER, _all)
	home_button = _button(self, Rect2(809, 398, 142, 46), "Go home", GOLD, _travel.bind(state.home))
	_button(self, Rect2(809, 452, 142, 46), "Find unit", BLUE, _find)
	pause_button = _button(self, Rect2(809, 534, 142, 52), "Pause", PAPER, pause_game)
	hint = _label(self, Rect2(160, 544, 640, 52), 16, PAPER)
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
		focus_block.emit(Vector2i.ONE)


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
		if u.cargo:
			detail = LOADS[u.cargo]
		if u.turning:
			detail = "! %ds" % u.turning
		roster[slot].text = label + u.name + "  " + detail


func _profile(u: Dictionary) -> String:
	var kind: String = "Infected" if u.infected else u.gender
	var place := "Street" if u.room < 0 else "Building %d" % (u.room + 1)
	var lines := "%s  /  %s\n%s\nHP  %d\n" % [u.name, kind, place, u.hp]
	if u.infected:
		return lines + "%s\nNo fatigue limit\nNo skills\n%.1f cells/s" % [u.gender, u.speed]
	lines += "Fatigue  %d%%\n%.1f cells/s\nFight  %d\nPerception  %d\nForaging  %d\nCarpentry  %d\n" % [
		u.fatigue, u.speed, u.fighting, u.perception, u.foraging, u.carpentry]
	lines += "Walked  %d\nTrips  %d\nPack  %s" % [u.distance, u.deliveries, LOADS[u.cargo]]
	if u.turning:
		lines += "\nTurning in %ds" % u.turning
	elif u.tired:
		lines += "\nExhausted"
	return lines


func refresh(s: Dictionary, selected: Array[int], camera: Camera3D) -> void:
	map.state = s
	map.queue_redraw()
	highlighted = selected
	_update_roster()
	heading.text = "ASH MARKET    /    %s%d     •     %d INFECTED" % [
		char(65 + map.current.x), map.current.y + 1, s.infected]
	stats.text = "Crew   %d / %d\nMeals   %d\nWalls   %d" % [s.crew.size(), s.people, s.food, s.walls]
	home_button.disabled = selected.is_empty()
	pack.text = "Green • Crew\nBlue • Survivors\nRed • Infected\n\nTap a dot's block\nto explore."
	if inspected >= 0 and s.units[inspected].hp:
		pack.text = _profile(s.units[inspected])
	elif selected.size():
		pack.text = "%d selected" % selected.size()
	for tile: Vector2i in markers:
		var button: Button = markers[tile]
		button.visible = s.sites.has(tile) and tile / s.block == map.current
		if button.visible:
			button.position = camera.unproject_position(Vector3(tile.x + 0.5, 0, tile.y + 0.5)) - button.size / 2
	hint.text = "Tap a green unit to select. Tap a roof to enter."
	if selected.size():
		hint.text = "%d selected   /   Tap a destination or Go home." % selected.size()
	for id in s.crew:
		var u: Dictionary = s.units[id]
		if u.danger >= 0:
			hint.text = "%s spotted infected in %s%d." % [
				u.name, char(65 + int(u.tile.x / s.block.x)), 1 + int(u.tile.y / s.block.y)]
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

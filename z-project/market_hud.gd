extends CanvasLayer

signal travel(tile: Vector2i)
signal choose(id: int)
signal restart
signal wait_at_home

const INK := Color("#101e24")
const PAPER := Color("#f5f0de")
const GOLD := Color("#ffd273")
const RED := Color("#ff796b")
const MINT := Color("#7fe4bc")
const COLORS := [PAPER, MINT, GOLD, Color("#85caff")]
const TAGS := ["HOME", "FOOD", "WOOD", "HELP"]
const LOADS := ["Free", "Food", "Wood", "Jo"]
const UNIFORMS := [GOLD, MINT, Color("#92bcff")]
var roster: Array[Button] = []
var multi: Button
var all_button: Button
var marquee := ColorRect.new()
const ENDINGS := ["", "Ash Market held", "The walls fell", "Out of food", "Rescue missed"]
const NOTES := ["", "All three survivors made it to dawn.", "Deliver wood and stay home for each raid.",
	"Bring back food before the next raid.", "Escort the blue HELP survivor home."]

var stats: Label
var clock_label: Label
var pack: Label
var hint: Label
var report: Label
var home_button: Button
var pause_button: Button
var wait_button: Button
var overlay: Panel
var title: Label
var note: Label
var action: Button
var markers := {}
var stopped := true
var ended := false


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


func build(camera: Camera3D, state: Dictionary) -> void:
	_label(self, Rect2(0, 8, 165, 40), 20, GOLD).text = "Z–DAY"
	_label(self, Rect2(170, 8, 620, 40), 19, PAPER).text = "ASH MARKET     /     HOLD FOR THREE NIGHTS"
	clock_label = _label(self, Rect2(0, 55, 155, 70), 21, GOLD)
	stats = _label(self, Rect2(0, 135, 155, 85), 17, PAPER)
	report = _label(self, Rect2(0, 235, 155, 80), 16, MINT)
	pack = _label(self, Rect2(0, 325, 155, 205), 16, GOLD)
	for id in UNIFORMS.size():
		roster.append(_button(self, Rect2(810, 55 + id * 60, 142, 52), "", UNIFORMS[id], _choose.bind(id)))
	multi = _button(self, Rect2(810, 242, 142, 48), "Multi   OFF", PAPER, _toggle_multi)
	multi.toggle_mode = true
	all_button = _button(self, Rect2(810, 300, 142, 48), "Select all", PAPER, _choose.bind(-1))
	home_button = _button(self, Rect2(810, 358, 142, 48), "Go home", MINT, _travel.bind(state.home))
	wait_button = _button(self, Rect2(810, 416, 142, 48), "Wait for raid", GOLD, func(): wait_at_home.emit())
	pause_button = _button(self, Rect2(810, 474, 142, 48), "Pause", PAPER, pause_game)
	marquee.color = Color(0.45, 1, 0.8, 0.35)
	marquee.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marquee.hide()
	add_child(marquee)
	hint = _label(self, Rect2(0, 549, 960, 43), 18, PAPER)
	for tile: Vector2i in state.sites:
		var kind: int = state.sites[tile]
		var point := camera.unproject_position(Vector3(tile.x + 0.5, 0, tile.y + 0.5))
		markers[tile] = _button(self, Rect2(point - Vector2(30, 21), Vector2(60, 42)),
			TAGS[kind], COLORS[kind], _travel.bind(tile))

	overlay = Panel.new()
	overlay.size = Vector2(960, 600)
	overlay.add_theme_stylebox_override("panel", _style(Color(0.02, 0.06, 0.08, 0.84)))
	add_child(overlay)
	title = _label(overlay, Rect2(0, 102, 960, 72), 40, GOLD)
	note = _label(overlay, Rect2(0, 190, 960, 175), 20, PAPER)
	action = _button(overlay, Rect2(355, 405, 250, 60), "Start patrol", MINT, resume_game)
	title.text = "ASH MARKET"
	note.text = "Tap a survivor or name, then tap a street or supply.\nDrag a box or use Multi to select several. Go home delivers their loads.\n\nRescue Jo at HELP. Feed the crew and keep the walls standing for three raids.\nLeave someone home to reduce damage."


func _choose(id: int) -> void:
	choose.emit(id)


func _toggle_multi() -> void:
	multi.text = "Multi   ON" if multi.button_pressed else "Multi   OFF"


func _travel(tile: Vector2i) -> void:
	travel.emit(tile)


func resume_game() -> void:
	if ended:
		restart.emit()
	ended = false
	stopped = false
	overlay.hide()


func pause_game() -> void:
	if stopped:
		return
	stopped = true
	title.text = "Patrol paused"
	note.text = "Collect one load per trip. Go home to deliver it.\nKeep the walls above zero and feed everyone at each raid.\nBring the blue HELP survivor home before the third raid."
	action.text = "Resume"
	overlay.show()


func refresh(s: Dictionary, selected: Array[int]) -> void:
	var free := false
	var loaded := false
	for id in roster.size():
		roster[id].visible = id < s.crew
		if id >= s.crew:
			continue
		var unit: Dictionary = s.units[id]
		var prefix := ""
		if id in selected:
			prefix = "> "
			free = free or unit.cargo == 0
			loaded = loaded or unit.cargo != 0
		roster[id].text = prefix + unit.name + "  /  " + LOADS[unit.cargo]
	home_button.disabled = selected.is_empty()
	pack.text = "NO SELECTION"
	if selected.size() == 1:
		var unit: Dictionary = s.units[selected[0]]
		pack.text = "%s\n%s\n%d cells/s\nWalked  %d\nTrips  %d\nForaging  +%d\nCarpentry  +%d\nPack  /  %s" % [
			unit.name, unit.gender, unit.speed, unit.distance, unit.deliveries, unit.foraging, unit.carpentry, LOADS[unit.cargo]]
	elif selected.size() > 1:
		pack.text = "%d SELECTED" % selected.size()
		for id in selected:
			pack.text += "\n" + s.units[id].name
	for tile: Vector2i in markers:
		markers[tile].visible = s.sites.has(tile)
		markers[tile].disabled = not free
	clock_label.text = "RAID %d / 3\n%02d s" % [s.night, s.seconds]
	clock_label.add_theme_color_override("font_color", RED if s.seconds <= 6 else GOLD)
	stats.text = "CREW   %d / 3\nMEALS    %d\nWALL    %d" % [s.crew, maxi(s.food, 0), maxi(s.walls, 0)]
	report.text = "Raid cost\n%d meals\n%d wall points" % [s.crew, s.damage]
	report.add_theme_color_override("font_color", RED if s.food < s.crew or s.walls <= s.damage else MINT)
	wait_button.disabled = not s.settled
	hint.text = "Tap open ground to move or a site to collect supplies."
	if selected.is_empty():
		hint.text = "Tap a survivor or name to select. Drag a box to select a group."
	elif loaded:
		hint.text = "Return home to deliver your load."
	elif s.horde.x >= 0:
		hint.text = "Horde approaching! Stay home to reduce damage."
	elif s.sites.is_empty():
		hint.text = "All sites cleared. Stay home and wait for each raid."
	if s.outcome != 0:
		ended = true
		stopped = true
		title.text = ENDINGS[s.outcome]
		note.text = NOTES[s.outcome]
		action.text = "Play again"
		overlay.show()

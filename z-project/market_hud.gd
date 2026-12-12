extends CanvasLayer

signal travel(tile: Vector2i)
signal restart
signal wait_at_home

const INK := Color("#101e24")
const PAPER := Color("#f5f0de")
const GOLD := Color("#ffd273")
const RED := Color("#ff796b")
const MINT := Color("#7fe4bc")
const COLORS := [PAPER, MINT, GOLD, Color("#85caff")]
const TAGS := ["HOME", "FOOD", "WOOD", "HELP"]
const LOADS := ["Empty", "3 meals", "2 wall points", "Survivor"]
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
	clock_label = _label(self, Rect2(0, 74, 155, 85), 22, GOLD)
	stats = _label(self, Rect2(0, 180, 155, 165), 19, PAPER)
	report = _label(self, Rect2(0, 355, 155, 145), 16, MINT)
	pack = _label(self, Rect2(801, 75, 159, 85), 18, GOLD)
	home_button = _button(self, Rect2(815, 185, 130, 52), "Go home", MINT, _travel.bind(state.home))
	wait_button = _button(self, Rect2(815, 252, 130, 52), "Wait for raid", GOLD, func(): wait_at_home.emit())
	pause_button = _button(self, Rect2(815, 477, 130, 52), "Pause", PAPER, pause_game)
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
	note.text = "Keep the shelter standing for three raids. Rescue the third survivor.\n\nTap a supply or HELP, then Go home to deliver it. Carry one load per trip.\nEach raid costs one meal per person. Wood repairs two wall points.\nStay home during the raid to prevent one point of damage."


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


func refresh(s: Dictionary) -> void:
	for tile: Vector2i in markers:
		markers[tile].visible = s.sites.has(tile)
		markers[tile].disabled = s.cargo != 0
	clock_label.text = "RAID %d / 3\n%02d s" % [s.night, s.seconds]
	clock_label.add_theme_color_override("font_color", RED if s.seconds <= 6 else GOLD)
	stats.text = "CREW   %d / 3\n\nMEALS    %d\n\nWALL    %d" % [s.crew, maxi(s.food, 0), maxi(s.walls, 0)]
	pack.text = "PACK\n" + LOADS[s.cargo]
	report.text = "Raid cost\n%d meals\n%d wall points" % [s.crew, s.damage]
	report.add_theme_color_override("font_color", RED if s.food < s.crew or s.walls <= s.damage else MINT)
	wait_button.disabled = s.runner != s.home
	hint.text = "Tap FOOD, WOOD or HELP to send your runner."
	if s.cargo != 0:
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

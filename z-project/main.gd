extends Node3D

const Block = preload("res://block.gd")
const Hud = preload("res://market_hud.gd")
const GROUND := Plane(Vector3.UP, 0.0)

var simulation := ZSimulation.new()
var previous := {}
var selected: Array[int] = []
var models: Array[MeshInstance3D] = []
var rings: Array[MeshInstance3D] = []
var drag_start := Vector2.ZERO
var dragging := false
var cue := AudioStreamPlayer.new()
var horde := Node3D.new()

@onready var camera: Camera3D = $Camera3D
@onready var board: Block = $Board
@onready var survivor: MeshInstance3D = $Survivor
@onready var hud: Hud = $Interface


func _ready() -> void:
	var size := simulation.get_grid_size()
	var center := Vector3(size.x * 0.5, 0.0, size.y * 0.5)
	camera.look_at_from_position(center + Vector3(0.0, 24.0, 4.5), center)
	board.build(size, simulation.get_buildings())
	var state := simulation.status()
	board.mark_home(state.home)
	add_child(horde)
	add_child(cue)
	for offset in [Vector3(-0.25, 0.4, -0.2), Vector3(0.23, 0.4, 0), Vector3(-0.15, 0.4, 0.3)]:
		var zombie := MeshInstance3D.new()
		var body := CapsuleMesh.new()
		body.radius = 0.18
		body.height = 0.8
		var material := StandardMaterial3D.new()
		material.albedo_color = Color("#ff5046")
		body.material = material
		zombie.mesh = body
		zombie.position = offset
		horde.add_child(zombie)
	_spawn_units()
	hud.build(camera, state)
	hud.choose.connect(_choose)
	hud.travel.connect(_travel)
	hud.wait_at_home.connect(_wait_at_home)
	hud.restart.connect(_restart)
	_refresh()


func _restart() -> void:
	selected.clear()
	hud.multi.button_pressed = false
	hud.multi.text = "Multi   OFF"
	previous.clear()
	simulation = ZSimulation.new()
	_refresh()


func _spawn_units() -> void:
	for id in Hud.UNIFORMS.size():
		var model := survivor if id == 0 else MeshInstance3D.new()
		if id != 0:
			model.mesh = survivor.mesh
			add_child(model)
		var tint := StandardMaterial3D.new()
		tint.albedo_color = Hud.UNIFORMS[id]
		model.material_override = tint
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.31
		torus.outer_radius = 0.40
		ring.mesh = torus
		var highlight := StandardMaterial3D.new()
		highlight.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		highlight.albedo_color = Color.WHITE
		ring.material_override = highlight
		model.add_child(ring)
		ring.position.y = -0.37
		models.append(model)
		rings.append(ring)


func _position_units(state: Dictionary) -> void:
	for id in models.size():
		models[id].visible = id < state.crew
		if id >= state.crew:
			continue
		var tile: Vector2i = state.units[id].tile
		var peers := []
		for other in state.units:
			if other.tile == tile:
				peers.append(other.id)
		var offset := Vector3.ZERO
		if peers.size() > 1:
			var angle := PI + TAU * peers.find(id) / peers.size()
			offset = Vector3(cos(angle), 0, sin(angle)) * 0.36
		models[id].position = Vector3(tile.x + 0.5, 0.5, tile.y + 0.5) + offset
		rings[id].visible = id in selected


func _choose(id: int) -> void:
	if hud.stopped:
		return
	if id == -1:
		selected.assign(range(previous.crew))
	elif hud.multi.button_pressed or Input.is_key_pressed(KEY_SHIFT):
		if id in selected:
			selected.erase(id)
		else:
			selected.append(id)
	else:
		selected.assign([id])
	_refresh()


func _travel(tile: Vector2i) -> void:
	if hud.stopped:
		return
	for id in selected:
		simulation.order(id, tile)
	_refresh()


func _wait_at_home() -> void:
	var state := simulation.status()
	if hud.stopped or not state.settled:
		return
	var current := state
	while state.night == current.night and current.outcome == 0:
		simulation.step()
		current = simulation.status()
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if hud.stopped:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		drag_start = event.position
		dragging = true


func _input(event: InputEvent) -> void:
	if not dragging:
		return
	if event is InputEventMouseMotion:
		var box := Rect2(drag_start, event.position - drag_start).abs()
		hud.marquee.position = box.position
		hud.marquee.size = box.size
		hud.marquee.visible = box.size.length() >= 12
	elif event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		dragging = false
		hud.marquee.hide()
		get_viewport().set_input_as_handled()
		if hud.stopped:
			return
		if drag_start.distance_to(event.position) >= 12:
			_box_select(Rect2(drag_start, event.position - drag_start).abs())
		else:
			_tap(event.position)


func _box_select(box: Rect2) -> void:
	if not hud.multi.button_pressed and not Input.is_key_pressed(KEY_SHIFT):
		selected.clear()
	for id in previous.crew:
		if id not in selected and box.has_point(camera.unproject_position(models[id].position)):
			selected.append(id)
	_refresh()


func _tap(point: Vector2) -> void:
	var closest := 22.0
	var target := -1
	for id in previous.crew:
		var distance := point.distance_to(camera.unproject_position(models[id].position))
		if distance < closest:
			closest = distance
			target = id
	if target >= 0:
		_choose(target)
		return
	var origin := camera.project_ray_origin(point)
	var direction := camera.project_ray_normal(point)
	if board.hits_building(origin, direction):
		return
	var hit: Variant = GROUND.intersects_ray(origin, direction)
	if hit != null:
		_travel(Vector2i(floori(hit.x), floori(hit.z)))


func _physics_process(_delta: float) -> void:
	if not hud.stopped:
		simulation.step()
		_refresh()


func _refresh() -> void:
	var state := simulation.status()
	_position_units(state)
	horde.visible = state.horde.x >= 0
	horde.position = Vector3(state.horde.x + 0.5, 0, state.horde.y + 0.5)
	$Sun.light_energy = 0.82 if horde.visible else 1.35
	if not previous.is_empty():
		if state.outcome != 0:
			_tone(660 if state.outcome == 1 else 100, 0.5)
		elif previous.night != state.night or previous.horde.x < 0 and horde.visible:
			_tone(130, 0.32)
		else:
			for unit in previous.units:
				var cargo: int = state.units[unit.id].cargo
				if unit.cargo != cargo:
					_tone(740 if cargo == 0 else 494, 0.14)
					break
	previous = state
	hud.refresh(state, selected)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		dragging = false
		hud.marquee.hide()
		hud.pause_game()


func _tone(frequency: float, duration: float) -> void:
	var stream := AudioStreamWAV.new()
	stream.mix_rate = 22050
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	var samples := int(duration * stream.mix_rate)
	var bytes := PackedByteArray()
	bytes.resize(samples * 2)
	for i in samples:
		var phase := float(i) / stream.mix_rate
		var envelope := sin(PI * i / samples)
		bytes.encode_s16(i * 2, int(6000 * envelope * sin(TAU * frequency * phase)))
	stream.data = bytes
	cue.stream = stream
	cue.play()

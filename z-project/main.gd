extends Node3D

const Block = preload("res://block.gd")
const Hud = preload("res://market_hud.gd")
const GROUND := Plane(Vector3.UP, 0.0)

var simulation := ZSimulation.new()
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
	hud.build(camera, state)
	hud.travel.connect(_travel)
	hud.wait_at_home.connect(_wait_at_home)
	hud.restart.connect(_restart)
	_refresh()


func _restart() -> void:
	simulation = ZSimulation.new()
	_refresh()


func _travel(tile: Vector2i) -> void:
	if not hud.stopped:
		simulation.move_to(tile)


func _wait_at_home() -> void:
	var state := simulation.status()
	if hud.stopped or state.runner != state.home:
		return
	_travel(state.home)
	while state.night == simulation.status().night and simulation.status().outcome == 0:
		simulation.step()
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var origin := camera.project_ray_origin(event.position)
		var direction := camera.project_ray_normal(event.position)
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
	survivor.position = Vector3(state.runner.x + 0.5, 0.5, state.runner.y + 0.5)
	horde.visible = state.horde.x >= 0
	horde.position = Vector3(state.horde.x + 0.5, 0, state.horde.y + 0.5)
	$Sun.light_energy = 0.82 if horde.visible else 1.35
	hud.refresh(state)

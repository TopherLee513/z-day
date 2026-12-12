extends Node3D

const Block = preload("res://block.gd")
const GROUND := Plane(Vector3.UP, 0.0)

var simulation := ZSimulation.new()

@onready var camera: Camera3D = $Camera3D
@onready var board: Block = $Board
@onready var survivor: MeshInstance3D = $Survivor


func _ready() -> void:
	var size := simulation.get_grid_size()
	var center := Vector3(size.x * 0.5, 0.0, size.y * 0.5)
	camera.look_at_from_position(center + Vector3(0.0, 24.0, 4.5), center)

	board.build(size, simulation.get_buildings())

	_update_survivor()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var origin := camera.project_ray_origin(event.position)
		var direction := camera.project_ray_normal(event.position)
		if board.hits_building(origin, direction):
			return
		var hit: Variant = GROUND.intersects_ray(origin, direction)
		if hit != null:
			simulation.move_to(Vector2i(floori(hit.x), floori(hit.z)))


func _physics_process(_delta: float) -> void:
	simulation.step()
	_update_survivor()


func _update_survivor() -> void:
	var tile := simulation.get_survivor_tile()
	survivor.position = Vector3(tile.x + 0.5, 0.5, tile.y + 0.5)

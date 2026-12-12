extends Node3D

const GROUND := Plane(Vector3.UP, 0.0)

var simulation := ZSimulation.new()

@onready var camera: Camera3D = $Camera3D
@onready var board: Node3D = $Board
@onready var survivor: MeshInstance3D = $Survivor


func _ready() -> void:
	var size := simulation.get_grid_size()
	var center := Vector3(size.x * 0.5, 0.0, size.y * 0.5)
	camera.look_at_from_position(center + Vector3(0.0, 16.0, 12.0), center)

	var tile_mesh := BoxMesh.new()
	tile_mesh.size = Vector3(0.96, 0.1, 0.96)
	var tile_material := StandardMaterial3D.new()
	tile_material.albedo_color = Color("#48685a")
	tile_mesh.material = tile_material

	for y in range(size.y):
		for x in range(size.x):
			var tile := MeshInstance3D.new()
			tile.mesh = tile_mesh
			tile.position = Vector3(x + 0.5, -0.05, y + 0.5)
			board.add_child(tile)

	_update_survivor()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var origin := camera.project_ray_origin(event.position)
		var direction := camera.project_ray_normal(event.position)
		var hit: Variant = GROUND.intersects_ray(origin, direction)
		if hit != null:
			simulation.move_to(Vector2i(floori(hit.x), floori(hit.z)))


func _physics_process(_delta: float) -> void:
	simulation.step()
	_update_survivor()


func _update_survivor() -> void:
	var tile := simulation.get_survivor_tile()
	survivor.position = Vector3(tile.x + 0.5, 0.5, tile.y + 0.5)

extends SceneTree


func _initialize() -> void:
	call_deferred("_test")


func _test() -> void:
	var scene: Node = load("res://main.tscn").instantiate()
	root.add_child(scene)
	scene.hud.resume_game()
	scene._choose(0)
	var simulation: Object = scene.get("simulation")
	if simulation.get_buildings().size() != 5 or scene.get_node("Board").volumes.size() != 5:
		quit(1)
		return
	var destination := Vector2i(8, 1)
	var camera: Camera3D = scene.get_node("Camera3D")
	var size: Vector2i = simulation.get_grid_size()
	for y in size.y:
		for x in size.x:
			var point := camera.unproject_position(Vector3(x + 0.5, 0, y + 0.5))
			var blocked: bool = scene.get_node("Board").hits_building(
				camera.project_ray_origin(point), camera.project_ray_normal(point)
			)
			var occupied := false
			for lot: Rect2i in simulation.get_buildings():
				occupied = occupied or lot.has_point(Vector2i(x, y))
			if blocked != occupied or not root.get_visible_rect().has_point(point):
				push_error("Picking mismatch at %s" % Vector2i(x, y))
				quit(1)
				return
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.pressed = true
	mouse.position = camera.unproject_position(
		Vector3(destination.x + 0.5, 0, destination.y + 0.5)
	)
	scene._unhandled_input(mouse)
	mouse.pressed = false
	scene._input(mouse)
	for tick in range(9):
		scene._physics_process(0.05)
	if simulation.get_survivor_tile() != destination:
		push_error("3D click did not move the survivor to its destination")
		quit(1)
		return
	print("3D click reached ", destination)
	quit()

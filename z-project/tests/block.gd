extends SceneTree


func _initialize() -> void:
	call_deferred("_test")


func _test() -> void:
	var scene: Node = load("res://main.tscn").instantiate()
	root.add_child(scene)
	scene.hud.resume_game()
	scene._choose(0)
	var lots: Array = scene.simulation.get_buildings()
	if lots.size() != 175 or scene.board.volumes.size() != 175:
		quit(1)
		return
	var camera: Camera3D = scene.camera
	for y in 5:
		for x in 5:
			scene._focus(Vector2i(x, y))
			for dy in 12:
				for dx in 16:
					var cell := Vector2i(x * 16 + dx, y * 12 + dy)
					var point := camera.unproject_position(Vector3(cell.x + 0.5, 0, cell.y + 0.5))
					var room: int = scene.board.roof_at(camera.project_ray_origin(point), camera.project_ray_normal(point))
					var expected := -1
					for i in lots.size():
						if lots[i].has_point(cell):
							expected = i
					if room != expected or not Rect2(160, 60, 640, 480).has_point(point):
						push_error("Picking mismatch at %s" % cell)
						quit(1)
						return
	scene._focus(Vector2i(2, 2))
	scene._tap(camera.unproject_position(Vector3(35.5, 0, 27.5)))
	for i in 50:
		scene._physics_process(0.05)
	if scene.previous.units[0].room != scene.previous.first_room or scene.models[0].position.y < 1:
		push_error("Roof order failed")
		quit(1)
		return
	print("Checked 4800 cells, 175 roofs and room entry")
	quit()

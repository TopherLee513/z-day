extends "res://tests/patrol.gd"


func _gesture(start: Vector2, finish: Vector2) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = start if pressed else finish
		root.push_input(event, true)


func _tap(point: Vector2) -> void:
	_gesture(point, point)


func _unit(id: int) -> Vector2:
	return scene.camera.unproject_position(scene.models[id].position)


func _test() -> void:
	scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	var hud: CanvasLayer = scene.hud
	_click(hud.action)
	var goal: Vector2 = scene.camera.unproject_position(Vector3(6.5, 0, 5.5))
	_tap(goal)
	_advance(5)
	if not scene.previous.settled:
		push_error("Moved without selection")
		quit(1)
		return
	_tap(_unit(1))
	if scene.selected != [1] or not "Eli" in hud.pack.text:
		push_error("Map selection missed Eli")
		quit(1)
		return
	_tap(goal)
	_advance(10)
	if scene.previous.units[1].tile != Vector2i(6, 5) or scene.previous.units[0].tile != scene.previous.home:
		push_error("Independent movement failed")
		quit(1)
		return
	_click(hud.multi)
	_tap(_unit(0))
	if scene.selected != [1, 0]:
		push_error("Additive selection failed")
		quit(1)
		return
	_click(hud.roster[1])
	if scene.selected != [0]:
		push_error("Removal failed")
		quit(1)
		return
	_click(hud.multi)
	_gesture(goal - Vector2(30, 30), _unit(0) + Vector2(25, 30))
	if scene.selected != [0, 1]:
		push_error("Box select failed")
		quit(1)
		return
	_tap(scene.camera.unproject_position(Vector3(3.5, 0, 6.5)))
	_advance(20)
	for unit in scene.previous.units:
		if unit.tile != Vector2i(3, 6):
			push_error("Group move failed")
			quit(1)
			return
	_click(hud.roster[0])
	_click(hud.markers[Vector2i(1, 9)])
	_advance(15)
	_click(hud.home_button)
	_advance(20)
	_click(hud.roster[2])
	if scene.selected != [2] or not "Jo" in hud.pack.text:
		push_error("Recruit selection failed")
		quit(1)
		return
	_click(hud.all_button)
	_click(hud.home_button)
	_advance(20)
	if scene.selected.size() != 3 or not scene.previous.settled:
		push_error("Select all failed")
		quit(1)
		return
	print("Selection passed: tap, toggle, box, group move, split, recruit, recall")
	scene.hud.pause_game()
	await create_timer(1.2).timeout
	quit()

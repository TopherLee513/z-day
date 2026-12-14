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
	_gesture(Vector2(540, 300), Vector2(400, 300))
	if not is_equal_approx(scene.center.x, 43.5):
		push_error("Camera did not cross the block continuously")
		quit(1)
		return
	for i in 8:
		_click(hud.minus_button)
	if scene.camera.size != 75 or not scene.models[8].visible or not scene.models[14].visible:
		push_error("Full district zoom failed")
		quit(1)
		return
	_tap(hud.map.position + Vector2(12, 10))
	if scene.camera.size != 15 or hud.map.current != Vector2i.ZERO:
		push_error("Overview jump failed")
		quit(1)
		return
	_click(hud.world_button)
	if scene.camera.size != 75 or hud.roster.size() != 6:
		push_error("World shortcut or roster failed")
		quit(1)
		return
	_tap(hud.map.position + hud.map.size / 2)
	var goal: Vector2 = scene.camera.unproject_position(Vector3(38.5, 0, 29.5))
	_tap(goal)
	_advance(5)
	if scene.previous.units[0].tile != scene.previous.home:
		push_error("Moved without selection")
		quit(1)
		return
	_tap(_unit(1))
	if scene.selected != [1] or hud.inspected != 1:
		push_error("Map selection missed the tapped survivor")
		quit(1)
		return
	if not hud.character_panel.visible or scene.follow_unit_id != 1:
		push_error("Selecting one survivor did not open their dossier and camera follow")
		quit(1)
		return
	var focused_tile: Vector2 = Vector2(scene.previous.units[1].tile) + Vector2(0.5, 0.5)
	if scene.center.x <= focused_tile.x:
		push_error("Dossier camera did not shift the survivor left of screen center")
		quit(1)
		return
	hud.inspector_dismissed.emit()
	if hud.character_panel.visible or scene.follow_unit_id != -1 or not scene.center.is_equal_approx(focused_tile):
		push_error("Closing the dossier did not return to the centered camera")
		quit(1)
		return
	_tap(goal)
	_advance(10)
	if scene.previous.units[1].tile != Vector2i(38, 29) or scene.previous.units[0].tile != scene.previous.home:
		push_error("Independent movement failed")
		quit(1)
		return
	hud.open_crew_panel()
	_click(hud.multi)
	_tap(_unit(0))
	if scene.selected != [1, 0]:
		push_error("Additive selection failed")
		quit(1)
		return
	hud.open_crew_panel()
	_click(hud.roster[1])
	if scene.selected != [0]:
		push_error("Removal failed")
		quit(1)
		return
	hud.open_crew_panel()
	_click(hud.multi)
	hud.open_crew_panel()
	_click(hud.box_button)
	_gesture(goal - Vector2(30, 30), _unit(0) + Vector2(25, 30))
	if scene.selected != [0, 1]:
		push_error("Box select failed")
		quit(1)
		return
	_tap(scene.camera.unproject_position(Vector3(35.5, 0, 30.5)))
	_advance(20)
	var lead_tile: Vector2i = scene.previous.units[0].tile
	var support_tile: Vector2i = scene.previous.units[1].tile
	if lead_tile != Vector2i(35, 30) or absi(support_tile.x - 35) + absi(support_tile.y - 30) != 1:
		push_error("Group move failed to place the crew in adjacent cells at its destination")
		quit(1)
		return
	hud.open_crew_panel()
	_click(hud.roster[0])
	_tap(hud.map.position + Vector2(43, 55))
	if hud.map.current != Vector2i(1, 2):
		push_error("Map focus failed")
		quit(1)
		return
	scene.simulation.set_seed(1)
	_tap(_unit(8))
	_advance(100)
	if scene.previous.crew.size() <= 6:
		push_error("Recruitment failed")
		quit(1)
		return
	hud.open_crew_panel()
	_click(hud.all_button)
	if scene.selected.size() < 7:
		push_error("Select all failed")
		quit(1)
		return
	hud.pause_game()
	await create_timer(1.2).timeout
	print("Selection, box, group move, split, map focus and recruitment passed")
	quit()

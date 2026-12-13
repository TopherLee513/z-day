extends "res://tests/patrol.gd"


func _test() -> void:
	scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	var hud: CanvasLayer = scene.hud
	_click(hud.action)
	hud.open_crew_panel()
	_click(hud.roster[1])
	_click(hud.base_button)
	_click(hud.jobs[0])
	if not hud.stopped or scene.previous.units[1].job != 0 or not hud.jobs[4].disabled:
		push_error("Staffing or occupied building validation failed")
		quit(1)
		return
	_click(hud.back)
	_advance(100)
	if not scene.previous.jobs[0].working or scene.previous.wood != 3 or scene.previous.growth == 0:
		push_error("Production failed")
		quit(1)
		return
	_click(hud.base_button)
	_click(hud.upgrade_button)
	if scene.previous.level != 2 or scene.previous.wood != 0 or not scene.board.beds[1].visible:
		push_error("Upgrade failed")
		quit(1)
		return
	_click(hud.back)
	hud.open_crew_panel()
	_click(hud.roster[0])
	scene._tap(scene.camera.unproject_position(Vector3(40.5, 0, 26.5)))
	_advance(90)
	if scene.previous.units[0].weapon != 1 or not scene.previous.searched[scene.previous.first_room + 1]:
		push_error("Search failed")
		quit(1)
		return
	print("Home staffing, crop growth, upgrade and weapon loot passed")
	quit()

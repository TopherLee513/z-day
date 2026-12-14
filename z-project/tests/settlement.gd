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
	if not hud.stopped or scene.previous.units[1].job != 0 or hud.jobs[4].disabled:
		push_error("Manual job assignment or two-worker facility availability failed")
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
	print("Home staffing, crop growth and upgrade passed")
	quit()

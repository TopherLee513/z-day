extends "res://tests/patrol.gd"


func _test() -> void:
	scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	var hud: CanvasLayer = scene.hud
	_click(hud.action)
	hud.open_crew_panel()
	_click(hud.roster[0])
	hud.open_crew_panel()
	_click(hud.pack_button)
	_click(hud.field.road)
	if not scene.previous.units[0].road:
		push_error("Road Crew not assigned")
		quit(1)
		return
	scene._travel(Vector2i(40, 26))
	_advance(85)
	_click(hud.field.close_button)
	hud.open_crew_panel()
	_click(hud.pack_button)
	_click(hud.field.boxes[1])
	_advance(65)
	if not scene.previous.units[0].armor or scene.previous.units[1].armor:
		push_error("Armor search failed")
		quit(1)
		return
	_click(hud.field.close_button)
	hud.open_crew_panel()
	_click(hud.groups_button)
	_click(hud.field.offers[1])
	if scene.previous.food != 7 or scene.previous.groups[1].relation != 0:
		push_error("Food offer failed")
		quit(1)
		return
	print("Road Crew, container search, personal armor and diplomacy passed")
	quit()

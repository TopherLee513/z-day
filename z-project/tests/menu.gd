extends SceneTree

var scene: Node


func _initialize() -> void:
	call_deferred("_test")


func _tap(button: Button) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = button.get_global_rect().get_center()
		root.push_input(event, true)


func _fail(message: String) -> void:
	push_error(message)
	quit(1)


func _test() -> void:
	scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	var hud: CanvasLayer = scene.hud
	if not hud.overlay.visible or not hud.action.visible or hud.action.text != "Start patrol":
		_fail("Startup menu did not open with its start action")
		return
	_tap(hud.action)
	if hud.overlay.visible or hud.stopped:
		_fail("Start patrol did not enter the game")
		return
	hud.pause_game()
	if not hud.overlay.visible or hud.action.text != "Resume patrol":
		_fail("Pause menu did not offer resume")
		return
	_tap(hud.menu_option)
	if not hud.in_main_menu or not hud.city_button.visible or hud.action.text != "Resume patrol":
		_fail("Main menu option did not restore menu actions")
		return
	hud.open_save_menu()
	if not hud.save_menu.visible:
		_fail("Save menu did not open from the main menu")
		return
	hud.close_save_menu()
	if not hud.overlay.visible or not hud.action.visible:
		_fail("Closing saves did not restore the main menu")
		return
	if hud.pause_button.position.x + hud.pause_button.size.x > 940:
		_fail("Pause control crosses the right safe margin")
		return
	if hud.plus_button.position.x + hud.plus_button.size.x > 940:
		_fail("Zoom control crosses the right safe margin")
		return
	if hud.base_button.position.x < hud.amounts[3].get_global_rect().end.x:
		_fail("Home control overlaps the resource strip")
		return
	if hud.pause_button.position.x < hud.base_button.position.x + hud.base_button.size.x:
		_fail("Pause control overlaps the home control")
		return
	if hud.base_panel.position.x + hud.base_panel.size.x > 940:
		_fail("Home block panel crosses the right safe margin")
		return
	if hud.field.position.x + hud.field.size.x > 940:
		_fail("Field panel crosses the right safe margin")
		return
	if hud._favored_job({"foraging": 1, "carpentry": 4, "medicine": 7, "cooking": 2, "perception": 3}) != 2:
		_fail("Best-fit job did not match the survivor's strongest work skill")
		return
	hud.refresh(scene.simulation.status(), scene.selected, scene.camera)
	hud.open_crew_panel()
	if not hud.crew_panel.visible or hud.roster[0].size.x < 260 or not "HP" in hud.roster[0].text or not "F" in hud.roster[0].text:
		_fail("Crew cards do not show readable health and fatigue details")
		return
	hud._close_drawers()
	print("Startup, pause, save flow, crew cards, and HUD spacing passed")
	scene.queue_free()
	await process_frame
	quit()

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
	print("Startup, pause, return-to-menu, and save-menu flow passed")
	scene.queue_free()
	await process_frame
	quit()

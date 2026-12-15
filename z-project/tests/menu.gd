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
	if hud.overlay.visible or hud.stopped or scene.audio.music_mode != "gameplay":
		_fail("Start patrol did not enter the game")
		return
	scene.simulation_accumulator = 0.0
	var tick_before: int = scene.previous.tick
	scene._physics_process(0.05)
	if scene.previous.tick - tick_before != 1:
		_fail("1× simulation did not advance at 20 ticks per second")
		return
	hud.set_time_scale(3)
	scene.simulation_accumulator = 0.0
	tick_before = scene.previous.tick
	scene._physics_process(0.05)
	if scene.previous.tick - tick_before != 3:
		_fail("3× simulation speed did not advance exactly three ticks")
		return
	hud.set_time_scale(1)
	hud.pause_game()
	if not hud.overlay.visible or hud.action.text != "Resume patrol":
		_fail("Pause menu did not offer resume")
		return
	_tap(hud.menu_option)
	if not hud.in_main_menu or hud.action.text != "Resume patrol" or hud.menu_option.text != "Options" or not hud.menu_status.text.contains("authored campaign map"):
		_fail("Main menu option did not restore menu actions")
		return
	if not hud.options_panel.visible:
		_tap(hud.menu_option)
	if not hud.options_panel.visible or hud.controls_button == null or hud.time_scale != 1 or scene.audio.music_players.size() != 2:
		_fail("Options did not contain controls or normal-speed defaults")
		return
	hud.music_volume_slider.value = 0.45
	if absf(scene.audio.music_volume - 0.45) > 0.001 or scene.audio.music_mode != "menu":
		_fail("Music slider did not update the saved menu mix")
		return
	hud.set_time_scale(10)
	if hud.time_scale != 10 or hud.time_scale_button.selected != 9:
		_fail("Time-scale selector did not offer 10×")
		return
	hud.set_time_scale(1)
	hud._close_options_panel()
	if scene.audio.music_mode != "menu":
		_fail("Music did not return to its menu track")
		return
	hud.open_save_menu()
	if not hud.save_menu.visible:
		_fail("Save menu did not open from the main menu")
		return
	hud.close_save_menu()
	if not hud.overlay.visible or not hud.action.visible or scene.audio.music_mode != "menu":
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
	print("Startup, Options, audio mix, time speed, save flow, and HUD spacing passed")
	scene.queue_free()
	await process_frame
	quit()

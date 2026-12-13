extends "res://tests/patrol.gd"


func _test() -> void:
	scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	var hud: CanvasLayer = scene.hud
	var return_button: Button = hud.menu_option
	var return_was_visible := return_button.visible
	hud.open_save_menu()
	if not hud.save_menu.visible or not hud.save_backdrop.visible or return_button.visible:
		push_error("Save menu did not become modal")
		quit(1)
		return
	if not hud.save_load_buttons[0].disabled or not hud.save_delete_buttons[0].disabled:
		push_error("Empty slot actions should be disabled")
		quit(1)
		return
	_click(hud.save_close_button)
	if hud.save_menu.visible or hud.save_backdrop.visible or return_button.visible != return_was_visible:
		push_error("Save menu did not restore the previous screen")
		quit(1)
		return
	hud.open_save_menu()
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	hud._unhandled_key_input(escape)
	if hud.save_menu.visible:
		push_error("Escape did not close save menu")
		quit(1)
		return
	if hud.symbols.get_icon("Doctor") == null or hud.symbols.get_icon("Mechanic") == null:
		push_error("Specialist icons are missing")
		quit(1)
		return
	hud.resume_game()
	hud.map.current = Vector2i(1, 0)
	hud.refresh(scene.simulation.status(), scene.selected, scene.camera)
	if hud.claim_button.disabled or hud.claim_button.text != "Settle B1":
		push_error("Settlement button does not identify the selected block")
		quit(1)
		return
	hud.open_territory_panel()
	_click(hud.claim_button)
	if not hud.toast_label.visible or not "frontier" in hud.toast_label.text.to_lower():
		push_error("Unavailable settlement did not explain the frontier requirement")
		quit(1)
		return
	print("Save modal, specialist badges and settlement blocker feedback passed")
	quit()

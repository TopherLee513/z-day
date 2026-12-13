extends SceneTree

var scene: Node


func _initialize() -> void:
	call_deferred("_test")


func _advance(ticks: int) -> void:
	for i in ticks:
		scene._physics_process(0.05)


func _click(button: Button) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = button.get_global_rect().get_center()
		root.push_input(event, true)


func _test() -> void:
	scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	scene.simulation.set_seed(1)
	var hud: CanvasLayer = scene.hud
	_click(hud.action)
	_click(hud.pause_button)
	_advance(400)
	if not hud.stopped or scene.previous.infected != 100 or scene.previous.people != 54:
		quit(1)
		return
	_click(hud.action)
	hud.open_crew_panel()
	_click(hud.roster[0])
	_click(hud.markers[Vector2i(33,27)])
	_advance(40)
	if scene.previous.units[0].cargo != 1:
		push_error("Food pickup failed")
		quit(1)
		return
	hud.open_crew_panel()
	_click(hud.home_button)
	_advance(55)
	if scene.previous.units[0].deliveries != 1 or scene.previous.food <= 9:
		push_error("Delivery failed")
		quit(1)
		return
	scene._restart()
	if scene.selected.size() or scene.previous.food != 9 or scene.previous.crew.size() != 6:
		quit(1)
		return
	hud.pause_game()
	await create_timer(1.2).timeout
	print("Population, pause, delivery and restart passed")
	quit()

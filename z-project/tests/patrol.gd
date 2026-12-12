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
	var hud: CanvasLayer = scene.hud
	_click(hud.action)
	_click(hud.pause_button)
	_advance(400)
	if not hud.stopped or scene.simulation.status().night != 1:
		quit(1)
		return
	_click(hud.action)
	_click(hud.roster[0])
	for tile in hud.markers:
		_click(hud.markers[tile])
		_advance(20)
		if scene.simulation.status().cargo == 0 or hud.markers[tile].visible:
			push_error("Pickup failed at %s" % tile)
			quit(1)
			return
		_click(hud.home_button)
		_advance(20)
	_advance(100)
	if not scene.horde.visible:
		quit(1)
		return
	for i in 3:
		_click(hud.wait_button)
	if not hud.ended or scene.simulation.status().outcome != 1:
		push_error("Expected victory")
		quit(1)
		return
	_click(hud.action)
	_advance(800)
	if not hud.ended or scene.simulation.status().outcome != 2:
		push_error("Expected defeat after restart")
		quit(1)
		return
	await create_timer(1.2).timeout
	print("Patrol passed: pause, five deliveries, raid, victory, restart, defeat")
	quit()

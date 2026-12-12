extends SceneTree

var scene: Node


func _initialize() -> void:
	call_deferred("_test")


func _advance(ticks: int) -> void:
	for i in ticks:
		scene._physics_process(0.05)


func _test() -> void:
	scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	var hud: CanvasLayer = scene.hud
	hud.action.pressed.emit()
	hud.pause_button.pressed.emit()
	_advance(400)
	if not hud.stopped or scene.simulation.status().night != 1:
		quit(1)
		return
	hud.action.pressed.emit()
	for tile in hud.markers:
		hud.markers[tile].pressed.emit()
		_advance(20)
		if scene.simulation.status().cargo == 0 or hud.markers[tile].visible:
			push_error("Pickup failed at %s" % tile)
			quit(1)
			return
		hud.travel.emit(scene.simulation.status().home)
		_advance(20)
	_advance(100)
	if not scene.horde.visible:
		quit(1)
		return
	for i in 3:
		hud.wait_button.pressed.emit()
	if not hud.ended or scene.simulation.status().outcome != 1:
		push_error("Expected victory")
		quit(1)
		return
	hud.action.pressed.emit()
	_advance(800)
	if not hud.ended or scene.simulation.status().outcome != 2:
		push_error("Expected defeat after restart")
		quit(1)
		return
	print("Patrol passed: pause, five deliveries, raid, victory, restart, defeat")
	quit()

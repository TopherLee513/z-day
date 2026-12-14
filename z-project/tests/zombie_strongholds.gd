extends "res://tests/patrol.gd"


func _test() -> void:
	scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	var state: Dictionary = scene.simulation.status()
	if state.zombie_strongholds.size() != 25 or state.block_infected.size() != 25:
		push_error("Zombie block-occupation snapshot is missing")
		quit(1)
		return
	var stronghold := -1
	for block in 25:
		var expected: bool = state.block_infected[block] >= 5
		if bool(state.zombie_strongholds[block]) != expected:
			push_error("Stronghold threshold does not match infected block occupancy")
			quit(1)
			return
		if expected and stronghold < 0:
			stronghold = block
	if stronghold < 0:
		push_error("Seeded outbreak has no zombie stronghold to inspect")
		quit(1)
		return
	scene.hud.map.current = Vector2i(stronghold % 5, int(stronghold / 5))
	scene.hud.refresh(state, scene.selected, scene.camera)
	if scene.hud.territory_detail.text.find("ZOMBIE STRONGHOLD") < 0:
		push_error("Territory panel did not identify the infected stronghold")
		quit(1)
		return
	print("Five-infected strongholds are surfaced in territory details")
	quit()

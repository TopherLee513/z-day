extends "res://tests/patrol.gd"


func _test() -> void:
	scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	var hud: CanvasLayer = scene.hud
	hud.refresh(scene.simulation.status(), scene.selected, scene.camera)
	var expected := {49: "GROCERY", 50: "GAS", 77: "POLICE", 78: "HOSPITAL", 120: "HARDWARE"}
	for room in expected:
		var building_type: int = hud.building_types[room]
		if building_type < 3 or hud.POI_NAMES[building_type] != expected[room]:
			push_error("Point-of-interest type mismatch: " + expected[room])
			quit(1)
			return
	print("Special building map labels passed")
	quit()

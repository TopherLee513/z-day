extends "res://tests/patrol.gd"


func _test() -> void:
	scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	var hud: CanvasLayer = scene.hud
	hud.refresh(scene.simulation.status(), scene.selected, scene.camera)
	var expected := {49: "GROCERY", 50: "GAS", 77: "POLICE", 78: "HOSPITAL", 84: "HARDWARE"}
	for room in expected:
		if hud.roof_tags[room].text.find(expected[room]) < 0:
			push_error("Point-of-interest marker missing: " + expected[room])
			quit(1)
			return
	print("Special building map labels passed")
	quit()

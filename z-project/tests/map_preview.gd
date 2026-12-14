extends "res://tests/patrol.gd"


func _test() -> void:
	scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	var chunk := {
		"buildings": [
			{"footprint": [[0.0, 0.0], [20.0, 0.0], [20.0, 12.0], [0.0, 12.0]]},
			{"footprint": [[40.0, 0.0], [52.0, 0.0], [52.0, 20.0], [40.0, 20.0]]},
			{"footprint": [[12.0, 32.0], [36.0, 32.0], [36.0, 52.0], [12.0, 52.0]]}
		],
		"roads": [
			{"tags": {"highway": "primary"}, "path": [[-10.0, 24.0], [65.0, 24.0]]},
			{"tags": {"highway": "residential"}, "path": [[30.0, -10.0], [30.0, 65.0]]}
		],
		"attribution": "© OpenStreetMap contributors"
	}
	scene.hud.show_local_map_preview(chunk)
	var preview = scene.hud.city_preview_canvas
	if not scene.hud.city_preview_panel.visible or preview.feature_counts() != Vector2i(3, 2):
		push_error("Generated map preview did not show cached building and road counts")
		quit(1)
		return
	if scene.hud.city_preview_summary.text.find("OpenStreetMap") < 0:
		push_error("Generated map preview omitted data attribution")
		quit(1)
		return
	print("Local map preview renders synthetic roads and buildings with attribution")
	quit()

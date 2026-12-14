extends SceneTree

const CityBuilder = preload("res://location_city.gd")


func _initialize() -> void:
	var builder = CityBuilder.new()
	var input: Array = []
	for id in 3002:
		input.append({"type": "way", "id": id, "tags": {"building": "house"}})
	input.append({"type": "way", "id": 90001, "tags": {"highway": "primary", "name": "Main Road"}})
	input.append({"type": "way", "id": 90002, "tags": {"building": "hospital", "name": "County Hospital"}})
	var first = builder._prioritize_elements(input)
	var second = builder._prioritize_elements(input)
	if first.size() != builder.MAX_FEATURES or first[0].id != 90001 or first[1].id != 90002:
		builder.free()
		push_error("Dense map thinning did not retain major roads and useful buildings first")
		quit(1)
		return
	if JSON.stringify(first) != JSON.stringify(second):
		builder.free()
		push_error("Dense map thinning is not deterministic")
		quit(1)
		return
	print("Dense map thinning kept high-value features and stayed deterministic")
	builder.free()
	quit()

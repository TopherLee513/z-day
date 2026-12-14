extends Control

const BUILDING_FILL := Color("#46595b")
const BUILDING_EDGE := Color("#819294")
const ROAD_MINOR := Color("#8aa39e")
const ROAD_MAJOR := Color("#e9c16e")

var chunk: Dictionary = {}


func set_chunk(value: Dictionary) -> void:
	chunk = value.duplicate(true)
	queue_redraw()


func feature_counts() -> Vector2i:
	return Vector2i(chunk.get("buildings", []).size(), chunk.get("roads", []).size())


func _draw() -> void:
	var features: Array = chunk.get("buildings", []) + chunk.get("roads", [])
	var coordinates: Array[Vector2] = []
	for feature in features:
		if not feature is Dictionary:
			continue
		var shape: Array = feature.get("footprint", feature.get("path", []))
		for pair in shape:
			if pair is Array and pair.size() >= 2:
				coordinates.append(Vector2(float(pair[0]), float(pair[1])))
	if coordinates.size() < 2:
		return
	var minimum := Vector2(INF, INF)
	var maximum := Vector2(-INF, -INF)
	for point in coordinates:
		minimum.x = minf(minimum.x, point.x)
		minimum.y = minf(minimum.y, point.y)
		maximum.x = maxf(maximum.x, point.x)
		maximum.y = maxf(maximum.y, point.y)
	var extent := maximum - minimum
	if extent.x < 1.0 or extent.y < 1.0:
		return
	var padding := 18.0
	var scale := minf((size.x - 2.0 * padding) / extent.x, (size.y - 2.0 * padding) / extent.y)
	var drawn_size := extent * scale
	var offset := (size - drawn_size) * 0.5
	for building in chunk.get("buildings", []):
		var footprint := _screen_points(building.get("footprint", []), minimum, scale, offset)
		if footprint.size() >= 3:
			draw_colored_polygon(footprint, BUILDING_FILL)
			var outline := footprint.duplicate()
			outline.append(footprint[0])
			draw_polyline(outline, BUILDING_EDGE, 1.0, true)
	for road in chunk.get("roads", []):
		var path := _screen_points(road.get("path", []), minimum, scale, offset)
		if path.size() >= 2:
			var tags: Dictionary = road.get("tags", {})
			var primary := ["motorway", "trunk", "primary", "secondary"].has(str(tags.get("highway", "")))
			draw_polyline(path, ROAD_MAJOR if primary else ROAD_MINOR, 3.0 if primary else 1.35, true)


func _screen_points(pairs: Array, minimum: Vector2, scale: float, offset: Vector2) -> PackedVector2Array:
	var result := PackedVector2Array()
	for pair in pairs:
		if pair is Array and pair.size() >= 2:
			var local := Vector2(float(pair[0]), float(pair[1])) - minimum
			result.append(offset + local * scale)
	return result

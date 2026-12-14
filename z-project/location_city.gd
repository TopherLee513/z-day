extends Node

signal status_changed(message: String, good: bool)
signal map_ready(chunk: Dictionary)

const COARSE_PERMISSION := "android.permission.ACCESS_COARSE_LOCATION"
const OVERPASS := "https://overpass-api.de/api/interpreter"
const MAX_RESPONSE_BYTES := 8 * 1024 * 1024
const MAX_FEATURES := 3000
const MAX_INPUT_FEATURES := 12000
const MAX_VERTICES := 120000

var http := HTTPRequest.new()
var awaiting_permission := false
var fetching := false
var current_bounds: Array[float] = []
var current_radius_m := 0.0
var dense_retries := 0


func _ready() -> void:
	http.timeout = 35.0
	http.body_size_limit = MAX_RESPONSE_BYTES
	http.request_completed.connect(_on_map_response)
	get_tree().on_request_permissions_result.connect(_on_permission_result)
	add_child(http)


func request_city() -> void:
	if not OS.has_feature("android"):
		status_changed.emit("Device location needs Android. Enter a latitude and longitude to fetch this area here.", false)
		return
	if fetching or awaiting_permission:
		return
	if COARSE_PERMISSION in OS.get_granted_permissions():
		dense_retries = 0
		_fetch_nearby_map()
		return
	status_changed.emit("Allow approximate location once to find nearby streets and buildings.", false)
	awaiting_permission = true
	OS.request_permission(COARSE_PERMISSION)


func _on_permission_result(permission: String, granted: bool) -> void:
	if permission != COARSE_PERMISSION or not awaiting_permission:
		return
	awaiting_permission = false
	if granted:
		_fetch_nearby_map()
	else:
		status_changed.emit("Location was declined. Enter coordinates instead, or start the Ash Market patrol.", false)


func request_coordinates(latitude: float, longitude: float) -> void:
	if fetching or awaiting_permission:
		status_changed.emit("A city map request is already in progress.", false)
		return
	if not is_finite(latitude) or not is_finite(longitude) or absf(latitude) > 85.0 or absf(longitude) > 180.0:
		status_changed.emit("Coordinates are outside the supported range: latitude −85 to 85, longitude −180 to 180.", false)
		return
	dense_retries = 0
	_request_map(latitude, longitude, 700.0)


func _fetch_nearby_map() -> void:
	dense_retries = 0
	var runtime: Object = Engine.get_singleton("AndroidRuntime")
	if runtime == null:
		status_changed.emit("This Android build cannot read device location. Ash Market is still available.", false)
		return
	var location_manager: Object = runtime.getApplicationContext().getSystemService("location")
	if location_manager == null:
		status_changed.emit("Location service is unavailable. Ash Market is still available.", false)
		return
	var location: Object = location_manager.getLastKnownLocation("network")
	if location == null:
		location = location_manager.getLastKnownLocation("passive")
	if location == null:
		status_changed.emit("No recent GPS fix. Turn on Location or enter coordinates manually.", false)
		return
	var age_ms := absf(Time.get_unix_time_from_system() * 1000.0 - float(location.getTime()))
	if age_ms > 30 * 60 * 1000:
		status_changed.emit("The saved GPS fix is old. Get a fresh fix or enter coordinates manually.", false)
		return
	var latitude: float = location.getLatitude()
	var longitude: float = location.getLongitude()
	if not is_finite(latitude) or not is_finite(longitude) or absf(latitude) > 85.0:
		status_changed.emit("The device returned an unusable map location.", false)
		return
	var accuracy := float(location.getAccuracy())
	_request_map(latitude, longitude, accuracy)


func _request_map(latitude: float, longitude: float, accuracy: float, radius_override: float = -1.0) -> void:
	var radius_m := clampf(accuracy * 1.2, 700.0, 2500.0)
	if radius_override > 0.0:
		radius_m = clampf(radius_override, 250.0, 2500.0)
	current_radius_m = radius_m
	var lat_delta := radius_m / 111320.0
	var lon_delta := minf(0.035, lat_delta / maxf(0.2, cos(deg_to_rad(latitude))))
	var south := latitude - lat_delta
	var west := longitude - lon_delta
	var north := latitude + lat_delta
	var east := longitude + lon_delta
	current_bounds = [south, west, north, east]
	var query := "[out:json][timeout:25];(way[\"building\"](%f,%f,%f,%f);relation[\"building\"](%f,%f,%f,%f);way[\"highway\"](%f,%f,%f,%f););out geom center tags;" % [
		south, west, north, east, south, west, north, east, south, west, north, east]
	fetching = true
	status_changed.emit("Finding nearby OpenStreetMap buildings and streets…", false)
	var headers := PackedStringArray([
		"User-Agent: ZDayFrontier/0.7.5 (Android city map prototype)",
		"Content-Type: application/x-www-form-urlencoded",
		"Accept: application/json"])
	var error := http.request(OVERPASS, headers, HTTPClient.METHOD_POST, "data=" + query.uri_encode())
	if error != OK:
		fetching = false
		status_changed.emit("Could not start the map request. Check your connection and retry.", false)


func _on_map_response(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	fetching = false
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		status_changed.emit("Map lookup failed or timed out. Ash Market remains available; retry later.", false)
		return
	if body.is_empty() or body.size() > MAX_RESPONSE_BYTES:
		if body.size() >= MAX_RESPONSE_BYTES and _retry_smaller_area():
			return
		status_changed.emit("The map response was empty or too large to use safely.", false)
		return
	var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
	if not parsed is Dictionary or not parsed.get("elements", []) is Array:
		status_changed.emit("The map provider returned data the game could not read.", false)
		return
	var elements: Array = parsed.elements
	if elements.size() > MAX_INPUT_FEATURES:
		if _retry_smaller_area():
			return
		status_changed.emit("This extract is exceptionally dense even at the minimum area. Try another nearby location.", false)
		return
	var input_feature_count := elements.size()
	elements = _prioritize_elements(elements)
	var buildings: Array[Dictionary] = []
	var roads: Array[Dictionary] = []
	var vertex_count := 0
	var skipped_complex := 0
	var origin_lat := (current_bounds[0] + current_bounds[2]) * 0.5
	var origin_lon := (current_bounds[1] + current_bounds[3]) * 0.5
	var lon_scale := 111320.0 * cos(deg_to_rad(origin_lat))
	for element in elements:
		if not element is Dictionary:
			continue
		var tags: Dictionary = element.get("tags", {})
		var geometry_parts: Array = []
		var way_geometry: Variant = element.get("geometry", [])
		if way_geometry is Array and way_geometry.size() >= 2:
			geometry_parts.append(way_geometry)
		var members: Variant = element.get("members", [])
		if members is Array:
			for member in members:
				if member is Dictionary:
					var member_geometry: Variant = member.get("geometry", [])
					if member_geometry is Array and member_geometry.size() >= 2:
						geometry_parts.append(member_geometry)
		var valid_geometry := not geometry_parts.is_empty()
		for geometry: Array in geometry_parts:
			for point in geometry:
				if not point is Dictionary:
					valid_geometry = false
					break
				var lat := float(point.get("lat", 999.0))
				var lon := float(point.get("lon", 999.0))
				if not is_finite(lat) or not is_finite(lon) or absf(lat) > 90.0 or absf(lon) > 180.0:
					valid_geometry = false
					break
			if not valid_geometry:
				break
		if not valid_geometry:
			continue
		var feature_vertices := 0
		for geometry: Array in geometry_parts:
			feature_vertices += geometry.size()
		if vertex_count + feature_vertices > MAX_VERTICES:
			skipped_complex += 1
			continue
		var feature_id := "%s/%s" % [str(element.get("type", "way")), str(element.get("id", "unknown"))]
		for geometry: Array in geometry_parts:
			var points: Array[Vector2] = []
			for point in geometry:
				points.append(Vector2((float(point.lon) - origin_lon) * lon_scale,
					(origin_lat - float(point.lat)) * 110540.0))
			vertex_count += points.size()
			if tags.has("building") and points.size() >= 3:
				buildings.append({"id": feature_id, "tags": tags.duplicate(), "footprint": _pairs(points)})
			if tags.has("highway") and points.size() >= 2:
				roads.append({"id": feature_id, "tags": tags.duplicate(), "path": _pairs(points)})
	if buildings.size() < 3 or roads.size() < 2:
		status_changed.emit("Not enough mapped streets and buildings nearby. Ash Market is ready instead.", false)
		return
	var skipped := maxi(0, input_feature_count - buildings.size() - roads.size()) + skipped_complex
	var chunk := {
		"schema": 2,
		"generator_version": 1,
		"source": "OpenStreetMap",
		"projection": "local_equirectangular_meters",
		"origin_latitude": origin_lat,
		"origin_longitude": origin_lon,
		"units": "meters",
		"simplification": "priority-ranked-v1",
		"input_features": input_feature_count,
		"feature_limit": MAX_FEATURES,
		"vertex_limit": MAX_VERTICES,
		"kept_buildings": buildings.size(),
		"kept_roads": roads.size(),
		"skipped_features": skipped,
		"bounds_south_west_north_east": current_bounds,
		"attribution": "© OpenStreetMap contributors",
		"buildings": buildings,
		"roads": roads
	}
	var canonical := JSON.stringify(chunk)
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(canonical.to_utf8_buffer())
	var chunk_id := hash.finish().hex_encode()
	chunk["content_hash"] = chunk_id
	chunk["retrieved_unix"] = int(Time.get_unix_time_from_system())
	var cache := {"content_hash": chunk_id, "schema": 1, "source": "OpenStreetMap"}
	var cache_root := "user://maps/chunks"
	var directory_error := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(cache_root))
	var chunk_path := "%s/%s.json" % [cache_root, chunk_id]
	if not FileAccess.file_exists(chunk_path):
		var chunk_file := FileAccess.open(chunk_path, FileAccess.WRITE) if directory_error == OK else null
		if chunk_file == null:
			status_changed.emit("Map conversion succeeded, but local caching failed. Ash Market is still available.", false)
			return
		chunk_file.store_string(JSON.stringify(chunk))
		chunk_file.flush()
		chunk_file = null
	var pointer := FileAccess.open("user://maps/current-city-v1.json", FileAccess.WRITE)
	if pointer == null:
		status_changed.emit("City chunk cached, but could not set the active map reference.", false)
		return
	pointer.store_string(JSON.stringify(cache))
	pointer.flush()
	status_changed.emit("Generated %d buildings and %d roads; simplified %d lower-priority features. Cached locally. Ash Market remains playable until local navigation is connected. © OpenStreetMap contributors." % [buildings.size(), roads.size(), skipped], true)
	map_ready.emit(chunk)
	dense_retries = 0


func _retry_smaller_area() -> bool:
	if dense_retries >= 3 or current_radius_m <= 250.0:
		return false
	dense_retries += 1
	var latitude := (current_bounds[0] + current_bounds[2]) * 0.5
	var longitude := (current_bounds[1] + current_bounds[3]) * 0.5
	var reduced_radius := maxf(250.0, current_radius_m * 0.6)
	status_changed.emit("Dense map area. Retrying with a smaller %dm radius (attempt %d of 3)…" % [int(reduced_radius), dense_retries], false)
	_request_map(latitude, longitude, reduced_radius / 1.2, reduced_radius)
	return true


func _prioritize_elements(input: Array) -> Array:
	var ranked := input.duplicate()
	ranked.sort_custom(func(a: Variant, b: Variant) -> bool:
		var first: Dictionary = a if a is Dictionary else {}
		var second: Dictionary = b if b is Dictionary else {}
		var first_priority := _feature_priority(first)
		var second_priority := _feature_priority(second)
		if first_priority != second_priority:
			return first_priority > second_priority
		var first_key := "%s/%s" % [str(first.get("type", "")), str(first.get("id", ""))]
		var second_key := "%s/%s" % [str(second.get("type", "")), str(second.get("id", ""))]
		return first_key < second_key
	)
	if ranked.size() > MAX_FEATURES:
		ranked.resize(MAX_FEATURES)
	return ranked


func _feature_priority(element: Dictionary) -> int:
	var tags: Dictionary = element.get("tags", {})
	if tags.has("highway"):
		var road_priority := 4
		match str(tags.highway):
			"motorway", "motorway_link", "trunk", "trunk_link", "primary", "primary_link": road_priority = 10
			"secondary", "secondary_link": road_priority = 9
			"tertiary", "tertiary_link": road_priority = 8
			"residential", "unclassified", "living_street": road_priority = 7
			"service": road_priority = 5
			"track", "path", "footway", "cycleway", "steps", "pedestrian": road_priority = 1
		if tags.has("name") or tags.has("ref"):
			road_priority += 1
		return road_priority
	if not tags.has("building"):
		return 0
	var building_priority := 4
	if tags.has("amenity") or tags.has("shop") or tags.has("office") or tags.has("leisure"):
		building_priority = 9
	elif ["apartments", "commercial", "industrial", "retail", "warehouse", "school", "hospital", "public"].has(str(tags.building)):
		building_priority = 6
	if tags.has("name"):
		building_priority += 2
	if tags.has("building:levels"):
		building_priority += 1
	return building_priority


func _pairs(points: Array[Vector2]) -> Array:
	var result: Array = []
	for point in points:
		result.append([point.x, point.y])
	return result

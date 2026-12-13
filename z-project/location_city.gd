extends Node

signal status_changed(message: String, good: bool)

const COARSE_PERMISSION := "android.permission.ACCESS_COARSE_LOCATION"
const OVERPASS := "https://overpass-api.de/api/interpreter"
const MAX_RESPONSE_BYTES := 4 * 1024 * 1024
const MAX_FEATURES := 3000

var http := HTTPRequest.new()
var awaiting_permission := false
var fetching := false
var current_bounds: Array[float] = []


func _ready() -> void:
	http.timeout = 35.0
	http.body_size_limit = MAX_RESPONSE_BYTES
	http.request_completed.connect(_on_map_response)
	get_tree().on_request_permissions_result.connect(_on_permission_result)
	add_child(http)


func request_city() -> void:
	if not OS.has_feature("android"):
		status_changed.emit("Location-based city building is available in the Android app.", false)
		return
	if fetching or awaiting_permission:
		return
	if COARSE_PERMISSION in OS.get_granted_permissions():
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
		status_changed.emit("Location was declined. Ash Market remains available with Start patrol.", false)


func _fetch_nearby_map() -> void:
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
		status_changed.emit("No recent location fix. Turn on Location and try again.", false)
		return
	var age_ms := absf(Time.get_unix_time_from_system() * 1000.0 - float(location.getTime()))
	if age_ms > 30 * 60 * 1000:
		status_changed.emit("The saved location is old. Turn on Location and try again for a fresh fix.", false)
		return
	var latitude: float = location.getLatitude()
	var longitude: float = location.getLongitude()
	if not is_finite(latitude) or not is_finite(longitude) or absf(latitude) > 85.0:
		status_changed.emit("The device returned an unusable map location.", false)
		return
	var accuracy := float(location.getAccuracy())
	_request_map(latitude, longitude, accuracy)


func _request_map(latitude: float, longitude: float, accuracy: float) -> void:
	var radius_m := clampf(accuracy * 1.2, 700.0, 2500.0)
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
		"User-Agent: ZDayFrontier/0.7.4 (Android city map prototype)",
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
		status_changed.emit("The map response was empty or too large to use safely.", false)
		return
	var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
	if not parsed is Dictionary or not parsed.get("elements", []) is Array:
		status_changed.emit("The map provider returned data the game could not read.", false)
		return
	var elements: Array = parsed.elements
	if elements.size() > MAX_FEATURES:
		status_changed.emit("That area is too dense for this prototype. Choose a smaller nearby area.", false)
		return
	var buildings := 0
	var roads := 0
	var valid_elements: Array = []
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
		if tags.has("building"):
			buildings += 1
		if tags.has("highway"):
			roads += 1
		valid_elements.append(element)
	if buildings < 3 or roads < 2:
		status_changed.emit("Not enough mapped streets and buildings nearby. Ash Market is ready instead.", false)
		return
	var cache := {
		"schema": 1,
		"source": "OpenStreetMap",
		"retrieved_unix": int(Time.get_unix_time_from_system()),
		"bounds_south_west_north_east": current_bounds,
		"attribution": "© OpenStreetMap contributors",
		"elements": valid_elements
	}
	var directory_error := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://maps"))
	var file := FileAccess.open("user://maps/current-city-v1.json", FileAccess.WRITE) if directory_error == OK else null
	if file == null:
		status_changed.emit("Map data loaded, but local caching failed. Start patrol still uses Ash Market.", false)
		return
	file.store_string(JSON.stringify(cache))
	file.close()
	status_changed.emit("Saved %d buildings and %d road features. This build still plays Ash Market. © OpenStreetMap contributors." % [buildings, roads], true)

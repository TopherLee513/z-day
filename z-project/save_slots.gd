extends RefCounted

const SLOT_COUNT := 3
const ROOT := "user://saves"
const SCENARIO := "barcelona_ash_market"
const SLOT_SCHEMA := 1

func _path(slot: int) -> String:
	return "%s/slot_%d.json" % [ROOT, slot + 1]

func _digest(bytes: PackedByteArray) -> String:
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(bytes)
	return hash.finish().hex_encode()

func slots() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for slot in SLOT_COUNT:
		var data := read_slot(slot)
		result.append({"slot": slot, "occupied": not data.is_empty(), "metadata": data.get("metadata", {})})
	return result

func write_slot(slot: int, simulation: ZSimulation, world_name := "Ash Market") -> bool:
	if slot < 0 or slot >= SLOT_COUNT:
		return false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ROOT))
	var bytes: PackedByteArray = simulation.save_data()
	if bytes.is_empty():
		return false
	var payload := {
		"schema": SLOT_SCHEMA,
		"scenario": SCENARIO,
		"world": world_name,
		"saved_unix": int(Time.get_unix_time_from_system()),
		"tick": int(simulation.status().tick),
		"checksum": _digest(bytes),
		"state": Marshalls.raw_to_base64(bytes),
	}
	var map_path := "user://maps/current-city-v1.json"
	if FileAccess.file_exists(map_path):
		var map_file := FileAccess.open(map_path, FileAccess.READ)
		var map_pointer: Variant = JSON.parse_string(map_file.get_as_text()) if map_file != null else null
		if map_pointer is Dictionary:
			payload["cached_map"] = str(map_pointer.get("content_hash", ""))
	var temp := _path(slot) + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(payload))
	file.flush()
	file = null
	var verify_file := FileAccess.open(temp, FileAccess.READ)
	if verify_file == null:
		return false
	var verify: Variant = JSON.parse_string(verify_file.get_as_text())
	if not verify is Dictionary or str(verify.get("checksum", "")) != _digest(bytes):
		verify_file.close()
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp))
		return false
	verify_file.close()
	var dir := DirAccess.open(ROOT)
	if dir == null:
		return false
	if FileAccess.file_exists(_path(slot)):
		if FileAccess.file_exists(_path(slot) + ".bak"):
			dir.remove(_path(slot) + ".bak")
		if dir.rename(_path(slot), _path(slot) + ".bak") != OK:
			return false
	if dir.rename(temp, _path(slot)) != OK:
		if FileAccess.file_exists(_path(slot) + ".bak"):
			dir.rename(_path(slot) + ".bak", _path(slot))
		return false
	return true

func read_slot(slot: int) -> Dictionary:
	if slot < 0 or slot >= SLOT_COUNT:
		return {}
	var candidates := [_path(slot), _path(slot) + ".bak"]
	for candidate in candidates:
		if not FileAccess.file_exists(candidate):
			continue
		var file := FileAccess.open(candidate, FileAccess.READ)
		if file == null:
			continue
		var parsed: Variant = JSON.parse_string(file.get_as_text())
		if not parsed is Dictionary or parsed.get("schema", 0) != SLOT_SCHEMA:
			continue
		if parsed.get("scenario", "") != SCENARIO:
			continue
		var bytes := Marshalls.base64_to_raw(str(parsed.get("state", "")))
		if bytes.is_empty() or _digest(bytes) != str(parsed.get("checksum", "")):
			continue
		var metadata: Dictionary = parsed.duplicate()
		metadata.erase("state")
		return {"bytes": bytes, "metadata": metadata}
	return {}

func delete_slot(slot: int) -> bool:
	if slot < 0 or slot >= SLOT_COUNT:
		return false
	var directory := DirAccess.open(ROOT)
	if directory == null:
		return true
	for suffix in ["", ".bak", ".tmp"]:
		var path := "slot_%d.json%s" % [slot + 1, suffix]
		if FileAccess.file_exists(ROOT + "/" + path):
			var error := directory.remove(path)
			if error != OK:
				return false
	return true

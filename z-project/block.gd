extends Node3D

const WALLS := ["#bc6852", "#639494", "#d09a60", "#8c7272", "#799774"]
const HEIGHTS := [1.6, 2.3, 1.25, 1.95, 1.45]
var volumes: Array[AABB] = []
var meshes := {}


func _box(center: Vector3, size: Vector3, tint: String) -> void:
	var key := [size, tint]
	if not meshes.has(key):
		var mesh := BoxMesh.new()
		mesh.size = size
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(tint)
		mesh.material = material
		meshes[key] = mesh
	var instance := MeshInstance3D.new()
	instance.mesh = meshes[key]
	instance.position = center
	add_child(instance)


func build(size: Vector2i, lots: Array, block: Vector2i) -> void:
	for y in range(0, size.y, block.y):
		for x in range(0, size.x, block.x):
			_street(block, Vector3(x, 0, y))
	for i in lots.size():
		_building(lots[i], i)


func _street(size: Vector2i, offset: Vector3) -> void:
	var center := offset + Vector3(size.x * 0.5, 0, size.y * 0.5)
	_box(center + Vector3.DOWN * 0.09, Vector3(size.x, 0.1, size.y), "#333e46")
	_box(center + Vector3.DOWN * 0.04, Vector3(size.x - 2, 0.08, size.y - 2), "#b7b09d")
	_box(center, Vector3(size.x - 4, 0.01, size.y - 4), "#83877d")
	for x in range(1, size.x - 1, 2):
		for z in [0.5, size.y - 0.5]:
			_box(offset + Vector3(x, -0.03, z), Vector3(0.86, 0.01, 0.05), "#efbc69")
	for x in [0.5, size.x - 0.5]:
		for z in range(1, size.y - 1, 2):
			_box(offset + Vector3(x, -0.03, z), Vector3(0.05, 0.01, 0.86), "#efbc69")
		for stripe in range(6):
			_box(offset + Vector3(x, -0.02, 5.6 + stripe * 0.16), Vector3(0.9, 0.01, 0.08), "#eee5ce")


func _building(lot: Rect2i, i: int) -> void:
	var h: float = HEIGHTS[i % HEIGHTS.size()]
	var base := Vector3(lot.position.x, 0, lot.position.y)
	var extent := Vector3(lot.size.x, h, lot.size.y)
	var mid := base + extent * 0.5
	volumes.append(AABB(base, extent))
	_box(mid, extent, WALLS[i % WALLS.size()])
	# Inset tar roof, mechanical housing and a bright entrance canopy.
	_box(Vector3(mid.x, h, mid.z), Vector3(extent.x - 0.2, 0.06, extent.z - 0.2), "#46515a")
	_box(base + Vector3(0.65, h + 0.13, 0.6), Vector3(0.7, 0.22, 0.45), "#aebbb9")
	var front := base.z + extent.z
	mid.x = floorf(mid.x) + 0.5
	_box(Vector3(mid.x, 0.37, front), Vector3(0.44, 0.74, 0.03), "#1a303a")
	_box(Vector3(mid.x, 0.8, front), Vector3(0.95, 0.08, 0.32), "#ffd174")
	for x in lot.size.x:
		_box(Vector3(base.x + x + 0.5, h - 0.23, front), Vector3(0.65, 0.24, 0.03), "#253942")


func roof_at(origin: Vector3, direction: Vector3) -> int:
	for id in volumes.size():
		if volumes[id].intersects_ray(origin, direction) != null:
			return id
	return -1


func mark_home(tile: Vector2i) -> void:
	var center := Vector3(tile.x + 0.5, 0.025, tile.y + 0.5)
	_box(center, Vector3(1, 0.03, 1), "#18765b")
	for side in [-1, 1]:
		_box(center + Vector3(side * 0.45, 0.04, 0), Vector3(0.08, 0.1, 1), "#8effc4")
		_box(center + Vector3(0, 0.04, side * 0.45), Vector3(1, 0.1, 0.08), "#8effc4")

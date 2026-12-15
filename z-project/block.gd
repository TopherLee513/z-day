extends Node3D

# Batch the small architectural details by block to keep draw calls low on phones.
const WALLS := ["#b66e48", "#5a827e", "#d9b687", "#a76551", "#75838b"]
const ROOFS := ["#826d58", "#417078", "#e3dac4", "#995642", "#4b5c63"]
var volumes: Array[AABB] = []
var building_types: Array = []
var building_floors: Array = []
var district_origin := Vector2i.ZERO
var tiles: Array[Transform3D] = []
var colors: Array[Color] = []
var beds := []
var crops := []
var lights := []
var base_asset_meshes: Array[MultiMeshInstance3D] = []
var cube := BoxMesh.new()
var textures := preload("res://surfaces.gd").new()
var textured := {}
var outposts := []
var street_loot := {}
var territory_walls: MultiMesh
var territory_gates: MultiMesh
var territory_posts: MultiMesh
var territory_caches: MultiMesh
var territory_signature := ""
const PAVING := ["#656356", "#556662", "#705e51", "#655d57", "#576b61", "#58686b", "#7a735e", "#596658", "#685e59"]


func _box(center: Vector3, size: Vector3, tint: String, yaw := 0.0) -> void:
	tiles.append(Transform3D(Basis(Vector3.UP, yaw).scaled_local(size), center))
	colors.append(Color(tint))


func _surface(kind: int, center: Vector3, size: Vector3, tint: String) -> void:
	if not textured.has(kind):
		textured[kind] = [[], []]
	textured[kind][0].append(Transform3D(Basis.from_scale(size), center))
	textured[kind][1].append(Color(tint))


func _batch(geometry: BoxMesh = cube) -> MultiMeshInstance3D:
	var batch := MultiMeshInstance3D.new()
	var mesh := MultiMesh.new()
	mesh.transform_format = MultiMesh.TRANSFORM_3D
	mesh.use_colors = true
	mesh.mesh = geometry
	mesh.instance_count = tiles.size()
	for i in tiles.size():
		mesh.set_instance_transform(i, tiles[i])
		mesh.set_instance_color(i, colors[i])
	batch.multimesh = mesh
	add_child(batch)
	tiles.clear()
	colors.clear()
	return batch


func build(size: Vector2i, lots: Array, block: Vector2i, types: Array, floors: Array) -> void:
	building_types = types
	building_floors = floors
	var margin := Vector2i((size.x - block.x * 5) / 2, (size.y - block.y * 5) / 2)
	district_origin = margin
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.roughness = 0.91
	cube.material = paint
	# Continuous green wilderness makes the five by five Barcelona district read
	# as the heart of a much larger city region, rather than the map boundary.
	_box(Vector3(size.x * 0.5, -0.16, size.y * 0.5), Vector3(size.x, 0.3, size.y), "#536b4c")
	_wild_land(size, margin)
	var index := 0
	for y in range(5):
		for x in range(5):
			var origin := Vector3(margin.x + x * block.x, 0, margin.y + y * block.y)
			_street(block, origin)
			for i in 7:
				_building(lots[index], index)
				index += 1
			_eixample_details(origin, x + y * 5)
			_batch()
	for kind in textured:
		var geometry := BoxMesh.new()
		geometry.material = textures.materials[kind]
		tiles.assign(textured[kind][0])
		colors.assign(textured[kind][1])
		_batch(geometry)
	textured.clear()
	_init_territory_meshes()


func _wild_land(size: Vector2i, margin: Vector2i) -> void:
	# The city edge is laid out in deterministic grove and clearing patches.
	# Avoid the scattered rectangular ground slabs that read like floating boards.
	for patch_y in range(0, size.y, 12):
		for patch_x in range(0, size.x, 12):
			var center := Vector2(patch_x + 6, patch_y + 6)
			if center.x >= margin.x and center.x < size.x - margin.x and center.y >= margin.y and center.y < size.y - margin.y:
				continue
			var patch_rng := RandomNumberGenerator.new()
			patch_rng.seed = 238119 + patch_x * 7919 + patch_y * 104729
			if patch_rng.randi_range(0, 9) >= 6:
				continue
			var trees := patch_rng.randi_range(3, 6)
			for tree_index in trees:
				var x := clampf(center.x + patch_rng.randf_range(-4.0, 4.0), 1.0, size.x - 1.0)
				var z := clampf(center.y + patch_rng.randf_range(-4.0, 4.0), 1.0, size.y - 1.0)
				if x >= margin.x - 1 and x < size.x - margin.x + 1 and z >= margin.y - 1 and z < size.y - margin.y + 1:
					continue
				var trunk := Vector3(x, 0.55, z)
				_box(trunk, Vector3(0.16, 1.1, 0.16), "#584634")
				for crown in 3:
					_box(trunk + Vector3(0, 0.62 + crown * 0.22, 0), Vector3(0.78 - crown * 0.1, 0.5, 0.72 - crown * 0.09),
						["#355b42", "#496c45", "#617d4b"][crown], crown * 0.43)
			if patch_rng.randi_range(0, 2) == 0:
				var rock := Vector3(center.x, 0.18, center.y)
				_box(rock, Vector3(0.7, 0.34, 0.58), "#77796b", patch_rng.randf() * PI)
	_batch()


func _new_territory_mesh(label: String, capacity: int, tintable := true) -> MultiMesh:
	var geometry := BoxMesh.new()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = tintable
	material.roughness = 0.92
	geometry.material = material
	var mesh := MultiMesh.new()
	mesh.transform_format = MultiMesh.TRANSFORM_3D
	mesh.use_colors = true
	mesh.mesh = geometry
	mesh.instance_count = capacity
	mesh.visible_instance_count = 0
	var instance := MultiMeshInstance3D.new()
	instance.name = label
	instance.multimesh = mesh
	add_child(instance)
	return mesh


func _init_territory_meshes() -> void:
	territory_walls = _new_territory_mesh("Territory walls", 200)
	territory_gates = _new_territory_mesh("Settlement gates", 400)
	territory_posts = _new_territory_mesh("Gate posts", 300)
	territory_caches = _new_territory_mesh("Territory outposts", 25)


func _add_territory_box(mesh: MultiMesh, index: int, center: Vector3, extent: Vector3, tint: Color, yaw := 0.0) -> void:
	mesh.set_instance_transform(index, Transform3D(Basis(Vector3.UP, yaw).scaled_local(extent), center))
	mesh.set_instance_color(index, tint)


func _update_territory(state: Dictionary) -> void:
	var signature := str(state.block_owner) + str(state.block_fortification) + str(state.block_links)
	if signature == territory_signature:
		return
	territory_signature = signature
	var wall_index := 0
	var gate_index := 0
	var post_index := 0
	var cache_index := 0
	var block_size: Vector2i = state.block
	for block in 25:
		var owner: int = state.block_owner[block]
		var level: int = state.block_fortification[block]
		if level < 1:
			continue
		var tint: Color = Color("#a77a4d") if owner < 0 else Color("#64c895") if owner == 0 else [Color("#e69a55"), Color("#b998ed"), Color("#57cad5")][state.groups[owner - 1].relation + 1]
		var origin: Vector2i = state.district_origin
		var bx := (block % 5) * block_size.x + origin.x
		var bz := int(block / 5) * block_size.y + origin.y
		var base := Vector3(bx, 0, bz)
		var height := 0.55 + 0.15 * (level - 1)
		var gap := 2.2
		var linked: int = state.block_links[block]
		var neighbor_ids := [-5, 5, -1, 1]
		for side in 4:
			var neighbor: int = block + neighbor_ids[side]
			if (side == 2 and block % 5 == 0) or (side == 3 and block % 5 == 4) or neighbor < 0 or neighbor >= 25:
				neighbor = -1
			if neighbor >= 0 and state.block_owner[neighbor] == owner and (linked & (1 << neighbor)) != 0:
				continue
			var length := float(block_size.x if side < 2 else block_size.y)
			var run := (length - gap) * 0.5
			var gate_center: Vector3
			var wall_extent: Vector3
			if side < 2:
				var boundary_z := 0.45 if side == 0 else block_size.y - 0.45
				gate_center = base + Vector3(block_size.x * 0.5, height * 0.5, boundary_z)
				wall_extent = Vector3(run, height, 0.19)
				_add_territory_box(territory_walls, wall_index, base + Vector3(run * 0.5, height * 0.5, boundary_z), wall_extent, tint)
				wall_index += 1
				_add_territory_box(territory_walls, wall_index, base + Vector3(block_size.x - run * 0.5, height * 0.5, boundary_z), wall_extent, tint)
				wall_index += 1
			else:
				var boundary_x := 0.45 if side == 2 else block_size.x - 0.45
				gate_center = base + Vector3(boundary_x, height * 0.5, block_size.y * 0.5)
				wall_extent = Vector3(0.19, height, run)
				_add_territory_box(territory_walls, wall_index, base + Vector3(boundary_x, height * 0.5, run * 0.5), wall_extent, tint)
				wall_index += 1
				_add_territory_box(territory_walls, wall_index, base + Vector3(boundary_x, height * 0.5, block_size.y - run * 0.5), wall_extent, tint)
				wall_index += 1
			var posts_extent := Vector3(0.18, height + 0.08, 0.2) if side < 2 else Vector3(0.2, height + 0.08, 0.18)
			for offset in [-gap * 0.5, gap * 0.5]:
				var post_pos := gate_center + (Vector3(offset, 0, 0) if side < 2 else Vector3(0, 0, offset))
				_add_territory_box(territory_posts, post_index, post_pos, posts_extent, tint)
				post_index += 1
			var beam_extent := Vector3(gap, 0.12, 0.2) if side < 2 else Vector3(0.2, 0.12, gap)
			_add_territory_box(territory_posts, post_index, gate_center + Vector3.UP * (height * 0.5), beam_extent, tint)
			post_index += 1
			var leaf_extent := Vector3(gap * 0.75, height * 0.66, 0.07) if side < 2 else Vector3(0.07, height * 0.66, gap * 0.75)
			var leaf_yaw := 0.7 if side < 2 else PI * 0.5 + 0.7
			_add_territory_box(territory_gates, gate_index, gate_center + Vector3.UP * (height * 0.1) - (Vector3(gap * 0.2, 0, 0) if side < 2 else Vector3(0, 0, gap * 0.2)), leaf_extent, Color("#d5ab69"), leaf_yaw)
			gate_index += 1
			if owner == 0:
				_add_territory_box(territory_caches, cache_index,
					base + Vector3(8.0, 0.3, 6.0), Vector3(0.65 + level * 0.1, 0.55, 0.6), Color("#b58b5d"))
				cache_index += 1
	territory_walls.visible_instance_count = wall_index
	territory_gates.visible_instance_count = gate_index
	territory_posts.visible_instance_count = post_index
	territory_caches.visible_instance_count = cache_index


func _street(size: Vector2i, offset: Vector3) -> void:
	var center := offset + Vector3(size.x * 0.5, 0, size.y * 0.5)
	var district := int((offset.x - district_origin.x) / size.x) + int((offset.z - district_origin.y) / size.y) * 5
	var zone := _zone(district)
	# One flat asphalt sheet joins adjacent streets. The former raised inset
	# made every block look like a separate walled display plinth.
	_surface(0, center + Vector3.DOWN * 0.045, Vector3(size.x, 0.1, size.y), "#303c46")
	_surface(1, center + Vector3.UP * 0.008, Vector3(size.x - 3.4, 0.012, size.y - 3.0), PAVING[district % PAVING.size()])
	_roadside(offset, district)
	for x in range(1, size.x - 1):
		for z in [1, size.y - 2]:
			_box(offset + Vector3(x + 0.5, 0.012, z + 0.5), Vector3(0.976, 0.018, 0.97), "#8e8b7f")
		if x % 2:
			_box(offset + Vector3(x, -0.02, 0.06), Vector3(0.86, 0.008, 0.06), "#b69452")
	for z in range(2, size.y - 2):
		for x in [1, size.x - 2]:
			_box(offset + Vector3(x + 0.5, 0.012, z + 0.5), Vector3(0.976, 0.018, 0.97), "#8e8b7f")
		if z % 2:
			_box(offset + Vector3(0.06, -0.02, z), Vector3(0.06, 0.008, 0.75), "#b69452")
	for stripe in 6:
		for x in [0.5, size.x - 0.5]:
			_box(offset + Vector3(x, -0.012, 5.6 + stripe * 0.16), Vector3(0.9, 0.008, 0.08), "#c6bda6")
	var tree_sites: Array[Vector2] = []
	if zone == 0:
		tree_sites = [Vector2(2.1, 5.3), Vector2(13.9, 6.7)]
	elif zone == 1 and district % 2 == 0:
		tree_sites = [Vector2(2.1, 5.3)]
	for site in tree_sites:
		var base := offset + Vector3(site.x, 0, site.y)
		_box(base + Vector3.UP * 0.18, Vector3(0.12, 0.7, 0.12), "#644939")
		for i in 6:
			var branch := Vector3(sin(i * 1.7) * 0.2, 0.67 + i * 0.065, cos(i * 1.7) * 0.18)
			_box(base + branch, Vector3(0.43, 0.34, 0.42), ["#335f53", "#547848", "#86a153"][i / 2], i * 0.4)
	# Keep vehicles on the road edge and leave the shared courtyard readable.
	if district % 3 != 1:
		var x := 4.4 if district % 2 == 0 else 10.6
		var pos := offset + Vector3(x, 0.14, 0.72)
		_box(pos, Vector3(1.32, 0.22, 0.59), "#9f513e" if x < 6 else "#647e8a")
		_box(pos + Vector3.UP * 0.17, Vector3(0.83, 0.2, 0.53), "#27383c")
		_box(pos + Vector3(0.06, 0.28, 0), Vector3(0.53, 0.06, 0.55), "#bd7257" if x < 6 else "#89a3a6")
		for sign_x in [-1,1]:
			for sign_z in [-1,1]:
				_box(pos + Vector3(sign_x * 0.44, -0.06, sign_z * 0.3), Vector3(0.25, 0.2, 0.1), "#23292c")
		if district == 12:
			# A memorable emergency beacon in the street: a burned-out car still
			# throwing orange light and smoke long after the city fell.
			_box(pos + Vector3(0, 0.035, 0), Vector3(1.72, 0.035, 1.05), "#a94927")
			for flame in 5:
				var fx := -0.52 + flame * 0.25
				_box(pos + Vector3(fx, 0.43 + (flame % 2) * 0.12, 0), Vector3(0.17, 0.72, 0.22), "#ef6a24", -0.15 + flame * 0.07)
				_box(pos + Vector3(fx, 0.33 + (flame % 2) * 0.12, 0.015), Vector3(0.09, 0.48, 0.12), "#ffd05e", 0.12 - flame * 0.04)
			for smoke in 4:
				_box(pos + Vector3(-0.35 + smoke * 0.21, 1.15 + smoke * 0.23, 0), Vector3(0.34, 0.30, 0.30), "#555653")


func _eixample_details(origin: Vector3, district: int) -> void:
	# Diagonal curb cuts open the block corners into broad intersections.
	var chamfers := [
		[Vector3(1.45, 0.022, 1.45), PI / 4],
		[Vector3(14.55, 0.022, 1.45), -PI / 4],
		[Vector3(1.45, 0.022, 10.55), -PI / 4],
		[Vector3(14.55, 0.022, 10.55), PI / 4]
	]
	for cut in chamfers:
		_box(origin + cut[0], Vector3(1.15, 0.02, 0.22), "#303c46", cut[1])
	# Courtyards identify the district's role without boxing every block in.
	var zone := _zone(district)
	var garden := origin + Vector3(8, 0.025, 6)
	if zone == 0:
		_box(garden, Vector3(4.2, 0.05, 3.2), "#536f50")
		for row in 2:
			var bed := garden + Vector3(-0.9 + row * 1.8, 0.07, -0.35)
			_box(bed, Vector3(0.88, 0.10, 1.55), "#775d42")
			_box(bed + Vector3.UP * 0.06, Vector3(0.72, 0.04, 1.38), "#71904f")
		_box(garden + Vector3(1.25, 0.12, 0.7), Vector3(0.55, 0.22, 0.52), "#b59b6b")
		_box(garden + Vector3(1.25, 0.25, 0.7), Vector3(0.62, 0.06, 0.58), "#784d36")
	elif zone == 1:
		_box(garden, Vector3(4.2, 0.035, 3.2), "#77756b")
		_box(garden + Vector3(0, 0.18, -0.65), Vector3(2.4, 0.34, 0.48), "#77543d")
		for stripe in 5:
			_box(garden + Vector3(-0.88 + stripe * 0.44, 0.38, -0.65), Vector3(0.39, 0.06, 0.58), "#c17850" if stripe % 2 else "#d6b66d")
		_box(garden + Vector3(0.35, 0.09, 0.85), Vector3(1.1, 0.18, 0.36), "#735f49")
	else:
		_box(garden, Vector3(4.2, 0.035, 3.2), "#5b5b52")
		for stack in 3:
			var pallet := garden + Vector3(-1.2 + stack * 1.15, 0.08, -0.45)
			_box(pallet, Vector3(0.85, 0.14, 0.72), "#806244")
			_box(pallet + Vector3.UP * 0.16, Vector3(0.72, 0.12, 0.58), "#a85e3e" if stack == 2 else "#936c49")

func _roadside(origin: Vector3, district: int) -> void:
	# Street furniture stays at curb edges, leaving unit silhouettes readable.
	for x in [3.0, 12.8]:
		var p := origin + Vector3(x, 0, 10.18)
		_box(p + Vector3.UP * 0.20, Vector3(0.63, 0.36, 0.37), "#325649")
		_box(p + Vector3.UP * 0.41, Vector3(0.68, 0.07, 0.4), "#507765")
		for dx in [-0.21, 0.21]:
			_box(p + Vector3(dx, 0.22, 0.19), Vector3(0.045, 0.33, 0.02), "#84937a")
	for i in 4:
		var p := origin + Vector3(6.3 + (i % 2) * 0.31, 0, 2.6 + i * 0.34)
		_box(p + Vector3.UP * 0.13, Vector3(0.31, 0.26, 0.29), "#a77d4f", i * 0.2)
		_box(p + Vector3.UP * 0.27, Vector3(0.055, 0.015, 0.28), "#e5cb95", i * 0.2)
	var props := origin + Vector3(8.25, 0, 10.36)
	match district % 3:
		0:
			# A broken-down transit shelter with a slatted seat.
			for sign_x in [-1, 1]:
				_box(props + Vector3(sign_x * 0.85, 0.43, 0), Vector3(0.06, 0.86, 0.08), "#253438")
			_box(props + Vector3.UP * 0.87, Vector3(1.92, 0.10, 0.55), "#468da0")
			_box(props + Vector3(0, 0.93, 0), Vector3(1.30, 0.03, 0.09), "#ceddd6")
			_box(props + Vector3.UP * 0.21, Vector3(1.48, 0.07, 0.28), "#c79462")
		1:
			# An abandoned relief van.
			_box(props + Vector3.UP * 0.27, Vector3(1.75, 0.49, 0.67), "#e3d9b6")
			_box(props + Vector3(-0.52, 0.52, 0), Vector3(0.29, 0.025, 0.59), "#29434b")
			_box(props + Vector3(0, 0.54, 0.28), Vector3(1.68, 0.04, 0.06), "#bc6447")
			for shape in [Vector3(0.38, 0.03, 0.12), Vector3(0.12, 0.035, 0.38)]:
				_box(props + Vector3(0.32, 0.55, 0), shape, "#368173")
		2:
			# Spilled oil and weathered drums.
			for i in 5:
				var p := props + Vector3(i * 0.34 - 0.68, 0, sin(i * 5.0) * 0.12)
				_box(p + Vector3.UP * 0.17, Vector3(0.3, 0.34, 0.28), "#8a4b37", 0.4)
				_box(p + Vector3.UP * 0.35, Vector3(0.26, 0.045, 0.25), "#d49c52", 0.4)
				_box(p + Vector3(0.06, 0.38, 0.02), Vector3(0.07, 0.02, 0.07), "#372f29")
	var zone := _zone(district)
	if zone == 0:
		# Raised garden beds and a tiny coop mark the long-term residential blocks.
		for row in 2:
			var bed := origin + Vector3(6.7 + row * 1.05, 0.035, 5.0)
			_box(bed, Vector3(0.82, 0.07, 0.55), "#775d42")
			_box(bed + Vector3.UP * 0.07, Vector3(0.68, 0.05, 0.4), "#58754b")
		_box(origin + Vector3(8.65, 0.2, 4.9), Vector3(0.65, 0.38, 0.62), "#b59b6b")
		_box(origin + Vector3(8.65, 0.42, 4.9), Vector3(0.72, 0.08, 0.69), "#784d36")
	elif zone == 1:
		# Market awning, counter and striped canopy.
		_box(origin + Vector3(8.3, 0.3, 4.85), Vector3(1.8, 0.58, 0.46), "#72513c")
		for stripe in 5:
			_box(origin + Vector3(7.55 + stripe * 0.37, 0.74, 4.85), Vector3(0.34, 0.06, 0.68), "#bd6d4c" if stripe % 2 else "#d6b66d")
	else:
		# Industrial loading pallets and a distinct hazard-striped service drum.
		for plank in 4:
			_box(origin + Vector3(7.55 + plank * 0.34, 0.09, 4.9), Vector3(0.29, 0.15, 0.62), "#806244")
		_box(origin + Vector3(9.2, 0.28, 4.9), Vector3(0.5, 0.5, 0.5), "#a85e3e")
		_box(origin + Vector3(9.2, 0.54, 4.9), Vector3(0.42, 0.04, 0.42), "#e6b94e")


func _zone(block: int) -> int:
	if block in [7, 11, 13, 17]:
		return 1
	if block in [0, 4, 20, 24]:
		return 2
	return 0


func _outposts(state: Dictionary) -> void:
	for tile: Vector2i in state.sites:
		var pos := Vector3(tile.x + 0.5, 0.21, tile.y + 0.5)
		_box(pos, Vector3(0.78,0.38,0.6), "#66bc93" if state.sites[tile] == 1 else "#df9548")
		for x in [-0.23,0.23]:
			_box(pos + Vector3(x,0.21,0), Vector3(0.09,0.04,0.6),"#413125")
		street_loot[tile] = _batch()
	for group in state.groups:
		var origin: Vector2i = state.district_origin
		var pos := Vector3(origin.x + group.block % 5 * state.block.x + 8.5, 0, origin.y + int(group.block / 5) * state.block.y + 6.5)
		var stages := []
		for i in 3:
			var post := pos + Vector3((i - 1) * 0.54, 0, -0.56)
			_box(post + Vector3.UP * 0.25, Vector3(0.46,0.49,0.32),"#936849")
			_box(post + Vector3.UP * 0.51, Vector3(0.41,0.04,0.30),"#d09f67")
			_box(post + Vector3.UP * 0.55, Vector3(0.06,0.03,0.30),"#63452b")
			stages.append(_batch())
		outposts.append(stages)


func _building(lot: Rect2i, i: int) -> void:
	var building_type: int = building_types[i]
	var floors: int = int(building_floors[i])
	var h: float = 0.78 * floors
	var base := Vector3(lot.position.x, 0, lot.position.y)
	var extent := Vector3(lot.size.x, h, lot.size.y)
	var mid := base + extent * 0.5
	volumes.append(AABB(base, extent))
	_surface(3, mid, extent, WALLS[i % WALLS.size()])
	var roof := Vector3(mid.x, h, mid.z)
	var district := i / 7
	var zone := _zone(district)
	var palette := (i + district * (zone + 1)) % 5
	_surface(2, roof, Vector3(extent.x - 0.16, 0.06, extent.z - 0.16), ROOFS[palette % ROOFS.size()])
	for side in [-1, 1]:
		_box(roof + Vector3(0, 0.08, side * (extent.z / 2 - 0.06)), Vector3(extent.x, 0.15, 0.11), "#d1c5ae")
		_box(roof + Vector3(side * (extent.x / 2 - 0.06), 0.08, 0), Vector3(0.11, 0.15, extent.z), "#b2a899")
	var front := base.z + extent.z
	mid.x = floorf(mid.x) + 0.5
	_box(Vector3(mid.x, 0.37, front), Vector3(0.44, 0.74, 0.03), "#1a303a")
	_box(Vector3(mid.x, 0.8, front), Vector3(0.95, 0.08, 0.32), "#ffd174")
	for x in lot.size.x:
		_box(Vector3(base.x + x + 0.5, h - 0.23, front), Vector3(0.65, 0.24, 0.03), "#253942")
	if building_type >= 3:
		_special_building(roof, mid, extent, front, building_type)
		_roof_details(roof, extent, floors, building_type)
		return
	_district_facade(mid, extent, front, building_type)
	_roof_details(roof, extent, floors, building_type)


func _roof_details(roof: Vector3, extent: Vector3, floors: int, building_type: int) -> void:
	if floors >= 3:
		# High roofs are recognizable tactical positions, with low cover and a
		# clear firing lane instead of decorative rooftop clutter.
		var width := minf(extent.x - 0.28, 2.6)
		var depth := minf(extent.z - 0.28, 1.6)
		for side in [-1, 1]:
			_box(roof + Vector3(0, 0.16, side * depth * 0.5), Vector3(width, 0.28, 0.12), "#9a8a72")
		_box(roof + Vector3(-width * 0.5, 0.16, 0), Vector3(0.12, 0.28, depth), "#9a8a72")
		_box(roof + Vector3(width * 0.5, 0.16, -depth * 0.24), Vector3(0.12, 0.28, depth * 0.5), "#9a8a72")
		_box(roof + Vector3(0, 0.08, 0), Vector3(0.58, 0.16, 0.48), "#39464a")
		_box(roof + Vector3(width * 0.5 - 0.24, 0.34, -depth * 0.5 + 0.08), Vector3(0.08, 0.12, 0.08), "#dbad61")
	else:
		_vent(roof + Vector3(-minf(extent.x * 0.25, 0.55), 0.04, 0))
		if building_type == 0:
			_box(roof + Vector3(0.38, 0.18, 0.28), Vector3(0.5, 0.32, 0.48), "#527e91")


func _district_facade(facade: Vector3, extent: Vector3, front: float, building_type: int) -> void:
	if building_type == 0:
		# Homes get recognizable windows, a porch roof and a small stoop.
		_box(Vector3(facade.x, 0.10, front + 0.24), Vector3(1.38, 0.12, 0.62), "#8d765d")
		_box(Vector3(facade.x, 1.26, front + 0.19), Vector3(1.02, 0.08, 0.46), "#7a5140")
		for side in [-1, 1]:
			_box(Vector3(facade.x + side * 0.46, 0.72, front + 0.24), Vector3(0.07, 0.55, 0.07), "#594a3b")
			var window := Vector3(facade.x + side * minf(extent.x * 0.27, 1.0), 1.02, front + 0.035)
			_box(window, Vector3(0.58, 0.44, 0.045), "#31434a")
			_box(window + Vector3(0, 0, 0.03), Vector3(0.43, 0.30, 0.025), "#9db6b3")
			_box(window + Vector3(0, -0.24, 0.025), Vector3(0.67, 0.06, 0.10), "#c8b99d")
	elif building_type == 1:
		# General shops have an obvious street-facing striped awning.
		var awning_width := maxf(1.0, extent.x - 0.35)
		_box(Vector3(facade.x, 1.38, front + 0.24), Vector3(awning_width, 0.12, 0.66), "#c98756")
		for stripe in range(4):
			var x := facade.x - awning_width * 0.375 + stripe * awning_width * 0.25
			_box(Vector3(x, 1.45, front + 0.24), Vector3(awning_width * 0.11, 0.035, 0.68), "#ead29d" if stripe % 2 else "#a84f3e")
		_box(Vector3(facade.x, 0.56, front + 0.035), Vector3(minf(extent.x - 0.5, 1.8), 0.68, 0.045), "#3a5860")
	else:
		# Industrial buildings use a wide roll-up loading door and visible stock.
		_box(Vector3(facade.x, 0.76, front + 0.04), Vector3(minf(extent.x - 0.45, 2.4), 1.18, 0.08), "#53636a")
		for stripe in 5:
			_box(Vector3(facade.x, 0.31 + stripe * 0.20, front + 0.09), Vector3(minf(extent.x - 0.58, 2.25), 0.035, 0.025), "#9aa49c")
		_box(Vector3(facade.x + minf(extent.x * 0.28, 1.0), 0.20, front + 0.5), Vector3(0.75, 0.32, 0.36), "#806244")


func _special_building(roof: Vector3, facade: Vector3, extent: Vector3, front: float, type: int) -> void:
	var colors := [Color("#4e8a69"), Color("#c4583d"), Color("#547ca0"), Color("#e8e0ce"), Color("#d79b45")]
	var accent: Color = colors[type - 3]
	var sign_width: float = maxf(0.75, minf(extent.x - 0.3, 2.8))
	_box(Vector3(facade.x, 0.96, front + 0.09), Vector3(sign_width, 0.36, 0.12), "#20343a")
	_box(Vector3(facade.x, 0.99, front + 0.17), Vector3(sign_width - 0.08, 0.27, 0.05), accent.to_html(false))
	_box(Vector3(facade.x, 1.18, front + 0.18), Vector3(sign_width, 0.055, 0.06), "#f1d7a0")
	var roof_sign := roof + Vector3.UP * 0.16
	_box(roof_sign, Vector3(minf(extent.x - 0.4, 2.1), 0.12, minf(extent.z - 0.4, 1.3)), accent.to_html(false))
	match type:
		3: # Grocery: stacked crates and produce bins.
			for x in [-0.53, 0.0, 0.53]:
				_box(roof_sign + Vector3(x, 0.13, 0), Vector3(0.38, 0.2, 0.55), "#ca9863")
				_box(roof_sign + Vector3(x, 0.26, 0), Vector3(0.25, 0.12, 0.37), "#79a75f")
		4: # Gas station: two pumps at the forecourt and a tall canopy marker.
			_box(roof_sign + Vector3(0, 0.16, 0), Vector3(1.35, 0.12, 0.8), "#f0e1c1")
			for x in [-0.48, 0.48]:
				var pump := Vector3(facade.x + x, 0.34, front + 0.62)
				_box(pump, Vector3(0.28, 0.64, 0.3), "#e9e1cc")
				_box(pump + Vector3(0, 0.08, 0.16), Vector3(0.16, 0.15, 0.025), "#c74e3b")
				_box(pump + Vector3(0.17, 0.2, 0.02), Vector3(0.025, 0.35, 0.025), "#27383c")
		5: # Police: blue shield above the roof sign.
			_box(roof_sign + Vector3(0, 0.25, 0), Vector3(0.6, 0.16, 0.6), "#d6bb72", PI * 0.25)
			_box(roof_sign + Vector3(0, 0.36, 0), Vector3(0.19, 0.04, 0.19), "#f7f1dd")
		6: # Hospital: rooftop helipad and medical cross.
			_box(roof_sign + Vector3(0, 0.12, 0), Vector3(1.15, 0.04, 1.15), "#f1ebdc")
			_box(roof_sign + Vector3(0, 0.16, 0), Vector3(0.7, 0.035, 0.17), "#c94d45")
			_box(roof_sign + Vector3(0, 0.16, 0), Vector3(0.17, 0.035, 0.7), "#c94d45")
		7: # Hardware: a hammer and crossed timber on the roof.
			_box(roof_sign + Vector3(-0.1, 0.2, 0), Vector3(0.14, 0.45, 0.12), "#e4d6b1", 0.55)
			_box(roof_sign + Vector3(0.05, 0.36, 0), Vector3(0.42, 0.13, 0.14), "#624a38", -0.25)


func _vent(pos: Vector3) -> void:
	_box(pos + Vector3.UP * 0.16, Vector3(0.86, 0.26, 0.74), "#c1c3af")
	for i in 6:
		_box(pos + Vector3(-0.29 + i * 0.115, 0.3, 0), Vector3(0.065, 0.02, 0.55), "#405057")


func roof_at(origin: Vector3, direction: Vector3) -> int:
	for id in volumes.size():
		if volumes[id].intersects_ray(origin, direction) != null:
			return id
	return -1


func mark_home(tile: Vector2i, first: int) -> void:
	var center := Vector3(tile.x + 0.5, 0.025, tile.y + 0.5)
	_box(center, Vector3(1.8, 0.03, 1.2), "#18765b")
	for side in [-1, 1]:
		_box(center + Vector3(side * 0.85, 0.04, 0), Vector3(0.08, 0.1, 1.2), "#8effc4")
		_box(center + Vector3(0, 0.04, side * 0.55), Vector3(1.8, 0.1, 0.08), "#8effc4")
	_batch()
	# Give the refuge a recognizable house-and-yard footprint. The trees sit
	# behind the rear fence; utility props appear as the crew brings them home.
	var house := volumes[first]
	var yard := Vector3(house.position.x + house.size.x * 0.5, 0.008, house.end.z + 1.0)
	_box(yard, Vector3(4.2, 0.025, 2.0), "#60794e")
	_box(yard + Vector3(0, 0.04, -0.91), Vector3(4.2, 0.10, 0.08), "#c4b388")
	_box(yard + Vector3(-2.05, 0.04, 0), Vector3(0.08, 0.10, 1.9), "#c4b388")
	_box(yard + Vector3(2.05, 0.04, 0), Vector3(0.08, 0.10, 1.9), "#c4b388")
	for tree in 3:
		var grove := yard + Vector3(-1.3 + tree * 1.3, 0.48, 0.62)
		_box(grove, Vector3(0.18, 0.92, 0.18), "#634c37")
		_box(grove + Vector3.UP * 0.6, Vector3(0.9, 0.84, 0.78), ["#355b42", "#496c45", "#617d4b"][tree])
	_batch()
	# Reserve small, batched attachment points for the three recoverable base
	# utilities. They remain hidden until a road crew installs each asset.
	var roof_center := house.get_center()
	roof_center.y = house.end.y + 0.12
	for panel in 2:
		var pos := roof_center + Vector3(-0.8 + panel * 1.6, 0, -0.45)
		_box(pos, Vector3(1.2, 0.08, 0.72), "#355c73", 0.12)
		_box(pos + Vector3.UP * 0.055, Vector3(1.08, 0.025, 0.60), "#5ca6bc", 0.12)
	var panels := _batch()
	panels.multimesh.visible_instance_count = 0
	base_asset_meshes.append(panels)
	for tank in 2:
		var pos := yard + Vector3(-0.8 + tank * 1.55, 0.28, -0.52)
		_box(pos, Vector3(0.58, 0.55, 0.58), "#829797")
		_box(pos + Vector3.UP * 0.3, Vector3(0.62, 0.06, 0.62), "#485f63")
	var tanks := _batch()
	tanks.multimesh.visible_instance_count = 0
	base_asset_meshes.append(tanks)
	var generator_pos := yard + Vector3(1.35, 0.25, 0.38)
	_box(generator_pos, Vector3(0.72, 0.48, 0.46), "#c58a47")
	_box(generator_pos + Vector3.UP * 0.07, Vector3(0.48, 0.23, 0.04), "#39484a")
	_box(generator_pos + Vector3(0, 0.27, 0), Vector3(0.76, 0.06, 0.5), "#566365")
	var generator := _batch()
	generator.multimesh.visible_instance_count = 0
	base_asset_meshes.append(generator)
	var roof := volumes[first].get_center()
	roof.y = volumes[first].end.y
	for plot in 3:
		var p := roof + Vector3((plot - 1) * 1.14, 0, 0)
		_box(p + Vector3.UP * 0.11, Vector3(1, 0.17, 2.35), "#d1a677")
		_box(p + Vector3.UP * 0.21, Vector3(0.88, 0.06, 2.19), "#573d30")
		beds.append(_batch())
		for row in 4:
			for side in [-1, 1]:
				var plant := p + Vector3(side * 0.2, 0.31, row * 0.52 - 0.8)
				_box(plant, Vector3(0.27, 0.15, 0.25), "#62a246", row)
				_box(plant + Vector3.UP * 0.09, Vector3(0.16, 0.12, 0.15), "#b3d65a", row)
			crops.append(_batch())
	for i in 5:
		var pos := volumes[first + i].position
		pos.y = volumes[first + i].end.y + 0.18
		_box(pos + Vector3(0.22, 0, 0.23), Vector3(0.29, 0.3, 0.29), "#69ffba")
		lights.append(_batch())


func update_home(state: Dictionary) -> void:
	_update_territory(state)
	if outposts.is_empty():
		_outposts(state)
	for tile in street_loot:
		street_loot[tile].visible = state.sites.has(tile)
	for index in outposts.size():
		for level in 3:
			outposts[index][level].visible = state.groups[index].level > level
	for i in beds.size():
		beds[i].visible = i < state.level
	for i in crops.size():
		crops[i].visible = i / 4 < state.level and state.growth > (i % 4) * 25
	for i in lights.size():
		lights[i].visible = state.jobs[i].working
	var assets: PackedInt32Array = state.base_assets
	base_asset_meshes[0].multimesh.visible_instance_count = mini(assets[1], 2) * 2
	base_asset_meshes[1].multimesh.visible_instance_count = mini(assets[2], 2) * 2
	base_asset_meshes[2].multimesh.visible_instance_count = 3 if assets[0] > 0 else 0

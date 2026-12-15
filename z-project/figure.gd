extends RefCounted

# Chunky silhouettes keep head, jacket, pack and boots distinct at 40 pixels per tile.
static func part(parent: Node3D, pos: Vector3, size: Vector3, paint: Material, yaw := 0.0) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	node.mesh = box
	node.material_override = paint
	node.position = pos
	node.rotation.y = yaw
	parent.add_child(node)
	return node


static func dye(color: String) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(color)
	paint.roughness = 0.92
	paint.metallic = 0.0
	return paint


static func mesh_part(parent: Node3D, pos: Vector3, geometry: Mesh, paint: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = geometry
	node.material_override = paint
	node.position = pos
	parent.add_child(node)
	return node


static func build(model: MeshInstance3D, id: int, jacket: Material) -> void:
	# Six-sided capsules and small spheres keep each survivor readable while
	# using far fewer faces and child meshes than the previous collection of boxes.
	var torso := CapsuleMesh.new()
	torso.radius = 0.20 + (id % 3) * 0.012
	torso.height = 0.66 + (id % 3) * 0.025
	torso.radial_segments = 5
	torso.rings = 1
	model.mesh = torso
	model.material_override = jacket
	var skin := dye(["#d69060", "#ae7051", "#f2b787", "#915844"][id % 4])
	var hair := dye(["#603528", "#322c32", "#bd774d", "#45352b"][id % 4])
	var coat := dye(["#45645e", "#81614a", "#53677d", "#87604f", "#5d6650", "#765b71"][id % 6])
	var head := SphereMesh.new()
	head.radius = 0.17
	head.height = 0.32
	head.radial_segments = 6
	head.rings = 2
	mesh_part(model, Vector3(0, 0.40, 0.035), head, skin)
	var hair_cap := CapsuleMesh.new()
	hair_cap.radius = 0.175
	hair_cap.height = 0.18
	hair_cap.radial_segments = 5
	hair_cap.rings = 1
	mesh_part(model, Vector3(0, 0.52, -0.015), hair_cap, hair)
	var limb := CapsuleMesh.new()
	limb.radius = 0.065
	limb.height = 0.37
	limb.radial_segments = 4
	limb.rings = 1
	for side in [-1, 1]:
		var leg := mesh_part(model, Vector3(side * 0.105, -0.37, 0.02), limb, dye("#303a3e"))
		leg.rotation.z = side * -0.035
		var arm := mesh_part(model, Vector3(side * 0.235, -0.015, 0.02), limb, coat)
		arm.rotation.z = side * -0.20
	var pack_shape := BoxMesh.new()
	pack_shape.size = Vector3(0.28, 0.36, 0.14)
	mesh_part(model, Vector3(0, -0.01, -0.205), pack_shape, dye("#a48252"))
	var neckerchief := dye(["#c47a54", "#d1ae68", "#8a5664"][id % 3])
	part(model, Vector3(0, 0.18, 0.16), Vector3(0.27, 0.065, 0.045), neckerchief)


static func build_dog(model: Node3D) -> void:
	var fur := dye("#b97b4d")
	var dark_fur := dye("#553b2d")
	var cream := dye("#e2c79a")
	var body := CapsuleMesh.new()
	body.radius = 0.19
	body.height = 0.68
	body.radial_segments = 6
	body.rings = 2
	var body_instance := mesh_part(model, Vector3.ZERO, body, fur)
	body_instance.rotation.x = PI * 0.5
	var head := SphereMesh.new()
	head.radius = 0.15
	head.height = 0.28
	head.radial_segments = 6
	head.rings = 3
	mesh_part(model, Vector3(0.0, 0.06, 0.32), head, fur)
	part(model, Vector3(0.0, 0.0, 0.46), Vector3(0.20, 0.11, 0.14), cream)
	var leg_mesh := CapsuleMesh.new()
	leg_mesh.radius = 0.055
	leg_mesh.height = 0.24
	leg_mesh.radial_segments = 5
	leg_mesh.rings = 2
	for side in [-1, 1]:
		part(model, Vector3(side * 0.11, 0.14, 0.22), Vector3(0.10, 0.20, 0.09), dark_fur)
		for fore_aft in [-1, 1]:
			mesh_part(model, Vector3(side * 0.13, -0.15, fore_aft * 0.15), leg_mesh, dark_fur)
	part(model, Vector3(0.0, 0.10, -0.34), Vector3(0.12, 0.12, 0.33), fur, -0.6)

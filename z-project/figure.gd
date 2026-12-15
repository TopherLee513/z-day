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
	return paint


static func build(model: MeshInstance3D, id: int, jacket: Material) -> void:
	var torso := BoxMesh.new()
	var build_shape := id % 4
	torso.size = Vector3(0.34 + build_shape * 0.025, 0.40 + (id % 3) * 0.045, 0.34)
	model.mesh = torso
	model.material_override = jacket
	var boots := dye("#26333d")
	var skin := dye(["#d69060", "#ae7051", "#f2b787", "#915844"][id % 4])
	var hair := dye(["#603528", "#322c32", "#bd774d", "#45352b"][id % 4])
	var coat := dye(["#45645e", "#81614a", "#53677d", "#87604f", "#5d6650", "#765b71"][id % 6])
	model.scale = Vector3(0.94 + (id % 3) * 0.06, 0.92 + (id % 5) * 0.035, 0.96 + (id % 2) * 0.05)
	for side in [-1, 1]:
		part(model, Vector3(side * 0.115, -0.31, side * 0.08), Vector3(0.16, 0.31, 0.27), boots)
		part(model, Vector3(side * 0.24, 0.05, 0.045), Vector3(0.14, 0.3, 0.26), coat)
		part(model, Vector3(side * 0.24, 0, 0.225), Vector3(0.115, 0.12, 0.12), skin)
	part(model, Vector3(0, 0.28, 0.09), Vector3(0.3, 0.27, 0.31), skin)
	match id % 5:
		0:
			part(model, Vector3(0, 0.41, 0.035), Vector3(0.36, 0.13, 0.30), hair)
		1:
			part(model, Vector3(0, 0.40, 0.035), Vector3(0.30, 0.10, 0.27), hair)
			part(model, Vector3(0, 0.43, 0.16), Vector3(0.39, 0.045, 0.23), dye("#a36c42"))
		2:
			part(model, Vector3(0, 0.43, 0.035), Vector3(0.34, 0.08, 0.29), dye("#596b71"))
		3:
			part(model, Vector3(0, 0.42, -0.02), Vector3(0.39, 0.14, 0.34), hair)
			part(model, Vector3(0, 0.20, -0.13), Vector3(0.40, 0.31, 0.12), coat)
		4:
			part(model, Vector3(0, 0.42, 0.035), Vector3(0.31, 0.09, 0.28), hair)
			part(model, Vector3(0, 0.17, 0.24), Vector3(0.32, 0.07, 0.04), dye("#c47a54"))
	part(model, Vector3(0, 0.03, -0.21), Vector3(0.32, 0.34, 0.16), boots)
	part(model, Vector3(0, 0.19, -0.245), Vector3(0.24, 0.05, 0.08), dye(["#b37c54", "#677a82", "#8e6f83"][id % 3]))
	if id % 3 == 1:
		part(model, Vector3(0, 0.16, 0.22), Vector3(0.18, 0.12, 0.07), hair)
	if id % 4 == 2:
		part(model, Vector3(0, -0.03, -0.30), Vector3(0.27, 0.32, 0.09), dye("#a48252"))


static func build_dog(model: MeshInstance3D) -> void:
	var fur := dye("#b97b4d")
	var dark_fur := dye("#553b2d")
	var cream := dye("#e2c79a")
	var body := BoxMesh.new()
	body.size = Vector3(0.62, 0.34, 0.34)
	model.mesh = body
	model.material_override = fur
	part(model, Vector3(0.0, 0.03, 0.23), Vector3(0.34, 0.30, 0.30), fur)
	part(model, Vector3(0.0, 0.08, 0.38), Vector3(0.22, 0.13, 0.12), cream)
	for side in [-1, 1]:
		part(model, Vector3(side * 0.12, 0.15, 0.22), Vector3(0.10, 0.22, 0.09), dark_fur)
		part(model, Vector3(side * 0.22, -0.21, 0.12), Vector3(0.12, 0.28, 0.12), dark_fur)
	part(model, Vector3(0.0, 0.10, -0.34), Vector3(0.12, 0.12, 0.33), fur, -0.6)

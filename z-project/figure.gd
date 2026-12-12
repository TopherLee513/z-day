extends RefCounted

# Chunky silhouettes keep head, jacket, pack and boots distinct at 40 pixels per tile.
static func part(parent: Node3D, pos: Vector3, size: Vector3, paint: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	node.mesh = box
	node.material_override = paint
	node.position = pos
	parent.add_child(node)
	return node


static func dye(color: String) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(color)
	return paint


static func build(model: MeshInstance3D, id: int, jacket: Material) -> void:
	var torso := BoxMesh.new()
	torso.size = Vector3(0.38, 0.45, 0.34)
	model.mesh = torso
	model.material_override = jacket
	var boots := dye("#26333d")
	var skin := dye(["#d69060", "#ae7051", "#f2b787", "#915844"][id % 4])
	var hair := dye(["#603528", "#322c32", "#bd774d", "#45352b"][id % 4])
	for side in [-1, 1]:
		part(model, Vector3(side * 0.115, -0.31, side * 0.08), Vector3(0.16, 0.31, 0.27), boots)
		part(model, Vector3(side * 0.24, 0.05, 0.045), Vector3(0.14, 0.3, 0.26), jacket)
		part(model, Vector3(side * 0.24, 0, 0.225), Vector3(0.115, 0.12, 0.12), skin)
	part(model, Vector3(0, 0.28, 0.09), Vector3(0.3, 0.27, 0.31), skin)
	part(model, Vector3(0, 0.41, 0.035), Vector3(0.33, 0.11, 0.27), hair)
	part(model, Vector3(0, 0.03, -0.21), Vector3(0.32, 0.34, 0.16), boots)
	part(model, Vector3(0, 0.19, -0.245), Vector3(0.24, 0.05, 0.08), jacket)

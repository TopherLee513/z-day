extends Node3D

const MAX_STAINS := 72
const MAX_SPRAYS := 36

var stains: Array[MeshInstance3D] = []
var sprays: Array[Node3D] = []
var live_effects := 0
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.randomize()


func gunshot(origin: Vector3, target: Vector3) -> void:
	var start := origin + Vector3(0.0, 0.38, 0.0)
	var finish := target + Vector3(0.0, 0.32, 0.0)
	var direction := finish - start
	if direction.length_squared() < 0.01:
		return
	var flash := MeshInstance3D.new()
	var orb := SphereMesh.new()
	orb.radius = 0.14
	orb.height = 0.28
	flash.mesh = orb
	flash.material_override = _material(Color(1.0, 0.67, 0.24, 0.95), true)
	add_child(flash)
	flash.position = start
	flash.scale = Vector3(1.0, 0.7, 1.3)
	var flash_tween := create_tween()
	flash_tween.tween_property(flash, "scale", Vector3(0.12, 0.12, 0.12), 0.11)
	flash_tween.tween_callback(flash.queue_free)
	var tracer := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.025
	cylinder.bottom_radius = 0.035
	cylinder.height = direction.length()
	tracer.mesh = cylinder
	tracer.material_override = _material(Color(1.0, 0.81, 0.43, 0.88), true)
	add_child(tracer)
	tracer.position = (start + finish) * 0.5
	tracer.quaternion = Quaternion(Vector3.UP, direction.normalized())
	var tracer_tween := create_tween()
	tracer_tween.tween_property(tracer, "scale", Vector3(0.18, 1.0, 0.18), 0.13)
	tracer_tween.tween_callback(tracer.queue_free)


func impact(position: Vector3, lethal: bool, infected: bool) -> void:
	var origin := position + Vector3(0.0, 0.28, 0.0)
	var splatter := MeshInstance3D.new()
	var blob := SphereMesh.new()
	blob.radius = 0.10 if lethal else 0.07
	blob.height = blob.radius * 2.0
	splatter.mesh = blob
	splatter.material_override = _material(Color(0.42, 0.025, 0.025, 0.92))
	add_child(splatter)
	splatter.position = origin
	sprays.append(splatter)
	var spray_tween := create_tween()
	spray_tween.set_parallel(true)
	spray_tween.tween_property(splatter, "position", origin + Vector3(rng.randf_range(-0.32, 0.32), rng.randf_range(-0.05, 0.38), rng.randf_range(-0.32, 0.32)), 0.24)
	spray_tween.tween_property(splatter, "scale", Vector3(0.15, 0.15, 0.15), 0.24)
	spray_tween.chain().tween_callback(splatter.queue_free)
	if sprays.size() > MAX_SPRAYS:
		var old: Node3D = sprays.pop_front()
		if is_instance_valid(old):
			old.queue_free()
	if not lethal:
		return
	var stain := MeshInstance3D.new()
	var pool := SphereMesh.new()
	pool.radius = 0.5
	pool.height = 0.12
	stain.mesh = pool
	stain.material_override = _material(Color(0.20, 0.012, 0.016, 0.84))
	add_child(stain)
	stain.position = Vector3(position.x, 0.025, position.z)
	stain.scale = Vector3(0.2, 0.14, 0.2) if infected else Vector3(0.15, 0.12, 0.15)
	stains.append(stain)
	var stain_tween := create_tween()
	stain_tween.tween_property(stain, "scale", Vector3(0.75, 0.1, 0.62), 0.32)
	if stains.size() > MAX_STAINS:
		var oldest: MeshInstance3D = stains.pop_front()
		if is_instance_valid(oldest):
			oldest.queue_free()


func _material(color: Color, emissive := false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if color.a < 1.0 else BaseMaterial3D.TRANSPARENCY_DISABLED
	if emissive:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 1.4
	return mat

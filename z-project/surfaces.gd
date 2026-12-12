extends RefCounted

# Pixel-scale wear is generated once, then shared by the whole district.
const ASPHALT := 0
const CONCRETE := 1
const ROOF := 2
const BRICK := 3
var materials: Array[StandardMaterial3D] = []


func _init() -> void:
	for kind in 4:
		var image := Image.create(128, 128, false, Image.FORMAT_RGB8)
		var rng := RandomNumberGenerator.new()
		rng.seed = 149 + kind
		for y in 128:
			for x in 128:
				var brightness := rng.randf_range(0.82, 1.0)
				if kind == CONCRETE and (x % 32 == 0 or y % 32 == 0):
					brightness *= 0.70
				if kind == ROOF and (x % 16 == 0 or y % 64 == 0):
					brightness *= 0.78
				if kind == BRICK and (y % 8 == 0 or (x + 8 * (y / 8)) % 16 == 0):
					brightness *= 0.62
				image.set_pixel(x, y, Color(brightness, brightness, brightness))
		for n in 52:
			var pos := Vector2i(rng.randi_range(0, 127), rng.randi_range(0, 127))
			var tint := Color("#767370") if n % 2 else Color("#bbb9b5")
			for i in rng.randi_range(3, 26):
				if kind == ASPHALT or kind == CONCRETE:
					pos += Vector2i(rng.randi_range(-1, 1), 1 if n % 4 else 0)
				else:
					pos += Vector2i(rng.randi_range(-1, 1), rng.randi_range(-1, 1))
				image.set_pixelv(Vector2i(pos.x & 127, pos.y & 127), tint)
		image.generate_mipmaps()
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.albedo_texture = ImageTexture.create_from_image(image)
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		mat.uv1_scale = Vector3(2, 2, 1) if kind < ROOF else Vector3.ONE
		mat.roughness = 0.95
		materials.append(mat)

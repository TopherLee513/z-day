extends RefCounted

const PATHS := {
	"Home block": "M3 21V9L12 3L21 9V21ZM9 21V14H15V21M6 10H18",
	"Go home": "M2 11L12 3L22 11M5 10V21H19V10M12 20V14",
	"Find unit": "M20 12A8 8 0 1 1 4 12A8 8 0 1 1 20 12M12 1V7M12 17V23M1 12H7M17 12H23",
	"Pack & jobs": "M9 6V3H15V6M5 21V10Q5 6 9 6H15Q19 6 19 10V21ZM8 18V13H16V18M10 9H14",
	"Neighbors": "M2 20V10L8 5L14 10V20ZM12 6L16 3L22 8V20H18M7 20V15H9",
	"Road Crew": "M7 3L2 21M17 3L22 21M12 4V7M12 11V13M12 17V21",
	"Pause": "M6 4H9V20H6ZM15 4H18V20H15Z",
	"Multi   OFF": "M12 8A4 4 0 1 1 4 8A4 4 0 1 1 12 8M2 20Q2 14 8 14Q14 14 14 20M19 8V16M15 12H23",
	"Select all": "M3 8V3H8M16 3H21V8M3 16V21H8M16 21H21V16M7 12L11 16L17 9",
	"Start patrol": "M6 3L20 12L6 21Z",
	"Back to world": "M3 12H21M11 4L3 12L11 20",
	"Send 2 meals": "M3 10H21V6H3ZM5 10V21H19V10M12 21V6L8 2M12 6L16 2",
	"Crew": "M16 7A4 4 0 1 1 8 7A4 4 0 1 1 16 7M4 21Q4 14 12 14Q20 14 20 21Z",
	"Meals": "M3 11H21Q20 20 12 20Q4 20 3 11ZM9 6L10 3M14 7L15 4",
	"Wood": "M10 16A4 4 0 1 1 2 16A4 4 0 1 1 10 16M4 12L15 4Q22 1 22 9L9 19M12 12L18 8",
	"Walls": "M3 3V9H9V4H15V9H21V3M3 9V15L12 21L21 15V9",
}
var cache := {}

func get_icon(key: String) -> Texture2D:
	if not cache.has(key):
		var image := Image.new()
		image.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="22" height="22" viewBox="0 0 24 24"><path fill="none" stroke="white" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" d="%s"/></svg>' % PATHS[key])
		cache[key] = ImageTexture.create_from_image(image)
	return cache[key]

extends Control

# A 32 px grid keeps each piece of salvage readable on a phone.
var kind := 0
const SHADOW := "#0d181e"
const DARK := "#38454a"
const MILK := "#e3dfc9"
const BRASS := "#efb457"


func _box(x: int, y: int, w: int, h: int, tint: String) -> void:
	draw_rect(Rect2(x * 4, y * 4, w * 4, h * 4), Color(tint))


func _draw() -> void:
	_box(2, 28, 28, 2, SHADOW)
	match kind:
		0:
			_box(7, 2, 19, 27, DARK)
			_box(7, 1, 17, 27, "#9fb7ae")
			_box(8, 2, 15, 25, MILK)
			_box(7, 10, 17, 1, DARK)
			for y in [5, 13]:
				_box(9, y, 1, 4, DARK)
			_box(17, 4, 4, 3, "#ec8658")
			_box(18, 3, 1, 2, BRASS)
			_box(14, 16, 5, 6, "#bbcbab")
			_box(15, 15, 2, 2, "#587d78")
			_box(20, 26, 2, 2, "#9d6746")
		1:
			_box(3, 3, 26, 26, "#7a5039")
			_box(5, 5, 22, 22, SHADOW)
			for y in [11, 19, 27]:
				for i in 3:
					var x := 6 + i * 7
					_box(x, y - 5, 4, 5, ["#c9634c", "#92b684", "#dc9f51"][(i + y) % 3])
					_box(x, y - 3, 4, 2, MILK)
					_box(x, y - 6, 4, 1, "#9ea4a0")
				_box(4, y, 24, 2, "#cd9265")
		2:
			_box(3, 6, 26, 22, DARK)
			_box(4, 4, 24, 22, "#99bdb5")
			_box(5, 5, 22, 20, MILK)
			_box(15, 8, 3, 12, "#c05042")
			_box(10, 12, 13, 4, "#c05042")
			_box(24, 15, 2, 5, DARK)
		3:
			_box(4, 2, 24, 27, DARK)
			for x in [5, 16]:
				_box(x, 2, 10, 26, "#537a7b")
				_box(x, 2, 1, 25, "#82a4a0")
				for y in [5, 7, 9, 23, 25]:
					_box(x + 2, y, 6, 1, DARK)
				_box(x + 7, 14, 2, 3, BRASS)
		4, 5, 7:
			var paint: String = ["#ba5339", "#498ca0", "#797949"][2 if kind == 7 else kind - 4]
			_box(10, 8, 12, 7, DARK)
			_box(12, 10, 8, 4, "#182e35")
			_box(2, 13, 28, 16, DARK)
			_box(2, 12, 27, 15, paint)
			_box(2, 12, 27, 4, MILK if kind == 5 else "#cd9559")
			_box(2, 17, 27, 1, SHADOW)
			for x in [6, 22]:
				_box(x, 16, 3, 5, DARK)
				_box(x, 17, 2, 2, BRASS)
				if kind == 7:
					_box(x, 21, 3, 6, "#444c36")
			_box(12, 21, 7, 2, MILK)
		6:
			_box(2, 2, 28, 27, "#603d30")
			for x in [4, 17]:
				_box(x, 4, 11, 23, "#b67e4e")
				_box(x + 2, 6, 7, 18, "#97603d")
				_box(x + 2, 6, 7, 1, "#72412e")
				_box(x + (8 if x < 10 else 1), 15, 2, 2, BRASS)
		8:
			_box(3, 3, 26, 25, "#624633")
			for y in [10, 19, 27]:
				_box(4, y, 24, 2, "#bd8d5d")
				for x in range(6, 26, 4):
					_box(x, y - 6, 2, 6, ["#a84c42", "#d4b56b", "#51766c", "#7d5f8b"][(x + y) % 4])
		9:
			_box(5, 10, 22, 14, "#79563d")
			_box(3, 23, 26, 4, "#594435")
			_box(8, 13, 16, 8, "#bd8d5d")
			_box(11, 15, 7, 4, "#444a49")
			_box(20, 14, 3, 5, "#dbbf70")

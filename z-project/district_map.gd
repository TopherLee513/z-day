extends Control

signal focus_block(block: Vector2i)

var view := Rect2()
var current := Vector2i(2, 2)
var state := {}


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if size.x <= 0.0 or size.y <= 0.0:
			return
		var cell := Vector2i((event.position / size * 5.0).floor()).clamp(Vector2i.ZERO, Vector2i(4, 4))
		focus_block.emit(cell)
		accept_event()


func _draw() -> void:
	var cell := size / 5.0
	for y in 5:
		for x in 5:
			var rect := Rect2(Vector2(x, y) * cell, cell).grow(-1)
			var block := x + y * 5
			var owner := -1 if state.is_empty() else int(state.block_owner[block])
			var stronghold: bool = not state.is_empty() and int(state.zombie_strongholds[block]) != 0
			var tint := Color("#31454b")
			if owner == 0:
				tint = Color("#28634f")
			elif owner > 0:
				var group: Dictionary = state.groups[owner - 1]
				tint = [Color("#70513c"), Color("#594777"), Color("#326575")][group.relation + 1]
			elif stronghold:
				tint = Color("#713a38")
			elif x == 2 and y == 2:
				tint = Color("#80592e")
			elif not state.is_empty():
				for n in 25:
					if state.block_owner[n] == 0 and absi(n % 5 - x) + absi(int(n / 5) - y) == 1:
						tint = Color("#65562e")
						break
			draw_rect(rect, tint)
			var edge := Color("#8fe7be") if owner == 0 else Color("#e7a85d") if owner > 0 else Color("#ed8274") if stronghold else Color("#d7ac56") if tint == Color("#65562e") else Color("#53646a")
			draw_rect(rect.grow(-2), edge, false, 1)
			if not state.is_empty() and state.block_fortification[block] > 0:
				draw_rect(Rect2(rect.position + Vector2(3, 3), Vector2(5, 5)), Color("#f0cf84"))
			if not state.is_empty():
				var zone_color: Color = [Color("#79bd7c"), Color("#e6bd64"), Color("#9a9fa3")][state.specialty[block]]
				draw_circle(rect.position + Vector2(cell.x - 5, 5), 2.3, zone_color)
			if stronghold:
				draw_circle(rect.position + cell * 0.5, 3.2, Color("#f05d57"))

	if state.is_empty():
		return
	for block in 25:
		var links: int = state.block_links[block]
		var center := (Vector2(block % 5, int(block / 5)) + Vector2(0.5, 0.5)) * cell
		for neighbor in 25:
			if links & (1 << neighbor) and block < neighbor:
				var other := (Vector2(neighbor % 5, int(neighbor / 5)) + Vector2(0.5, 0.5)) * cell
				draw_line(center, other, Color("#b9f4d8"), 2.5, true)
	var district_origin := Vector2(state.district_origin)
	var district_size := Vector2(state.district_size)
	for u in state.units:
		if not u.hp:
			continue
		var color := Color("#ff695e") if u.infected else Color("#89caff")
		if u.group >= 0:
			color = [Color("#ff9944"), Color("#bf9bfe"), Color("#62d6e6")][state.groups[u.group].relation + 1]
		if u.active:
			color = Color("#82ffd1")
		var at := (Vector2(u.tile) + Vector2(0.5, 0.5) - district_origin) / district_size * size
		if not Rect2(Vector2.ZERO, size).has_point(at):
			continue
		draw_circle(at, 3 if u.active else 2, color)
	if not view.has_area():
		return
	draw_rect(Rect2(view.position * size, view.size * size), Color("#fff2cc"), false, 2)

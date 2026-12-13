extends Control

signal focus_block(block: Vector2i)

var view := Rect2()
var current := Vector2i(2, 2)
var state := {}


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		focus_block.emit(Vector2i(event.position / size * 5.0))
		accept_event()


func _draw() -> void:
	var cell := size / 5.0
	for y in 5:
		for x in 5:
			var rect := Rect2(Vector2(x, y) * cell, cell).grow(-1)
			draw_rect(rect, Color("#58a886") if not state.is_empty() and state.claimed[x + y * 5] else Color("#80592e") if x == 2 and y == 2 else Color("#31454b"))

	if state.is_empty():
		return
	for u in state.units:
		if not u.hp:
			continue
		var color := Color("#ff695e") if u.infected else Color("#89caff")
		if u.group >= 0:
			color = [Color("#ff9944"), Color("#bf9bfe"), Color("#62d6e6")][state.groups[u.group].relation + 1]
		if u.active:
			color = Color("#82ffd1")
		var at := (Vector2(u.tile) + Vector2(0.5, 0.5)) / Vector2(state.block) * cell
		draw_circle(at, 3 if u.active else 2, color)
	draw_rect(Rect2(view.position * size, view.size * size), Color("#fff2cc"), false, 2)

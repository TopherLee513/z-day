extends Node3D

const Block = preload("res://block.gd")
const Hud = preload("res://market_hud.gd")
const Figure = preload("res://figure.gd")
const AudioManager = preload("res://audio_manager.gd")
const CombatFX = preload("res://combat_fx.gd")
const SaveSlots = preload("res://save_slots.gd")
const StoryIntro = preload("res://story_intro.gd")
const SelectionShader = preload("res://selection_ring.gdshader")
const GROUND := Plane(Vector3.UP, 0.0)

var simulation := ZSimulation.new()
var previous := {}
var selected: Array[int] = []
var follow_unit_id := -1
var simulation_accumulator := 0.0
var models: Array[MeshInstance3D] = []
var rings: Array[MeshInstance3D] = []
var dog_models: Array[Node3D] = []
var drag_start := Vector2.ZERO
var dragging := false
var center := Vector2.ZERO
var drag_center := Vector2.ZERO
var camera_follow_mode := false
var overhead_zoom := 15.0
var perspective_camera := true
var pinch_points: Dictionary = {}
var pinch_distance := -1.0
var box_mode := false
var moved := false
var audio := AudioManager.new()
var combat_fx := CombatFX.new()
var rain: GPUParticles3D
var world_environment: WorldEnvironment
var weather_flash_remaining := 0.0
var last_weather_flash_tick := -1
var save_slots := SaveSlots.new()
var controller_cursor := Vector2(480, 300)
var pending_delete_slot := -1
var delete_confirmation := ConfirmationDialog.new()
var active_intro
var intro_starts_campaign := false

@onready var camera: Camera3D = $Camera3D
@onready var board: Block = $Board
@onready var survivor: MeshInstance3D = $Survivor
@onready var hud: Hud = $Interface


func _ready() -> void:
	var world := WorldEnvironment.new()
	world_environment = world
	var atmosphere := Environment.new()
	atmosphere.background_mode = Environment.BG_COLOR
	atmosphere.background_color = Color("#334048")
	atmosphere.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	atmosphere.ambient_light_color = Color("#b5bec0")
	atmosphere.ambient_light_energy = 0.42
	atmosphere.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.environment = atmosphere
	add_child(world)
	_setup_weather()
	var state := simulation.status()
	var buildings: Array = simulation.get_buildings()
	var building_types: Array = simulation.get_building_types()
	var building_floors: Array = state.get("building_floors", [])
	# Older installed GDExtensions may not expose get_building_floors yet.
	# Missing presentation metadata must never prevent the title menu from loading.
	if building_floors.size() != buildings.size():
		building_floors.clear()
		for _building in buildings:
			building_floors.append(1)
	board.build(simulation.get_grid_size(), buildings, state.block, building_types, building_floors)
	board.mark_home(state.home, state.first_room)
	add_child(combat_fx)
	add_child(audio)
	_spawn_units(state.units.size())
	_spawn_dogs(state.dogs.size())
	hud.build(state, buildings, building_types)
	hud.assign_worker.connect(_assign)
	hud.upgrade_block.connect(_upgrade)
	hud.choose.connect(_choose)
	hud.travel.connect(_travel)
	hud.focus_block.connect(_jump)
	hud.zoom.connect(_zoom)
	hud.restart.connect(_restart)
	hud.start_campaign.connect(_start_campaign_intro)
	hud.replay_story.connect(_replay_intro)
	hud.field_action.connect(_field_action)
	hud.toggle_music.connect(_toggle_music)
	hud.toggle_effects.connect(_toggle_effects)
	hud.music_volume_changed.connect(audio.set_music_volume)
	hud.effects_volume_changed.connect(audio.set_effects_volume)
	hud.music_mode_changed.connect(_set_music_mode)
	hud.control_scheme_changed.connect(audio.set_control_scheme)
	hud.camera_view_changed.connect(_set_camera_view)
	hud.inspector_dismissed.connect(_dismiss_inspector)
	hud.save_slot_action.connect(_save_slot_action)
	delete_confirmation.title = "Delete saved world?"
	delete_confirmation.dialog_text = "This removes the selected slot and its recovery copy."
	delete_confirmation.confirmed.connect(_confirm_delete_slot)
	add_child(delete_confirmation)
	hud.sound_effect.connect(audio.play_effect)
	hud.set_audio_settings(audio.music_enabled, audio.effects_enabled, audio.music_volume,
		audio.effects_volume, audio.control_scheme)
	perspective_camera = audio.perspective_camera
	hud.set_camera_view(perspective_camera)
	_restart()
	audio.play_menu()


func _field_action(kind: String, index: int) -> void:
	if kind == "offer":
		simulation.offer(index)
	elif selected.size() == 1:
		var id := selected[0]
		match kind:
			"road":
				if simulation.road_crew(id, not previous.units[id].road):
					hud.dismiss_field_panel()
				else:
					hud.set_field_message("Road Crew is limited to five. Bring one member home before assigning another.")
			"use":
				simulation.use_item(id, index)
			"search":
				if simulation.search_slot(id, index):
					hud.dismiss_field_panel()
	_refresh()


func _assign(id: int, job: int) -> void:
	simulation.assign(id, job)
	_refresh()


func _upgrade() -> void:
	simulation.upgrade()
	_refresh()


func _toggle_music() -> void:
	audio.toggle_music()
	_update_audio_controls()


func _toggle_effects() -> void:
	audio.toggle_effects()
	_update_audio_controls()


func _set_music_mode(mode: String) -> void:
	if mode == "gameplay":
		audio.play_gameplay()
	else:
		audio.play_menu()


func _update_audio_controls() -> void:
	hud.set_audio_settings(audio.music_enabled, audio.effects_enabled, audio.music_volume,
		audio.effects_volume, audio.control_scheme)


func _restart() -> void:
	selected.clear()
	follow_unit_id = -1
	hud.inspected = -1
	_leave_follow_view()
	hud.multi.button_pressed = false
	hud.multi.text = "Multi   OFF"
	previous.clear()
	camera.size = 15
	simulation = ZSimulation.new()
	simulation.set_seed(randi_range(1, 2147483646))
	_focus(Vector2i(2, 2))


func _start_campaign_intro() -> void:
	intro_starts_campaign = true
	_play_intro()


func _replay_intro() -> void:
	intro_starts_campaign = false
	_play_intro()


func _play_intro() -> void:
	if is_instance_valid(active_intro):
		return
	active_intro = StoryIntro.new()
	active_intro.finished.connect(_intro_finished)
	add_child(active_intro)


func _intro_finished() -> void:
	if intro_starts_campaign:
		hud.resume_game()
	if is_instance_valid(active_intro):
		active_intro.tree_exited.connect(_clear_active_intro)
		active_intro.reveal_game()


func _clear_active_intro() -> void:
	active_intro = null


func _save_slot_action(slot: int, action: String) -> void:
	if action == "delete":
		pending_delete_slot = slot
		delete_confirmation.popup_centered()
		return
	if action == "save":
		if save_slots.write_slot(slot, simulation):
			hud.close_save_menu()
			hud.set_menu_status("Saved to slot %d." % (slot + 1), true)
		else:
			hud.close_save_menu()
			hud.set_menu_status("Could not write save slot %d." % (slot + 1))
		return
	var saved: Dictionary = save_slots.read_slot(slot)
	if saved.is_empty() or not simulation.load_data(saved.bytes):
		hud.close_save_menu()
		hud.set_menu_status("Slot %d is empty or failed validation." % (slot + 1))
		return
	_clear_inspection()
	selected.clear()
	previous.clear()
	hud.inspected = -1
	hud.close_save_menu()
	hud.resume_loaded_game()
	_focus(Vector2i(2, 2))


func _confirm_delete_slot() -> void:
	if save_slots.delete_slot(pending_delete_slot):
		hud._refresh_save_menu()
		hud.set_menu_status("Deleted slot %d." % (pending_delete_slot + 1), true)
	else:
		hud.close_save_menu()
		hud.set_menu_status("Could not delete that slot.")
	pending_delete_slot = -1


func _jump(block: Vector2i) -> void:
	_clear_inspection()
	camera.size = 15
	_focus(block)


func _focus(block: Vector2i) -> void:
	var state: Dictionary = simulation.status()
	var size: Vector2i = state.block
	_set_center(Vector2(state.district_origin) + (Vector2(block) + Vector2(0.5, 0.5)) * Vector2(size))
	_refresh()


func _set_center(point: Vector2, panel_bias := false) -> void:
	var bounds := Vector2(simulation.get_grid_size())
	if perspective_camera:
		camera.fov = 55.0
	var half_view: Vector2
	half_view = Vector2(camera.size * 640.0 / 1200.0, camera.size * 0.4)
	var panel_offset := Vector2(maxf(1.5, half_view.x * 0.22), 0) if panel_bias else Vector2.ZERO
	var aim := point + (panel_offset if panel_bias else Vector2.ZERO)
	center = aim.clamp(half_view, bounds - half_view)
	var target := Vector3(center.x, 0, center.y)
	if perspective_camera:
		var pitch := deg_to_rad(_perspective_pitch())
		var distance := _perspective_distance()
		var focus := target + Vector3(0, 1.2 if camera_follow_mode else 0.0, 0)
		var offset := Vector3(0, sin(pitch) * distance, cos(pitch) * distance)
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		camera.look_at_from_position(focus + offset, focus)
	else:
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.look_at_from_position(target + Vector3(0, 24, 4.5), target)
	var state: Dictionary = simulation.status()
	var district_origin := Vector2(state.district_origin)
	var city_size := Vector2(state.district_size)
	hud.map.current = Vector2i(((center - district_origin) / city_size * 5.0).floor()).clamp(Vector2i.ZERO, Vector2i(4, 4))
	var district_view := Rect2((center - half_view - district_origin) / city_size, 2 * half_view / city_size)
	hud.map.view = district_view.intersection(Rect2(Vector2.ZERO, Vector2.ONE))


func _zoom(factor: float) -> void:
	if hud.stopped:
		return
	camera.size = clampf(camera.size * factor, 9, 75)
	_set_center(center)
	_present(previous)


func _perspective_distance() -> float:
	return maxf(10.5, camera.size * 0.95)


func _perspective_pitch() -> float:
	var zoom_out := inverse_lerp(9.0, 75.0, camera.size)
	return lerpf(48.0, 88.0, pow(zoom_out, 0.32))


func _set_camera_view(enabled: bool) -> void:
	perspective_camera = enabled
	audio.set_perspective_camera(enabled)
	_set_center(center, follow_unit_id >= 0)
	_present(previous)


func _enter_follow_view() -> void:
	if camera_follow_mode:
		return
	overhead_zoom = camera.size
	camera_follow_mode = true
	camera.size = 9.0


func _leave_follow_view() -> void:
	if not camera_follow_mode:
		return
	camera_follow_mode = false
	camera.size = overhead_zoom


func _pan(point: Vector2) -> void:
	_clear_inspection()
	var delta := (point - drag_start) * camera.size / 600
	delta.y *= 1.0174
	_set_center(drag_center - delta)
	_present(previous)


func _process(delta: float) -> void:
	weather_flash_remaining = maxf(0.0, weather_flash_remaining - delta)
	if has_meta("storm_light"):
		var storm_light: DirectionalLight3D = get_meta("storm_light")
		storm_light.light_energy = 1.45 if weather_flash_remaining > 0.0 else 0.0
	if hud.stopped or dragging:
		return
	var motion := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	motion += Vector2((1.0 if Input.is_key_pressed(KEY_D) else 0.0) - (1.0 if Input.is_key_pressed(KEY_A) else 0.0),
		(1.0 if Input.is_key_pressed(KEY_S) else 0.0) - (1.0 if Input.is_key_pressed(KEY_W) else 0.0))
	if Input.get_connected_joypads().size() > 0:
		var joy := Input.get_connected_joypads()[0]
		var pan := Vector2(Input.get_joy_axis(joy, JOY_AXIS_LEFT_X), Input.get_joy_axis(joy, JOY_AXIS_LEFT_Y))
		if pan.length() > 0.18:
			motion += pan
		var zoom_in := maxf(0.0, Input.get_joy_axis(joy, JOY_AXIS_TRIGGER_RIGHT))
		var zoom_out := maxf(0.0, Input.get_joy_axis(joy, JOY_AXIS_TRIGGER_LEFT))
		if zoom_in > 0.1:
			_zoom(pow(0.55, delta * zoom_in))
		elif zoom_out > 0.1:
			_zoom(pow(1.0 / 0.55, delta * zoom_out))
		var pointer := Vector2(Input.get_joy_axis(joy, JOY_AXIS_RIGHT_X), Input.get_joy_axis(joy, JOY_AXIS_RIGHT_Y))
		if pointer.length() > 0.2:
			controller_cursor = (controller_cursor + pointer * delta * 900.0).clamp(Vector2(160, 60), Vector2(800, 540))
			hud.show_controller_cursor(controller_cursor)
	if motion.length_squared() > 0 and follow_unit_id < 0:
		_set_center(center + motion.normalized() * delta * camera.size)
		_present(previous)


func _spawn_units(count: int) -> void:
	for id in count:
		var model := survivor if id == 0 else MeshInstance3D.new()
		if id != 0:
			add_child(model)
		var tint := StandardMaterial3D.new()
		tint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		Figure.build(model, id, tint)
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.36
		torus.outer_radius = 0.43
		ring.mesh = torus
		var highlight := ShaderMaterial.new()
		highlight.shader = SelectionShader
		ring.material_override = highlight
		model.add_child(ring)
		ring.position.y = -0.37
		models.append(model)
		rings.append(ring)


func _setup_weather() -> void:
	rain = GPUParticles3D.new()
	rain.name = "Storm rain"
	rain.amount = 360
	rain.lifetime = 1.15
	rain.emitting = false
	rain.visibility_aabb = AABB(Vector3(-32, -30, -26), Vector3(64, 52, 52))
	var drops := CylinderMesh.new()
	drops.top_radius = 0.012
	drops.bottom_radius = 0.012
	drops.height = 0.62
	var rain_paint := StandardMaterial3D.new()
	rain_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rain_paint.albedo_color = Color(0.55, 0.72, 0.82, 0.38)
	rain_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drops.material = rain_paint
	rain.draw_pass_1 = drops
	var rain_process := ParticleProcessMaterial.new()
	rain_process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	rain_process.emission_box_extents = Vector3(29, 3, 23)
	rain_process.direction = Vector3(0.08, -1, 0.03)
	rain_process.spread = 5.0
	rain_process.initial_velocity_min = 16.0
	rain_process.initial_velocity_max = 22.0
	rain_process.gravity = Vector3(0, -3, 0)
	rain.process_material = rain_process
	add_child(rain)
	var light := DirectionalLight3D.new()
	light.name = "Storm flash"
	light.rotation_degrees = Vector3(-42, -28, 0)
	light.light_color = Color("#c5dcff")
	light.light_energy = 0.0
	add_child(light)
	set_meta("storm_light", light)
	set_meta("base_ambient", 0.42)


func _spawn_dogs(count: int) -> void:
	for _id in count:
		var model := Node3D.new()
		Figure.build_dog(model)
		model.visible = false
		add_child(model)
		dog_models.append(model)


func _position_units(state: Dictionary) -> void:
	var groups := {}
	for u in state.units:
		models[u.id].visible = true
		hud.bars[u.id].hide()
		if u.hp > 0:
			if not groups.has(u.tile):
				groups[u.tile] = []
			groups[u.tile].append(u.id)
	for tile: Vector2i in groups:
		var peers: Array = groups[tile]
		for i in peers.size():
			var id: int = peers[i]
			var u: Dictionary = state.units[id]
			var pos := Vector3(tile.x + 0.5, 0.5, tile.y + 0.5)
			if u.room >= 0:
				var volume: AABB = board.volumes[u.room]
				pos = volume.get_center()
				pos.y = volume.end.y + 0.60
			if peers.size() > 1:
				var angle := PI + TAU * i / peers.size()
				pos += Vector3(cos(angle), 0, sin(angle)) * 0.38
			var color := Hud.MINT if u.active else Hud.BLUE
			if u.group >= 0:
				color = Hud.RELATIONS[state.groups[u.group].relation + 1]
			if u.infected:
				color = Hud.RED
			elif u.turning:
				color = Hud.GOLD
			if u.hp <= 0:
				color = Color(0.28, 0.075, 0.065)
				pos.y = 0.16
				models[id].rotation.z = PI * 0.5
			else:
				models[id].rotation.z = 0.0
			models[id].material_override.albedo_color = color
			if u.hp > 0 and not previous.is_empty() and u.tile != previous.units[id].tile:
				var delta_tile: Vector2i = u.tile - previous.units[id].tile
				models[id].rotation.y = atan2(delta_tile.x, delta_tile.y)
			models[id].position = pos
			rings[id].visible = u.hp > 0 and id in selected
			var bar := hud.bars[id]
			bar.color = color
			bar.position = camera.unproject_position(pos) - Vector2(10, 19)
			bar.size = Vector2(maxf(2, u.hp * 0.2), 4)
			bar.visible = u.hp > 0 and Rect2(160,60,620,475).has_point(bar.position) and camera.size < 30
	for u: Dictionary in state.units:
		if u.hp > 0:
			continue
		var model: MeshInstance3D = models[u.id]
		model.position = Vector3(u.tile.x + 0.5, 0.16, u.tile.y + 0.5)
		model.rotation.z = PI * 0.5
		model.material_override.albedo_color = Color(0.28, 0.075, 0.065)
		rings[u.id].visible = false
		for part in model.get_children():
			if part is MeshInstance3D:
				part.visible = part != rings[u.id]
				part.material_override = model.material_override
	for dog: Dictionary in state.dogs:
		var model: Node3D = dog_models[dog.id]
		model.visible = dog.rescued and dog.hp > 0
		if model.visible:
			var tile: Vector2i = dog.tile
			var pos := Vector3(tile.x + 0.5, 0.28, tile.y + 0.5)
			if dog.room >= 0:
				var volume: AABB = board.volumes[dog.room]
				pos = volume.get_center()
				pos.y = volume.end.y + 0.28
			pos.x += (dog.id * 2 - 1) * 0.24
			model.position = pos


func _choose(id: int) -> void:
	if id == -3:
		var block := hud.map.current.x + hud.map.current.y * 5
		var state: Dictionary = simulation.status()
		var fortifying: bool = state.block_owner[block] == 0
		var success: bool = simulation.fortify_block(block) if fortifying else simulation.claim_block(block)
		_refresh()
		hud._close_drawers()
		if success:
			var block_name := "%s%d" % [char(65 + block % 5), 1 + int(block / 5)]
			hud.show_feedback("Perimeter improved at %s." % block_name if fortifying else "%s is now yours. Open Neighbors to review the new territory." % block_name, true)
		else:
			hud.show_feedback(_territory_blocker(state, block))
		return
	if id == -4:
		var block := hud.map.current.x + hud.map.current.y * 5
		var state: Dictionary = simulation.status()
		var link_found := false
		for connected_pass in [true, false]:
			for neighbor in 25:
				var adjacent: bool = absi(int(neighbor % 5) - int(block % 5)) + absi(int(neighbor / 5) - int(block / 5)) == 1
				var is_connected: bool = state.connected_blocks[neighbor] != 0
				if not adjacent or state.block_owner[neighbor] != 0 or is_connected != connected_pass:
					continue
				if simulation.link_blocks(block, neighbor):
					link_found = true
					break
			if link_found:
				break
		_refresh()
		hud._close_drawers()
		if link_found:
			hud.show_feedback("Outposts connected. Their blocks now share zone yields.", true)
		else:
			hud.show_feedback("Choose one of your outposts beside another; linking costs 5 wood and 5 food.")
		return
	if hud.stopped:
		return
	if id == -2:
		selected.clear()
		for member in previous.crew:
			if previous.units[member].road:
				selected.append(member)
	elif id == -1:
		selected.clear()
		for member in previous.crew:
			if previous.units[member].job < 0:
				selected.append(member)
	elif hud.multi.button_pressed or Input.is_key_pressed(KEY_SHIFT):
		if id in selected:
			selected.erase(id)
		else:
			selected.append(id)
	else:
		selected.assign([id])
	hud.inspected = selected[0] if selected.size() == 1 else -1
	follow_unit_id = selected[0] if selected.size() == 1 else -1
	_refresh()


func _clear_inspection() -> void:
	var old_id := follow_unit_id
	follow_unit_id = -1
	hud.inspected = -1
	_leave_follow_view()
	if old_id >= 0 and old_id < previous.units.size() and previous.units[old_id].hp > 0:
		center = Vector2(previous.units[old_id].tile) + Vector2(0.5, 0.5)
	_set_center(center)


func _dismiss_inspector() -> void:
	_clear_inspection()
	_refresh()


func _territory_blocker(state: Dictionary, block: int) -> String:
	var block_name := "%s%d" % [char(65 + block % 5), 1 + int(block / 5)]
	if state.block_owner[block] == 0:
		var level: int = state.block_fortification[block]
		if level >= 3:
			return "%s already has the strongest perimeter." % block_name
		var wood_cost := 4 + 2 * level
		if state.wood < wood_cost:
			return "Fortify %s needs %d wood; you have %d." % [block_name, wood_cost, state.wood]
		if state.food < 2:
			return "Fortify %s needs 2 food; you have %d." % [block_name, state.food]
		if not hud._has_level2_carpenter(state):
			return "Fortify %s needs a survivor assigned to the Workshop with Carpentry 2+." % block_name
		return "Fortification failed. Select an owned outpost and try again."
	var adjacent := false
	for other in 25:
		if not state.claimed[other]:
			continue
		if absi(int(other % 5) - block % 5) + absi(int(other / 5) - int(block / 5)) == 1:
			adjacent = true
			break
	if not adjacent:
		return "%s is outside your frontier. Settle a neighboring block first." % block_name
	if state.crew_count < state.crew_required:
		return "%s needs %d survivors; you have %d." % [block_name, state.crew_required, state.crew_count]
	if state.wood < state.claim_wood:
		return "%s needs 10 wood; you have %d." % [block_name, state.wood]
	if state.food < state.claim_food:
		return "%s needs 10 food; you have %d." % [block_name, state.food]
	var infected := 0
	var defenders := 0
	for person in state.units:
		if not person.hp:
			continue
		var core: Vector2i = state.district_origin
		var block_size: Vector2i = state.block
		var bx := clampi(int((person.tile.x - core.x) / block_size.x), 0, 4)
		var by := clampi(int((person.tile.y - core.y) / block_size.y), 0, 4)
		if bx != block % 5 or by != int(block / 5):
			continue
		if person.infected:
			infected += 1
		elif person.group >= 0 and not person.active:
			defenders += 1
	if infected > 0:
		if state.zombie_strongholds[block]:
			return "%s is a zombie stronghold with %d infected. Bring weapons, ammunition, medical support, and a retreat route; clear it before settling." % [block_name, infected]
		return "%s has %d infected. Clear them before settlement." % [block_name, infected]
	if defenders > 0:
		return "%s has %d rival defenders. Defeat them before taking it." % [block_name, defenders]
	return "Could not secure %s. Check the frontier and try again." % block_name


func _travel(tile: Vector2i) -> void:
	if hud.stopped:
		return
	_clear_inspection()
	for id in selected:
		simulation.order(id, tile)
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if hud.stopped:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_EQUAL, KEY_KP_ADD: _zoom(0.8)
			KEY_MINUS, KEY_KP_SUBTRACT: _zoom(1.25)
			_: return
		return
	if event is InputEventMagnifyGesture:
		_zoom(1.0 / maxf(event.factor, 0.1))
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			pinch_points[event.index] = event.position
			if pinch_points.size() == 2:
				var points: Array = pinch_points.values()
				var first_point: Vector2 = points[0]
				var second_point: Vector2 = points[1]
				pinch_distance = first_point.distance_to(second_point)
				dragging = false
				hud.marquee.hide()
		else:
			pinch_points.erase(event.index)
			if pinch_points.size() < 2:
				pinch_distance = -1.0
		return
	if event is InputEventScreenDrag and pinch_points.has(event.index):
		var old_distance := pinch_distance
		pinch_points[event.index] = event.position
		if pinch_points.size() >= 2:
			var points: Array = pinch_points.values()
			var first_point: Vector2 = points[0]
			var second_point: Vector2 = points[1]
			var new_distance := first_point.distance_to(second_point)
			if old_distance > 1.0 and new_distance > 1.0:
				_zoom(clampf(old_distance / new_distance, 0.7, 1.4))
			pinch_distance = new_distance
		return
	if event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_A: _tap(controller_cursor)
			JOY_BUTTON_B:
				selected.clear()
				_clear_inspection()
				_refresh()
			JOY_BUTTON_X:
				hud.multi.button_pressed = not hud.multi.button_pressed
				hud._toggle_multi()
			JOY_BUTTON_LEFT_SHOULDER: _zoom(1.2)
			JOY_BUTTON_RIGHT_SHOULDER: _zoom(0.8)
		return
	if not event is InputEventMouseButton or not event.pressed:
		return
	if event.button_index == MOUSE_BUTTON_WHEEL_UP:
		_zoom(0.8)
	elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		_zoom(1.25)
	elif event.button_index == MOUSE_BUTTON_RIGHT:
		_order_at(event.position)
	elif event.button_index == MOUSE_BUTTON_LEFT:
		drag_start = event.position
		drag_center = center
		box_mode = hud.box_button.button_pressed or event.shift_pressed
		dragging = true
		moved = false


func _order_at(point: Vector2) -> void:
	var origin := camera.project_ray_origin(point)
	var direction := camera.project_ray_normal(point)
	for id in models.size():
		if models[id].visible and previous.units[id].infected and point.distance_to(camera.unproject_position(models[id].position)) < clampf(285.0 / camera.size, 8, 22):
			_attack_target(id)
			_refresh()
			return
	var room := board.roof_at(origin, direction)
	var tile := Vector2i.ZERO
	if room >= 0:
		var base: Vector3 = board.volumes[room].position
		tile = Vector2i(int(base.x), int(base.z))
	else:
		var hit: Variant = GROUND.intersects_ray(origin, direction)
		if hit == null:
			return
		tile = Vector2i(floori(hit.x), floori(hit.z))
	_travel(tile)


func _input(event: InputEvent) -> void:
	if is_instance_valid(active_intro):
		return
	if not dragging:
		return
	if event is InputEventMouseMotion:
		moved = moved or drag_start.distance_to(event.position) >= 12
		if box_mode:
			var box := Rect2(drag_start, event.position - drag_start).abs()
			hud.marquee.position = box.position
			hud.marquee.size = box.size
			hud.marquee.visible = moved
		elif moved:
			_pan(event.position)
	elif event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		dragging = false
		hud.marquee.hide()
		get_viewport().set_input_as_handled()
		if hud.stopped:
			return
		if moved or drag_start.distance_to(event.position) >= 12:
			if box_mode:
				_box_select(Rect2(drag_start, event.position - drag_start).abs())
			else:
				_pan(event.position)
		else:
			_tap(event.position)


func _box_select(box: Rect2) -> void:
	if not hud.multi.button_pressed and not Input.is_key_pressed(KEY_SHIFT):
		selected.clear()
	for id in previous.crew:
		if models[id].visible and id not in selected and box.has_point(camera.unproject_position(models[id].position)):
			selected.append(id)
	hud.inspected = selected[0] if selected.size() == 1 else -1
	follow_unit_id = selected[0] if selected.size() == 1 else -1
	_refresh()


func _attack_target(target: int) -> bool:
	var ordered := 0
	for member in selected:
		if previous.units[target].infected:
			if simulation.attack(member, target):
				ordered += 1
		elif simulation.shoot(member, target):
			ordered += 1
	if ordered > 0:
		hud.show_feedback("%d survivor%s engaging the target." % [ordered, "" if ordered == 1 else "s"], true)
		return true
	return false


func _tap(point: Vector2) -> void:
	var closest := clampf(285.0 / camera.size, 8, 22)
	var target := -1
	for id in models.size():
		if not models[id].visible:
			continue
		var distance := point.distance_to(camera.unproject_position(models[id].position))
		if distance < closest:
			closest = distance
			target = id
	if target >= 0:
		if previous.units[target].infected and not selected.is_empty():
			if _attack_target(target):
				_refresh()
				return
		elif previous.units[target].group >= 0:
			if _attack_target(target):
				_refresh()
				return
		if previous.units[target].active:
			_choose(target)
		else:
			hud.inspected = target
			_travel(previous.units[target].tile)
			hud.inspected = target
			follow_unit_id = target
			_refresh()
		return
	var origin := camera.project_ray_origin(point)
	var direction := camera.project_ray_normal(point)
	var room := board.roof_at(origin, direction)
	if room >= 0:
		var base: Vector3 = board.volumes[room].position
		_travel(Vector2i(int(base.x), int(base.z)))
		return
	var hit: Variant = GROUND.intersects_ray(origin, direction)
	if hit != null:
		_travel(Vector2i(floori(hit.x), floori(hit.z)))


func _physics_process(delta: float) -> void:
	if not hud.stopped:
		simulation_accumulator += delta * 20.0 * hud.time_scale
		var ticks := mini(200, floori(simulation_accumulator))
		simulation_accumulator -= ticks
		for _tick in ticks:
			simulation.step()
		_refresh()


func _refresh() -> void:
	var state := simulation.status()
	for id in selected.duplicate():
		if not state.units[id].active:
			selected.erase(id)
	if follow_unit_id >= 0:
		if follow_unit_id >= state.units.size() or state.units[follow_unit_id].hp <= 0:
			follow_unit_id = -1
			hud.inspected = -1
			_leave_follow_view()
			_set_center(center)
		else:
			var followed: Dictionary = state.units[follow_unit_id]
			_enter_follow_view()
			_set_center(Vector2(followed.tile) + Vector2(0.5, 0.5), true)
	if follow_unit_id < 0:
		_leave_follow_view()
	_present(state)
	if not previous.is_empty():
		for dog: Dictionary in state.dogs:
			if dog.rescued and not previous.dogs[dog.id].rescued:
				hud.show_feedback("%s joined the crew. Dogs sniff out salvage faster, protect the garden, lift morale, and help fight infected." % dog.name, true)
		if state.outcome != previous.outcome and state.outcome != 0:
			audio.play_effect("victory" if state.outcome == 1 else "defeat")
		elif state.crew.size() != previous.crew.size():
			audio.play_effect("recruit" if state.crew.size() > previous.crew.size() else "loss")
		else:
			for id in state.units.size():
				if state.units[id].shots > previous.units[id].shots:
					audio.play_effect("gunshot")
					var target_id: int = state.units[id].shot_target
					if target_id >= 0 and target_id < models.size():
						var shot_count: int = mini(3, state.units[id].shots - previous.units[id].shots)
						for _shot in shot_count:
							combat_fx.gunshot(models[id].position, models[target_id].position)
					break
			var sounds := 0
			for id in state.units.size():
				var u: Dictionary = state.units[id]
				if u.hp < previous.units[id].hp:
					audio.play_effect("hit")
					combat_fx.impact(models[id].position, u.hp <= 0, u.infected)
					sounds += 1
				elif u.cargo != previous.units[id].cargo and u.cargo != 0:
					audio.play_effect("pickup")
					sounds += 1
				if sounds >= 3:
					break
	previous = state


func _present(state: Dictionary) -> void:
	_position_units(state)
	board.update_home(state)
	_update_weather(state)
	hud.refresh(state, selected, camera)


func _update_weather(state: Dictionary) -> void:
	var storm: bool = state.storm
	rain.emitting = storm
	rain.position = Vector3(center.x, 16.0, center.y)
	var flash: DirectionalLight3D = get_meta("storm_light")
	var tick: int = state.tick
	if storm and tick % 260 == 0 and tick != last_weather_flash_tick:
		weather_flash_remaining = 0.14
		last_weather_flash_tick = tick
	flash.light_energy = 1.45 if weather_flash_remaining > 0.0 else 0.0
	var atmosphere: Environment = world_environment.environment
	atmosphere.ambient_light_energy = 0.25 if storm else float(get_meta("base_ambient"))


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		dragging = false
		hud.marquee.hide()
		hud.pause_game()

extends Node

const RATE := 22050
const MENU_MUSIC := preload("res://audio/main-menu.wav")
const GAME_MUSIC := preload("res://audio/gameplay-ambience.wav")
const EFFECTS := ["ui", "gunshot", "hit", "pickup", "recruit", "loss", "victory", "defeat"]
const SETTINGS_PATH := "user://settings.cfg"

var music_enabled := true
var effects_enabled := true
var music_volume := 0.72
var effects_volume := 0.72
var control_scheme := 0
var perspective_camera := true
var music_player: AudioStreamPlayer
var music_players: Array[AudioStreamPlayer] = []
var music_mode := "menu"
var music_tween: Tween
var players: Array[AudioStreamPlayer] = []
var sounds: Dictionary = {}
var next_player := 0


func _ready() -> void:
	_load_settings()
	for stream in [MENU_MUSIC, GAME_MUSIC]:
		var player := AudioStreamPlayer.new()
		player.stream = stream
		player.volume_db = -80.0
		var score := stream as AudioStreamWAV
		score.loop_mode = AudioStreamWAV.LOOP_FORWARD
		add_child(player)
		music_players.append(player)
	music_player = music_players[0]
	for kind in EFFECTS:
		sounds[kind] = _make_effect(kind)
	for i in 8:
		var player := AudioStreamPlayer.new()
		player.volume_db = linear_to_db(effects_volume) if effects_volume > 0.0 else -80.0
		add_child(player)
		players.append(player)
	if music_enabled:
		music_player.volume_db = _music_db()
		music_player.play()


func toggle_music() -> bool:
	music_enabled = not music_enabled
	if music_enabled:
		if not music_player.playing:
			music_player.play()
		music_player.volume_db = _music_db()
	else:
		for player in music_players:
			player.stop()
	_save_settings()
	return music_enabled


func toggle_effects() -> bool:
	effects_enabled = not effects_enabled
	_save_settings()
	return effects_enabled


func play_menu() -> void:
	_set_music_mode("menu")


func play_gameplay() -> void:
	_set_music_mode("gameplay")


func set_music_volume(value: float) -> void:
	music_volume = clampf(value, 0.0, 1.0)
	if music_enabled:
		music_player.volume_db = _music_db()
	_save_settings()


func set_effects_volume(value: float) -> void:
	effects_volume = clampf(value, 0.0, 1.0)
	for player in players:
		player.volume_db = linear_to_db(effects_volume) if effects_volume > 0.0 else -80.0
	_save_settings()


func set_control_scheme(value: int) -> void:
	control_scheme = clampi(value, 0, 2)
	_save_settings()


func set_perspective_camera(value: bool) -> void:
	perspective_camera = value
	_save_settings()


func _music_db() -> float:
	return linear_to_db(music_volume) - 8.0 if music_volume > 0.0 else -80.0


func _set_music_mode(mode: String) -> void:
	if mode != "menu" and mode != "gameplay":
		return
	music_mode = mode
	var next := 0 if mode == "menu" else 1
	var target := music_players[next]
	if target == music_player:
		if music_enabled:
			target.volume_db = _music_db()
			if not target.playing:
				target.play()
		return
	if music_tween and music_tween.is_running():
		music_tween.kill()
	if not music_enabled:
		for player in music_players:
			player.stop()
		music_player = target
		return
	if not target.playing:
		target.volume_db = -80.0
		target.play()
	music_player = target
	music_tween = create_tween().set_parallel(true)
	for player in music_players:
		if player == target:
			music_tween.tween_property(player, "volume_db", _music_db(), 1.25)
		elif player.playing:
			music_tween.tween_property(player, "volume_db", -80.0, 1.25)
			get_tree().create_timer(1.3).timeout.connect(_stop_if_inactive.bind(player))


func _stop_if_inactive(player: AudioStreamPlayer) -> void:
	if player != music_player:
		player.stop()


func _load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		control_scheme = 0 if OS.has_feature("mobile") else 1
		return
	music_enabled = bool(config.get_value("audio", "music_enabled", true))
	effects_enabled = bool(config.get_value("audio", "effects_enabled", true))
	music_volume = clampf(float(config.get_value("audio", "music_volume", 0.72)), 0.0, 1.0)
	effects_volume = clampf(float(config.get_value("audio", "effects_volume", 0.72)), 0.0, 1.0)
	control_scheme = clampi(int(config.get_value("input", "control_scheme", 0 if OS.has_feature("mobile") else 1)), 0, 2)
	perspective_camera = bool(config.get_value("graphics", "perspective_camera", true))


func _save_settings() -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	config.set_value("audio", "music_enabled", music_enabled)
	config.set_value("audio", "effects_enabled", effects_enabled)
	config.set_value("audio", "music_volume", music_volume)
	config.set_value("audio", "effects_volume", effects_volume)
	config.set_value("input", "control_scheme", control_scheme)
	config.set_value("graphics", "perspective_camera", perspective_camera)
	config.save(SETTINGS_PATH)


func play_effect(kind: String) -> void:
	if not effects_enabled or not sounds.has(kind) or players.is_empty():
		return
	var player := players[next_player]
	next_player = (next_player + 1) % players.size()
	player.stream = sounds[kind]
	player.play()


func _make_effect(kind: String) -> AudioStreamWAV:
	var duration := 0.18
	match kind:
		"gunshot": duration = 0.48
		"hit": duration = 0.2
		"pickup", "ui": duration = 0.24
		"recruit": duration = 0.56
		"loss", "victory", "defeat": duration = 0.8
	var frames := int(duration * RATE)
	var bytes := PackedByteArray()
	bytes.resize(frames * 2)
	for i in frames:
		var t := float(i) / RATE
		var noise := sin(float(i) * 12.9898) * 43758.5453
		noise = (noise - floor(noise)) * 2.0 - 1.0
		var sample := 0.0
		match kind:
			"gunshot":
				sample = noise * exp(-t * 76.0) * 0.5
				sample += sin(TAU * (74.0 - 36.0 * t) * t) * exp(-t * 10.5) * 0.46
				sample += noise * exp(-maxf(0.0, t - 0.08) * 15.0) * 0.09
			"hit", "loss":
				sample = noise * exp(-t * 45.0) * 0.25
				sample += sin(TAU * (82.0 - 22.0 * t) * t) * exp(-t * 18.0) * 0.58
			"pickup", "ui":
				var first := 720.0 if kind == "ui" else 880.0
				var second := 1120.0 if kind == "ui" else 1320.0
				sample = sin(TAU * first * t) * exp(-t * 14.0) * 0.24
				sample += sin(TAU * second * maxf(0.0, t - 0.045)) * exp(-maxf(0.0, t - 0.045) * 12.0) * 0.18
			"recruit":
				sample = sin(TAU * 523.25 * t) * exp(-t * 5.0) * 0.16
				sample += sin(TAU * 659.25 * t) * exp(-t * 4.7) * 0.13
				sample += sin(TAU * 783.99 * t) * exp(-t * 4.3) * 0.1
			"victory":
				var notes := [392.0, 493.88, 587.33, 783.99]
				var onsets := [0.0, 0.11, 0.22, 0.34]
				for index in notes.size():
					var age: float = maxf(0.0, t - onsets[index])
					sample += sin(TAU * notes[index] * age) * exp(-age * 3.1) * 0.12
			"defeat":
				sample = sin(TAU * (110.0 - 48.0 * t) * t) * exp(-t * 2.4) * 0.36
				sample += sin(TAU * (55.0 - 15.0 * t) * t) * exp(-t * 2.0) * 0.24
		var envelope := minf(1.0, t * 100.0) * minf(1.0, (duration - t) * 32.0)
		bytes.encode_s16(i * 2, int(clampf(sample * envelope, -0.92, 0.92) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.mix_rate = RATE
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.data = bytes
	return stream

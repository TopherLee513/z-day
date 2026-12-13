extends Node

const RATE := 22050
const MUSIC := preload("res://audio/last-light.wav")
const EFFECTS := ["ui", "gunshot", "hit", "pickup", "recruit", "loss", "victory", "defeat"]

var music_enabled := true
var effects_enabled := true
var music_player: AudioStreamPlayer
var players: Array[AudioStreamPlayer] = []
var sounds: Dictionary = {}
var next_player := 0


func _ready() -> void:
	music_player = AudioStreamPlayer.new()
	music_player.stream = MUSIC
	music_player.volume_db = -12.0
	var score := MUSIC as AudioStreamWAV
	score.loop_mode = AudioStreamWAV.LOOP_FORWARD
	add_child(music_player)
	for kind in EFFECTS:
		sounds[kind] = _make_effect(kind)
	for i in 8:
		var player := AudioStreamPlayer.new()
		player.volume_db = -3.0
		add_child(player)
		players.append(player)
	music_player.play()


func toggle_music() -> bool:
	music_enabled = not music_enabled
	if music_enabled:
		if not music_player.playing:
			music_player.play()
	else:
		music_player.stop()
	return music_enabled


func toggle_effects() -> bool:
	effects_enabled = not effects_enabled
	return effects_enabled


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

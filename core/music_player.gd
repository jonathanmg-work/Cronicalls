class_name MusicPlayer
extends Node

# Reproduce la música de assets/music/<pista>.wav con fundido entre pistas.
# Para usar tu propia música basta con sustituir esos archivos.

const BASE_DB := -9.0
const FADE := 0.8

var current := ""
var players: Array[AudioStreamPlayer] = []
var active := 0
var streams := {}
var tween: Tween

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # sigue sonando con el juego en pausa o en el menú
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.volume_db = -60.0
		add_child(p)
		players.append(p)

func _stream(key: String) -> AudioStream:
	if streams.has(key):
		return streams[key]
	var path := "res://assets/music/%s.wav" % key
	var s: AudioStreamWAV = null
	if ResourceLoader.exists(path):
		s = load(path) as AudioStreamWAV
	if s == null:
		push_warning("Falta la música: " + path)
	else:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = int(s.get_length() * s.mix_rate)
	streams[key] = s
	return s

func play_track(key: String) -> void:
	if key == current:
		return
	current = key
	var stream := _stream(key)
	var old := players[active]
	active = 1 - active
	var fresh := players[active]
	fresh.stop()
	if tween != null and tween.is_valid():
		tween.kill()
	tween = create_tween().set_parallel(true)
	if stream != null:
		fresh.stream = stream
		fresh.volume_db = -60.0
		fresh.play()
		tween.tween_property(fresh, "volume_db", BASE_DB, FADE)
	if old.playing:
		tween.tween_property(old, "volume_db", -60.0, FADE)
		tween.chain().tween_callback(old.stop)

func fade_out() -> void:
	current = ""
	if tween != null and tween.is_valid():
		tween.kill()
	tween = create_tween().set_parallel(true)
	for p in players:
		if p.playing:
			tween.tween_property(p, "volume_db", -60.0, FADE)
	tween.chain().tween_callback(func(): for p in players: p.stop())

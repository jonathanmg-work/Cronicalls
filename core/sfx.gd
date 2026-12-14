class_name Sfx

static var _streams := {}
static var _players: Array[AudioStreamPlayer] = []
static var _host: Node
static var _next := 0

static func _ensure_host() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return false
	if _host == null or not is_instance_valid(_host):
		_host = Node.new()
		_host.name = "SfxHost"
		_host.process_mode = Node.PROCESS_MODE_ALWAYS   # suena también con el juego en pausa
		_players.clear()
		for i in 8:
			var p := AudioStreamPlayer.new()
			_host.add_child(p)
			_players.append(p)
		tree.root.add_child.call_deferred(_host)
	return _host.is_inside_tree()

static func warmup() -> void:
	for n in Synth.SFX_NAMES:
		if not _streams.has(n):
			_streams[n] = Synth.sfx(n)
	_ensure_host()

static func play(sound: String, volume_db: float = -4.0, pitch: float = 1.0) -> void:
	if not _ensure_host():
		return   # el anfitrión se añade al árbol en el siguiente fotograma
	if not _streams.has(sound):
		_streams[sound] = Synth.sfx(sound)
	var player := _players[_next]
	_next = (_next + 1) % _players.size()
	player.stream = _streams[sound]
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.play()

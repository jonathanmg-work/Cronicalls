class_name TimeFx
extends Node
# Congelado de impacto (hit-stop) y cámara lenta. Mide el tiempo REAL (no el escalado) y siempre devuelve
# Engine.time_scale a 1.0, aunque se recargue la escena o se pause el juego en mitad de un efecto.

static var _inst: TimeFx

var _stop_left := 0.0      # segundos reales de congelado
var _slow_left := 0.0      # segundos reales de cámara lenta
var _slow_scale := 1.0
var _last_us := 0

static func _inst_get() -> TimeFx:
	if _inst == null or not is_instance_valid(_inst):
		_inst = TimeFx.new()
		_inst.name = "TimeFx"
		_inst.process_mode = Node.PROCESS_MODE_ALWAYS
		var tree := Engine.get_main_loop() as SceneTree
		if tree != null:
			tree.root.add_child.call_deferred(_inst)
	return _inst

# Congela casi por completo el juego unos instantes (se acumula: gana el más largo).
static func stop(duration: float) -> void:
	if not GameSettings.effects:
		return
	var t := _inst_get()
	t._stop_left = maxf(t._stop_left, duration)
	t._apply()

# Cámara lenta (scale < 1) durante "duration" segundos reales.
static func slow(scale: float, duration: float) -> void:
	if not GameSettings.effects:
		return
	var t := _inst_get()
	if t._slow_left <= 0.0 or scale < t._slow_scale:
		t._slow_scale = scale
	t._slow_left = maxf(t._slow_left, duration)
	t._apply()

static func reset() -> void:
	var t := _inst_get()
	t._stop_left = 0.0
	t._slow_left = 0.0
	t._apply()

func _ready() -> void:
	_last_us = Time.get_ticks_usec()

func _apply() -> void:
	if _stop_left > 0.0:
		Engine.time_scale = 0.04
	elif _slow_left > 0.0:
		Engine.time_scale = _slow_scale
	else:
		Engine.time_scale = 1.0

func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var real := minf((now - _last_us) / 1000000.0, 0.1)
	_last_us = now
	if _stop_left > 0.0 or _slow_left > 0.0:
		_stop_left = maxf(_stop_left - real, 0.0)
		_slow_left = maxf(_slow_left - real, 0.0)
		_apply()

func _exit_tree() -> void:
	Engine.time_scale = 1.0
